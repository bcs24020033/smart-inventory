# Smart Inventory — Database Architecture

**Document Version:** 1.0 (Database-First Completion)  
**Target Branch:** `feat/cloud-supabase-drift-gate1-5`  
**Governance Alignment:** Revision 12A.6 + Gates 1–5 (Database Scope)

---

## 1. Architectural Overview

Smart Inventory uses an **Offline-First Dual-Engine Database Architecture** designed for reliable warehouse, clinic, and retail inventory tracking across intermittent network environments:

```mermaid
flowchart LR
    subgraph Mobile["Flutter Mobile App (Offline-First)"]
        UI["Flutter UI & ViewModels"]
        REPO["DriftInventoryRepository"]
        DRIFT["SmartInventoryDatabase (SQLite + Drift WAL, 21 Tables)"]
        QUEUE["Durable Sync Queue + Incremental Cursors"]
        SYNC["OfflineSyncEngine (Single-Worker FIFO + 409 Conflict Handler)"]
        UI --> REPO
        REPO --> DRIFT
        REPO --> QUEUE
        QUEUE <--> SYNC
    end

    subgraph Backend["Node.js + Fastify Backend (Architecture A)"]
        USER_API["User Backend (:4000)\nMobile Auth + Sync + Inventory"]
        ADMIN_API["Admin Backend (:4001)\nWeb Admin Auth + Governance"]
        DAL["Database Adapter Layer\n(SqliteDatabaseAdapter / PostgresDatabaseAdapter)"]
        MIG["Checksum-Verified Migration Runner\n(001–003 SQL + CLI)"]
        USER_API --> DAL
        ADMIN_API --> DAL
        MIG --> DAL
    end

    subgraph Cloud["Cloud Database Tier"]
        PG["Supabase PostgreSQL 17\n(26 Tables, Partial Unique Indexes, PL/pgSQL Triggers, RLS)"]
        SQLITE_SRV["Local Dev/Pilot SQLite WAL\n(Gate 3 Schema Parity)"]
    end

    SYNC <-->|"HTTPS JSON + Idempotency-Key + If-Match"| USER_API
    DAL -->|"DB_DRIVER=postgres (pg.Pool + TLS + RLS)"| PG
    DAL -->|"DB_DRIVER=sqlite (Local/Offline Dev)"| SQLITE_SRV
```

---

## 2. Architecture Components & Verified File Map

| Layer | Component | Implementation Path | Status |
|---|---|---|---|
| **Cloud Schema (PG 17)** | Initial DDL, Constraints, Partial Unique Indexes, Triggers | `backend/supabase/migrations/001_initial_schema.sql` | Verified on PostgreSQL 17 (PGlite WASM) |
| **Cloud Security (RLS)** | Least-Privilege Role `smart_inventory_app` & Workspace RLS Policies | `backend/supabase/migrations/002_rls_and_workspace_isolation.sql` | Verified on PostgreSQL 17 (PGlite WASM) |
| **Cloud Seed Data** | Idempotent Global UOMs & Exact Rational Conversions | `backend/supabase/migrations/003_seed_reference_data.sql` | Verified on PostgreSQL 17 (PGlite WASM) |
| **Backend PG Pool** | `pg.Pool` tuned for Supabase Nano (`max <= 10`), TLS default `require`, Error Mapping | `backend/src/db/postgresConnection.js` | Implemented & Unit Tested |
| **Backend Dual Adapter** | `SqliteDatabaseAdapter` + `PostgresDatabaseAdapter` + `withWorkspaceContext` RLS helper | `backend/src/db/databaseAdapter.js` | Implemented & Tested |
| **Backend Migration Runner** | SHA-256 checksum verified migration runner & CLI (`npm run db:migrate`, `db:status`) | `backend/src/db/migrationRunner.js`, `backend/src/db/migrateCli.js` | Verified (PG17 + SQLite) |
| **Backend SQLite Parity** | Gate 3 aligned local SQLite schema (23 tables incl. `schema_migrations`, `transaction_unit_snapshots`, `sync_cursors`) | `backend/src/db/schema.js` | Verified (32/32 Backend Tests) |
| **Gate 2 Policy Register** | Explicit 43-item register (35 Tier-2 `PROVISIONAL_DEFAULT` + 8 Tier-3 `DEFERRED_POST_V1`) | `backend/src/config/policy.js` | Verified |
| **Mobile Drift Database** | 21 normalized Drift tables, 3 DAOs, WAL, FK enforcement, `v1->v2` migration, corruption recovery | `lib/data/local/app_database.dart`, `lib/data/local/tables/smart_inventory_tables.dart`, `lib/data/local/daos/smart_inventory_daos.dart`, `lib/services/database_service.dart` | Verified (6/6 Gate 4 Drift Tests) |
| **Mobile Repository** | ACID Drift repository + non-destructive legacy JSON -> Drift migration | `lib/data/repositories/drift_inventory_repository.dart` | Verified (111/111 Flutter Tests) |
| **Sync Engine** | Incremental `?since=` cursor checkpoints, single-worker FIFO, IETF `Idempotency-Key`, 409 Keep-Server & Rebase-Retry | `lib/services/offline_sync_engine.dart`, `backend/src/routes/syncRoutes.js` | Verified (6/6 Cloud/Offline Sync Tests + Live E2E) |

