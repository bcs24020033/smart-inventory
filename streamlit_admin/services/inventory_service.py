"""Authoritative Inventory Ledger, Balance, Reservation, Reversal, Disposal & Transfer service.

Direct Python port of `backend/src/services/inventoryService.js` and `transferService.js`:
- D05: Quarantine enforcement (blocks STOCK_IN, STOCK_OUT, upward ADJUSTMENT, reserve, transfer)
- D06: Soft reservation leases with expiry sweep (`GREATEST` on PG / `MAX` on SQLite)
- D07: Append-only immutable stock ledger + controlled reversals (`OPEN-REV-04`)
- D11/D13/D14/D15: Exact rational conversion, immutable unit snapshots, fractional policy
- D20: Multi-event transfers with compensating `TRANSFER_VARIANCE` ledger rows
- RBAC-02: Strict disposal self-approval prohibition
"""

from __future__ import annotations

from datetime import datetime, timedelta, timezone
from typing import Any

from streamlit_admin.auth.rbac import require_permission
from streamlit_admin.services.auth_service import AuthService
from streamlit_admin.services.supabase_client import DatabaseClient, DatabaseSession
from streamlit_admin.utils.crypto import generate_id, utc_now_iso
from streamlit_admin.utils.quantity_math import (
    DomainError,
    convert_exact,
    format_scaled,
    parse_decimal_to_scaled,
    validate_fractional_policy,
    validate_reversal,
)


