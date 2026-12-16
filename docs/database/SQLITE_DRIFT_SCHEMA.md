# Smart Inventory — Flutter SQLite + Drift Local Schema Specification

**Local Engine:** SQLite 3 (WAL Mode) via Drift (`drift: ^2.24.0`, `sqlite3_flutter_libs: ^0.5.28`)  
**Current Schema Version:** `schemaVersion = 2`  
**Core Files:**
- Tables: [smart_inventory_tables.dart](file:///C:/Users/Ling/StudioProjects/smart_inventory/lib/data/local/tables/smart_inventory_tables.dart)
- DAOs: [smart_inventory_daos.dart](file:///C:/Users/Ling/StudioProjects/smart_inventory/lib/data/local/daos/smart_inventory_daos.dart) (+ generated `smart_inventory_daos.g.dart`)
- Database & Migrations: [app_database.dart](file:///C:/Users/Ling/StudioProjects/smart_inventory/lib/data/local/app_database.dart) (+ generated `app_database.g.dart`)
- Lifecycle & Corruption Recovery: [database_service.dart](file:///C:/Users/Ling/StudioProjects/smart_inventory/lib/services/database_service.dart)
- Repository: [drift_inventory_repository.dart](file:///C:/Users/Ling/StudioProjects/smart_inventory/lib/data/repositories/drift_inventory_repository.dart)

---

## 1. Runtime Pragmas & Safety Configuration

Executed automatically on every database open (`MigrationStrategy.beforeOpen`):
```sql
PRAGMA foreign_keys = ON;
PRAGMA busy_timeout = 5000;
-- For file-backed databases:
PRAGMA journal_mode = WAL;
PRAGMA synchronous = NORMAL;
```
On startup, `DatabaseService.initialize()` runs `PRAGMA quick_check;`. If integrity verification fails or SQLite throws a file-corruption error (e.g., `SqliteException(26)`):
1. Any open handle is closed cleanly.
2. The corrupt `.sqlite` file is quarantined to `<db>.sqlite.corrupt.<epoch_ms>` (and stale `-wal`/`-shm` sidecars are deleted).
3. A fresh `SmartInventoryDatabase` is created and verified cleanly, setting `recoveredFromCorruption = true`.

---

## 2. All 21 Drift Tables

| # | Drift Table Class | SQLite Table Name | Key Columns & Constraints |
|---|---|---|---|
| 1 | `UnitsOfMeasureTable` | `units_of_measure` | `id PK`, `code UNIQUE`, `name`, `dimension`, `unit_category` |
| 2 | `WorkspacesTable` | `workspaces` | `id PK`, `name`, `code`, `currency_code`, `operational_state`, `audit_retention_state`, `local_lifecycle_state`, `version`, `created_at`, `updated_at` |
| 3 | `WarehousesTable` | `warehouses` | `id PK`, `workspace_id FK`, `code`, `name`, `address`, `status`, `version`, `UNIQUE(workspace_id, code)` |
| 4 | `StorageLocationsTable` | `storage_locations` | `id PK`, `workspace_id FK`, `warehouse_id FK`, `code`, `name`, `latitude`, `longitude`, `version` |
| 5 | `CustomRolesTable` | `custom_roles` | `id PK`, `workspace_id FK`, `name`, `description`, `permissions_json` |
| 6 | `WorkspaceMembershipsTable` | `workspace_memberships` | `id PK`, `workspace_id FK`, `user_id`, `role_type`, `custom_role_id`, `status` (+ Group C partial unique index) |
| 7 | `CategoriesTable` | `categories` | `id PK`, `workspace_id FK`, `name`, `description`, `is_archived`, `updated_at` |
| 8 | `ProductsTable` | `products` | `id PK`, `workspace_id FK`, `category_id`, `sku`, `name`, `primary_barcode`, `base_uom_id`, `base_uom_code`, `base_dimension`, `is_batch_tracked`, `allow_fractional`, `max_decimal_places`, `low_stock_threshold_scaled`, `is_archived`, `version` (+ barcode partial unique index) |
| 9 | `ProductPackagingConfigsTable` | `product_packaging_configurations` | `id PK`, `workspace_id FK`, `product_id FK`, `package_code`, `display_name`, `base_units_per_package_scaled`, `is_active` (+ Group B partial unique index) |
| 10 | `PhysicalBatchesTable` | `physical_batches` | `id PK`, `workspace_id FK`, `product_id FK`, `batch_number`, `expiry_date`, `status`, `updated_at` |
| 11 | `InventoryBalancesTable` | `inventory_balances` | `id PK`, `workspace_id FK`, `location_id FK`, `product_id FK`, `physical_batch_id NULL`, `quantity_scaled`, `reserved_quantity_scaled`, `version`, `updated_at` (+ Group A partial unique indexes) |
| 12 | `InventoryReservationsTable` | `inventory_reservations` | `id PK`, `workspace_id FK`, `location_id FK`, `product_id FK`, `physical_batch_id NULL`, `quantity_scaled`, `status`, `expires_at` |
| 13 | `StockTransactionsTable` | `stock_transactions` | `id PK`, `workspace_id FK`, `transaction_type`, `status`, `location_id`, `product_id`, `physical_batch_id NULL`, `canonical_quantity_delta_scaled`, `unit_snapshot_json`, `reason`, `actor_display_name`, `actor_role`, `approver_display_name`, `created_at` |
| 14 | `TransactionUnitSnapshotsTable` | `transaction_unit_snapshots` | `id PK`, `workspace_id FK`, `transaction_id FK`, `entered_unit_code`, `base_unit_code`, `conversion_numerator`, `conversion_denominator`, `entered_quantity_scaled`, `canonical_quantity_scaled`, `created_at` |
| 15 | `TransactionReversalsTable` | `transaction_reversals` | `id PK`, `workspace_id FK`, `original_transaction_id`, `reversal_transaction_id`, `reason`, `created_at` |
| 16 | `StockTransfersTable` | `stock_transfers` | `id PK`, `workspace_id FK`, `source_location_id`, `destination_location_id`, `product_id`, `physical_batch_id NULL`, `requested_quantity_scaled`, `shipped_quantity_scaled`, `received_quantity_scaled`, `status`, `created_at` |
| 17 | `AuditLogsTable` | `audit_logs` | `id PK`, `workspace_id FK`, `actor_display_name`, `actor_role`, `action`, `summary`, `created_at` |
| 18 | `NotificationsTable` | `notifications` | `id PK`, `workspace_id FK`, `category`, `title`, `body`, `is_read`, `created_at` |
| 19 | `SyncQueueItemsTable` | `sync_queue_items` | `operation_id PK`, `workspace_id`, `aggregate_key`, `operation_type`, `idempotency_key UNIQUE`, `payload_hash`, `payload_json`, `expected_version`, `status`, `attempt_count`, `last_status_code`, `last_error_message`, `next_retry_at`, `conflict_server_payload_json` *(added in v2)*, `created_at`, `updated_at` |
| 20 | `SyncCheckpointsTable` *(added in v2)* | `sync_checkpoints` | `workspace_id PK`, `device_id`, `last_cursor`, `last_synced_at`, `server_sequence` |
| 21 | `LocalAppMetadataTable` | `local_app_metadata` | `key PK`, `value_json`, `updated_at` |

---

## 3. DAO Organization

1. **`CatalogAndWorkspaceDao`**: Workspaces, warehouses, storage locations, categories, products, and physical batches CRUD + workspace-scoped ordered queries.
2. **`InventoryLedgerDao`**: Balances, transactions, immutable unit snapshots, transfers, and audit logs.
3. **`SyncQueueDao`**:
   - `enqueueIfNotExists(...)`: idempotency-key deduplicated insert.
   - `recoverStaleProcessingItems(staleCutoffIso)`: startup crash recovery resetting stale `PROCESSING` rows back to `PENDING` without touching `FAILED` or `QUARANTINED`.
   - `getCheckpoint(workspaceId)` / `saveCheckpoint(...)`: per-workspace incremental sync cursor storage.
   - `getMetadata(key)` / `setMetadata(key, valueJson)`: atomic local state envelope persistence.

---

## 4. Schema Migration Strategy (`v1 -> v2`)

`SmartInventoryDatabase.migration` implements non-destructive upgrades:
- `from < 2`: Creates `sync_checkpoints`, checks `PRAGMA table_info(sync_queue_items)` before executing `ALTER TABLE sync_queue_items ADD COLUMN conflict_server_payload_json TEXT;` (idempotent guard), and ensures all partial unique & composite indexes exist.
- Verified in `test/drift_database_gate4_test.dart` (Test 3): a real `PRAGMA user_version = 1` SQLite database with pre-existing rows in `workspaces`, `products`, and `sync_queue_items` upgrades cleanly to `user_version = 2` with 100% row preservation.
- **Legacy Pre-Gate-4 JSON Upgrade:** On first launch with an empty Drift DB and an existing `smart_inventory_offline_state_v2.json`, `DriftInventoryRepository.initializeFromDatabase(legacyJsonFile: ...)` non-destructively imports all legacy data into SQLite without deleting the legacy file (verified in Test 6).
