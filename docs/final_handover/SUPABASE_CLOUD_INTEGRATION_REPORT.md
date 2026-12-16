# Smart Inventory — Supabase Cloud Integration Report

**Overall Priority 1 Status:** `PARTIALLY COMPLETED` (Local Engineering & Verification Harness: `VERIFIED`; Live Remote Supabase Cloud Execution: `BLOCKED` — no Supabase credentials/project URI present on this machine)  
**Git Branch / Code Commit:** `feat/cloud-supabase-drift-gate1-5` (`437d4b05cc6dc4853c7567b2d7da72d7a1c869e2`)  
**Target Cloud Engine:** Supabase PostgreSQL 17 (Free Plan / Nano Compute, Supavisor Session Pooler `:5432`)

---

## 1. Completed Tasks

| Task | Status | Evidence / Implementation |
|---|---|---|
| Official 2026 Supabase PostgreSQL & Supavisor documentation review | `COMPLETED` | Verified Session Pooler (`:5432`, IPv4+IPv6, DDL/migrations/prepared statements supported) vs Transaction Pooler (`:6543`, IPv4+IPv6, no prepared statements) vs Direct (`:5432`, IPv6-only unless paid IPv4 add-on); SSL enforcement (`require` vs `verify-full` + `prod-supabase.cer`); Free Plan Nano Compute limits (500 MB DB, 60 direct connections, 200 Supavisor clients / 15 default pool size, 7-day inactivity pause, no built-in PITR). |
| Inspection of migrations `001`–`003`, `postgresConnection.js`, `databaseAdapter.js`, `migrateCli.js`, and `env.js` | `COMPLETED` | Identified and fixed two real operational gaps: (1) backend CLI/server scripts did not auto-load `backend/.env`, and (2) `SUPABASE_CA_CERT_PATH` was not wired into `env.js` -> `createSupabasePool()` for `verify-full` CA pinning. |
| Zero-dependency `backend/.env` auto-loader (`loadDotEnvFile`) | `VERIFIED` | Added to `backend/src/config/env.js`. Loads `backend/.env` safely when present without overriding explicit process environment variables, never logs secret values, and stays disabled in `NODE_ENV=test` or when `loadDotEnv: false`. |
| `verify-full` TLS CA Certificate Support (`SUPABASE_CA_CERT_PATH`) | `VERIFIED` | Wired through `backend/src/config/env.js`, `backend/src/db/databaseAdapter.js`, `backend/src/db/postgresConnection.js`, and documented in `backend/.env.example`. Fails closed (`SUPABASE_TLS_CA_MISSING`) if a configured CA path does not exist. |
| Cloud Integration Verification Harness (`backend/scripts/verify_supabase_cloud.mjs` & `npm run verify:supabase`) | `VERIFIED` | Verifies connectivity & TLS status, ordered migrations `001`–`003`, 7 canonical units (`EA`, `KG`, `G`, `L`, `ML`, `BOX`, `CASE`), `ENABLE + FORCE ROW LEVEL SECURITY`, Auth (register/login/refresh/realm isolation), Workspace isolation (HTTP `403` + PostgreSQL RLS `smart_inventory_app` 0-row check), Inventory exact-math movements (`12.500 - 2.500 = 10.000 L`), and Offline Sync (`FULL` + `INCREMENTAL` pull + idempotent replay). Fails closed with exit code `2` when `DATABASE_URL` is absent. |
| Updated Setup, Free Plan Mitigation, & Rollback Documentation | `COMPLETED` | Updated `docs/database/SUPABASE_SETUP_GUIDE.md` with 2026 Supavisor port guidance, corrected canonical unit list (`CASE` vs legacy typo), `sync_idempotency_keys` table name, `verify-full` CA instructions, `PG_POOL_MAX=5` Nano sizing, and pre-migration `pg_dump`/`pg_restore` rollback plan. |

---

## 2. Pending / Blocked Tasks

| Task | Status | Exact Reason |
|---|---|---|
| Live Remote Supabase Project Provisioning & Migration Execution | `BLOCKED` | External dependency: no `backend/.env`, `DATABASE_URL`, `SUPABASE_DB_URL`, or Supabase CLI session exists on this workstation (`HAS_BACKEND_DOTENV=False`, `HAS_SHELL_DB_URL=False`, `HAS_SUPABASE_CLI=False`). |
| Live Remote Supabase Cloud Integration Run (`npm run verify:supabase`) | `NOT TESTED` | Awaits Owner's real Supabase `DATABASE_URL` (Supavisor Session Pooler `:5432`). No fake or simulated cloud success is claimed. |

