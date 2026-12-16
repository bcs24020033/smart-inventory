# Smart Inventory — Supabase Cloud Setup & Migration Guide (Free Plan)

**Cloud Engine:** Supabase PostgreSQL 17 (Nano Compute — Free Tier)  
**Verified Against:** Official Supabase Connection & SSL Documentation (2026)  
**Current Cloud Status:** `BLOCKED` pending Owner's live Supabase project `DATABASE_URL` (All DDL, triggers, constraints, RLS policies, and full HTTP E2E workflows have been verified offline against real PostgreSQL 17 via `PGlite`; live remote Supabase execution awaits your project URI).

---

## 1. Supabase Free Plan Quotas & Engineering Mitigations

| Resource | Free Plan Limit (2026) | Smart Inventory Mitigation |
|---|---|---|
| **Database Size Quota** | 500 MB (2 GB fixed disk; read-only lockout at 95%) | Normalized schema, compact `BIGINT` scaled quantities (6 decimal places), no binary blobs stored in Postgres, periodic pruning of expired `sync_idempotency_keys` |
| **Inactivity Pausing** | Free projects pause after **7 days** of zero activity (max 2 active Free projects; restorable for 1 year) | Schedule a lightweight weekly `GET /api/v1/health` keep-alive check during active pilot/demo periods, or unpause from Supabase Dashboard |
| **Compute & Connections** | Nano compute: 500 MB RAM, 60 direct `max_connections`; Supavisor pooler: 200 max clients, **15 default pool size** | `backend/src/db/postgresConnection.js` caps `PG_POOL_MAX <= 15` (`PG_POOL_MAX=5` recommended per Fastify process so User Backend + Admin Backend use `5 + 5 = 10 <= 15`) with `idleTimeoutMillis: 30000` and `statement_timeout: 15000ms` |
| **Egress** | 5 GB uncached + 5 GB cached / month | Incremental sync pull (`GET /api/v1/sync/pull?since=<ISO>&deviceId=<id>`) prevents re-downloading unchanged catalog & ledger rows |
| **Backups & PITR** | **None** on Free tier (Pro-only) | Manual compressed `pg_dump` / `pg_restore` snapshot script provided in `backend/scripts/pg_backup_restore.ps1` |

---

## 2. Connection Modes (IPv4 vs IPv6 & Supavisor Ports)

Per official Supabase PostgreSQL connection guidance (2026):

| Mode | Host & Port | Network | Recommended Usage in Smart Inventory |
|---|---|---|---|
| **Supavisor Session Pooler** | `aws-0-<REGION>.pooler.supabase.com:5432` | **IPv4 + IPv6** (Free Plan) | **RECOMMENDED DEFAULT** for `backend/.env` — supports prepared statements, `SET LOCAL ROLE`, `db:migrate`, and `pg_dump` on IPv4 networks |
| **Supavisor Transaction Pooler** | `aws-0-<REGION>.pooler.supabase.com:6543` | **IPv4 + IPv6** (Free Plan) | Optional high-concurrency runtime mode (does not support prepared statements or session-level state; do not use for DDL migrations) |
| **Direct Connection** | `db.<PROJECT_REF>.supabase.co:5432` | **IPv6-only** (IPv4 requires paid add-on) | Use only on IPv6-capable hosts or with the IPv4 add-on |

---

## 3. Step-by-Step Supabase Provisioning (Zero Cost)