class InventoryService:
    def __init__(self, db: DatabaseClient, auth: AuthService) -> None:
        self.db = db
        self.auth = auth

    # ── Internal helpers ─────────────────────────────────────────────────────
    def _sweep_expired_reservations(self, tx: DatabaseSession, workspace_id: str) -> int:
        now = utc_now_iso()
        expired = tx.query_all(
            """
            SELECT id, balance_id, quantity_scaled
            FROM inventory_reservations
            WHERE workspace_id = ? AND status = 'ACTIVE' AND expires_at <= ?
            """,
            (workspace_id, now),
        )
        max_fn = "GREATEST" if tx.dialect == "postgres" else "MAX"
        for row in expired:
            tx.execute(
                "UPDATE inventory_reservations SET status = 'EXPIRED', updated_at = ? WHERE id = ?",
                (now, row["id"]),
            )
            tx.execute(
                f"""
                UPDATE inventory_balances
                SET reserved_quantity_scaled = {max_fn}(0, reserved_quantity_scaled - ?),
                    version = version + 1,
                    updated_at = ?
                WHERE id = ? AND workspace_id = ?
                """,
                (int(row["quantity_scaled"]), now, row["balance_id"], workspace_id),
            )
        return len(expired)

    def _resolve_conversion(
        self,
        tx: DatabaseSession,
        workspace_id: str,
        product: dict[str, Any],
        entered_unit_id: str,
    ) -> tuple[int, int, str | None]:
        """Return (numerator, denominator, packaging_config_id) converting entered_unit -> base_unit."""
        base_unit_id = product["base_unit_id"]
        if entered_unit_id == base_unit_id:
            return (1, 1, None)

        pkg = tx.query_one(
            """
            SELECT id, conversion_numerator, conversion_denominator
            FROM product_packaging_configurations
            WHERE workspace_id = ? AND product_id = ? AND packaging_unit_id = ? AND is_active = 1
            """,
            (workspace_id, product["id"], entered_unit_id),
        )
        if pkg:
            return (int(pkg["conversion_numerator"]), int(pkg["conversion_denominator"]), pkg["id"])

        direct = tx.query_one(
            """
            SELECT ratio_numerator, ratio_denominator
            FROM unit_conversions
            WHERE source_unit_id = ? AND target_unit_id = ?
            """,
            (entered_unit_id, base_unit_id),
        )
        if direct:
            return (int(direct["ratio_numerator"]), int(direct["ratio_denominator"]), None)

        inverse = tx.query_one(
            """
            SELECT ratio_numerator, ratio_denominator
            FROM unit_conversions
            WHERE source_unit_id = ? AND target_unit_id = ?
            """,
            (base_unit_id, entered_unit_id),
        )
        if inverse:
            return (int(inverse["ratio_denominator"]), int(inverse["ratio_numerator"]), None)

        raise DomainError(
            422,
            "UNIT_CONVERSION_MISSING",
            "No conversion ratio or active packaging configuration exists between the entered unit and the product's base unit.",
        )

    def _get_or_create_balance(
        self,
        tx: DatabaseSession,
        workspace_id: str,
        location_id: str,
        product_id: str,
        physical_batch_id: str | None,
    ) -> dict[str, Any]:
        if physical_batch_id:
            bal = tx.query_one(
                """
                SELECT * FROM inventory_balances
                WHERE workspace_id = ? AND location_id = ? AND product_id = ? AND physical_batch_id = ?
                """,
                (workspace_id, location_id, product_id, physical_batch_id),
            )
        else:
            bal = tx.query_one(
                """
                SELECT * FROM inventory_balances
                WHERE workspace_id = ? AND location_id = ? AND product_id = ? AND physical_batch_id IS NULL
                """,
                (workspace_id, location_id, product_id),
            )

        if bal:
            return bal

        bal_id = generate_id("bal")
        now = utc_now_iso()
        tx.execute(
            """
            INSERT INTO inventory_balances (
              id, workspace_id, location_id, product_id, physical_batch_id,
              on_hand_quantity_scaled, reserved_quantity_scaled, version, updated_at
            )
            VALUES (?, ?, ?, ?, ?, 0, 0, 1, ?)
            """,
            (bal_id, workspace_id, location_id, product_id, physical_batch_id, now),
        )
        return tx.query_one("SELECT * FROM inventory_balances WHERE id = ?", (bal_id,)) or {}

    def _maybe_create_low_stock_notification(
        self,
        tx: DatabaseSession,
        workspace_id: str,
        product: dict[str, Any],
    ) -> None:
        threshold = int(product.get("low_stock_threshold_scaled") or 0)
        if threshold <= 0:
            return
        agg = tx.query_one(
            """
            SELECT COALESCE(SUM(on_hand_quantity_scaled - reserved_quantity_scaled), 0) AS avail
            FROM inventory_balances
            WHERE workspace_id = ? AND product_id = ?
            """,
            (workspace_id, product["id"]),
        )
        avail = int((agg or {}).get("avail") or 0)
        if avail <= threshold:
            tx.execute(
                """
                INSERT INTO notifications
                  (id, workspace_id, type, severity, title, body, entity_type, entity_id, created_at)
                VALUES (?, ?, 'LOW_STOCK', ?, ?, ?, 'PRODUCT', ?, ?)
                """,
                (
                    generate_id("ntf"),
                    workspace_id,
                    "CRITICAL" if avail == 0 else "WARNING",
                    f"Low stock alert: {product['sku']}",
                    f"{product['name']} available stock is {format_scaled(avail)} (threshold: {format_scaled(threshold)}).",
                    product["id"],
                    utc_now_iso(),
                ),
            )

    def _apply_balance_delta(
        self,
        tx: DatabaseSession,
        workspace_id: str,
        balance: dict[str, Any],
        delta_scaled: int,
    ) -> int:
        on_hand = int(balance["on_hand_quantity_scaled"])
        reserved = int(balance["reserved_quantity_scaled"])
        new_on_hand = on_hand + delta_scaled
        if new_on_hand < 0:
            raise DomainError(
                409,
                "INSUFFICIENT_STOCK",
                f"Insufficient on-hand stock (on hand: {format_scaled(on_hand)}, requested change: {format_scaled(delta_scaled)}).",
            )
        if new_on_hand < reserved:
            raise DomainError(
                409,
                "INSUFFICIENT_AVAILABLE_STOCK",
                f"Operation violates active reservations (available: {format_scaled(on_hand - reserved)}, reserved: {format_scaled(reserved)}).",
            )
        tx.execute(
            """
            UPDATE inventory_balances
            SET on_hand_quantity_scaled = ?, version = version + 1, updated_at = ?
            WHERE id = ? AND workspace_id = ?
            """,
            (new_on_hand, utc_now_iso(), balance["id"], workspace_id),
        )
        return new_on_hand

    # ── Read Queries ─────────────────────────────────────────────────────────
    def list_balances(
        self,
        user_id: str,
        workspace_id: str,
        *,
        search: str = "",
        warehouse_id: str | None = None,
        category_id: str | None = None,
        low_stock_only: bool = False,
        quarantined_only: bool = False,
    ) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            self.auth.resolve_actor(tx, user_id, workspace_id)
            clauses = ["ib.workspace_id = ?"]
            params: list[Any] = [workspace_id]
            if warehouse_id:
                clauses.append("sl.warehouse_id = ?")
                params.append(warehouse_id)
            if category_id:
                clauses.append("p.category_id = ?")
                params.append(category_id)
            if quarantined_only:
                clauses.append("COALESCE(pb.is_quarantined, 0) = 1")
            if low_stock_only:
                clauses.append(
                    "(ib.on_hand_quantity_scaled - ib.reserved_quantity_scaled) <= p.low_stock_threshold_scaled"
                )
            if search and search.strip():
                like = f"%{search.strip().lower()}%"
                clauses.append(
                    "(LOWER(p.sku) LIKE ? OR LOWER(p.name) LIKE ? OR LOWER(sl.code) LIKE ? OR LOWER(COALESCE(pb.batch_number, '')) LIKE ?)"
                )
                params.extend([like, like, like, like])

            return tx.query_all(
                f"""
                SELECT ib.id, ib.workspace_id, ib.location_id, ib.product_id, ib.physical_batch_id,
                       p.sku, p.name AS product_name, c.name AS category_name,
                       u.code AS base_unit_code, p.low_stock_threshold_scaled,
                       sl.code AS location_code, sl.name AS location_name,
                       w.id AS warehouse_id, w.code AS warehouse_code, w.name AS warehouse_name,
                       pb.batch_number, pb.expiry_date, COALESCE(pb.is_quarantined, 0) AS is_quarantined,
                       ib.on_hand_quantity_scaled, ib.reserved_quantity_scaled,
                       (ib.on_hand_quantity_scaled - ib.reserved_quantity_scaled) AS available_quantity_scaled,
                       ib.version, ib.updated_at
                FROM inventory_balances ib
                JOIN products p ON p.id = ib.product_id
                JOIN categories c ON c.id = p.category_id
                JOIN units_of_measure u ON u.id = p.base_unit_id
                JOIN storage_locations sl ON sl.id = ib.location_id
                JOIN warehouses w ON w.id = sl.warehouse_id
                LEFT JOIN physical_batches pb ON pb.id = ib.physical_batch_id
                WHERE {' AND '.join(clauses)}
                ORDER BY p.name ASC, sl.code ASC, COALESCE(pb.expiry_date, '9999-12-31') ASC
                """,
                params,
            )

    def list_transactions(
        self,
        user_id: str,
        workspace_id: str,
        *,
        transaction_type: str | None = None,
        status: str | None = None,
        product_id: str | None = None,
        search: str = "",
        limit: int = 250,
    ) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            self.auth.resolve_actor(tx, user_id, workspace_id)
            clauses = ["st.workspace_id = ?"]
            params: list[Any] = [workspace_id]
            if transaction_type and transaction_type != "ALL":
                clauses.append("st.transaction_type = ?")
                params.append(transaction_type)
            if status and status != "ALL":
                clauses.append("st.status = ?")
                params.append(status)
            if product_id:
                clauses.append("st.product_id = ?")
                params.append(product_id)
            if search and search.strip():
                like = f"%{search.strip().lower()}%"
                clauses.append(
                    "(LOWER(p.sku) LIKE ? OR LOWER(p.name) LIKE ? OR LOWER(st.reason_code) LIKE ? OR LOWER(st.notes) LIKE ? OR LOWER(st.id) LIKE ?)"
                )
                params.extend([like, like, like, like, like])
            params.append(max(1, min(1000, int(limit))))

            return tx.query_all(
                f"""
                SELECT st.id, st.workspace_id, st.transaction_type, st.status,
                       st.location_id, sl.code AS location_code, sl.name AS location_name,
                       st.product_id, p.sku, p.name AS product_name,
                       bu.code AS base_unit_code, eu.code AS entered_unit_code,
                       st.physical_batch_id, pb.batch_number,
                       st.quantity_delta_scaled, st.original_quantity_scaled,
                       st.reason_code, st.notes, st.reference_id,
                       st.created_by_user_id, cu.display_name AS created_by_name,
                       st.approved_by_user_id, au.display_name AS approved_by_name,
                       st.created_at, st.posted_at
                FROM stock_transactions st
                JOIN products p ON p.id = st.product_id
                JOIN units_of_measure bu ON bu.id = p.base_unit_id
                JOIN units_of_measure eu ON eu.id = st.unit_id
                JOIN storage_locations sl ON sl.id = st.location_id
                LEFT JOIN physical_batches pb ON pb.id = st.physical_batch_id
                JOIN users cu ON cu.id = st.created_by_user_id
                LEFT JOIN users au ON au.id = st.approved_by_user_id
                WHERE {' AND '.join(clauses)}
                ORDER BY st.created_at DESC
                LIMIT ?
                """,
                params,
            )

    # ── Stock Movements (STOCK_IN, STOCK_OUT, ADJUSTMENT, DISPOSAL) ──────────
    def record_movement(
        self,
        user_id: str,
        workspace_id: str,
        *,
        transaction_type: str,
        location_id: str,
        product_id: str,
        quantity: int | float | str,
        unit_id: str | None = None,
        physical_batch_id: str | None = None,
        direction: str = "OUT",  # Used for ADJUSTMENT ("IN" or "OUT")
        reason_code: str = "MANUAL",
        notes: str = "",
    ) -> dict[str, Any]:
        tx_type = (transaction_type or "").strip().upper()
        if tx_type not in ("STOCK_IN", "STOCK_OUT", "ADJUSTMENT", "DISPOSAL"):
            raise DomainError(400, "INVALID_TX_TYPE", f"Unsupported movement type '{tx_type}'.")

        entered_scaled = parse_decimal_to_scaled(quantity, allow_zero=False, field_name="quantity")
        clean_reason = (reason_code or "MANUAL").strip().upper()

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            req_perm = "disposal:request" if tx_type == "DISPOSAL" else "inventory:write"
            require_permission(actor.role, req_perm, actor.custom_permissions_json)
            self._sweep_expired_reservations(tx, workspace_id)

            product = tx.query_one(
                "SELECT * FROM products WHERE id = ? AND workspace_id = ? AND status = 'ACTIVE'",
                (product_id, workspace_id),
            )
            if not product:
                raise DomainError(404, "NOT_FOUND", "Active product not found.")

            loc = tx.query_one(
                "SELECT * FROM storage_locations WHERE id = ? AND workspace_id = ? AND status = 'ACTIVE'",
                (location_id, workspace_id),
            )
            if not loc:
                raise DomainError(404, "NOT_FOUND", "Active storage location not found.")

            batch: dict[str, Any] | None = None
            if int(product.get("batch_tracking_enabled") or 0) == 1:
                if not physical_batch_id:
                    raise DomainError(
                        422, "BATCH_REQUIRED", f"Product {product['sku']} requires a physical batch."
                    )
                batch = tx.query_one(
                    "SELECT * FROM physical_batches WHERE id = ? AND workspace_id = ? AND product_id = ?",
                    (physical_batch_id, workspace_id, product_id),
                )
                if not batch:
                    raise DomainError(404, "NOT_FOUND", "Physical batch not found for this product.")
            elif physical_batch_id:
                raise DomainError(
                    422,
                    "BATCH_NOT_ALLOWED",
                    f"Product {product['sku']} does not have batch tracking enabled.",
                )

            entered_uid = unit_id or product["base_unit_id"]
            num, den, pkg_id = self._resolve_conversion(tx, workspace_id, product, entered_uid)
            canonical_scaled = convert_exact(entered_scaled, num, den)
            validate_fractional_policy(
                canonical_scaled,
                bool(product["allow_fractional"]),
                int(product["max_decimal_places"]),
            )

            if tx_type == "STOCK_IN":
                delta = canonical_scaled
            elif tx_type in ("STOCK_OUT", "DISPOSAL"):
                delta = -canonical_scaled
            else:
                delta = canonical_scaled if (direction or "IN").upper() == "IN" else -canonical_scaled

            # D05: Quarantined batch blocks STOCK_IN, STOCK_OUT, and upward ADJUSTMENT
            if batch and int(batch.get("is_quarantined") or 0) == 1:
                if tx_type in ("STOCK_IN", "STOCK_OUT") or (tx_type == "ADJUSTMENT" and delta > 0):
                    raise DomainError(
                        409,
                        "BATCH_QUARANTINED",
                        f"Batch {batch['batch_number']} is quarantined (D05); only DISPOSAL or downward ADJUSTMENT is permitted.",
                    )

            tx_id = generate_id("tx")
            now = utc_now_iso()
            status = "PENDING_APPROVAL" if tx_type == "DISPOSAL" else "POSTED"
            posted_at = None if tx_type == "DISPOSAL" else now

            if status == "POSTED":
                bal = self._get_or_create_balance(
                    tx, workspace_id, location_id, product_id, physical_batch_id
                )
                self._apply_balance_delta(tx, workspace_id, bal, delta)
            else:
                # Verify enough stock exists at request time for DISPOSAL
                bal = self._get_or_create_balance(
                    tx, workspace_id, location_id, product_id, physical_batch_id
                )
                avail = int(bal["on_hand_quantity_scaled"]) - int(bal["reserved_quantity_scaled"])
                if avail < canonical_scaled:
                    raise DomainError(
                        409,
                        "INSUFFICIENT_AVAILABLE_STOCK",
                        f"Insufficient available stock for disposal request (available: {format_scaled(avail)}).",
                    )

            tx.execute(
                """
                INSERT INTO stock_transactions (
                  id, workspace_id, transaction_type, status, location_id, product_id,
                  physical_batch_id, quantity_delta_scaled, original_quantity_scaled,
                  unit_id, packaging_config_id, reason_code, notes, reference_id,
                  created_by_user_id, approved_by_user_id, created_at, posted_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, ?, NULL, ?, ?)
                """,
                (
                    tx_id,
                    workspace_id,
                    tx_type,
                    status,
                    location_id,
                    product_id,
                    physical_batch_id,
                    delta,
                    canonical_scaled,
                    entered_uid,
                    pkg_id,
                    clean_reason,
                    (notes or "").strip(),
                    actor.user_id,
                    now,
                    posted_at,
                ),
            )
            tx.execute(
                """
                INSERT INTO transaction_unit_snapshots (
                  id, workspace_id, transaction_id, entered_unit_id, base_unit_id,
                  packaging_config_id, conversion_numerator, conversion_denominator,
                  entered_quantity_scaled, canonical_quantity_scaled, created_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    generate_id("usn"),
                    workspace_id,
                    tx_id,
                    entered_uid,
                    product["base_unit_id"],
                    pkg_id,
                    num,
                    den,
                    entered_scaled,
                    canonical_scaled,
                    now,
                ),
            )

            if status == "POSTED" and delta < 0:
                self._maybe_create_low_stock_notification(tx, workspace_id, product)

            self.auth.write_audit_log(
                tx,
                actor,
                action=f"INVENTORY_{tx_type}",
                entity_type="STOCK_TRANSACTION",
                entity_id=tx_id,
                summary=f"{tx_type} ({status}) {format_scaled(canonical_scaled)} of {product['sku']} at {loc['code']}",
                metadata={"delta_scaled": delta, "reason_code": clean_reason},
            )
            return tx.query_one("SELECT * FROM stock_transactions WHERE id = ?", (tx_id,)) or {}

    # ── Disposal Approval / Rejection (RBAC-02) ──────────────────────────────
    def review_disposal(
        self,
        user_id: str,
        workspace_id: str,
        transaction_id: str,
        *,
        approve: bool,
        decision_notes: str = "",
    ) -> dict[str, Any]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "disposal:approve", actor.custom_permissions_json)
            self._sweep_expired_reservations(tx, workspace_id)

            row = tx.query_one(
                """
                SELECT * FROM stock_transactions
                WHERE id = ? AND workspace_id = ? AND transaction_type = 'DISPOSAL'
                """,
                (transaction_id, workspace_id),
            )
            if not row:
                raise DomainError(404, "NOT_FOUND", "Disposal transaction not found.")
            if row["status"] != "PENDING_APPROVAL":
                raise DomainError(
                    409, "INVALID_STATE", f"Disposal is already {row['status']}."
                )
            # RBAC-02: Strict self-approval prohibition
            if row["created_by_user_id"] == actor.user_id:
                raise DomainError(
                    403,
                    "SELF_APPROVAL_PROHIBITED",
                    "Users cannot approve or reject their own disposal requests (RBAC-02).",
                )

            now = utc_now_iso()
            if approve:
                bal = self._get_or_create_balance(
                    tx,
                    workspace_id,
                    row["location_id"],
                    row["product_id"],
                    row["physical_batch_id"],
                )
                self._apply_balance_delta(tx, workspace_id, bal, int(row["quantity_delta_scaled"]))
                new_notes = (
                    f"{row['notes']} | Approved: {decision_notes}".strip(" |")
                    if decision_notes.strip()
                    else row["notes"]
                )
                tx.execute(
                    """
                    UPDATE stock_transactions
                    SET status = 'POSTED', approved_by_user_id = ?, posted_at = ?, notes = ?
                    WHERE id = ? AND workspace_id = ?
                    """,
                    (actor.user_id, now, new_notes, transaction_id, workspace_id),
                )
                prod = tx.query_one("SELECT * FROM products WHERE id = ?", (row["product_id"],))
                if prod:
                    self._maybe_create_low_stock_notification(tx, workspace_id, prod)
                action = "DISPOSAL_APPROVED"
            else:
                new_notes = (
                    f"{row['notes']} | Rejected: {decision_notes}".strip(" |")
                    if decision_notes.strip()
                    else row["notes"]
                )
                tx.execute(
                    """
                    UPDATE stock_transactions
                    SET status = 'REJECTED', approved_by_user_id = ?, notes = ?
                    WHERE id = ? AND workspace_id = ?
                    """,
                    (actor.user_id, new_notes, transaction_id, workspace_id),
                )
                action = "DISPOSAL_REJECTED"

            self.auth.write_audit_log(
                tx,
                actor,
                action=action,
                entity_type="STOCK_TRANSACTION",
                entity_id=transaction_id,
                summary=f"{action} for disposal {transaction_id}",
            )
            return tx.query_one("SELECT * FROM stock_transactions WHERE id = ?", (transaction_id,)) or {}

    # ── Reversals (D07, OPEN-REV-04) ─────────────────────────────────────────
    def reverse_transaction(
        self,
        user_id: str,
        workspace_id: str,
        original_transaction_id: str,
        *,
        quantity: int | float | str | None = None,
        reason: str = "",
    ) -> dict[str, Any]:
        clean_reason = (reason or "").strip()
        if not clean_reason:
            raise DomainError(400, "REASON_REQUIRED", "A reversal reason is required.")

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "reversal:post", actor.custom_permissions_json)
            self._sweep_expired_reservations(tx, workspace_id)

            orig = tx.query_one(
                "SELECT * FROM stock_transactions WHERE id = ? AND workspace_id = ?",
                (original_transaction_id, workspace_id),
            )
            if not orig:
                raise DomainError(404, "NOT_FOUND", "Original transaction not found.")
            if orig["status"] != "POSTED":
                raise DomainError(409, "INVALID_STATE", "Only POSTED transactions can be reversed.")
            if orig["transaction_type"] == "REVERSAL":
                raise DomainError(
                    409,
                    "CHAINED_REVERSAL_FORBIDDEN",
                    "Cannot reverse a REVERSAL transaction (OPEN-REV-04).",
                )
            if orig["transaction_type"] in ("TRANSFER_OUT", "TRANSFER_IN", "TRANSFER_VARIANCE"):
                raise DomainError(
                    409,
                    "TRANSFER_REVERSAL_FORBIDDEN",
                    "Transfer ledger entries cannot be directly reversed; use transfer variance/adjustment workflows.",
                )

            rev_sum_row = tx.query_one(
                """
                SELECT COALESCE(SUM(reversed_quantity_scaled), 0) AS total_rev
                FROM transaction_reversals
                WHERE workspace_id = ? AND original_transaction_id = ?
                """,
                (workspace_id, original_transaction_id),
            )
            already_reversed = int((rev_sum_row or {}).get("total_rev") or 0)
            orig_abs = abs(int(orig["quantity_delta_scaled"]))
            req_scaled = (
                (orig_abs - already_reversed)
                if quantity is None
                else parse_decimal_to_scaled(quantity, allow_zero=False, field_name="reversal_quantity")
            )
            validate_reversal(orig_abs, already_reversed, req_scaled)

            prod = tx.query_one("SELECT * FROM products WHERE id = ?", (orig["product_id"],))
            if not prod:
                raise DomainError(404, "NOT_FOUND", "Product not found.")
            validate_fractional_policy(
                req_scaled,
                bool(prod["allow_fractional"]),
                int(prod["max_decimal_places"]),
            )

            # Inverse sign of original delta
            rev_delta = -req_scaled if int(orig["quantity_delta_scaled"]) > 0 else req_scaled
            bal = self._get_or_create_balance(
                tx, workspace_id, orig["location_id"], orig["product_id"], orig["physical_batch_id"]
            )
            self._apply_balance_delta(tx, workspace_id, bal, rev_delta)

            rev_tx_id = generate_id("tx")
            now = utc_now_iso()
            tx.execute(
                """
                INSERT INTO stock_transactions (
                  id, workspace_id, transaction_type, status, location_id, product_id,
                  physical_batch_id, quantity_delta_scaled, original_quantity_scaled,
                  unit_id, packaging_config_id, reason_code, notes, reference_id,
                  created_by_user_id, approved_by_user_id, created_at, posted_at
                )
                VALUES (?, ?, 'REVERSAL', 'POSTED', ?, ?, ?, ?, ?, ?, NULL, 'REVERSAL', ?, ?, ?, ?, ?, ?)
                """,
                (
                    rev_tx_id,
                    workspace_id,
                    orig["location_id"],
                    orig["product_id"],
                    orig["physical_batch_id"],
                    rev_delta,
                    req_scaled,
                    prod["base_unit_id"],
                    clean_reason,
                    original_transaction_id,
                    actor.user_id,
                    actor.user_id,
                    now,
                    now,
                ),
            )
            tx.execute(
                """
                INSERT INTO transaction_reversals (
                  id, workspace_id, original_transaction_id, reversal_transaction_id,
                  reversed_quantity_scaled, reason, created_by_user_id, created_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    generate_id("rev"),
                    workspace_id,
                    original_transaction_id,
                    rev_tx_id,
                    req_scaled,
                    clean_reason,
                    actor.user_id,
                    now,
                ),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="TRANSACTION_REVERSED",
                entity_type="STOCK_TRANSACTION",
                entity_id=rev_tx_id,
                summary=f"Reversed {format_scaled(req_scaled)} of tx {original_transaction_id}: {clean_reason}",
            )
            return tx.query_one("SELECT * FROM stock_transactions WHERE id = ?", (rev_tx_id,)) or {}

    # ── Reservations (D06 Soft Leases) ───────────────────────────────────────
    def list_reservations(
        self, user_id: str, workspace_id: str, *, status: str | None = None
    ) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            self.auth.resolve_actor(tx, user_id, workspace_id)
            self._sweep_expired_reservations(tx, workspace_id)
            clauses = ["r.workspace_id = ?"]
            params: list[Any] = [workspace_id]
            if status and status != "ALL":
                clauses.append("r.status = ?")
                params.append(status)
            return tx.query_all(
                f"""
                SELECT r.id, r.workspace_id, r.balance_id, r.product_id, p.sku, p.name AS product_name,
                       u.code AS base_unit_code, r.location_id, sl.code AS location_code,
                       r.physical_batch_id, pb.batch_number, r.quantity_scaled, r.status,
                       r.reason, r.expires_at, r.created_by_user_id, cu.display_name AS created_by_name,
                       r.created_at, r.updated_at
                FROM inventory_reservations r
                JOIN products p ON p.id = r.product_id
                JOIN units_of_measure u ON u.id = p.base_unit_id
                JOIN storage_locations sl ON sl.id = r.location_id
                LEFT JOIN physical_batches pb ON pb.id = r.physical_batch_id
                JOIN users cu ON cu.id = r.created_by_user_id
                WHERE {' AND '.join(clauses)}
                ORDER BY r.created_at DESC
                """,
                params,
            )

    def create_reservation(
        self,
        user_id: str,
        workspace_id: str,
        *,
        location_id: str,
        product_id: str,
        quantity: int | float | str,
        physical_batch_id: str | None = None,
        ttl_minutes: int = 60,
        reason: str = "",
    ) -> dict[str, Any]:
        qty_scaled = parse_decimal_to_scaled(quantity, allow_zero=False, field_name="quantity")
        ttl = max(1, min(10_080, int(ttl_minutes)))

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "inventory:write", actor.custom_permissions_json)
            self._sweep_expired_reservations(tx, workspace_id)

            loc = tx.query_one(
                "SELECT id FROM storage_locations WHERE id = ? AND workspace_id = ? AND status = 'ACTIVE'",
                (location_id, workspace_id),
            )
            if not loc:
                raise DomainError(404, "NOT_FOUND", "Active storage location not found in this workspace.")

            prod = tx.query_one(
                "SELECT * FROM products WHERE id = ? AND workspace_id = ? AND status = 'ACTIVE'",
                (product_id, workspace_id),
            )
            if not prod:
                raise DomainError(404, "NOT_FOUND", "Active product not found in this workspace.")
            validate_fractional_policy(
                qty_scaled, bool(prod["allow_fractional"]), int(prod["max_decimal_places"])
            )

            if physical_batch_id:
                batch = tx.query_one(
                    "SELECT * FROM physical_batches WHERE id = ? AND workspace_id = ? AND product_id = ?",
                    (physical_batch_id, workspace_id, product_id),
                )
                if not batch:
                    raise DomainError(
                        404,
                        "NOT_FOUND",
                        "Physical batch not found for this product in this workspace.",
                    )
                if int(batch.get("is_quarantined") or 0) == 1:
                    raise DomainError(
                        409, "BATCH_QUARANTINED", "Cannot reserve stock from a quarantined batch (D05)."
                    )

            bal = self._get_or_create_balance(
                tx, workspace_id, location_id, product_id, physical_batch_id
            )
            avail = int(bal["on_hand_quantity_scaled"]) - int(bal["reserved_quantity_scaled"])
            if avail < qty_scaled:
                raise DomainError(
                    409,
                    "INSUFFICIENT_AVAILABLE_STOCK",
                    f"Only {format_scaled(avail)} available to reserve.",
                )

            now_dt = datetime.now(timezone.utc)
            now = now_dt.isoformat(timespec="milliseconds").replace("+00:00", "Z")
            expires_at = (
                (now_dt + timedelta(minutes=ttl))
                .isoformat(timespec="milliseconds")
                .replace("+00:00", "Z")
            )
            res_id = generate_id("rsv")
            tx.execute(
                """
                UPDATE inventory_balances
                SET reserved_quantity_scaled = reserved_quantity_scaled + ?, version = version + 1, updated_at = ?
                WHERE id = ? AND workspace_id = ?
                """,
                (qty_scaled, now, bal["id"], workspace_id),
            )
            tx.execute(
                """
                INSERT INTO inventory_reservations (
                  id, workspace_id, balance_id, product_id, location_id, physical_batch_id,
                  quantity_scaled, status, created_by_user_id, reason, expires_at, created_at, updated_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, 'ACTIVE', ?, ?, ?, ?, ?)
                """,
                (
                    res_id,
                    workspace_id,
                    bal["id"],
                    product_id,
                    location_id,
                    physical_batch_id,
                    qty_scaled,
                    actor.user_id,
                    (reason or "").strip(),
                    expires_at,
                    now,
                    now,
                ),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="RESERVATION_CREATED",
                entity_type="RESERVATION",
                entity_id=res_id,
                summary=f"Reserved {format_scaled(qty_scaled)} (TTL {ttl}m)",
            )
            return tx.query_one("SELECT * FROM inventory_reservations WHERE id = ?", (res_id,)) or {}

    def release_reservation(
        self, user_id: str, workspace_id: str, reservation_id: str
    ) -> dict[str, Any]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "inventory:write", actor.custom_permissions_json)
            row = tx.query_one(
                "SELECT * FROM inventory_reservations WHERE id = ? AND workspace_id = ?",
                (reservation_id, workspace_id),
            )
            if not row:
                raise DomainError(404, "NOT_FOUND", "Reservation not found.")
            if row["status"] != "ACTIVE":
                raise DomainError(409, "INVALID_STATE", f"Reservation is already {row['status']}.")

            now = utc_now_iso()
            max_fn = "GREATEST" if tx.dialect == "postgres" else "MAX"
            tx.execute(
                "UPDATE inventory_reservations SET status = 'RELEASED', updated_at = ? WHERE id = ?",
                (now, reservation_id),
            )
            tx.execute(
                f"""
                UPDATE inventory_balances
                SET reserved_quantity_scaled = {max_fn}(0, reserved_quantity_scaled - ?),
                    version = version + 1, updated_at = ?
                WHERE id = ? AND workspace_id = ?
                """,
                (int(row["quantity_scaled"]), now, row["balance_id"], workspace_id),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="RESERVATION_RELEASED",
                entity_type="RESERVATION",
                entity_id=reservation_id,
                summary=f"Released reservation {reservation_id}",
            )
            return tx.query_one("SELECT * FROM inventory_reservations WHERE id = ?", (reservation_id,)) or {}

    # ── Multi-Event Transfers (D09, D19, D20) ────────────────────────────────
    def list_transfers(
        self, user_id: str, workspace_id: str, *, status: str | None = None
    ) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            self.auth.resolve_actor(tx, user_id, workspace_id)
            clauses = ["t.workspace_id = ?"]
            params: list[Any] = [workspace_id]
            if status and status != "ALL":
                clauses.append("t.status = ?")
                params.append(status)
            return tx.query_all(
                f"""
                SELECT t.id, t.workspace_id, t.product_id, p.sku, p.name AS product_name,
                       u.code AS base_unit_code, t.physical_batch_id, pb.batch_number,
                       t.source_location_id, sl.code AS source_code, sl.name AS source_name,
                       t.destination_location_id, dl.code AS destination_code, dl.name AS destination_name,
                       t.requested_quantity_scaled, t.shipped_quantity_scaled,
                       t.received_quantity_scaled, t.variance_quantity_scaled,
                       t.status, t.notes, t.variance_reason,
                       t.created_by_user_id, cu.display_name AS created_by_name,
                       t.approved_by_user_id, t.version, t.created_at, t.updated_at
                FROM stock_transfers t
                JOIN products p ON p.id = t.product_id
                JOIN units_of_measure u ON u.id = p.base_unit_id
                JOIN storage_locations sl ON sl.id = t.source_location_id
                JOIN storage_locations dl ON dl.id = t.destination_location_id
                LEFT JOIN physical_batches pb ON pb.id = t.physical_batch_id
                JOIN users cu ON cu.id = t.created_by_user_id
                WHERE {' AND '.join(clauses)}
                ORDER BY t.updated_at DESC
                """,
                params,
            )

    def create_transfer(
        self,
        user_id: str,
        workspace_id: str,
        *,
        product_id: str,
        source_location_id: str,
        destination_location_id: str,
        quantity: int | float | str,
        physical_batch_id: str | None = None,
        notes: str = "",
    ) -> dict[str, Any]:
        if source_location_id == destination_location_id:
            raise DomainError(
                400, "SAME_LOCATION", "Source and destination locations must be different."
            )
        req_scaled = parse_decimal_to_scaled(quantity, allow_zero=False, field_name="quantity")

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "transfer:create", actor.custom_permissions_json)
            prod = tx.query_one(
                "SELECT * FROM products WHERE id = ? AND workspace_id = ? AND status = 'ACTIVE'",
                (product_id, workspace_id),
            )
            if not prod:
                raise DomainError(404, "NOT_FOUND", "Active product not found.")
            validate_fractional_policy(
                req_scaled, bool(prod["allow_fractional"]), int(prod["max_decimal_places"])
            )
            src_loc = tx.query_one(
                "SELECT id FROM storage_locations WHERE id = ? AND workspace_id = ? AND status = 'ACTIVE'",
                (source_location_id, workspace_id),
            )
            dst_loc = tx.query_one(
                "SELECT id FROM storage_locations WHERE id = ? AND workspace_id = ? AND status = 'ACTIVE'",
                (destination_location_id, workspace_id),
            )
            if not src_loc or not dst_loc:
                raise DomainError(
                    404,
                    "NOT_FOUND",
                    "Both source and destination locations must be active and belong to this workspace.",
                )
            if physical_batch_id:
                batch = tx.query_one(
                    "SELECT * FROM physical_batches WHERE id = ? AND workspace_id = ? AND product_id = ?",
                    (physical_batch_id, workspace_id, product_id),
                )
                if not batch:
                    raise DomainError(
                        404,
                        "NOT_FOUND",
                        "Physical batch not found for this product in this workspace.",
                    )
                if int(batch.get("is_quarantined") or 0) == 1:
                    raise DomainError(
                        409, "BATCH_QUARANTINED", "Cannot transfer a quarantined batch (D05)."
                    )

            trf_id = generate_id("trf")
            now = utc_now_iso()
            tx.execute(
                """
                INSERT INTO stock_transfers (
                  id, workspace_id, product_id, physical_batch_id,
                  source_location_id, destination_location_id,
                  requested_quantity_scaled, shipped_quantity_scaled,
                  received_quantity_scaled, variance_quantity_scaled,
                  status, notes, variance_reason, created_by_user_id,
                  approved_by_user_id, version, created_at, updated_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, 0, 0, 0, 'REQUESTED', ?, NULL, ?, NULL, 1, ?, ?)
                """,
                (
                    trf_id,
                    workspace_id,
                    product_id,
                    physical_batch_id,
                    source_location_id,
                    destination_location_id,
                    req_scaled,
                    (notes or "").strip(),
                    actor.user_id,
                    now,
                    now,
                ),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="TRANSFER_CREATED",
                entity_type="STOCK_TRANSFER",
                entity_id=trf_id,
                summary=f"Created transfer {trf_id} for {format_scaled(req_scaled)} of {prod['sku']}",
            )
            return tx.query_one("SELECT * FROM stock_transfers WHERE id = ?", (trf_id,)) or {}

    def ship_transfer(
        self,
        user_id: str,
        workspace_id: str,
        transfer_id: str,
        *,
        quantity: int | float | str | None = None,
    ) -> dict[str, Any]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "transfer:ship", actor.custom_permissions_json)
            self._sweep_expired_reservations(tx, workspace_id)

            trf = tx.query_one(
                "SELECT * FROM stock_transfers WHERE id = ? AND workspace_id = ?",
                (transfer_id, workspace_id),
            )
            if not trf:
                raise DomainError(404, "NOT_FOUND", "Transfer not found.")
            if trf["status"] not in ("REQUESTED", "PARTIALLY_SHIPPED"):
                raise DomainError(409, "INVALID_STATE", f"Cannot ship transfer in status {trf['status']}.")

            remaining = int(trf["requested_quantity_scaled"]) - int(trf["shipped_quantity_scaled"])
            ship_scaled = (
                remaining
                if quantity is None
                else parse_decimal_to_scaled(quantity, allow_zero=False, field_name="ship_quantity")
            )
            if ship_scaled > remaining:
                raise DomainError(409, "OVER_SHIP", "Ship quantity exceeds remaining requested quantity.")

            prod = tx.query_one("SELECT * FROM products WHERE id = ?", (trf["product_id"],))
            bal = self._get_or_create_balance(
                tx, workspace_id, trf["source_location_id"], trf["product_id"], trf["physical_batch_id"]
            )
            self._apply_balance_delta(tx, workspace_id, bal, -ship_scaled)

            now = utc_now_iso()
            tx.execute(
                """
                INSERT INTO stock_transactions (
                  id, workspace_id, transaction_type, status, location_id, product_id,
                  physical_batch_id, quantity_delta_scaled, original_quantity_scaled,
                  unit_id, packaging_config_id, reason_code, notes, reference_id,
                  created_by_user_id, approved_by_user_id, created_at, posted_at
                )
                VALUES (?, ?, 'TRANSFER_OUT', 'POSTED', ?, ?, ?, ?, ?, ?, NULL, 'TRANSFER_SHIP', ?, ?, ?, NULL, ?, ?)
                """,
                (
                    generate_id("tx"),
                    workspace_id,
                    trf["source_location_id"],
                    trf["product_id"],
                    trf["physical_batch_id"],
                    -ship_scaled,
                    ship_scaled,
                    prod["base_unit_id"],
                    f"Shipped for transfer {transfer_id}",
                    transfer_id,
                    actor.user_id,
                    now,
                    now,
                ),
            )

            new_shipped = int(trf["shipped_quantity_scaled"]) + ship_scaled
            new_status = (
                "IN_TRANSIT"
                if new_shipped >= int(trf["requested_quantity_scaled"])
                else "PARTIALLY_SHIPPED"
            )
            tx.execute(
                """
                UPDATE stock_transfers
                SET shipped_quantity_scaled = ?, status = ?, version = version + 1, updated_at = ?
                WHERE id = ? AND workspace_id = ?
                """,
                (new_shipped, new_status, now, transfer_id, workspace_id),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="TRANSFER_SHIPPED",
                entity_type="STOCK_TRANSFER",
                entity_id=transfer_id,
                summary=f"Shipped {format_scaled(ship_scaled)} for transfer {transfer_id} -> {new_status}",
            )
            return tx.query_one("SELECT * FROM stock_transfers WHERE id = ?", (transfer_id,)) or {}

    def receive_transfer(
        self,
        user_id: str,
        workspace_id: str,
        transfer_id: str,
        *,
        quantity: int | float | str,
        finalize_with_variance: bool = False,
        variance_reason: str = "",
    ) -> dict[str, Any]:
        recv_scaled = parse_decimal_to_scaled(quantity, allow_zero=True, field_name="receive_quantity")

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "transfer:receive", actor.custom_permissions_json)
            trf = tx.query_one(
                "SELECT * FROM stock_transfers WHERE id = ? AND workspace_id = ?",
                (transfer_id, workspace_id),
            )
            if not trf:
                raise DomainError(404, "NOT_FOUND", "Transfer not found.")
            if trf["status"] not in ("IN_TRANSIT", "PARTIALLY_SHIPPED", "PARTIALLY_RECEIVED"):
                raise DomainError(409, "INVALID_STATE", f"Cannot receive transfer in status {trf['status']}.")

            in_transit = int(trf["shipped_quantity_scaled"]) - int(trf["received_quantity_scaled"])
            if recv_scaled > in_transit:
                raise DomainError(409, "OVER_RECEIVE", "Received quantity exceeds quantity in transit.")

            prod = tx.query_one("SELECT * FROM products WHERE id = ?", (trf["product_id"],))
            now = utc_now_iso()
            if recv_scaled > 0:
                dst_bal = self._get_or_create_balance(
                    tx,
                    workspace_id,
                    trf["destination_location_id"],
                    trf["product_id"],
                    trf["physical_batch_id"],
                )
                self._apply_balance_delta(tx, workspace_id, dst_bal, recv_scaled)
                tx.execute(
                    """
                    INSERT INTO stock_transactions (
                      id, workspace_id, transaction_type, status, location_id, product_id,
                      physical_batch_id, quantity_delta_scaled, original_quantity_scaled,
                      unit_id, packaging_config_id, reason_code, notes, reference_id,
                      created_by_user_id, approved_by_user_id, created_at, posted_at
                    )
                    VALUES (?, ?, 'TRANSFER_IN', 'POSTED', ?, ?, ?, ?, ?, ?, NULL, 'TRANSFER_RECEIVE', ?, ?, ?, NULL, ?, ?)
                    """,
                    (
                        generate_id("tx"),
                        workspace_id,
                        trf["destination_location_id"],
                        trf["product_id"],
                        trf["physical_batch_id"],
                        recv_scaled,
                        recv_scaled,
                        prod["base_unit_id"],
                        f"Received for transfer {transfer_id}",
                        transfer_id,
                        actor.user_id,
                        now,
                        now,
                    ),
                )

            new_received = int(trf["received_quantity_scaled"]) + recv_scaled
            variance = new_received - int(trf["shipped_quantity_scaled"])
            if new_received == int(trf["shipped_quantity_scaled"]) and int(trf["shipped_quantity_scaled"]) >= int(trf["requested_quantity_scaled"]):
                new_status = "COMPLETED"
            elif finalize_with_variance and variance != 0:
                new_status = "VARIANCE_PENDING_APPROVAL"
            else:
                new_status = "PARTIALLY_RECEIVED"

            tx.execute(
                """
                UPDATE stock_transfers
                SET received_quantity_scaled = ?, variance_quantity_scaled = ?,
                    variance_reason = ?, status = ?, version = version + 1, updated_at = ?
                WHERE id = ? AND workspace_id = ?
                """,
                (
                    new_received,
                    variance if new_status == "VARIANCE_PENDING_APPROVAL" else 0,
                    (variance_reason or "").strip() or trf.get("variance_reason"),
                    new_status,
                    now,
                    transfer_id,
                    workspace_id,
                ),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="TRANSFER_RECEIVED",
                entity_type="STOCK_TRANSFER",
                entity_id=transfer_id,
                summary=f"Received {format_scaled(recv_scaled)} for transfer {transfer_id} -> {new_status}",
            )
            return tx.query_one("SELECT * FROM stock_transfers WHERE id = ?", (transfer_id,)) or {}

    def approve_transfer_variance(
        self,
        user_id: str,
        workspace_id: str,
        transfer_id: str,
        *,
        notes: str = "",
    ) -> dict[str, Any]:
        """Approve transfer shrinkage/variance and write compensating TRANSFER_VARIANCE row (D20)."""
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "transfer:variance_approve", actor.custom_permissions_json)
            trf = tx.query_one(
                "SELECT * FROM stock_transfers WHERE id = ? AND workspace_id = ?",
                (transfer_id, workspace_id),
            )
            if not trf:
                raise DomainError(404, "NOT_FOUND", "Transfer not found.")
            if trf["status"] != "VARIANCE_PENDING_APPROVAL":
                raise DomainError(
                    409,
                    "INVALID_STATE",
                    f"Transfer is not awaiting variance approval (current: {trf['status']}).",
                )
            prod = tx.query_one("SELECT * FROM products WHERE id = ?", (trf["product_id"],))
            var_scaled = int(trf["variance_quantity_scaled"])
            now = utc_now_iso()
            tx.execute(
                """
                INSERT INTO stock_transactions (
                  id, workspace_id, transaction_type, status, location_id, product_id,
                  physical_batch_id, quantity_delta_scaled, original_quantity_scaled,
                  unit_id, packaging_config_id, reason_code, notes, reference_id,
                  created_by_user_id, approved_by_user_id, created_at, posted_at
                )
                VALUES (?, ?, 'TRANSFER_VARIANCE', 'POSTED', ?, ?, ?, ?, ?, ?, NULL, 'TRANSFER_VARIANCE', ?, ?, ?, ?, ?, ?)
                """,
                (
                    generate_id("tx"),
                    workspace_id,
                    trf["destination_location_id"],
                    trf["product_id"],
                    trf["physical_batch_id"],
                    var_scaled,
                    max(1, abs(var_scaled)),
                    prod["base_unit_id"],
                    (notes or trf.get("variance_reason") or "Approved transfer variance").strip(),
                    transfer_id,
                    actor.user_id,
                    actor.user_id,
                    now,
                    now,
                ),
            )
            tx.execute(
                """
                UPDATE stock_transfers
                SET status = 'COMPLETED', approved_by_user_id = ?, version = version + 1, updated_at = ?
                WHERE id = ? AND workspace_id = ?
                """,
                (actor.user_id, now, transfer_id, workspace_id),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="TRANSFER_VARIANCE_APPROVED",
                entity_type="STOCK_TRANSFER",
                entity_id=transfer_id,
                summary=f"Approved transfer variance ({format_scaled(var_scaled)}) for {transfer_id}",
            )
            return tx.query_one("SELECT * FROM stock_transfers WHERE id = ?", (transfer_id,)) or {}
