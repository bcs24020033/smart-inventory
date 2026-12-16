# Smart Inventory — Database Independent Verification Report

- **Verification Scope:** Independent re-audit of Cloud PostgreSQL 17 (Supabase migrations `001`–`003`), Local SQLite + Drift v2 (`SmartInventoryDatabase`), Backend SQLite WAL schema, and `docs/database/*.md` parity.
- **Baseline Reference:** Checkpointed commit `3734107` (tag `db-first-verified-20261216`) + Phase 2–3 remediation commits.

---

## 1. Independent Audit Findings & Remediations

| # | Audit Finding | Severity | Resolution Applied | Verification Status |
|---|---|---|---|---|
| DB-01 | Backend Fastify routes/services still bypassed `DatabaseAdapter` with synchronous `db.prepare(...)`, and `SqliteDatabaseAdapter.transaction()` called synchronous `withTransaction()`. | High | Refactored `databaseAdapter.js` (async promise-chain mutex + nested `SAVEPOINT`s + PostgreSQL OID-based numeric normalization), `rbac.js`, `seed.js`, `app.js`, and all 9 routes/services to async `DatabaseAdapter`. | `COMPLETED AND VERIFIED` |
| DB-02 | `reportRoutes.js` dashboard queries used SQLite-permissive `GROUP BY p.id` (missing `u.code`) and `HAVING` alias reference (`total_on_hand_scaled`), which PostgreSQL 17 strictly rejects. | High | Rewrote `lowStockItems` and `categoryStock` queries to strict ANSI SQL (`GROUP BY p.id, p.sku, p.name, p.low_stock_threshold_scaled, u.code` and `HAVING COALESCE(SUM(...), 0) <= ...`). | `COMPLETED AND VERIFIED` |
| DB-03 | `normalizePgRow` initially matched `^version$` by column name, risking coercion of `TEXT` `schema_migrations.version` (`'001'`) or numeric barcodes into JS `Number`. | Medium | Replaced regex field matching with authoritative PostgreSQL column OID inspection (`PG_NUMERIC_OIDS = {20, 21, 23, 700, 701, 1700}`). Verified `'001'` stays `'001'` and barcode `'0998877665544'` retains its leading zero. | `COMPLETED AND VERIFIED` |
| DB-04 | Minor column-name drift in `docs/database/POSTGRESQL_SCHEMA.md` & `FINAL_ERD.md` (`primary_barcode`, `sync_idempotency_records`, `JSONB`) vs actual `001_initial_schema.sql` (`barcode`, `sync_idempotency_keys`, `TEXT`/`SMALLINT`). | Low | Reconciled both documents to 100% column-name and type parity with `001_initial_schema.sql`. | `COMPLETED AND VERIFIED` |

---

## 2. Cloud PostgreSQL 17 Verification Matrix (`PGlite` Real PG 17 Engine)

| Check | Evidence (`backend/test/postgres_supabase_db.test.js`) | Result |
|---|---|---|
| Migrations `001`–`003` fresh apply & strict idempotency | 26 tables created, UOMs seeded, second run applies 0 new migrations, checksum mismatch detection active | **PASS** |
| Partial Unique Indexes (Groups A, B, C & non-empty barcode) | Batched vs non-batched balances, active packaging uniqueness, active membership uniqueness, blank barcode allowance vs duplicate barcode rejection | **PASS** |
| Immutability Triggers (PL/pgSQL) | Blocks `UPDATE`/`DELETE` on `audit_logs` and `POSTED` `stock_transactions` | **PASS** |
| Row-Level Security (RLS) under `smart_inventory_app` | Cross-workspace `SELECT` returns 0 rows; cross-workspace `INSERT` rejected with `403 RLS_POLICY_DENIED` | **PASS** |
| Full Architecture A HTTP E2E directly on PostgreSQL 17 | `buildUserApp` + `buildAdminApp` serving Auth, Register, Guest, Refresh, Cross-Workspace 403, Products, Exact-Math Movements, Sync Pull (`FULL` + `INCREMENTAL`), Sync Mutations + Idempotency, Dashboard Reports, Admin Overview & Audit Logs | **PASS** |
| Remote Supabase Cloud Connection | Requires external Owner-supplied `DATABASE_URL` | `BLOCKED BY EXTERNAL REQUIREMENT` |

---

## 3. Local Mobile SQLite + Drift v2 Verification Matrix

| Check | Evidence (`test/drift_database_gate4_test.dart`, `test/cloud_offline_sync_database_test.dart`, `emulator-5554`) | Result |
|---|---|---|
| Schema & DAOs | `SmartInventoryDatabase` (`schemaVersion = 2`, 21 tables, 3 DAOs: `WorkspaceCatalogDao`, `InventoryLedgerDao`, `SyncQueueDao`) | **PASS** |
| PRAGMA Hardening | `journal_mode = WAL`, `foreign_keys = ON`, `busy_timeout = 5000` | **PASS** |
| Schema Upgrade & Legacy Migration | `v1 -> v2` migration adds `sync_checkpoints` & `conflict_server_payload_json`; legacy JSON auto-migration verified | **PASS** |
| Corruption Recovery | Corrupt SQLite file automatically quarantined and cleanly rebuilt (`DatabaseService`) | **PASS** |
| Live Android 16KB Emulator Open | `smart_inventory_drift_v2.sqlite` opened and hydrated cleanly on `emulator-5554` (API 37, 0 errors) | **PASS** |
