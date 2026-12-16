# Smart Inventory — Final Entity-Relationship Diagram (ERD)

**Schema Baseline:** Revision 12A.6 + Gate 1 & Gate 3 Alignment  
**Cloud Engine:** Supabase PostgreSQL 17 (26 tables)  
**Local Mobile Engine:** SQLite + Drift v2 (21 synced/local tables)

---

## 1. Visual Entity-Relationship Diagram

```mermaid
erDiagram
    users ||--o{ refresh_tokens : "holds sessions"
    users ||--o{ workspace_memberships : "belongs to"
    users ||--o{ notification_reads : "marks read"
    users ||--o{ sync_cursors : "tracks device cursor"

    workspaces ||--o{ custom_roles : "defines"
    workspaces ||--o{ workspace_memberships : "has members"
    workspaces ||--o{ warehouses : "owns"
    workspaces ||--o{ storage_locations : "contains"
    workspaces ||--o{ categories : "organizes"
    workspaces ||--o{ products : "catalogs"
    workspaces ||--o{ product_packaging_configurations : "configures"
    workspaces ||--o{ physical_batches : "tracks lots"
    workspaces ||--o{ inventory_balances : "holds stock"
    workspaces ||--o{ inventory_reservations : "reserves stock"
    workspaces ||--o{ stock_transactions : "records ledger"
    workspaces ||--o{ transaction_unit_snapshots : "freezes ratios"
    workspaces ||--o{ transaction_reversals : "reverses tx"
    workspaces ||--o{ stock_transfers : "moves stock"
    workspaces ||--o{ audit_logs : "audits actions"
    workspaces ||--o{ notifications : "emits alerts"
    workspaces ||--o{ sync_idempotency_keys : "deduplicates sync"
    workspaces ||--o{ sync_cursors : "tracks incremental pull"
    workspaces ||--o{ uploaded_files : "stores media refs"

    custom_roles ||--o{ workspace_memberships : "optional role"
    warehouses ||--o{ storage_locations : "houses bins"

    units_of_measure ||--o{ unit_conversions : "from_unit"
    units_of_measure ||--o{ unit_conversions : "to_unit"
    units_of_measure ||--o{ products : "base_unit"
    units_of_measure ||--o{ product_packaging_configurations : "packaging_unit"

    categories ||--o{ products : "classifies"
    products ||--o{ product_packaging_configurations : "has packaging"
    products ||--o{ physical_batches : "has batches"
    products ||--o{ inventory_balances : "stocked as"
    products ||--o{ inventory_reservations : "reserved for"
    products ||--o{ stock_transactions : "moved in"
    products ||--o{ stock_transfers : "transferred in"

    storage_locations ||--o{ inventory_balances : "located at"
    storage_locations ||--o{ inventory_reservations : "reserved at"
    storage_locations ||--o{ stock_transactions : "at location"
    storage_locations ||--o{ stock_transfers : "source_location"
    storage_locations ||--o{ stock_transfers : "destination_location"

    physical_batches ||--o{ inventory_balances : "optional batch"
    physical_batches ||--o{ inventory_reservations : "optional batch"
    physical_batches ||--o{ stock_transactions : "optional batch"
    physical_batches ||--o{ stock_transfers : "optional batch"

    stock_transactions ||--o| transaction_unit_snapshots : "unit snapshot"
    stock_transactions ||--o| transaction_reversals : "original_tx"
    stock_transactions ||--o| transaction_reversals : "reversal_tx"
    notifications ||--o{ notification_reads : "read receipts"
```

---

## 2. Complete Table Inventory & Cloud-to-Mobile Mapping

