# 03 — Database Implementation Report

**Governance Status Summary:**
1. **Central Backend SQLite Database (`backend/src/db/schema.js`)**: **IMPLEMENTED & VERIFIED**
2. **Flutter Pre-F2.2 Local Disk Persistence (`lib/data/repositories/local_file_inventory_repository.dart`)**: **IMPLEMENTED & VERIFIED**
3. **Flutter Drift F2.2 Database Layer (`lib/services/database_service.dart` + `.g.dart`)**: **BLOCKED — AWAITING FORMAL F2.1 HUMAN GATE SIGN-OFF**

---

## 1. Central Backend SQLite Schema (`backend/src/db/schema.js`)

Implemented with SQLite `PRAGMA journal_mode = WAL` and `PRAGMA foreign_keys = ON`, faithful to the approved **Revision 12A.6 (A + B + A)** structural baseline:

- **Option A — Unified `inventory_balances` (OPEN-INV-05/06):**
  - Single table with `product_id NOT NULL` and nullable `physical_batch_id`.
  - Enforced by **two partial unique indexes**:
    - `ux_balance_non_batched` on `(workspace_id, location_id, product_id) WHERE physical_batch_id IS NULL`
    - `ux_balance_batched` on `(workspace_id, location_id, product_id, physical_batch_id) WHERE physical_batch_id IS NOT NULL`
  - Service layer strictly enforces Product Batch Tracking policy (batch-tracked products cannot hold null-batch balances; non-batch-tracked products cannot hold batched balances).
- **Option B — `product_packaging_configurations` (OPEN-UOM-06):**
  - Product-scoped rational packaging hierarchy (`units_per_base_numerator`, `units_per_base_denominator`) referencing global `units_of_measure`.
- **Option A — `workspace_memberships` Base Role + Optional Custom Role (OPEN-WS-03):**
  - `workspace_memberships` holds immutable base role (`OWNER`, `ADMIN`, `MANAGER`, `STAFF`) plus nullable `custom_role_id` referencing `workspace_custom_roles`.
- **Complete Relational Coverage:**
  - `users`, `refresh_tokens`, `workspaces`, `workspace_custom_roles`, `workspace_memberships`
  - `units_of_measure`, `unit_conversions`, `warehouses`, `storage_locations`, `categories`, `products`, `product_packaging_configurations`, `physical_batches`
  - `inventory_balances`, `inventory_reservations`, `stock_transactions`, `transaction_reversals`
  - `stock_transfers`, `transfer_items`, `transfer_shipments`, `transfer_receipts`
  - `sync_idempotency_keys`, `audit_logs`, `notifications`, `notification_reads`, `uploaded_files`

---

## 2. Flutter Pre-F2.2 Durable Local Storage (`LocalFileInventoryRepository`)

To resolve audit defect `AUD-CRIT-01` (volatility of pure in-memory storage across restarts) **without violating the F2.1 Drift Approval Gate**, Smart Inventory uses `LocalFileInventoryRepository` (`lib/data/repositories/local_file_inventory_repository.dart`):

- Implements the exact async `IInventoryRepository` contract.
- Serializes full workspace entities, balances, immutable transactions, transfers, audit logs, notifications, and the offline sync queue to JSON.
- Writes atomically using **write-to-`.tmp` -> flush -> atomic `rename`** so crashes mid-write never corrupt local state.
- Hydrates from `/api/v1/sync/pull` via `ServerSnapshotMapper` while preserving any unsent local offline queue items.
- **Verified:** Automated unit & E2E tests prove full state survival across repository teardown and disk reload.

---

## 3. Flutter Drift F2.2 Gate Status (Strict Compliance)

Because formal human Gate 1 & Tier-2 Gate 2 approval of Revision 12A.6 has not yet been granted in this conversation:
- `lib/services/database_service.dart` was **NEVER modified** (SHA-256 verified: `802D6E8A1A6053CE0E9D0EE1422E7A356F0E3A393EFA3BAFC223988FBEE66B1F`).
- `pubspec.yaml` was **NEVER modified** (SHA-256 verified: `2D1A4CD8063036A42AEA7C4F8AA00DB818D9C86FD4EB8309107CFBCA7F6FE070`).
- **Zero** Drift `.g.dart` files were generated.
- Once human F2.1 approval is granted, a `DriftInventoryRepository` implementing `IInventoryRepository` can be dropped directly into `lib/main.dart` with zero ViewModel or UI rewrites.
