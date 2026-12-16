# Smart Inventory — Database Verification & Test Report

**Test Execution Date:** 2026-12-16  
**Branch:** `feat/cloud-supabase-drift-gate1-5`  
**Verification Principle:** Every pass count below comes directly from executed automated test runs in this session. Unverified external environments (live remote Supabase Cloud) are explicitly marked `BLOCKED / PENDING USER CREDENTIALS`.

---

## 1. Executive Test Summary

| Test Suite | Command Executed | Engine / Target | Result |
|---|---|---|---|
| **Backend + PostgreSQL 17 Suite** | `npm.cmd test` (in `backend/`) | Real PostgreSQL 17 (`@electric-sql/pglite`) + Node SQLite WAL + Fastify | **32 / 32 PASS** (0 fail) |
| **Migration CLI Status Check** | `npm.cmd run db:status` (in `backend/`) | Backend SQLite Gate 3 Schema + `schema_migrations` | **PASS** (exit 0) |
| **Flutter Gate 4 Drift SQLite Suite** | `flutter test test/drift_database_gate4_test.dart --no-pub --no-version-check` | Real file-backed SQLite 3 + Drift v2 (`NativeDatabase`) | **6 / 6 PASS** (0 fail) |
| **Flutter Phase 7 Cloud & Offline Sync Suite** | `flutter test test/cloud_offline_sync_database_test.dart --no-pub --no-version-check` | Two independent file-backed Drift DBs + Cloud Sync Harness | **6 / 6 PASS** (0 fail) |
| **Full Flutter Regression + DB Suite** | `flutter test --no-pub --no-version-check` | All Flutter unit, widget, Drift, sync, auth, UI & MAD tests | **111 / 111 PASS** (1 env-gated live test skipped when `LIVE_E2E_URL` unset) |
| **Live Flutter <-> Backend HTTP E2E** | `flutter test test/live_backend_e2e_test.dart --dart-define=LIVE_E2E_URL=http://127.0.0.1:4199/api/v1` | Live Fastify User Backend (`:4199`) + SQLite WAL + Flutter | **1 / 1 PASS** (0 fail) |
| **Dart Static Analysis** | `dart analyze lib/ test/` | Flutter/Dart Analyzer | **PASS** (exit 0: 0 errors, 0 warnings) |
| **Live Remote Supabase Cloud Connection** | `npm.cmd run db:migrate` (remote `DATABASE_URL`) | Hosted Supabase PostgreSQL 17 | **NOT EXECUTED — BLOCKED / PENDING USER CREDENTIALS** |

---

## 2. Detailed Database Test Coverage

### 2.1 PostgreSQL 17 Cloud Schema, Triggers & RLS (`backend/test/postgres_supabase_db.test.js`)
Executed inside real PostgreSQL 17 (`@electric-sql/pglite` WASM):
1. **Migrations `001`–`003` & Idempotency:** Confirmed all 26 tables are created, `schema_migrations` records SHA-256 checksums, re-running `runPostgresMigrations` skips already-applied files cleanly, and `003_seed_reference_data.sql` seeds canonical UOMs (`EA`, `KG`, `G`, `L`, `ML`, `BOX`, `PACK`).
2. **Constraints, Partial Unique Indexes (Groups A/B/C), PL/pgSQL Triggers & Transactions:**
   - Negative quantity and `reserved > quantity` rejected by `CHECK` constraints (PG `23514` -> HTTP `422`).
   - Group A partial unique index prevents duplicate non-batched balances (`physical_batch_id IS NULL`) while permitting distinct batches (`23505` -> HTTP `409`).
   - Group B partial unique index prevents two active packaging rows for the same `(workspace_id, product_id, packaging_unit_id)` while preserving retired history.
   - Group C partial unique index prevents duplicate `ACTIVE` memberships while preserving `REVOKED` history.
   - PL/pgSQL triggers reject `UPDATE`/`DELETE` on `audit_logs` and `POSTED` `stock_transactions` (`P0001`).
   - Multi-statement transaction rollback leaves zero partial state on error.
3. **Row-Level Security (RLS) Cross-Workspace Isolation:**
   - Under `SET LOCAL ROLE smart_inventory_app` + `app.current_workspace_id` / `app.current_user_id`, Workspace A user reads **only** Workspace A products (0 Workspace B rows visible).
   - Cross-workspace `INSERT` into Workspace B is blocked by PostgreSQL RLS (`42501` -> HTTP `403`).
4. **Gate 2 & Gate 5 Readiness:**
   - Verified 43-item `GATE2_POLICY_REGISTER` (35 Tier-2 `PROVISIONAL_DEFAULT` + 8 Tier-3 `DEFERRED_POST_V1`).
   - Verified `NODE_ENV=production` fail-fast when `DB_DRIVER=postgres` with `SUPABASE_DB_SSL=disable`.
   - Verified `GET /api/v1/sync/pull` FULL + INCREMENTAL (`?since=<ISO>&deviceId=<id>`) with `sync_cursors` persistence.

