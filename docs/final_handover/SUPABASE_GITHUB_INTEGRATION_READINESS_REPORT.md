# Smart Inventory — GitHub Publication & Supabase Integration Readiness Report

**Date:** 2026-12-16  
**Target GitHub Repo:** `https://github.com/bcs24020033/smart-inventory`  
**Target Supabase Project:** `Smart Inventory` (Status: `Healthy`, Plan: `Free`, Compute: `Nano`, Region: `Central EU (Frankfurt / eu-central-1)`, GitHub: `No repository connected`, Last Migration: `No migrations`)  
**Safety Compliance:** Existing GitHub repository was **NOT** overwritten; Supabase project was **NOT** deleted or recreated; **NO** cloud migration was executed; **ZERO** secrets, passwords, or API keys were exposed.

---

## 1. GitHub Publication Status (`ALREADY PUBLISHED & VERIFIED — NO OVERWRITE PERFORMED`)

Per safety rule #3 (*stop and report if repository already exists; do not overwrite*), live verification confirmed `bcs24020033/smart-inventory` **already exists** from our completed **Option B (Clean Snapshot)** publication and was left strictly untouched:

| Check | Live Verified Evidence |
|---|---|
| **GitHub Authentication** | Active account `bcs24020033` (`gh v2.106.1`, scopes: `gist`, `read:org`, `repo`, `workflow`) |
| **Repository Permissions** | `admin: true`, `maintain: true`, `push: true`, `pull: true`, `triage: true` |
| **Repository URL** | `https://github.com/bcs24020033/smart-inventory` (`HTTP 200` unauthenticated) |
| **Visibility & Default Branch** | `PUBLIC` (`private: false`), `default_branch: "main"` |
| **Remote Branch & Commit SHA** | Single branch `main` at `24e7124ce70360dc9f6751541eed53e6c330d0b4` (`358` files, `0` tags, `0` secrets/caches, `0` local workstation paths) |
| **Preserved Local History** | All local branches (`master`, `feat/mad-assignment-compliance`, `feat/cloud-supabase-drift-gate1-5`, `backup/pre-remediation-74ed22b`, `main`) and all `5` tags remain intact |

---

## 2. Supabase GitHub Integration Status (`NOT CONNECTED — PRE-CONNECTION COMPATIBILITY FINDINGS`)

Official Supabase documentation (2026) confirms the following requirements for connecting `bcs24020033/smart-inventory`:

1. **Free Plan Support:** Native **Supabase GitHub Integration (`Deploy to production`) IS supported on the Free Plan**. Only **Branching** (automatic preview databases for PRs / staging branches) requires the Pro Plan.
2. **Official Dashboard Connection Flow:**
   - Open Supabase Dashboard -> **Project Settings -> Integrations -> GitHub**.
   - Authorize the **Supabase GitHub App** for `bcs24020033/smart-inventory`.
   - Set **Production branch** = `main`.
   - Set **Working directory** = `backend` (the parent directory containing `supabase/migrations/`).
   - Toggle **Deploy to production** ON only if using Supabase's native CLI/GitHub migrator (see compatibility findings below).
3. **Three Critical Repository Compatibility Findings Before Connecting Auto-Deploy:**
   - **Finding A — Migration Filename Format (`001_` vs `YYYYMMDDHHmmss_`):** Current migration files are `backend/supabase/migrations/001_initial_schema.sql`, `002_rls_and_workspace_isolation.sql`, and `003_seed_reference_data.sql`. While `npm run db:migrate` handles `001`–`003` natively, official **Supabase CLI / GitHub Integration** requires 14-digit UTC timestamps (`<YYYYMMDDHHmmss>_<name>.sql`) and skips or errors on short numeric prefixes like `001_`.
   - **Finding B — Missing `backend/supabase/config.toml`:** Neither `supabase/config.toml` nor `backend/supabase/config.toml` currently exists (`HAS_SUPABASE_CONFIG_TOML=False`, `HAS_BACKEND_SUPABASE_CONFIG_TOML=False`). Native GitHub Integration reads `config.toml` inside the configured Working directory (`backend/supabase/config.toml`).
   - **Finding C — Dual Migration History Tables (Avoid Running Both!):** Supabase GitHub Integration / CLI tracks versions in `supabase_migrations.schema_migrations`, whereas `backend/src/db/migrationRunner.js` (`npm run db:migrate`) tracks checksums in `public.schema_migrations`. Choose **one** canonical deployment engine (Path A or Path B below) so the same SQL files are never applied twice by competing runners.

---

## 3. Database Deployment Readiness & Frankfurt vs. Singapore Region Analysis

### Local Environment & Tooling Check
| Component | Observed State | Readiness |
|---|---|---|
| **Supabase CLI (`supabase`)** | `NOT_INSTALLED` on host | Optional (not required for Path A `npm run db:migrate`; installable via Scoop/npm `npx supabase` if choosing Path B) |
| **Backend `.env` (`backend/.env`)** | `False` (not yet created locally) | `BLOCKED` pending Owner pasting Frankfurt Supavisor Session Pooler URI |
| **Shell `DATABASE_URL` / `SUPABASE_DB_URL`** | `False` (unset) | `BLOCKED` pending Owner credentials |
| **PostgreSQL SQL Migrations (`001`–`003`)** | Present (`21.6 KB`, `4.4 KB`, `1.3 KB`), verified offline on real PG17 (`34/34` backend tests + `7/7` harness self-test PASS) | `VERIFIED` (for Path A `npm run db:migrate`); needs 14-digit rename + `config.toml` if using Path B native GitHub Auto-Deploy |
| **Cloud Migration Executed?** | **NO** (strictly held per Rule 9) | Ready once Owner selects Path A or Path B and provides `backend/.env` |