---

## 3. Actual Test Evidence & Commands Executed

### Commands Executed (in `<repo-root>/backend`)
1. `npm.cmd test` -> **Exit `0` — `34 / 34` PASS (`0` failed, `0` skipped)**, including:
   - `PostgreSQL 17: Supabase migrations 001-003 apply cleanly, are idempotent, and create all 24+ tables + seed UOMs` — **PASS**
   - `PostgreSQL 17: Constraints, Partial Unique Indexes (Groups A/B/C), Triggers, and Transactions enforce strict data integrity` — **PASS**
   - `PostgreSQL 17 RLS: Workspace Isolation Policy blocks cross-workspace reads and writes under least-privilege smart_inventory_app role` — **PASS**
   - `PostgreSQL 17 Full HTTP E2E (Architecture A): User Backend & Admin Backend serve Auth, Catalog, Inventory, Reports, Sync & Governance directly on PostgreSQL 17` — **PASS**
   - `Supabase Cloud Config: .env auto-loader preserves existing env vars and verify-full validates CA cert path` — **PASS**
2. `node scripts/verify_supabase_cloud.mjs --pglite-selftest` -> **Exit `0` (`LOCAL_PGLITE_SELFTEST (NOT LIVE SUPABASE CLOUD)`)**:
   - `connectivity_and_tls`: `PASS` (`PostgreSQL 19.0 (PGlite 0.6.3)`)
   - `migrations_001_003`: `PASS` (`001`, `002`, `003`)
   - `reference_units_seed`: `PASS` (`BOX`, `CASE`, `EA`, `G`, `KG`, `L`, `ML`)
   - `rls_policies_forced`: `PASS` (`inventory_balances`, `products`, `stock_transactions`, `workspaces`)
   - `auth_and_realm_isolation`: `PASS`
   - `workspace_isolation_http_and_rls`: `PASS`
   - `inventory_and_offline_sync_e2e`: `PASS` (`finalOnHandScaled: 10000000`, `idempotentReplayVerified: true`, `FULL` + `INCREMENTAL`)
3. `node scripts/verify_supabase_cloud.mjs` (without `DATABASE_URL`) -> **Exit `2` (`STATUS: BLOCKED — DATABASE_URL is not configured`)** — fail-closed behavior verified.

---

## 4. Files Modified / Created (Priority 1)

- Modified: `backend/src/config/env.js`
- Modified: `backend/src/db/postgresConnection.js`
- Modified: `backend/src/db/databaseAdapter.js`
- Modified: `backend/.env.example`
- Modified: `backend/package.json`
- Modified: `backend/test/postgres_supabase_db.test.js`
- Modified: `docs/database/SUPABASE_SETUP_GUIDE.md`
- Created: `backend/scripts/verify_supabase_cloud.mjs`

---

## 5. Security Audit & External Dependencies

- **Secrets Hygiene:** `backend/.env` is excluded by `.gitignore`; `backend/.env.example` contains placeholders only; zero real database URLs, passwords, or service-role keys exist in code or Git history.
- **Mobile Isolation:** Flutter mobile never holds `DATABASE_URL` or Supabase credentials; all cloud persistence goes strictly through the Fastify User Backend over HTTPS REST.
- **External Dependency:** Owner's Supabase account & Free Plan PostgreSQL 17 project credentials.

---

## 6. Exact Owner Actions Required to Complete Live Cloud Verification

1. Create a Free Plan project at [https://supabase.com/dashboard](https://supabase.com/dashboard) and copy the **Supavisor Session Pooler (`:5432`)** connection URI.
2. Copy `backend/.env.example` to `backend/.env` and set:
   - `DB_DRIVER=postgres`
   - `DATABASE_URL=postgresql://postgres.<PROJECT_REF>:<URL_ENCODED_PASSWORD>@aws-0-<REGION>.pooler.supabase.com:5432/postgres?sslmode=require`
   - `SUPABASE_DB_SSL=require` (or `verify-full` + `SUPABASE_CA_CERT_PATH=./certs/prod-supabase.cer` after enabling SSL enforcement in Supabase Dashboard)
   - Distinct 64-hex `USER_JWT_SECRET` and `ADMIN_JWT_SECRET`.
3. Run:
   ```powershell
   cd backend
   npm run db:migrate
   npm run db:status
   npm run verify:supabase
   ```
4. *(Recommended before future schema releases)* Take a snapshot with `backend/scripts/pg_backup_restore.ps1`.
