# Smart Inventory — Gate 7 Supabase Cloud Migration & Verification Report

- **Project:** Smart Inventory — Offline-First Inventory & Expiration Tracker
- **Target Cloud Database:** Supabase PostgreSQL 17.12 (Central EU — Frankfurt, Free Plan, Nano Compute)
- **Connection Mode:** Supabase Session Pooler (`aws-0-eu-central-1.pooler.supabase.com:5432`, `SSL=require`, `PG_POOL_MAX=5`)
- **Migration Runner:** Backend Fastify Migration Runner (`cd backend && npm run db:migrate`, transactional per-file execution)
- **Governance:** Zero Supabase CLI mixing, zero destructive resets, zero secret leakage (`backend/.env` verified git-ignored)
- **Status:** **PASSED & VERIFIED LIVE**

---

## 1. Pre-Migration Baseline (Gate 6)
- Gate 6 read-only inspection confirmed a clean, empty `public` schema (`0` user tables, `0` conflicting objects, `0` pre-existing rows) on `PostgreSQL 17.12` before migration execution.

## 2. Migration Execution & Idempotency Verification
Each SQL migration file and its `public.schema_migrations` checksum record ran atomically inside a PostgreSQL transaction (`pgAdapter.transaction`):

| # | Migration File | First Run | Re-Run (Idempotency) | Purpose |
|---|---|---|---|---|
| 1 | `001_initial_schema.sql` | **APPLIED** | `ALREADY_APPLIED` | 26 core multi-tenant tables, exact fixed-point `BIGINT` quantities (`SCALE = 1,000,000`), partial unique indexes (Groups A/B/C & non-empty barcodes), PL/pgSQL immutability triggers (`audit_logs`, `POSTED` `stock_transactions`) |
| 2 | `002_rls_and_workspace_isolation.sql` | **APPLIED** | `ALREADY_APPLIED` | Least-privilege role `smart_inventory_app` (`rolcanlogin=false, rolsuper=false, rolbypassrls=false`), 3 RLS helper functions (`app_current_user_id`, `app_current_workspace_id`, `app_is_active_workspace_member`), 21 `FORCE ROW LEVEL SECURITY` tenant isolation policies |
| 3 | `003_seed_reference_data.sql` | **APPLIED** | `ALREADY_APPLIED` | Idempotent reference seed (`7` standard UOMs + `4` exact rational unit conversions); zero demo user credentials seeded |

- `npm run db:status` confirmed: `totalMigrations: 3`, `appliedCount: 3`, `pendingCount: 0`.

## 3. Post-Migration Live Cloud Catalog Verification
Read-only catalog inspection against live Frankfurt Supabase PostgreSQL 17.12 confirmed:
- **Public Tables:** `26` expected tables (`0` unexpected tables)
- **Columns:** `242` total columns across `26` tables
- **Forced RLS Policies:** `21` active policies bound to `smart_inventory_app`
- **RLS Helper Functions:** `3` (`app_current_user_id`, `app_current_workspace_id`, `app_is_active_workspace_member`)
- **Reference Seed Data:** `7` rows in `units_of_measure`, `4` rows in `unit_conversions`
- **Security Hygiene:** `0` seeded demo user credentials in cloud database; `backend/.env` excluded via `.gitignore:54`

## 4. Dual-Backend Live Cloud Connectivity Verification
With `DB_DRIVER=postgres`, `npm run start:all` boots both Architecture A services sharing a single PostgreSQL pool (`PG_POOL_MAX=5` within Nano limits):
- `GET http://127.0.0.1:4000/api/v1/health` -> `200 OK` (`architectureRole: "USER_BACKEND"`, `dbDriver: "postgres"`, `authAudience: "smart-inventory-user"`)
- `GET http://127.0.0.1:4001/api/v1/health` -> `200 OK` (`architectureRole: "ADMIN_BACKEND"`, `dbDriver: "postgres"`, `authAudience: "smart-inventory-admin"`)
- Android Emulator (`emulator-5554`) confirmed live network round-trip over `10.0.2.2:4000` -> Fastify -> Frankfurt Supabase PostgreSQL 17.12.