### Region Comparison: Central EU (Frankfurt `eu-central-1`) vs. Southeast Asia (Singapore `ap-southeast-1`)

| Factor | Central EU (Frankfurt — Current Healthy Project) | Southeast Asia (Singapore `ap-southeast-1`) |
|---|---|---|
| **Status & Action Needed** | **Already provisioned & Healthy (KEEP — do not delete/recreate)** | Would require creating a separate project (Free Plan allows max 2 active projects) |
| **Estimated Network RTT from Malaysia / APAC (`+08:00`)** | ~`160–220 ms` per query round-trip (+ Supavisor proxy hop) | ~`10–30 ms` per query round-trip (+ Supavisor proxy hop) |
| **Impact on Flutter Mobile UX** | **Minimal** — Flutter uses offline-first **Drift v2 SQLite** (`< 5 ms` local UI reads/writes) with asynchronous background `/sync/pull` and outbox flush | Slightly faster sync flush (`~0.15s` faster per batch) |
| **Impact on Fastify Backend & Web Admin** | ~`200–450 ms` API responses; well within `PG_STATEMENT_TIMEOUT_MS=15000` and fully responsive for academic demo & pilot | Lower interactive latency (~`40–100 ms`) for heavy APAC multi-user production traffic |
| **Supavisor Endpoint Format** | Copy exact host from Supabase **Connect** dialog (`aws-<INDEX>-eu-central-1.pooler.supabase.com:5432`) — do **not** hardcode `aws-0` because regions can span multiple Supavisor clusters | `aws-<INDEX>-ap-southeast-1.pooler.supabase.com:5432` |
| **Data Residency** | Strict EU (Germany) residency (GDPR-aligned) | APAC / Singapore residency |
| **Recommendation** | **Keep Frankfurt (`eu-central-1`) for this MAD submission & demo.** Do **not** delete/recreate the project. | Consider only if later scaling into an APAC production rollout. |

---

## 4. Recommended Next Steps (Owner Choice: Path A vs. Path B)

### Path A — Fastify Native Migration & Verification (Recommended Fastest Path, Zero Repo Changes)
1. In Supabase Dashboard (**Smart Inventory** -> **Connect** -> **Session pooler `:5432`**), copy the exact Frankfurt Session Pooler URI (IPv4-compatible, supports prepared statements, DDL, `SET LOCAL ROLE`, and `pg_dump`).
2. Copy `backend/.env.example` -> `backend/.env` (git-ignored) and set:
   - `DB_DRIVER=postgres`
   - `DATABASE_URL=<exact-frankfurt-session-pooler-5432-uri>`
   - `SUPABASE_DB_SSL=require` (or `verify-full` + `SUPABASE_CA_CERT_PATH` after downloading `prod-supabase.cer`)
   - `PG_POOL_MAX=5` (so User `:4000` + Admin `:4001` = `10 <= 15` Nano Supavisor default pool size)
   - Distinct 64-hex `USER_JWT_SECRET` and `ADMIN_JWT_SECRET`.
3. Once confirmed, authorize and execute:
   ```powershell
   cd backend
   npm run db:migrate
   npm run db:status
   npm run verify:supabase
   ```
4. *(Optional)* Connect `bcs24020033/smart-inventory` in Supabase Dashboard -> **Project Settings -> Integrations -> GitHub** with **Deploy to production = OFF** (for dashboard visibility only, avoiding dual migration runners).

### Path B — Native Supabase GitHub Auto-Deploy Integration (Free Plan)
Choose this only if you want pushes to `origin/main` to trigger automatic Supabase-managed deployments:
1. Approve updating the repo (`main`) to:
   - Add minimal `backend/supabase/config.toml` (generated via `npx supabase init` inside `backend/`).
   - Rename `backend/supabase/migrations/001`–`003_*.sql` to 14-digit UTC timestamps (`20261216000001_initial_schema.sql`, `20261216000002_rls_and_workspace_isolation.sql`, `20261216000003_seed_reference_data.sql`) and update `backend/test/postgres_supabase_db.test.js` + `verify_supabase_cloud.mjs` assertions accordingly.
2. Push that clean fast-forward commit to `origin/main`.
3. In Supabase Dashboard -> **Project Settings -> Integrations -> GitHub**, connect `bcs24020033/smart-inventory` with **Production branch = `main`**, **Working directory = `backend`**, and **Deploy to production = ON**.
4. Configure `backend/.env` with your Frankfurt Session Pooler `:5432` URI and run `node backend/scripts/verify_supabase_cloud.mjs --read-only` (and full `verify:supabase` with migrations handled exclusively by Supabase).

---

## 5. Remaining Blockers

1. **Missing Local `backend/.env` / Frankfurt `DATABASE_URL`:** Required before running live cloud migration or `npm run verify:supabase`. (Never paste passwords into tracked files or chat logs; write directly into local git-ignored `backend/.env`.)
2. **Owner Decision on Migration Path (Path A vs. Path B):** Required before running any cloud migration or enabling Supabase GitHub **Deploy to production** (especially because Path B requires 14-digit timestamp filenames + `backend/supabase/config.toml`).
3. **Supabase Dashboard OAuth Click (If Connecting GitHub App):** Installing/authorizing the Supabase GitHub App in **Project Settings -> Integrations -> GitHub** must be completed by the Owner in the browser.