### 2.2 Flutter SQLite + Drift Local Database (`test/drift_database_gate4_test.dart`)
1. **Real File-Backed SQLite Creation:** Confirmed `PRAGMA foreign_keys = 1`, `PRAGMA journal_mode = wal`, `PRAGMA quick_check = ok`, and all 21 Drift tables created on disk.
2. **DAO CRUD & Cold App Restart Persistence:** Created product, physical batch, sync queue item, and sync checkpoint -> closed DB -> opened brand-new `DatabaseService` + `DriftInventoryRepository` on the same `.sqlite` file -> verified 100% survival across cold restart.
3. **Genuine `v1 -> v2` Schema Migration:** Created a real `PRAGMA user_version = 1` SQLite file with pre-existing rows (missing `sync_checkpoints` and `conflict_server_payload_json`) -> opened `SmartInventoryDatabase` (`schemaVersion = 2`) -> confirmed `user_version = 2`, 100% row preservation, and functional v2 columns/tables.
4. **Duplicate Prevention, Group A Index & Stale Recovery:** Confirmed `enqueueIfNotExists` rejects duplicate `idempotencyKey`, Group A partial unique index blocks duplicate non-batched balances, and `recoverStaleProcessingItems` resets stale `PROCESSING` rows to `PENDING`.
5. **Corruption Detection & Auto-Recovery:** Wrote garbage bytes to `.sqlite` -> `DatabaseService.initialize()` caught `SqliteException(26)`, closed handle cleanly, quarantined corrupt file to `*.corrupt.<ts>`, rebuilt clean healthy DB, and set `recoveredFromCorruption = true`.
6. **Legacy JSON -> Drift Migration:** Verified non-destructive first-launch import from pre-Gate-4 `smart_inventory_offline_state_v2.json` into Drift relational tables while keeping the legacy file intact.

### 2.3 Offline, Cloud & Multi-Device Sync (`test/cloud_offline_sync_database_test.dart`)
1. **Initial FULL + Incremental `?since=` Sync:** Confirmed cursor saved to Drift `sync_checkpoints` (`serverSequence` increments `1 -> 2`) and incremental pull merges deltas without clobbering untouched local records.
2. **Offline Persistence + Auto-Sync on Reconnect:** Created product offline -> cold-restarted DB -> toggled connectivity online -> confirmed automatic push & `ACKNOWLEDGED` transition.
3. **Transient HTTP 503 Retry & Idempotency Replay:** Confirmed 503 enters backoff retry, succeeds after backoff window, and replaying identical `Idempotency-Key` produces zero duplicate stock deductions.
4. **Conflict Detection (`409`) & Explicit Resolution:** Confirmed stale `If-Match` triggers `QUARANTINED`, persists `conflict_server_payload_json` in Drift without overwriting newer server data, and verified both **Keep Server** (`resolveConflictUseServer`) and **Rebase & Retry** (`resolveConflictRetryWithLatestVersion`).
5. **Multi-Device Sync (Device 1 / User A -> Device 2 / User B):** User A mutated offline on Drift DB #1 and synced -> User B ran incremental pull into independent Drift DB #2 -> verified User A's new item persisted into Device 2's relational `products` table.
   - *Real defect caught and fixed during testing:* `DriftInventoryRepository._persistAllToDrift()` previously filtered workspaces via `getWorkspacesForUser(currentUser.id)`, which skipped relational persistence during partial pulls without membership arrays; fixed by persisting `allKnownWorkspaces`.
6. **Mid-Sync Crash Recovery:** Simulated crash with operation stuck in `PROCESSING` -> cold restart -> `recoverStaleOperationsOnStartup` reset to `PENDING` -> completed sync cleanly.

### 2.4 Backend Security, Domain, SQLite Parity & Architecture A (Remaining 28/32 Backend Tests)
- All Auth, Refresh Rotation, Logout/Password-Change Token Revocation (`SEC-01`), Production Guest Disable (`SEC-03`), Rate Limiting (`SEC-04`), RBAC/BOLA/BFLA, Exact Quantity Math, Quarantine, Reservations, Transfers/Variance, SQLite Immutability Triggers, and Architecture A Dual-Backend Isolation tests: **28 / 28 PASS**.

---

## 3. Known External Verification Gap (Honest Reporting)

- **Live Remote Supabase Cloud Migration & Connection Test:** **NOT YET EXECUTED** because no hosted Supabase project URL or database password exists in this environment (`DATABASE_URL` is unset, `psql`/`supabase`/`docker` are not installed locally).
- **Required User Action to Close This Gap:** Create a Free Supabase project following [SUPABASE_SETUP_GUIDE.md](file:///C:/Users/Ling/StudioProjects/smart_inventory/docs/database/SUPABASE_SETUP_GUIDE.md), populate `backend/.env`, and run `npm run db:migrate && npm run db:status`.
