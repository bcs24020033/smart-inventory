"""Catalog, Warehouse, Location, Category, Product, Packaging, and Batch service."""

from __future__ import annotations

from typing import Any

from streamlit_admin.auth.rbac import require_permission
from streamlit_admin.services.auth_service import AuthService
from streamlit_admin.services.supabase_client import DatabaseClient
from streamlit_admin.utils.crypto import generate_id, utc_now_iso
from streamlit_admin.utils.quantity_math import DomainError, parse_decimal_to_scaled


class CatalogService:
    def __init__(self, db: DatabaseClient, auth: AuthService) -> None:
        self.db = db
        self.auth = auth

    # ── Units of Measure ─────────────────────────────────────────────────────
    def list_units(self, user_id: str, workspace_id: str) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            self.auth.resolve_actor(tx, user_id, workspace_id)
            return tx.query_all(
                "SELECT id, code, name, dimension, unit_category FROM units_of_measure ORDER BY unit_category, code"
            )

    def list_unit_conversions(self, user_id: str, workspace_id: str) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            self.auth.resolve_actor(tx, user_id, workspace_id)
            return tx.query_all(
                """
                SELECT uc.id, uc.source_unit_id, su.code AS source_code,
                       uc.target_unit_id, tu.code AS target_code,
                       uc.ratio_numerator, uc.ratio_denominator
                FROM unit_conversions uc
                JOIN units_of_measure su ON su.id = uc.source_unit_id
                JOIN units_of_measure tu ON tu.id = uc.target_unit_id
                ORDER BY su.code, tu.code
                """
            )

    # ── Warehouses ───────────────────────────────────────────────────────────
    def list_warehouses(
        self, user_id: str, workspace_id: str, *, include_archived: bool = True
    ) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            self.auth.resolve_actor(tx, user_id, workspace_id)
            where = "WHERE w.workspace_id = ?"
            params: list[Any] = [workspace_id]
            if not include_archived:
                where += " AND w.status = 'ACTIVE'"
            return tx.query_all(
                f"""
                SELECT w.id, w.workspace_id, w.code, w.name, w.address, w.status,
                       w.version, w.created_at, w.updated_at,
                       (SELECT COUNT(*) FROM storage_locations sl
                        WHERE sl.workspace_id = w.workspace_id AND sl.warehouse_id = w.id) AS location_count
                FROM warehouses w
                {where}
                ORDER BY w.status ASC, w.name ASC
                """,
                params,
            )

    def create_warehouse(
        self,
        user_id: str,
        workspace_id: str,
        *,
        code: str,
        name: str,
        address: str = "",
    ) -> dict[str, Any]:
        clean_code = (code or "").strip().upper()
        clean_name = (name or "").strip()
        if not clean_code or not clean_name:
            raise DomainError(400, "VALIDATION_ERROR", "Warehouse code and name are required.")

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "catalog:write", actor.custom_permissions_json)
            wh_id = generate_id("wh")
            now = utc_now_iso()
            tx.execute(
                """
                INSERT INTO warehouses (id, workspace_id, code, name, address, status, version, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
                """,
                (wh_id, workspace_id, clean_code, clean_name, (address or "").strip(), now, now),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="WAREHOUSE_CREATED",
                entity_type="WAREHOUSE",
                entity_id=wh_id,
                summary=f"Created warehouse {clean_code} ({clean_name})",
            )
            return tx.query_one("SELECT * FROM warehouses WHERE id = ?", (wh_id,)) or {}

    def update_warehouse(
        self,
        user_id: str,
        workspace_id: str,
        warehouse_id: str,
        *,
        name: str | None = None,
        address: str | None = None,
        status: str | None = None,
    ) -> dict[str, Any]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "catalog:write", actor.custom_permissions_json)
            existing = tx.query_one(
                "SELECT * FROM warehouses WHERE id = ? AND workspace_id = ?",
                (warehouse_id, workspace_id),
            )
            if not existing:
                raise DomainError(404, "NOT_FOUND", "Warehouse not found.")
            new_name = (name if name is not None else existing["name"]).strip()
            new_addr = (address if address is not None else existing["address"]).strip()
            new_status = (status or existing["status"]).strip().upper()
            if new_status not in ("ACTIVE", "ARCHIVED"):
                raise DomainError(400, "INVALID_STATUS", "Warehouse status must be ACTIVE or ARCHIVED.")
            if not new_name:
                raise DomainError(400, "VALIDATION_ERROR", "Warehouse name cannot be empty.")

            now = utc_now_iso()
            tx.execute(
                """
                UPDATE warehouses
                SET name = ?, address = ?, status = ?, version = version + 1, updated_at = ?
                WHERE id = ? AND workspace_id = ?
                """,
                (new_name, new_addr, new_status, now, warehouse_id, workspace_id),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="WAREHOUSE_UPDATED",
                entity_type="WAREHOUSE",
                entity_id=warehouse_id,
                summary=f"Updated warehouse {existing['code']} (status={new_status})",
            )
            return tx.query_one("SELECT * FROM warehouses WHERE id = ?", (warehouse_id,)) or {}

    # ── Storage Locations (GPS-enabled) ──────────────────────────────────────
    def list_locations(
        self,
        user_id: str,
        workspace_id: str,
        *,
        warehouse_id: str | None = None,
        include_archived: bool = True,
    ) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            self.auth.resolve_actor(tx, user_id, workspace_id)
            clauses = ["sl.workspace_id = ?"]
            params: list[Any] = [workspace_id]
            if warehouse_id:
                clauses.append("sl.warehouse_id = ?")
                params.append(warehouse_id)
            if not include_archived:
                clauses.append("sl.status = 'ACTIVE'")
            return tx.query_all(
                f"""
                SELECT sl.id, sl.workspace_id, sl.warehouse_id, w.name AS warehouse_name,
                       w.code AS warehouse_code, sl.code, sl.name, sl.zone,
                       sl.latitude, sl.longitude, sl.status, sl.version,
                       sl.created_at, sl.updated_at
                FROM storage_locations sl
                JOIN warehouses w ON w.id = sl.warehouse_id
                WHERE {' AND '.join(clauses)}
                ORDER BY w.name ASC, sl.code ASC
                """,
                params,
            )

    def create_location(
        self,
        user_id: str,
        workspace_id: str,
        *,
        warehouse_id: str,
        code: str,
        name: str,
        zone: str = "GENERAL",
        latitude: float | None = None,
        longitude: float | None = None,
    ) -> dict[str, Any]:
        clean_code = (code or "").strip().upper()
        clean_name = (name or "").strip()
        if not warehouse_id or not clean_code or not clean_name:
            raise DomainError(400, "VALIDATION_ERROR", "Warehouse, location code, and name are required.")
        if latitude is not None and not (-90.0 <= float(latitude) <= 90.0):
            raise DomainError(400, "INVALID_GPS", "Latitude must be between -90 and 90.")
        if longitude is not None and not (-180.0 <= float(longitude) <= 180.0):
            raise DomainError(400, "INVALID_GPS", "Longitude must be between -180 and 180.")

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "catalog:write", actor.custom_permissions_json)
            wh = tx.query_one(
                "SELECT id, status FROM warehouses WHERE id = ? AND workspace_id = ?",
                (warehouse_id, workspace_id),
            )
            if not wh:
                raise DomainError(404, "NOT_FOUND", "Warehouse not found in this workspace.")

            loc_id = generate_id("loc")
            now = utc_now_iso()
            tx.execute(
                """
                INSERT INTO storage_locations
                  (id, workspace_id, warehouse_id, code, name, zone, latitude, longitude, status, version, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
                """,
                (
                    loc_id,
                    workspace_id,
                    warehouse_id,
                    clean_code,
                    clean_name,
                    (zone or "GENERAL").strip().upper(),
                    latitude,
                    longitude,
                    now,
                    now,
                ),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="LOCATION_CREATED",
                entity_type="STORAGE_LOCATION",
                entity_id=loc_id,
                summary=f"Created location {clean_code} ({clean_name})",
            )
            return tx.query_one("SELECT * FROM storage_locations WHERE id = ?", (loc_id,)) or {}

    def update_location(
        self,
        user_id: str,
        workspace_id: str,
        location_id: str,
        *,
        name: str | None = None,
        zone: str | None = None,
        latitude: float | None = None,
        longitude: float | None = None,
        status: str | None = None,
    ) -> dict[str, Any]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "catalog:write", actor.custom_permissions_json)
            existing = tx.query_one(
                "SELECT * FROM storage_locations WHERE id = ? AND workspace_id = ?",
                (location_id, workspace_id),
            )
            if not existing:
                raise DomainError(404, "NOT_FOUND", "Storage location not found.")

            new_name = (name if name is not None else existing["name"]).strip()
            new_zone = (zone if zone is not None else existing["zone"]).strip().upper()
            new_status = (status or existing["status"]).strip().upper()
            new_lat = existing["latitude"] if latitude is None else float(latitude)
            new_lng = existing["longitude"] if longitude is None else float(longitude)
            if new_status not in ("ACTIVE", "ARCHIVED"):
                raise DomainError(400, "INVALID_STATUS", "Location status must be ACTIVE or ARCHIVED.")
            if new_lat is not None and not (-90.0 <= new_lat <= 90.0):
                raise DomainError(400, "INVALID_GPS", "Latitude must be between -90 and 90.")
            if new_lng is not None and not (-180.0 <= new_lng <= 180.0):
                raise DomainError(400, "INVALID_GPS", "Longitude must be between -180 and 180.")

            now = utc_now_iso()
            tx.execute(
                """
                UPDATE storage_locations
                SET name = ?, zone = ?, latitude = ?, longitude = ?, status = ?, version = version + 1, updated_at = ?
                WHERE id = ? AND workspace_id = ?
                """,
                (new_name, new_zone, new_lat, new_lng, new_status, now, location_id, workspace_id),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="LOCATION_UPDATED",
                entity_type="STORAGE_LOCATION",
                entity_id=location_id,
                summary=f"Updated location {existing['code']} (status={new_status})",
            )
            return tx.query_one("SELECT * FROM storage_locations WHERE id = ?", (location_id,)) or {}

    # ── Categories ───────────────────────────────────────────────────────────
    def list_categories(
        self, user_id: str, workspace_id: str, *, include_archived: bool = True
    ) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            self.auth.resolve_actor(tx, user_id, workspace_id)
            where = "WHERE c.workspace_id = ?"
            params: list[Any] = [workspace_id]
            if not include_archived:
                where += " AND c.status = 'ACTIVE'"
            return tx.query_all(
                f"""
                SELECT c.id, c.workspace_id, c.name, c.description, c.status,
                       c.version, c.created_at, c.updated_at,
                       (SELECT COUNT(*) FROM products p
                        WHERE p.workspace_id = c.workspace_id AND p.category_id = c.id) AS product_count
                FROM categories c
                {where}
                ORDER BY c.status ASC, c.name ASC
                """,
                params,
            )

    def create_category(
        self,
        user_id: str,
        workspace_id: str,
        *,
        name: str,
        description: str = "",
    ) -> dict[str, Any]:
        clean_name = (name or "").strip()
        if not clean_name:
            raise DomainError(400, "VALIDATION_ERROR", "Category name is required.")

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "catalog:write", actor.custom_permissions_json)
            cat_id = generate_id("cat")
            now = utc_now_iso()
            tx.execute(
                """
                INSERT INTO categories (id, workspace_id, name, description, status, version, created_at, updated_at)
                VALUES (?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
                """,
                (cat_id, workspace_id, clean_name, (description or "").strip(), now, now),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="CATEGORY_CREATED",
                entity_type="CATEGORY",
                entity_id=cat_id,
                summary=f"Created category '{clean_name}'",
            )
            return tx.query_one("SELECT * FROM categories WHERE id = ?", (cat_id,)) or {}

    def update_category(
        self,
        user_id: str,
        workspace_id: str,
        category_id: str,
        *,
        name: str | None = None,
        description: str | None = None,
        status: str | None = None,
    ) -> dict[str, Any]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "catalog:write", actor.custom_permissions_json)
            existing = tx.query_one(
                "SELECT * FROM categories WHERE id = ? AND workspace_id = ?",
                (category_id, workspace_id),
            )
            if not existing:
                raise DomainError(404, "NOT_FOUND", "Category not found.")

            new_name = (name if name is not None else existing["name"]).strip()
            new_desc = (description if description is not None else existing["description"]).strip()
            new_status = (status or existing["status"]).strip().upper()
            if not new_name:
                raise DomainError(400, "VALIDATION_ERROR", "Category name cannot be empty.")
            if new_status not in ("ACTIVE", "ARCHIVED"):
                raise DomainError(400, "INVALID_STATUS", "Category status must be ACTIVE or ARCHIVED.")

            now = utc_now_iso()
            tx.execute(
                """
                UPDATE categories
                SET name = ?, description = ?, status = ?, version = version + 1, updated_at = ?
                WHERE id = ? AND workspace_id = ?
                """,
                (new_name, new_desc, new_status, now, category_id, workspace_id),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="CATEGORY_UPDATED",
                entity_type="CATEGORY",
                entity_id=category_id,
                summary=f"Updated category '{new_name}' (status={new_status})",
            )
            return tx.query_one("SELECT * FROM categories WHERE id = ?", (category_id,)) or {}

    # ── Products ─────────────────────────────────────────────────────────────
    def list_products(
        self,
        user_id: str,
        workspace_id: str,
        *,
        search: str = "",
        category_id: str | None = None,
        status: str | None = None,
    ) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            self.auth.resolve_actor(tx, user_id, workspace_id)
            clauses = ["p.workspace_id = ?"]
            params: list[Any] = [workspace_id]
            if category_id:
                clauses.append("p.category_id = ?")
                params.append(category_id)
            if status and status != "ALL":
                clauses.append("p.status = ?")
                params.append(status)
            if search and search.strip():
                like = f"%{search.strip().lower()}%"
                clauses.append(
                    "(LOWER(p.sku) LIKE ? OR LOWER(p.name) LIKE ? OR LOWER(COALESCE(p.barcode, '')) LIKE ?)"
                )
                params.extend([like, like, like])

            return tx.query_all(
                f"""
                SELECT p.id, p.workspace_id, p.category_id, c.name AS category_name,
                       p.sku, p.name, p.description, p.barcode,
                       p.base_unit_id, u.code AS base_unit_code, u.name AS base_unit_name,
                       p.allow_fractional, p.max_decimal_places, p.batch_tracking_enabled,
                       p.low_stock_threshold_scaled, p.image_url, p.status,
                       p.version, p.created_at, p.updated_at,
                       COALESCE((
                           SELECT SUM(ib.on_hand_quantity_scaled)
                           FROM inventory_balances ib
                           WHERE ib.workspace_id = p.workspace_id AND ib.product_id = p.id
                       ), 0) AS total_on_hand_scaled
                FROM products p
                JOIN categories c ON c.id = p.category_id
                JOIN units_of_measure u ON u.id = p.base_unit_id
                WHERE {' AND '.join(clauses)}
                ORDER BY p.status ASC, p.name ASC
                """,
                params,
            )

    def create_product(
        self,
        user_id: str,
        workspace_id: str,
        *,
        category_id: str,
        sku: str,
        name: str,
        base_unit_id: str,
        description: str = "",
        barcode: str | None = None,
        allow_fractional: bool = False,
        max_decimal_places: int = 0,
        batch_tracking_enabled: bool = False,
        low_stock_threshold: int | float | str = 10,
        image_url: str | None = None,
    ) -> dict[str, Any]:
        clean_sku = (sku or "").strip().upper()
        clean_name = (name or "").strip()
        clean_barcode = (barcode or "").strip() or None
        if not clean_sku or not clean_name or not category_id or not base_unit_id:
            raise DomainError(
                400, "VALIDATION_ERROR", "SKU, product name, category, and base unit are required."
            )

        places = max(0, min(6, int(max_decimal_places))) if allow_fractional else 0
        threshold_scaled = parse_decimal_to_scaled(
            low_stock_threshold, allow_zero=True, field_name="low_stock_threshold"
        )

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "catalog:write", actor.custom_permissions_json)
            cat = tx.query_one(
                "SELECT id FROM categories WHERE id = ? AND workspace_id = ?",
                (category_id, workspace_id),
            )
            if not cat:
                raise DomainError(404, "NOT_FOUND", "Category not found in this workspace.")

            unit = tx.query_one("SELECT id FROM units_of_measure WHERE id = ?", (base_unit_id,))
            if not unit:
                raise DomainError(404, "NOT_FOUND", "Base unit of measure not found.")

            prod_id = generate_id("prd")
            now = utc_now_iso()
            tx.execute(
                """
                INSERT INTO products (
                  id, workspace_id, category_id, sku, name, description, barcode,
                  base_unit_id, allow_fractional, max_decimal_places, batch_tracking_enabled,
                  low_stock_threshold_scaled, image_url, status, version, created_at, updated_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
                """,
                (
                    prod_id,
                    workspace_id,
                    category_id,
                    clean_sku,
                    clean_name,
                    (description or "").strip(),
                    clean_barcode,
                    base_unit_id,
                    1 if allow_fractional else 0,
                    places,
                    1 if batch_tracking_enabled else 0,
                    threshold_scaled,
                    (image_url or "").strip() or None,
                    now,
                    now,
                ),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="PRODUCT_CREATED",
                entity_type="PRODUCT",
                entity_id=prod_id,
                summary=f"Created product {clean_sku} ({clean_name})",
            )
            return tx.query_one("SELECT * FROM products WHERE id = ?", (prod_id,)) or {}

    def update_product(
        self,
        user_id: str,
        workspace_id: str,
        product_id: str,
        *,
        expected_version: int | None = None,
        category_id: str | None = None,
        name: str | None = None,
        description: str | None = None,
        barcode: str | None = None,
        allow_fractional: bool | None = None,
        max_decimal_places: int | None = None,
        batch_tracking_enabled: bool | None = None,
        low_stock_threshold: int | float | str | None = None,
        status: str | None = None,
    ) -> dict[str, Any]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "catalog:write", actor.custom_permissions_json)
            existing = tx.query_one(
                "SELECT * FROM products WHERE id = ? AND workspace_id = ?",
                (product_id, workspace_id),
            )
            if not existing:
                raise DomainError(404, "NOT_FOUND", "Product not found.")

            if expected_version is not None and int(existing["version"]) != int(expected_version):
                raise DomainError(
                    409,
                    "VERSION_CONFLICT",
                    f"Product was modified concurrently (expected v{expected_version}, current v{existing['version']}).",
                )

            new_batch_flag = (
                int(existing["batch_tracking_enabled"])
                if batch_tracking_enabled is None
                else (1 if batch_tracking_enabled else 0)
            )
            # POLICY-GAP-INV-01: Prevent toggling batch_tracking_enabled once batches, balances, or tx exist
            if new_batch_flag != int(existing["batch_tracking_enabled"]):
                has_activity = tx.query_one(
                    """
                    SELECT (
                      (SELECT COUNT(*) FROM physical_batches WHERE workspace_id = ? AND product_id = ?) +
                      (SELECT COUNT(*) FROM inventory_balances WHERE workspace_id = ? AND product_id = ?) +
                      (SELECT COUNT(*) FROM stock_transactions WHERE workspace_id = ? AND product_id = ?)
                    ) AS cnt
                    """,
                    (workspace_id, product_id, workspace_id, product_id, workspace_id, product_id),
                )
                if int((has_activity or {}).get("cnt") or 0) > 0:
                    raise DomainError(
                        409,
                        "BATCH_POLICY_LOCKED",
                        "Cannot change batch_tracking_enabled after batches, balances, or stock transactions exist (POLICY-GAP-INV-01).",
                    )

            if category_id is not None and category_id != existing["category_id"]:
                cat = tx.query_one(
                    "SELECT id FROM categories WHERE id = ? AND workspace_id = ?",
                    (category_id, workspace_id),
                )
                if not cat:
                    raise DomainError(
                        404, "NOT_FOUND", "Category not found in this workspace."
                    )

            new_cat = category_id or existing["category_id"]
            new_name = (name if name is not None else existing["name"]).strip()
            if not new_name:
                raise DomainError(400, "VALIDATION_ERROR", "Product name cannot be empty.")
            new_desc = (description if description is not None else existing["description"]).strip()
            new_barcode = (
                existing["barcode"]
                if barcode is None
                else ((barcode or "").strip() or None)
            )
            new_allow_frac = (
                int(existing["allow_fractional"])
                if allow_fractional is None
                else (1 if allow_fractional else 0)
            )
            new_places = (
                int(existing["max_decimal_places"])
                if max_decimal_places is None
                else max(0, min(6, int(max_decimal_places)))
            )
            if new_allow_frac == 0:
                new_places = 0

            new_threshold = (
                int(existing["low_stock_threshold_scaled"])
                if low_stock_threshold is None
                else parse_decimal_to_scaled(
                    low_stock_threshold, allow_zero=True, field_name="low_stock_threshold"
                )
            )
            new_status = (status or existing["status"]).strip().upper()
            if new_status not in ("ACTIVE", "ARCHIVED"):
                raise DomainError(400, "INVALID_STATUS", "Product status must be ACTIVE or ARCHIVED.")

            now = utc_now_iso()
            tx.execute(
                """
                UPDATE products
                SET category_id = ?, name = ?, description = ?, barcode = ?,
                    allow_fractional = ?, max_decimal_places = ?, batch_tracking_enabled = ?,
                    low_stock_threshold_scaled = ?, status = ?, version = version + 1, updated_at = ?
                WHERE id = ? AND workspace_id = ?
                """,
                (
                    new_cat,
                    new_name,
                    new_desc,
                    new_barcode,
                    new_allow_frac,
                    new_places,
                    new_batch_flag,
                    new_threshold,
                    new_status,
                    now,
                    product_id,
                    workspace_id,
                ),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="PRODUCT_UPDATED",
                entity_type="PRODUCT",
                entity_id=product_id,
                summary=f"Updated product {existing['sku']} (status={new_status})",
            )
            return tx.query_one("SELECT * FROM products WHERE id = ?", (product_id,)) or {}

    # ── Packaging Configurations (Versioned OPEN-UOM-06) ─────────────────────
    def list_packaging_configs(
        self, user_id: str, workspace_id: str, product_id: str
    ) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            self.auth.resolve_actor(tx, user_id, workspace_id)
            return tx.query_all(
                """
                SELECT pc.id, pc.product_id, pc.packaging_unit_id,
                       u.code AS packaging_unit_code, u.name AS packaging_unit_name,
                       pc.conversion_numerator, pc.conversion_denominator,
                       pc.version, pc.is_active, pc.effective_from, pc.effective_to
                FROM product_packaging_configurations pc
                JOIN units_of_measure u ON u.id = pc.packaging_unit_id
                WHERE pc.workspace_id = ? AND pc.product_id = ?
                ORDER BY pc.is_active DESC, pc.version DESC
                """,
                (workspace_id, product_id),
            )

    def upsert_packaging_config(
        self,
        user_id: str,
        workspace_id: str,
        product_id: str,
        *,
        packaging_unit_id: str,
        conversion_numerator: int,
        conversion_denominator: int = 1,
    ) -> dict[str, Any]:
        num = int(conversion_numerator)
        den = int(conversion_denominator)
        if num <= 0 or den <= 0:
            raise DomainError(400, "INVALID_CONVERSION", "Conversion ratio must be positive.")

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "catalog:write", actor.custom_permissions_json)
            prod = tx.query_one(
                "SELECT id, sku FROM products WHERE id = ? AND workspace_id = ?",
                (product_id, workspace_id),
            )
            if not prod:
                raise DomainError(404, "NOT_FOUND", "Product not found.")

            prev = tx.query_one(
                """
                SELECT id, version
                FROM product_packaging_configurations
                WHERE workspace_id = ? AND product_id = ? AND packaging_unit_id = ? AND is_active = 1
                """,
                (workspace_id, product_id, packaging_unit_id),
            )
            now = utc_now_iso()
            next_version = 1
            if prev:
                next_version = int(prev["version"]) + 1
                tx.execute(
                    """
                    UPDATE product_packaging_configurations
                    SET is_active = 0, effective_to = ?
                    WHERE id = ?
                    """,
                    (now, prev["id"]),
                )

            cfg_id = generate_id("pkg")
            tx.execute(
                """
                INSERT INTO product_packaging_configurations (
                  id, workspace_id, product_id, packaging_unit_id,
                  conversion_numerator, conversion_denominator,
                  version, is_active, effective_from
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, 1, ?)
                """,
                (cfg_id, workspace_id, product_id, packaging_unit_id, num, den, next_version, now),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="PACKAGING_CONFIG_SAVED",
                entity_type="PACKAGING_CONFIG",
                entity_id=cfg_id,
                summary=f"Saved packaging ratio {num}/{den} v{next_version} for SKU {prod['sku']}",
            )
            return tx.query_one("SELECT * FROM product_packaging_configurations WHERE id = ?", (cfg_id,)) or {}

    # ── Physical Batches & Quarantine (D05) ──────────────────────────────────
    def list_batches(
        self,
        user_id: str,
        workspace_id: str,
        *,
        product_id: str | None = None,
        quarantined_only: bool = False,
    ) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            self.auth.resolve_actor(tx, user_id, workspace_id)
            clauses = ["pb.workspace_id = ?"]
            params: list[Any] = [workspace_id]
            if product_id:
                clauses.append("pb.product_id = ?")
                params.append(product_id)
            if quarantined_only:
                clauses.append("pb.is_quarantined = 1")
            return tx.query_all(
                f"""
                SELECT pb.id, pb.workspace_id, pb.product_id, p.sku, p.name AS product_name,
                       u.code AS base_unit_code, pb.batch_number, pb.manufactured_date,
                       pb.expiry_date, pb.is_quarantined, pb.quarantine_reason,
                       pb.version, pb.created_at, pb.updated_at,
                       COALESCE((
                           SELECT SUM(ib.on_hand_quantity_scaled)
                           FROM inventory_balances ib
                           WHERE ib.workspace_id = pb.workspace_id AND ib.physical_batch_id = pb.id
                       ), 0) AS on_hand_quantity_scaled
                FROM physical_batches pb
                JOIN products p ON p.id = pb.product_id
                JOIN units_of_measure u ON u.id = p.base_unit_id
                WHERE {' AND '.join(clauses)}
                ORDER BY COALESCE(pb.expiry_date, '9999-12-31') ASC, pb.batch_number ASC
                """,
                params,
            )

    def create_batch(
        self,
        user_id: str,
        workspace_id: str,
        *,
        product_id: str,
        batch_number: str,
        manufactured_date: str | None = None,
        expiry_date: str | None = None,
    ) -> dict[str, Any]:
        clean_num = (batch_number or "").strip().upper()
        if not product_id or not clean_num:
            raise DomainError(400, "VALIDATION_ERROR", "Product and batch number are required.")

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "catalog:write", actor.custom_permissions_json)
            prod = tx.query_one(
                "SELECT id, sku, batch_tracking_enabled FROM products WHERE id = ? AND workspace_id = ?",
                (product_id, workspace_id),
            )
            if not prod:
                raise DomainError(404, "NOT_FOUND", "Product not found.")
            if int(prod.get("batch_tracking_enabled") or 0) != 1:
                raise DomainError(
                    422,
                    "BATCH_TRACKING_DISABLED",
                    f"Product {prod['sku']} does not have batch tracking enabled.",
                )

            batch_id = generate_id("bat")
            now = utc_now_iso()
            tx.execute(
                """
                INSERT INTO physical_batches (
                  id, workspace_id, product_id, batch_number, manufactured_date,
                  expiry_date, is_quarantined, quarantine_reason, version, created_at, updated_at
                )
                VALUES (?, ?, ?, ?, ?, ?, 0, NULL, 1, ?, ?)
                """,
                (
                    batch_id,
                    workspace_id,
                    product_id,
                    clean_num,
                    (manufactured_date or "").strip() or None,
                    (expiry_date or "").strip() or None,
                    now,
                    now,
                ),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="BATCH_CREATED",
                entity_type="PHYSICAL_BATCH",
                entity_id=batch_id,
                summary=f"Created batch {clean_num} for SKU {prod['sku']}",
            )
            return tx.query_one("SELECT * FROM physical_batches WHERE id = ?", (batch_id,)) or {}

    def set_batch_quarantine(
        self,
        user_id: str,
        workspace_id: str,
        batch_id: str,
        *,
        is_quarantined: bool,
        reason: str = "",
    ) -> dict[str, Any]:
        clean_reason = (reason or "").strip()
        if is_quarantined and not clean_reason:
            raise DomainError(
                400, "REASON_REQUIRED", "A quarantine reason is required when quarantining a batch."
            )

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "batch:quarantine", actor.custom_permissions_json)
            batch = tx.query_one(
                "SELECT * FROM physical_batches WHERE id = ? AND workspace_id = ?",
                (batch_id, workspace_id),
            )
            if not batch:
                raise DomainError(404, "NOT_FOUND", "Physical batch not found.")

            now = utc_now_iso()
            tx.execute(
                """
                UPDATE physical_batches
                SET is_quarantined = ?, quarantine_reason = ?, version = version + 1, updated_at = ?
                WHERE id = ? AND workspace_id = ?
                """,
                (
                    1 if is_quarantined else 0,
                    clean_reason if is_quarantined else None,
                    now,
                    batch_id,
                    workspace_id,
                ),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="BATCH_QUARANTINED" if is_quarantined else "BATCH_RELEASED",
                entity_type="PHYSICAL_BATCH",
                entity_id=batch_id,
                summary=(
                    f"Quarantined batch {batch['batch_number']}: {clean_reason}"
                    if is_quarantined
                    else f"Released batch {batch['batch_number']} from quarantine"
                ),
            )
            return tx.query_one("SELECT * FROM physical_batches WHERE id = ?", (batch_id,)) or {}