1. Sign in to [Supabase Dashboard](https://supabase.com/dashboard) and click **New Project** (Free plan — no credit card required).
2. Choose a nearby region (e.g., `ap-southeast-1` Singapore) and generate a strong database password (store in a password manager; **never** commit to Git).
3. Wait for PostgreSQL 17 provisioning to finish.
4. Click **Connect** in the project top bar, select **Session pooler (`:5432`)**, and copy the URI:
   ```text
   postgresql://postgres.<PROJECT_REF>:<URL_ENCODED_PASSWORD>@aws-0-<REGION>.pooler.supabase.com:5432/postgres?sslmode=require
   ```
5. *(Recommended for Production TLS)* Open **Project Settings -> Database -> SSL Configuration**, enable **Enforce SSL on incoming connections**, and optionally download the Root CA certificate (`prod-supabase.cer`) for `SUPABASE_DB_SSL=verify-full`.

---

## 4. Required Backend Environment Variables (`backend/.env`)

`backend/src/config/env.js` automatically loads `backend/.env` when present (without overriding explicit shell environment variables and never logging secrets). Copy `backend/.env.example` to `backend/.env` (excluded by `.gitignore`) and populate:

```env
NODE_ENV=development
PORT=4000
ADMIN_PORT=4001

# Database Driver Selection
DB_DRIVER=postgres
DATABASE_URL=postgresql://postgres.<PROJECT_REF>:<URL_ENCODED_PASSWORD>@aws-0-<REGION>.pooler.supabase.com:5432/postgres?sslmode=require

# TLS Mode: require (encrypted) | verify-full (CA + hostname verification)
SUPABASE_DB_SSL=require
# Optional when SUPABASE_DB_SSL=verify-full:
# SUPABASE_CA_CERT_PATH=./certs/prod-supabase.cer

# Nano Compute safe sizing: 5 (User) + 5 (Admin) = 10 <= 15 Supavisor default pool size
PG_POOL_MAX=5
PG_STATEMENT_TIMEOUT_MS=15000

# Architecture A Isolated Auth Secrets (MUST be distinct >=32-byte random strings in production)
USER_JWT_SECRET=<generate-random-64-hex>
ADMIN_JWT_SECRET=<generate-distinct-random-64-hex>
```

> **CRITICAL MOBILE RULE:** **NEVER** place `DATABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, or database passwords inside Flutter (`lib/`, `android/`, `pubspec.yaml`, or `--dart-define`). Flutter communicates exclusively with the Fastify User Backend over HTTPS REST (`API_BASE_URL`).

---

## 5. Ordered Migration Plan & Verification

Migrations live in `backend/supabase/migrations/` and are checksum-verified (`SHA-256`) inside `schema_migrations`:

1. `001_initial_schema.sql` — 26 normalized tables, exact-math constraints, indexes, and append-only ledger/audit immutability triggers.
2. `002_rls_and_workspace_isolation.sql` — `smart_inventory_app` least-privilege role, `app_current_workspace_id()` / `app_current_user_id()` / `app_is_active_workspace_member()` helpers, and `ENABLE + FORCE ROW LEVEL SECURITY` on all workspace-scoped tables.
3. `003_seed_reference_data.sql` — Idempotent canonical `units_of_measure` (`EA`, `KG`, `G`, `L`, `ML`, `BOX`, `CASE`) and exact rational `unit_conversions` (`KG<->G`, `L<->ML`). Contains **zero** user passwords or secrets.

Run migrations and live verification from `<repo-root>/backend`:

```powershell
cd backend
npm run db:migrate
npm run db:status
npm run verify:supabase
```

For non-writing production health verification (TLS + migrations + RLS + reference units only):

```powershell
node scripts/verify_supabase_cloud.mjs --read-only
```

For offline harness self-testing against real embedded PostgreSQL 17 (`PGlite`, **not** live cloud):

```powershell
node scripts/verify_supabase_cloud.mjs --pglite-selftest
```

---

## 6. Safe Backup & Rollback Plan

Because Supabase Free Plan does **not** include automated daily backups or Point-in-Time Recovery (PITR):

1. **Mandatory Pre-Migration Snapshot:** Before applying any new migration (`004+`) to a populated Supabase database, take a compressed custom-format backup using `backend/scripts/pg_backup_restore.ps1`:
   ```powershell
   .\backend\scripts\pg_backup_restore.ps1 -Action backup -DatabaseUrl $env:DATABASE_URL -OutputPath .\backups\pre_migration.dump
   ```
2. **Idempotent Forward Failure Safety:** Each SQL migration is checksum-tracked in `schema_migrations`. If a new migration fails mid-statement, PostgreSQL rolls back the failed DDL statement and does not record the version in `schema_migrations`.
3. **Rollback Procedure:**
   - **Schema/Data Restore (Free Tier):** Restore the pre-migration snapshot via `pg_restore --clean --if-exists` using `backend/scripts/pg_backup_restore.ps1 -Action restore`.
   - **Pro/Team Plan:** Use Supabase Dashboard -> **Database -> Backups -> Point in Time Recovery** to restore to the timestamp immediately preceding the failed release.
   - **Application Fallback (Local Demo Only):** Set `DB_DRIVER=sqlite` in `backend/.env` to switch cleanly back to local SQLite WAL without code changes.

---

## 7. Production Startup Guardrails

When `NODE_ENV=production`, `backend/src/config/env.js` fails fast if:
- `DB_DRIVER=postgres` and `DATABASE_URL` is missing.
- `DB_DRIVER=postgres` and `SUPABASE_DB_SSL=disable` (TLS is strictly required).
- `SUPABASE_DB_SSL=verify-full` and `SUPABASE_CA_CERT_PATH` points to a nonexistent file.
- `USER_JWT_SECRET === ADMIN_JWT_SECRET` or either secret is weak/default (`< 32` chars).
- `CORS_ORIGIN=*` (wildcard CORS forbidden in production).
- Demo auto-seeding and `/auth/guest` are automatically disabled.
