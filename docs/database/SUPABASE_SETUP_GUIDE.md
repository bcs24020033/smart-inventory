# Smart Inventory — Supabase Cloud Setup Guide (Free Plan)

**Cloud Engine:** Supabase PostgreSQL 17 (Nano Compute — Free Tier)  
**Current Workspace Cloud Status:** **PENDING EXTERNAL SUPABASE CREDENTIALS** (All DDL, triggers, constraints, and RLS policies have been verified offline against real PostgreSQL 17 via PGlite; live remote execution awaits your Supabase project URI).

---

## 1. Supabase Free Plan Quotas & Engineering Mitigations

Verified against official Supabase Free Plan specifications:

| Resource | Free Plan Limit | Smart Inventory Mitigation |
|---|---|---|
| **Database Size Quota** | 500 MB (2 GB fixed disk; read-only lockout at 95%) | Normalized schema, compact `BIGINT` scaled quantities, no binary blobs stored in Postgres (images stored externally/signed URLs only), prune old `sync_idempotency_records` periodically |
| **Inactivity Pausing** | Free projects pause after **7 days** of zero activity (max 2 active Free projects) | Schedule a lightweight weekly `GET /api/v1/health` keep-alive check during active pilot/demo periods, or unpause manually from Supabase Dashboard |
| **Compute & Connections** | Nano instance: 60 direct `max_connections`; Supavisor pooler: 200 max clients, 15 default pool size | `postgresConnection.js` caps `PG_POOL_MAX <= 10` (`default: 5`) with `idleTimeoutMillis: 30000` and `statement_timeout: 15000ms` so User Backend + Admin Backend never exhaust Nano pool slots |
| **Egress** | 10 GB/month (5 GB uncached + 5 GB cached) | Incremental sync pull (`GET /api/v1/sync/pull?since=<ISO>&deviceId=<id>`) avoids re-downloading unchanged catalog & ledger rows |
| **Backups & PITR** | **None** on Free tier (Pro-only) | Manual compressed `pg_dump` / `pg_restore` workflow provided in `backend/scripts/pg_backup_restore.ps1` |

---

## 2. Step-by-Step Supabase Provisioning (Zero Cost)

1. Sign in to [Supabase Dashboard](https://supabase.com/dashboard) and click **New Project** (Free plan — do **not** attach a credit card).
2. Choose a nearby region (e.g., `ap-southeast-1` Singapore) and set a strong database password (store in a password manager; **never** commit to Git).
3. Wait for PostgreSQL 17 provisioning to finish.
4. Click **Connect** in the project top bar and copy **two** connection URIs:
   - **Session Pooler (`:5432`)** — IPv4-compatible, supports DDL migrations, `pg_dump`, and `SET LOCAL ROLE`:
     `postgresql://postgres.<PROJECT_REF>:<URL_ENCODED_PASSWORD>@aws-0-<REGION>.pooler.supabase.com:5432/postgres?sslmode=require`
   - **Transaction Pooler (`:6543`)** — optional high-concurrency pooling (note: disable prepared statements / use Session `:5432` when running `SET LOCAL ROLE` + transaction-scoped RLS helpers if needed; Session `:5432` with `PG_POOL_MAX=5` is recommended for Smart Inventory's low-concurrency Fastify servers).

---

## 3. Required Backend Environment Variables (`backend/.env`)

Copy `backend/.env.example` to `backend/.env` (which is excluded by `.gitignore`) and populate:

```env
NODE_ENV=development
PORT=4000
ADMIN_PORT=4001

# Database Driver Selection
DB_DRIVER=postgres
DATABASE_URL=postgresql://postgres.<PROJECT_REF>:<URL_ENCODED_PASSWORD>@aws-0-<REGION>.pooler.supabase.com:5432/postgres?sslmode=require
SUPABASE_DB_SSL=require
PG_POOL_MAX=5
PG_STATEMENT_TIMEOUT_MS=15000

# Architecture A Isolated Auth Secrets (MUST be distinct >=32-byte random strings in production)
USER_JWT_SECRET=<generate-random-64-hex>
ADMIN_JWT_SECRET=<generate-distinct-random-64-hex>
```

> **CRITICAL MOBILE RULE:** **NEVER** place `DATABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, or database passwords inside Flutter (`lib/`, `android/`, `pubspec.yaml`, or `--dart-define`). The Flutter mobile app communicates exclusively with the Fastify User Backend over HTTPS REST (`API_BASE_URL`).

---

## 4. Applying Migrations to Your Live Supabase Project

Once `backend/.env` has your real `DATABASE_URL`:

```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\backend
npm run db:migrate
npm run db:status
```

Expected output after first run:
- `001` — `001_initial_schema.sql` (`applied`)
- `002` — `002_rls_and_workspace_isolation.sql` (`applied`)
- `003` — `003_seed_reference_data.sql` (`applied`)

Verify in Supabase Dashboard -> **Table Editor** & **Database -> Policies**:
- All 26 tables appear in `public`.
- RLS badges show **Enabled + Forced** on all workspace-scoped tables.
- `units_of_measure` contains the 7 seeded canonical units (`EA`, `KG`, `G`, `L`, `ML`, `BOX`, `PACK`).

---

## 5. Production Guardrails Built into Backend Startup

When `NODE_ENV=production`:
- `backend/src/config/env.js` **fails fast** if:
  - `DB_DRIVER=postgres` and `DATABASE_URL` is missing.
  - `DB_DRIVER=postgres` and `SUPABASE_DB_SSL=disable` (TLS is strictly mandatory).
  - `USER_JWT_SECRET === ADMIN_JWT_SECRET` or either secret is weak/default.
  - `CORS_ORIGIN=*` (wildcard CORS forbidden in production).
  - Demo data auto-seeding and `/auth/guest` are automatically disabled.
