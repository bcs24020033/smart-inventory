"""Analytics, Dashboard KPIs, Expiration/FEFO tracking, and Formula-Safe CSV Exports."""

from __future__ import annotations

from datetime import date, datetime, timezone
from typing import Any

from streamlit_admin.auth.rbac import require_permission
from streamlit_admin.services.auth_service import AuthService
from streamlit_admin.services.supabase_client import DatabaseClient
from streamlit_admin.utils.csv_export import rows_to_safe_csv
from streamlit_admin.utils.quantity_math import DomainError, format_scaled, scaled_to_float


def _days_until(expiry_str: str | None, today: date) -> int | None:
    if not expiry_str:
        return None
    raw = str(expiry_str).strip()[:10]
    try:
        exp_date = date.fromisoformat(raw)
        return (exp_date - today).days
    except ValueError:
        return None


def _expiry_bucket(days_left: int | None, is_quarantined: bool) -> str:
    if is_quarantined:
        return "QUARANTINED"
    if days_left is None:
        return "NO_EXPIRY"
    if days_left < 0:
        return "EXPIRED"
    if days_left <= 7:
        return "CRITICAL_7D"
    if days_left <= 30:
        return "WARNING_30D"
    return "HEALTHY"


class ReportService:
    def __init__(self, db: DatabaseClient, auth: AuthService) -> None:
        self.db = db
        self.auth = auth

    def get_dashboard_summary(
        self, user_id: str, workspace_id: str, *, within_days: int = 30
    ) -> dict[str, Any]:
        today = datetime.now(timezone.utc).date()
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id)
            require_permission(actor.role, "report:read", actor.custom_permissions_json)

            prod_row = tx.query_one(
                "SELECT COUNT(*) AS cnt FROM products WHERE workspace_id = ? AND status = 'ACTIVE'",
                (workspace_id,),
            )
            wh_row = tx.query_one(
                "SELECT COUNT(*) AS cnt FROM warehouses WHERE workspace_id = ? AND status = 'ACTIVE'",
                (workspace_id,),
            )
            bal_row = tx.query_one(
                """
                SELECT COALESCE(SUM(on_hand_quantity_scaled), 0) AS on_hand,
                       COALESCE(SUM(reserved_quantity_scaled), 0) AS reserved,
                       COUNT(*) AS balance_rows
                FROM inventory_balances
                WHERE workspace_id = ?
                """,
                (workspace_id,),
            )
            low_stock_rows = tx.query_all(
                """
                SELECT p.id, p.sku, p.name, u.code AS base_unit_code,
                       p.low_stock_threshold_scaled,
                       COALESCE(SUM(ib.on_hand_quantity_scaled - ib.reserved_quantity_scaled), 0) AS available_scaled
                FROM products p
                JOIN units_of_measure u ON u.id = p.base_unit_id
                LEFT JOIN inventory_balances ib
                  ON ib.workspace_id = p.workspace_id AND ib.product_id = p.id
                WHERE p.workspace_id = ? AND p.status = 'ACTIVE'
                GROUP BY p.id, p.sku, p.name, u.code, p.low_stock_threshold_scaled
                HAVING COALESCE(SUM(ib.on_hand_quantity_scaled - ib.reserved_quantity_scaled), 0) <= p.low_stock_threshold_scaled
                ORDER BY available_scaled ASC
                """,
                (workspace_id,),
            )
            batches = tx.query_all(
                """
                SELECT pb.id, pb.batch_number, pb.expiry_date, pb.is_quarantined,
                       p.sku, p.name AS product_name,
                       COALESCE((
                           SELECT SUM(ib.on_hand_quantity_scaled)
                           FROM inventory_balances ib
                           WHERE ib.workspace_id = pb.workspace_id AND ib.physical_batch_id = pb.id
                       ), 0) AS on_hand_quantity_scaled
                FROM physical_batches pb
                JOIN products p ON p.id = pb.product_id
                WHERE pb.workspace_id = ?
                """,
                (workspace_id,),
            )
            expired_cnt = 0
            expiring_soon_cnt = 0
            quarantined_cnt = 0
            for b in batches:
                q = int(b.get("is_quarantined") or 0) == 1
                if q:
                    quarantined_cnt += 1
                d = _days_until(b.get("expiry_date"), today)
                if d is not None:
                    if d < 0:
                        expired_cnt += 1
                    elif d <= within_days:
                        expiring_soon_cnt += 1

            pending_disp = tx.query_one(
                """
                SELECT COUNT(*) AS cnt FROM stock_transactions
                WHERE workspace_id = ? AND transaction_type = 'DISPOSAL' AND status = 'PENDING_APPROVAL'
                """,
                (workspace_id,),
            )
            active_trf = tx.query_one(
                """
                SELECT COUNT(*) AS cnt FROM stock_transfers
                WHERE workspace_id = ? AND status NOT IN ('COMPLETED', 'CANCELLED')
                """,
                (workspace_id,),
            )
            unread_ntf = tx.query_one(
                """
                SELECT COUNT(*) AS cnt
                FROM notifications n
                LEFT JOIN notification_reads nr
                  ON nr.notification_id = n.id AND nr.user_id = ?
                WHERE n.workspace_id = ? AND nr.read_at IS NULL
                """,
                (user_id, workspace_id),
            )
            category_stock = tx.query_all(
                """
                SELECT c.name AS category_name,
                       COUNT(DISTINCT p.id) AS sku_count,
                       COALESCE(SUM(ib.on_hand_quantity_scaled), 0) AS on_hand_scaled
                FROM categories c
                LEFT JOIN products p ON p.category_id = c.id AND p.workspace_id = c.workspace_id
                LEFT JOIN inventory_balances ib ON ib.product_id = p.id AND ib.workspace_id = c.workspace_id
                WHERE c.workspace_id = ?
                GROUP BY c.name
                ORDER BY on_hand_scaled DESC
                """,
                (workspace_id,),
            )
            movement_summary = tx.query_all(
                """
                SELECT transaction_type,
                       COUNT(*) AS tx_count,
                       COALESCE(SUM(ABS(quantity_delta_scaled)), 0) AS total_volume_scaled
                FROM stock_transactions
                WHERE workspace_id = ? AND status = 'POSTED'
                GROUP BY transaction_type
                ORDER BY tx_count DESC
                """,
                (workspace_id,),
            )

            on_hand_total = int((bal_row or {}).get("on_hand") or 0)
            reserved_total = int((bal_row or {}).get("reserved") or 0)
            return {
                "active_products": int((prod_row or {}).get("cnt") or 0),
                "active_warehouses": int((wh_row or {}).get("cnt") or 0),
                "balance_rows": int((bal_row or {}).get("balance_rows") or 0),
                "total_on_hand_scaled": on_hand_total,
                "total_reserved_scaled": reserved_total,
                "total_available_scaled": max(0, on_hand_total - reserved_total),
                "low_stock_count": len(low_stock_rows),
                "low_stock_items": low_stock_rows,
                "expired_batches": expired_cnt,
                "expiring_soon_batches": expiring_soon_cnt,
                "quarantined_batches": quarantined_cnt,
                "pending_disposals": int((pending_disp or {}).get("cnt") or 0),
                "active_transfers": int((active_trf or {}).get("cnt") or 0),
                "unread_notifications": int((unread_ntf or {}).get("cnt") or 0),
                "category_stock": [
                    {
                        "category_name": r["category_name"],
                        "sku_count": int(r["sku_count"]),
                        "on_hand": scaled_to_float(r["on_hand_scaled"]),
                    }
                    for r in category_stock
                ],
                "movement_summary": [
                    {
                        "transaction_type": r["transaction_type"],
                        "tx_count": int(r["tx_count"]),
                        "volume": scaled_to_float(r["total_volume_scaled"]),
                    }
                    for r in movement_summary
                ],
            }

    def get_expiration_report(
        self,
        user_id: str,
        workspace_id: str,
        *,
        within_days: int = 30,
        include_healthy: bool = True,
    ) -> list[dict[str, Any]]:
        today = datetime.now(timezone.utc).date()
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id)
            require_permission(actor.role, "report:read", actor.custom_permissions_json)
            rows = tx.query_all(
                """
                SELECT pb.id, pb.product_id, p.sku, p.name AS product_name,
                       c.name AS category_name, u.code AS base_unit_code,
                       pb.batch_number, pb.manufactured_date, pb.expiry_date,
                       pb.is_quarantined, pb.quarantine_reason,
                       COALESCE((
                           SELECT SUM(ib.on_hand_quantity_scaled)
                           FROM inventory_balances ib
                           WHERE ib.workspace_id = pb.workspace_id AND ib.physical_batch_id = pb.id
                       ), 0) AS on_hand_quantity_scaled
                FROM physical_batches pb
                JOIN products p ON p.id = pb.product_id
                JOIN categories c ON c.id = p.category_id
                JOIN units_of_measure u ON u.id = p.base_unit_id
                WHERE pb.workspace_id = ?
                ORDER BY COALESCE(pb.expiry_date, '9999-12-31') ASC, pb.batch_number ASC
                """,
                (workspace_id,),
            )

        enriched: list[dict[str, Any]] = []
        for r in rows:
            days_left = _days_until(r.get("expiry_date"), today)
            quarantined = int(r.get("is_quarantined") or 0) == 1
            bucket = _expiry_bucket(days_left, quarantined)
            if not include_healthy and bucket in ("HEALTHY", "NO_EXPIRY"):
                continue
            if not include_healthy and days_left is not None and days_left > within_days and not quarantined:
                continue
            item = dict(r)
            item["days_remaining"] = days_left
            item["expiry_status"] = bucket
            item["on_hand_display"] = format_scaled(r.get("on_hand_quantity_scaled"))
            enriched.append(item)
        return enriched

    def export_csv(
        self,
        user_id: str,
        workspace_id: str,
        dataset: str,
    ) -> tuple[str, str]:
        """Generate a formula-safe CSV payload for `balances`, `transactions`, `audit`, or `expiration`."""
        kind = (dataset or "").strip().lower()
        if kind not in ("balances", "transactions", "audit", "expiration"):
            raise DomainError(400, "INVALID_DATASET", f"Unsupported export dataset '{dataset}'.")

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id)
            if kind == "audit":
                require_permission(actor.role, "audit:read", actor.custom_permissions_json)
                rows = tx.query_all(
                    """
                    SELECT a.created_at, a.actor_role, u.email AS actor_email,
                           a.action, a.entity_type, a.entity_id, a.summary
                    FROM audit_logs a
                    JOIN users u ON u.id = a.actor_user_id
                    WHERE a.workspace_id = ?
                    ORDER BY a.created_at DESC
                    """,
                    (workspace_id,),
                )
                csv_text = rows_to_safe_csv(
                    rows,
                    ["created_at", "actor_role", "actor_email", "action", "entity_type", "entity_id", "summary"],
                )
                return (f"smart_inventory_audit_{workspace_id}.csv", csv_text)

            require_permission(actor.role, "report:read", actor.custom_permissions_json)
            if kind == "balances":
                rows = tx.query_all(
                    """
                    SELECT p.sku, p.name AS product_name, c.name AS category_name,
                           w.code AS warehouse_code, sl.code AS location_code,
                           COALESCE(pb.batch_number, '') AS batch_number,
                           COALESCE(pb.expiry_date, '') AS expiry_date,
                           u.code AS unit_code,
                           ib.on_hand_quantity_scaled, ib.reserved_quantity_scaled
                    FROM inventory_balances ib
                    JOIN products p ON p.id = ib.product_id
                    JOIN categories c ON c.id = p.category_id
                    JOIN units_of_measure u ON u.id = p.base_unit_id
                    JOIN storage_locations sl ON sl.id = ib.location_id
                    JOIN warehouses w ON w.id = sl.warehouse_id
                    LEFT JOIN physical_batches pb ON pb.id = ib.physical_batch_id
                    WHERE ib.workspace_id = ?
                    ORDER BY p.sku ASC, sl.code ASC
                    """,
                    (workspace_id,),
                )
                formatted = [
                    {
                        "sku": r["sku"],
                        "product_name": r["product_name"],
                        "category_name": r["category_name"],
                        "warehouse_code": r["warehouse_code"],
                        "location_code": r["location_code"],
                        "batch_number": r["batch_number"],
                        "expiry_date": r["expiry_date"],
                        "unit_code": r["unit_code"],
                        "on_hand": format_scaled(r["on_hand_quantity_scaled"]),
                        "reserved": format_scaled(r["reserved_quantity_scaled"]),
                        "available": format_scaled(
                            int(r["on_hand_quantity_scaled"]) - int(r["reserved_quantity_scaled"])
                        ),
                    }
                    for r in rows
                ]
                csv_text = rows_to_safe_csv(
                    formatted,
                    [
                        "sku", "product_name", "category_name", "warehouse_code", "location_code",
                        "batch_number", "expiry_date", "unit_code", "on_hand", "reserved", "available",
                    ],
                )
                return (f"smart_inventory_balances_{workspace_id}.csv", csv_text)

            if kind == "transactions":
                rows = tx.query_all(
                    """
                    SELECT st.created_at, st.id, st.transaction_type, st.status,
                           p.sku, p.name AS product_name, sl.code AS location_code,
                           st.quantity_delta_scaled, bu.code AS base_unit_code,
                           st.reason_code, st.notes, u.email AS actor_email
                    FROM stock_transactions st
                    JOIN products p ON p.id = st.product_id
                    JOIN units_of_measure bu ON bu.id = p.base_unit_id
                    JOIN storage_locations sl ON sl.id = st.location_id
                    JOIN users u ON u.id = st.created_by_user_id
                    WHERE st.workspace_id = ?
                    ORDER BY st.created_at DESC
                    """,
                    (workspace_id,),
                )
                formatted = [
                    {
                        "created_at": r["created_at"],
                        "id": r["id"],
                        "transaction_type": r["transaction_type"],
                        "status": r["status"],
                        "sku": r["sku"],
                        "product_name": r["product_name"],
                        "location_code": r["location_code"],
                        "quantity_delta": format_scaled(r["quantity_delta_scaled"]),
                        "base_unit_code": r["base_unit_code"],
                        "reason_code": r["reason_code"],
                        "notes": r["notes"],
                        "actor_email": r["actor_email"],
                    }
                    for r in rows
                ]
                csv_text = rows_to_safe_csv(
                    formatted,
                    [
                        "created_at", "id", "transaction_type", "status", "sku", "product_name",
                        "location_code", "quantity_delta", "base_unit_code", "reason_code",
                        "notes", "actor_email",
                    ],
                )
                return (f"smart_inventory_transactions_{workspace_id}.csv", csv_text)

        # expiration dataset
        exp_rows = self.get_expiration_report(user_id, workspace_id, include_healthy=True)
        formatted = [
            {
                "sku": r["sku"],
                "product_name": r["product_name"],
                "category_name": r["category_name"],
                "batch_number": r["batch_number"],
                "expiry_date": r.get("expiry_date") or "",
                "days_remaining": "" if r["days_remaining"] is None else r["days_remaining"],
                "expiry_status": r["expiry_status"],
                "on_hand": r["on_hand_display"],
                "unit_code": r["base_unit_code"],
                "quarantine_reason": r.get("quarantine_reason") or "",
            }
            for r in exp_rows
        ]
        csv_text = rows_to_safe_csv(
            formatted,
            [
                "sku", "product_name", "category_name", "batch_number", "expiry_date",
                "days_remaining", "expiry_status", "on_hand", "unit_code", "quarantine_reason",
            ],
        )
        return (f"smart_inventory_expiration_{workspace_id}.csv", csv_text)
