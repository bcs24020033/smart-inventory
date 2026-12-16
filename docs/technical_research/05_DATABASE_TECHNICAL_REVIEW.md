# Smart Inventory — Technical Research
## 05. Database Technical Review & F2.1 / F2.2 Governance Alignment

- **Date:** `2026-12-12`
- **Authoritative F2.1 Baseline:** Revision 12A.6 (`12a6_a`–`12a6_g`) + Review Suite (`12a6_r1`–`12a6_r7`)

---

## 1. Strict §8 & §21 Governance Status (Honest Disclosure)

- **`lib/services/database_service.dart` SHA-256:** `802D6E8A1A6053CE0E9D0EE1422E7A356F0E3A393EFA3BAFC223988FBEE66B1F` (verified untouched).
- **F2.1 Formal Human Gate Status:** **`PENDING FORMAL HUMAN APPROVAL`** (`24/24` Tier-1 resolved, `0` Tier-1 blockers, `19` pre-DDL Tier-2 `OPEN-*` + `POLICY-GAP-INV-01` analyzed in `12a6_r5` & `12a6_r7` awaiting Gate 1 & Gate 2 sign-off).
- **Consequence for Flutter Phase F2.2 (Drift Local DB):**
  - Per §8.2 & §21 (*"The previous database gate must not be bypassed silently... If the F2.1 gate is still unresolved, continue all independent work and prepare the complete implementation package without falsely claiming F2.2 is complete"*), we **DO NOT** modify `lib/services/database_service.dart` or generate unauthorized Drift `.g.dart` tables during this run.
  - Instead:
    1. We convert Flutter's `IInventoryRepository` to `async` (`Future<...>`) and provide a **pre-F2.2 crash-safe file-backed local cache (`LocalFileInventoryRepository`)** so offline state and `SyncQueue` genuinely persist across app restarts without touching Drift.
    2. We implement the **Backend Central Database** (`backend/src/db/schema.js`, SQLite via Node `node:sqlite` WAL mode) enforcing all confirmed `D01`–`D30`, `RBAC-01`–`03`, `A + B + A`, composite FKs, partial unique indexes, `CHECK` constraints, and triggers — explicitly labeling all provisional Tier-2 defaults (`12a6_r5`) as **PROVISIONAL PENDING GATE 2 APPROVAL** and making policies configurable via `backend/src/config/policy.js`.
    3. We provide the complete F2.2 Drift DDL implementation specification so F2.2 can be executed immediately upon formal F2.1 sign-off.

---

## 2. Relational Integrity & SQLite/Drift Best Practices (`drift.simonbinder.eu`, `nodejs.org/api/sqlite`)

1. **Foreign Keys Always Enforced:** Execute `PRAGMA foreign_keys = ON;` on every connection open (Drift `beforeOpen`, Node `node:sqlite` connection init).
2. **WAL & Busy Timeout:** Enable `PRAGMA journal_mode = WAL;` and `timeout: 5000` on SQLite so concurrent readers never stall writers.
3. **Revision 12A.6 Structural Triad (`A + B + A`) SQL Enforcement:**
   - **Group A — Unified `inventory_balance`:** `product_id TEXT NOT NULL`, `physical_batch_id TEXT NULL`, `quantity_scaled INTEGER NOT NULL CHECK(quantity_scaled >= 0)`, `reserved_quantity_scaled INTEGER NOT NULL DEFAULT 0 CHECK(reserved_quantity_scaled >= 0 AND reserved_quantity_scaled <= quantity_scaled)`. Two partial unique indexes:
     - `CREATE UNIQUE INDEX uq_inv_bal_batched ON inventory_balance(workspace_id, location_id, product_id, physical_batch_id) WHERE physical_batch_id IS NOT NULL;`
     - `CREATE UNIQUE INDEX uq_inv_bal_nonbatched ON inventory_balance(workspace_id, location_id, product_id) WHERE physical_batch_id IS NULL;`
   - **Group B — `product_packaging_configuration`:** References `product_unit_configuration` with partial unique `WHERE is_active = 1` on `(workspace_id, product_id, package_code)` and unique `(workspace_id, product_id, package_code, version)` (`D11`).
   - **Group C — Single-Role `workspace_membership`:** Partial unique `WHERE status = 'ACTIVE'` on `(workspace_id, user_id)` (`OPEN-WS-03` Option A), preserving soft-revoked rows for `D02` audit history.
4. **Atomic ACID Transactions & Migration Safety:**
   - Wrap every multi-table mutation (stock movement + balance update + unit snapshot + audit log + idempotency key commit) in a single `BEGIN IMMEDIATE ... COMMIT` transaction with `ROLLBACK` on any error.
   - For Drift migrations in F2.2: `PRAGMA foreign_keys = OFF` before transactional `onUpgrade`, run `PRAGMA foreign_key_check` in `kDebugMode`, then re-enable `PRAGMA foreign_keys = ON` in `beforeOpen`.

---

## 3. Provisional Tier-2 Defaults Implemented Configurably in Backend (`12a6_r5`)

All `19` Tier-2 defaults (`OPEN-WS-02/08`, `OPEN-PC-03/04/06`, `OPEN-UOM-02/07`, `OPEN-INV-03/04/10/11`, `OPEN-LED-01/06`, `OPEN-REV-02/04`, `OPEN-TR-01/02`, `OPEN-AUD-01/02`, `OPEN-NOTIF-01/02`, and `POLICY-GAP-INV-01`) are centralized in `backend/src/config/policy.js` and explicitly tagged `PROVISIONAL_UNTIL_F21_GATE_2_APPROVAL`. None are falsely represented as formally signed-off business approvals.