| # | Table Name | Scope | PostgreSQL 17 | Backend SQLite | Flutter Drift | Primary Purpose |
|---|---|---|---|---|---|---|
| 1 | `schema_migrations` | System | Yes | Yes | Managed by `PRAGMA user_version` | Ordered DDL version + SHA-256 checksum log |
| 2 | `users` | Global | Yes | Yes | Current user profile in metadata | Authentication identities & credentials |
| 3 | `refresh_tokens` | Global | Yes | Yes | Secure token storage only | Rotating refresh token hashes & family revocation |
| 4 | `units_of_measure` | Global | Yes | Yes | Yes (`UnitsOfMeasureTable`) | Canonical UOM registry (`EA`, `KG`, `G`, `L`, `ML`, `BOX`, `PACK`) |
| 5 | `unit_conversions` | Global | Yes | Yes | Embedded in domain UOM config | Exact rational conversions (`numerator / denominator`) |
| 6 | `workspaces` | Tenant Root | Yes | Yes | Yes (`WorkspacesTable`) | Multi-tenant workspace lifecycle (`ACTIVE`, `ARCHIVED`, `DELETED`) |
| 7 | `custom_roles` | Workspace | Yes | Yes | Yes (`CustomRolesTable`) | Owner-managed custom permission bundles (D04) |
| 8 | `workspace_memberships` | Workspace | Yes | Yes | Yes (`WorkspaceMembershipsTable`) | RBAC roles + Group C partial unique active membership |
| 9 | `warehouses` | Workspace | Yes | Yes | Yes (`WarehousesTable`) | Physical facilities per workspace |
| 10 | `storage_locations` | Workspace | Yes | Yes | Yes (`StorageLocationsTable`) | Bins/aisles/zones with optional GPS `latitude`/`longitude` |
| 11 | `categories` | Workspace | Yes | Yes | Yes (`CategoriesTable`) | Product categories with soft-archive status |
| 12 | `products` | Workspace | Yes | Yes | Yes (`ProductsTable`) | SKU catalog, barcode partial uniqueness, fractional & batch flags |
| 13 | `product_packaging_configurations` | Workspace | Yes | Yes | Yes (`ProductPackagingConfigsTable`) | Versioned packaging ratios (Group B partial unique active) |
| 14 | `physical_batches` | Workspace | Yes | Yes | Yes (`PhysicalBatchesTable`) | Lot numbers, expiry dates, quarantine hold state (D05) |
| 15 | `inventory_balances` | Workspace | Yes | Yes | Yes (`InventoryBalancesTable`) | Unified batched/non-batched balances (Group A partial unique) |
| 16 | `inventory_reservations` | Workspace | Yes | Yes | Yes (`InventoryReservationsTable`) | Soft stock holds with expiry timestamps (D06) |
| 17 | `stock_transactions` | Workspace | Yes | Yes | Yes (`StockTransactionsTable`) | Immutable append-only inventory movement ledger (D07) |
| 18 | `transaction_unit_snapshots` | Workspace | Yes | Yes | Yes (`TransactionUnitSnapshotsTable`) | Immutable historical entered-unit & ratio freeze per transaction |
| 19 | `transaction_reversals` | Workspace | Yes | Yes | Yes (`TransactionReversalsTable`) | Links original posted transaction to its compensating reversal |
| 20 | `stock_transfers` | Workspace | Yes | Yes | Yes (`StockTransfersTable`) | Inter-location transfers with partial ship/receive & variance (D20) |
| 21 | `audit_logs` | Workspace | Yes | Yes | Yes (`AuditLogsTable`) | Immutable security & business audit log |
| 22 | `notifications` | Workspace | Yes | Yes | Yes (`NotificationsTable`) | Low-stock, expiry, disposal & transfer alerts (D03) |
| 23 | `notification_reads` | User/Notif | Yes | Yes | Embedded `isRead` per local user | Per-user read receipts for workspace notifications |
| 24 | `sync_idempotency_keys` | Workspace | Yes | Yes | N/A (Server-side guard) | IETF `Idempotency-Key` + SHA-256 payload hash replay cache (D24) |
| 25 | `sync_cursors` | Workspace/User | Yes | Yes | `sync_checkpoints` (`SyncCheckpointsTable`) | Per-device incremental sync cursor (`last_cursor`, `server_sequence`) |
| 26 | `uploaded_files` | Workspace | Yes | Yes | Local cache / signed URL ref | Validated product image metadata & storage references |
| — | `sync_queue_items` | Local Mobile | N/A | N/A | Yes (`SyncQueueItemsTable`) | Durable FIFO offline mutation queue + `conflict_server_payload_json` |
| — | `local_app_metadata` | Local Mobile | N/A | N/A | Yes (`LocalAppMetadataTable`) | Atomic local state envelope & bootstrap metadata |

---

## 3. Critical Domain Constraints & Partial Unique Indexes

1. **Group A (`inventory_balances`, OPEN-INV-05/06):**
   - `idx_inv_bal_batched`: `UNIQUE (workspace_id, location_id, product_id, physical_batch_id) WHERE physical_batch_id IS NOT NULL`
   - `idx_inv_bal_non_batched`: `UNIQUE (workspace_id, location_id, product_id) WHERE physical_batch_id IS NULL`
2. **Group B (`product_packaging_configurations`, OPEN-UOM-06):**
   - `idx_packaging_active`: `UNIQUE (workspace_id, product_id, packaging_unit_id) WHERE is_active = 1`
3. **Group C (`workspace_memberships`, OPEN-WS-03):**
   - `idx_ws_memberships_active`: `UNIQUE (workspace_id, user_id) WHERE status = 'ACTIVE'`
4. **Non-Empty Barcode Uniqueness (`products`, OPEN-PC-03):**
   - `idx_products_barcode_ws`: `UNIQUE (workspace_id, barcode) WHERE barcode IS NOT NULL AND barcode <> ''` (Cloud PG & Backend SQLite; Drift local table maps to `primary_barcode`)
5. **Append-Only Immutability Triggers:**
   - `stock_transactions`: blocks `UPDATE` when `OLD.status = 'POSTED'` and blocks all `DELETE`.
   - `audit_logs`: blocks all `UPDATE` and `DELETE`.
