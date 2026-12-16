# Smart Inventory — PostgreSQL Backend Integration Report

- **Target Scope:** Full async dual-driver integration across the Node.js + Fastify Architecture A Backend (`User Backend :4000` & `Independent Admin Backend :4001`) enabling seamless operation on **Supabase PostgreSQL 17** (`pg.Pool`), embedded **PostgreSQL 17** (`PGlite`), and **SQLite WAL** (`node:sqlite`).
- **Status:** Local PostgreSQL 17 HTTP E2E & Dual-Driver Integration **`COMPLETED AND VERIFIED`** | Remote Supabase Cloud Deployment **`BLOCKED BY EXTERNAL REQUIREMENT`** (requires Owner `DATABASE_URL`).

---

## 1. Architecture & Files Refactored

1. **`backend/src/db/databaseAdapter.js`**
   - **`SqliteDatabaseAdapter`:** Async `queryOne`, `queryAll`, `execute`, `execRaw`, serialized async `transaction()` using a promise-chain mutex + nested `SAVEPOINT`s (`sp_1`, `sp_2`, ...), and `.prepare()`/`.exec()` delegation for SQLite-specific trigger/PRAGMA unit tests.
   - **`PostgresDatabaseAdapter`:** Placeholder translation (`?` -> `$1, $2, ...`), `INSERT OR IGNORE INTO` -> `INSERT INTO ... ON CONFLICT DO NOTHING`, nested `SAVEPOINT` support, `withWorkspaceContext` for transaction-local RLS session variables, and **OID-based numeric normalization** (`PG_NUMERIC_OIDS = {20, 21, 23, 700, 701, 1700}`) preventing `TEXT` column coercion (e.g., `'001'` migration versions and leading-zero barcodes).
   - **`createDatabaseAdapter(env)`:** Supports injected `env.dbAdapter`, live Supabase `pg.Pool` (`DB_DRIVER=postgres`), or SQLite WAL (`DB_DRIVER=sqlite`).
2. **`backend/src/config/env.js` & `backend/src/app.js`**
   - Wired `buildServiceApp` (`buildUserApp`, `buildAdminApp`, `buildApp`) to `createDatabaseAdapter(env)`, running `initSchema(db.raw)` on SQLite or `await runPostgresMigrations(db)` on PostgreSQL (`autoMigrate: true`), awaiting `seedDatabase(db)`, mapping PostgreSQL SQLSTATE error codes (`23505` -> 409 `DUPLICATE_RECORD`, `23503`/`23514`/`22P02` -> 422 `CONSTRAINT_VIOLATION`), and reporting live `db.dialect` in `/api/v1/health`.
3. **`backend/src/security/rbac.js` & `backend/src/db/seed.js`**
   - Converted `authenticateRequest`, `resolveWorkspaceContext`, `recordAudit`, `createNotification`, `ensureUnitsOfMeasureSeeded`, `ensureGuestDemoSeeded`, and `seedDatabase` to `async`/`await` over `DatabaseAdapter`.
4. **All 9 Backend Services & Routes**
   - `services/inventoryService.js`, `services/transferService.js`, `routes/authRoutes.js`, `routes/workspaceRoutes.js`, `routes/catalogRoutes.js`, `routes/inventoryRoutes.js`, `routes/syncRoutes.js`, `routes/reportRoutes.js`, `routes/uploadRoutes.js` — zero `.prepare(` calls remain in any route or service (`node --check` passed on 25/25 files).
   - Fixed strict PostgreSQL `GROUP BY` and `HAVING` compliance in `routes/reportRoutes.js`.

---

## 2. Live PostgreSQL 17 HTTP E2E Verification Evidence

Executed via `npm.cmd test` in `backend/` (**33 / 33 PASS**, 0 failures), including dedicated test `PostgreSQL 17 Full HTTP E2E (Architecture A)` in `backend/test/postgres_supabase_db.test.js`:
- Mounted **both** `buildUserApp` (`USER_BACKEND`) and `buildAdminApp` (`ADMIN_BACKEND`) against a single shared real **PostgreSQL 17 (`PGlite`)** database with `autoMigrate: true` and `seed: true`.
- Verified live HTTP responses:
  - `/api/v1/health` -> `dbDriver: "postgres"` on both services
  - `POST /api/v1/auth/login`, `/refresh`, `/guest`, `/register` + Cross-Realm `401` + Cross-Workspace `403`
  - `POST /api/v1/products` (verified `'0998877665544'` barcode leading zero preserved by OID normalization)
  - `POST /api/v1/inventory/movements` (`STOCK_IN` `25_000_000` fixed-point scaled)
  - `GET /api/v1/sync/pull` (`FULL` -> `INCREMENTAL` `?since=`) + `POST /api/v1/sync/mutations` (`STOCK_OUT` `5_000_000` with `Idempotency-Key` + SHA-256 `X-Payload-Hash` + idempotent replay `syncAck.replayed === true`)
  - Admin Backend `GET /api/v1/inventory/balances` (`on_hand_quantity_scaled === 20_000_000`), `GET /api/v1/reports/dashboard`, `GET /api/v1/admin/overview`, and `GET /api/v1/audit-logs`.

---

## 3. Switching to Live Supabase Cloud (Owner Deployment Steps)

1. Set `DB_DRIVER=postgres`, `DATABASE_URL=postgresql://...`, `SUPABASE_DB_SSL=require`, distinct 32+ char `USER_JWT_SECRET` & `ADMIN_JWT_SECRET`, and explicit `CORS_ORIGIN` in `backend/.env`.
2. Run `cd backend && npm run migrate` to apply migrations `001`–`003`.
3. Start services via `npm run start:all` (or `npm start` + `npm run start:admin`).