---

## 3. Core Data Modeling Principles (Revision 12A.6)

1. **Exact Integer Quantity Math (D15, D21):** All inventory quantities, thresholds, and transaction deltas are stored as **64-bit signed integers (`BIGINT` in PostgreSQL / `INTEGER` in SQLite)** scaled by `1,000,000` (`SCALE = 1_000_000`). Floating-point arithmetic is prohibited for stock balances.
2. **Rational Unit Conversions (D12, D16):** Unit conversions and product packaging configurations use exact rational fractions (`conversion_numerator / conversion_denominator`) with immutable snapshots captured in `transaction_unit_snapshots` at posting time.
3. **Unified Inventory Balances (Group A / OPEN-INV-05/06):** Both batched and non-batched stock live in `inventory_balances`, enforced by two mutually exclusive partial unique indexes (`WHERE physical_batch_id IS NOT NULL` and `WHERE physical_batch_id IS NULL`).
4. **Immutable Ledger & Audit Trails (D07):** `stock_transactions` (once `POSTED`) and `audit_logs` are append-only, protected by database triggers (`BEFORE UPDATE` / `BEFORE DELETE` raise exceptions in both PostgreSQL PL/pgSQL and SQLite). Corrections are recorded via `transaction_reversals`.
5. **Multi-Workspace Tenant Isolation (Group C / Architecture A):** Every workspace-scoped entity carries `workspace_id`. PostgreSQL enforces database-level isolation via `ENABLE` + `FORCE ROW LEVEL SECURITY` using transaction-local `app.current_workspace_id` and `app.current_user_id` session variables under the least-privilege `smart_inventory_app` role.
6. **Architecture A Realm Separation:** User Backend (`:4000`, `USER_BACKEND`) and Admin Backend (`:4001`, `ADMIN_BACKEND`) share the single business database while maintaining isolated JWT secrets, token audiences, and login gates.

---

## 4. Transparent Architectural Boundary Note

- **What is fully verified right now:**
  - All 3 Supabase PostgreSQL 17 SQL migrations (`001`–`003`), PL/pgSQL immutability triggers, partial unique indexes (Groups A/B/C), CHECK constraints, transactions, and **Row-Level Security cross-workspace read/write isolation** are executed and verified against a real PostgreSQL 17 engine (`@electric-sql/pglite`).
  - The Flutter mobile client persists all data directly in real file-backed **SQLite + Drift (WAL mode)** with startup integrity checking, corruption quarantine/rebuild, `v1 -> v2` migration, and multi-device incremental sync.
- **What remains pending external / next-phase work:**
  1. **Live Supabase Cloud Connection:** No remote Supabase project credentials (`DATABASE_URL`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`) were configured in this workspace environment. Live remote migration execution against a hosted Supabase instance is **PENDING USER CREDENTIALS** (exact commands provided in [SUPABASE_SETUP_GUIDE.md](file:///C:/Users/Ling/StudioProjects/smart_inventory/docs/database/SUPABASE_SETUP_GUIDE.md)).
  2. **Async Route Migration to `PostgresDatabaseAdapter`:** The new `PostgresDatabaseAdapter` (`backend/src/db/databaseAdapter.js`) and `postgresConnection.js` are implemented and tested, while the existing Fastify route handlers (`backend/src/routes/*.js`) still execute synchronous `node:sqlite` statements (`db.prepare(...)`) for local/pilot runtime. Running Fastify live HTTP routes directly against remote PostgreSQL requires converting those synchronous route/service queries to `await adapter.get/all/run/withWorkspaceContext(...)` in a dedicated backend-service async refactor step.
