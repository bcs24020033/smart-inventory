# Smart Inventory — Supabase PostgreSQL 17 Schema Specification

**Target Engine:** Supabase PostgreSQL 17  
**Migration Files:**
- [001_initial_schema.sql](file:///C:/Users/Ling/StudioProjects/smart_inventory/backend/supabase/migrations/001_initial_schema.sql) (26 tables, constraints, partial unique indexes, composite indexes, PL/pgSQL immutability triggers)
- [002_rls_and_workspace_isolation.sql](file:///C:/Users/Ling/StudioProjects/smart_inventory/backend/supabase/migrations/002_rls_and_workspace_isolation.sql) (`smart_inventory_app` least-privilege role, helper functions, `ENABLE` + `FORCE ROW LEVEL SECURITY` on 19 tenant-scoped tables)
- [003_seed_reference_data.sql](file:///C:/Users/Ling/StudioProjects/smart_inventory/backend/supabase/migrations/003_seed_reference_data.sql) (idempotent global UOMs & exact conversions, zero secrets/passwords)

---

## 1. PostgreSQL Type & Precision Standards

| Domain Concept | PostgreSQL Type | Notes |
|---|---|---|
| Entity Primary Keys | `TEXT` | Deterministic / UUID-prefixed string IDs (`ws_`, `usr_`, `prod_`, `tx_`, etc.) |
| Inventory Quantities & Thresholds | `BIGINT` | 64-bit exact integer scaled by `1,000,000` (`SCALE = 1_000_000`) |
| Rational Conversion Factors | `BIGINT` (`CHECK (> 0)`) | Exact `conversion_numerator` and `conversion_denominator` |
| Timestamps | `TIMESTAMPTZ` | Stored in UTC (`DEFAULT NOW()`) |
| Booleans | `BOOLEAN` | Native PostgreSQL boolean (`TRUE` / `FALSE`) |
| Structured Metadata / Snapshots | `JSONB` | Indexed/validated structured JSON (`unit_snapshot_json`, `permissions_json`, `response_body_json`) |
| Optimistic Concurrency Locks | `INTEGER NOT NULL DEFAULT 1` | Checked via `If-Match` / `expectedVersion` (`CHECK (version >= 1)`) |

---

## 2. Schema Groups & Key Constraints

### 2.1 Identity, Auth & Reference Tables (Global)
- `schema_migrations (version TEXT PRIMARY KEY, name TEXT, checksum TEXT, applied_at TIMESTAMPTZ)`
- `users (id, email UNIQUE, display_name, password_hash, is_active, token_version, created_at, updated_at)`
- `refresh_tokens (id, user_id FK -> users, token_hash UNIQUE, family_id, realm CHECK ('USER'|'ADMIN'), expires_at, revoked_at, created_at)`
- `units_of_measure (id, code UNIQUE, name, dimension CHECK ('COUNT'|'MASS'|'VOLUME'|'LENGTH'|'PACKAGING'), unit_category CHECK ('PHYSICAL'|'PACKAGING'), created_at)`
- `unit_conversions (id, from_unit_id FK, to_unit_id FK, conversion_numerator > 0, conversion_denominator > 0, UNIQUE(from_unit_id, to_unit_id))`

### 2.2 Multi-Workspace & RBAC Tables
- `workspaces (id, name, code UNIQUE, currency_code, status CHECK ('ACTIVE'|'ARCHIVED'|'DELETED'), version >= 1, created_at, updated_at)`
- `custom_roles (id, workspace_id FK, name, description, permissions_json JSONB, created_at, UNIQUE(workspace_id, name))`
- `workspace_memberships (id, workspace_id FK, user_id FK, role CHECK ('OWNER'|'ADMIN'|'MANAGER'|'STAFF'|'VIEWER'), custom_role_id FK, status CHECK ('ACTIVE'|'INVITED'|'REVOKED'), created_at, updated_at)`
  - **Group C Partial Unique Index:** `idx_ws_memberships_active` enforces at most one `ACTIVE` membership per `(workspace_id, user_id)` while preserving historical `REVOKED` rows.

### 2.3 Facility, Catalog & Packaging Tables
- `warehouses (id, workspace_id FK, code, name, address, status, version, created_at, updated_at, UNIQUE(workspace_id, code))`
- `storage_locations (id, workspace_id FK, warehouse_id FK, code, name, zone, latitude, longitude, status, version, created_at, updated_at, UNIQUE(workspace_id, warehouse_id, code))`
- `categories (id, workspace_id FK, name, description, status, version, created_at, updated_at, UNIQUE(workspace_id, name))`
- `products (id, workspace_id FK, category_id FK, sku, name, primary_barcode, base_unit_id FK, batch_tracking_enabled, allow_fractional, max_decimal_places CHECK (0..6), low_stock_threshold_scaled >= 0, is_archived, image_url, version, created_at, updated_at, UNIQUE(workspace_id, sku))`
  - **Non-Empty Barcode Partial Unique Index:** `idx_products_barcode_ws` on `(workspace_id, primary_barcode) WHERE primary_barcode IS NOT NULL AND primary_barcode <> ''`.
- `product_packaging_configurations (id, workspace_id FK, product_id FK, packaging_unit_id FK, conversion_numerator > 0, conversion_denominator > 0, version >= 1, is_active, effective_from, retired_at)`
  - **Group B Partial Unique Index:** `idx_packaging_active` on `(workspace_id, product_id, packaging_unit_id) WHERE is_active = TRUE`.
- `physical_batches (id, workspace_id FK, product_id FK, batch_number, manufactured_date, expiry_date, is_quarantined, quarantine_reason, version, created_at, updated_at, UNIQUE(workspace_id, product_id, batch_number))`

### 2.4 Unified Inventory Ledger, Transfers, Sync & Audit Tables
- `inventory_balances (id, workspace_id FK, location_id FK, product_id FK, physical_batch_id FK NULL, quantity_scaled >= 0, reserved_quantity_scaled >= 0, CHECK (reserved_quantity_scaled <= quantity_scaled), version >= 1, updated_at)`
  - **Group A Partial Unique Indexes:** `idx_inv_bal_batched` (`WHERE physical_batch_id IS NOT NULL`) and `idx_inv_bal_non_batched` (`WHERE physical_batch_id IS NULL`).
- `inventory_reservations (id, workspace_id FK, location_id FK, product_id FK, physical_batch_id FK NULL, quantity_scaled > 0, reference_code, status CHECK ('ACTIVE'|'CONSUMED'|'RELEASED'|'EXPIRED'), expires_at, created_by, created_at, updated_at)`
- `stock_transactions (id, workspace_id FK, transaction_type, status, location_id FK, product_id FK, physical_batch_id FK NULL, entered_unit_id FK, entered_quantity_scaled, canonical_quantity_delta_scaled, unit_snapshot_json JSONB, reason, actor_user_id FK, approver_user_id FK, created_at)`
- `transaction_unit_snapshots (id, workspace_id FK, transaction_id FK UNIQUE, entered_unit_code, base_unit_code, conversion_numerator > 0, conversion_denominator > 0, entered_quantity_scaled, canonical_quantity_scaled, created_at)`
- `transaction_reversals (id, workspace_id FK, original_transaction_id FK UNIQUE, reversal_transaction_id FK UNIQUE, reason, actor_user_id FK, created_at)`
- `stock_transfers (id, workspace_id FK, source_location_id FK, destination_location_id FK, product_id FK, physical_batch_id FK NULL, requested_quantity_scaled > 0, shipped_quantity_scaled >= 0, received_quantity_scaled >= 0, variance_quantity_scaled, status, version, created_by, created_at, updated_at)`
- `audit_logs`, `notifications`, `notification_reads`, `sync_idempotency_records`, `sync_cursors`, `uploaded_files`.

---

## 3. PL/pgSQL Immutability Triggers

Defined in `001_initial_schema.sql` and verified in PostgreSQL 17 tests:
- `enforce_stock_transaction_immutability()`:
  - Raises `EXCEPTION 'POSTED stock_transactions are strictly immutable (D07)'` (`SQLSTATE 'P0001'`) on any `UPDATE` of a `POSTED` row or any `DELETE`.
- `enforce_audit_log_immutability()`:
  - Raises `EXCEPTION 'audit_logs are strictly append-only and immutable'` (`SQLSTATE 'P0001'`) on any `UPDATE` or `DELETE`.

---

## 4. Performance Indexes

Composite indexes created in `001_initial_schema.sql` to support high-frequency mobile pull sync, expiry dashboards, and ledger queries without sequential scans:
- `idx_products_ws_updated (workspace_id, updated_at DESC)`
- `idx_batches_ws_expiry (workspace_id, expiry_date)`
- `idx_balances_ws_product (workspace_id, product_id)`
- `idx_balances_ws_updated (workspace_id, updated_at DESC)`
- `idx_tx_ws_created (workspace_id, created_at DESC)`
- `idx_tx_ws_product (workspace_id, product_id, created_at DESC)`
- `idx_audit_ws_created (workspace_id, created_at DESC)`
- `idx_notif_ws_created (workspace_id, created_at DESC)`
- `idx_sync_idem_ws_key (workspace_id, idempotency_key)`
- `idx_sync_cursors_ws_user_dev (workspace_id, user_id, device_id)`
