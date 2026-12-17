# Smart Inventory — Final RLS Runtime Security Verification (`SEC-ST-003`)

**Date:** 2026-12-17  
**Branch:** `feature/streamlit-web-admin-migration` (Git history untouched during this verification)  
**Target Finding:** `SEC-ST-003` — Runtime PostgreSQL Row Level Security (RLS) Enforcement Verification Prior to Public Streamlit Deployment  
**Production Database Modifications:** `0` (strictly read-only catalog inspection; zero SQL executed against production, zero credentials printed)  
**Allowed Status Values Used:** `PASS` / `FAIL` / `BLOCKED` / `NOT TESTED`

---

## 1. Executive Verdict

| Verification Dimension | Status | Concise Evidence |
|---|---|---|
| **Live Production Runtime RLS Enforcement (Streamlit — Current Default)** | **FAIL** | Connects as Supabase `postgres` (`rolbypassrls = true`); `DB_USE_APP_ROLE` defaults to `false`; `SET LOCAL ROLE smart_inventory_app` is NOT executed today, so PostgreSQL bypasses all 21 RLS policies (tenant isolation currently relies on application-layer RBAC + `WHERE workspace_id = ?` only). |
| **Live Production Role-Switch Readiness (`SET LOCAL ROLE smart_inventory_app`)** | **BLOCKED** | Live `pg_auth_members` confirmed `postgres` has `admin_option = true`, `inherit_option = false`, **`set_option = false`** (`pg_has_role('postgres', 'smart_inventory_app', 'SET') = false`). Executing `SET LOCAL ROLE smart_inventory_app` fails with SQLSTATE `42501` until Owner runs `proposed_004_grant_app_role.sql`. |
| **Live Production Runtime RLS Enforcement (Node.js Backend)** | **FAIL** | Connects as Supabase `postgres` (`rolbypassrls = true`); `DB_USE_APP_ROLE` is not implemented in `backend/src/config/env.js`; `PostgresDatabaseAdapter.withWorkspaceContext()` is defined in `backend/src/db/databaseAdapter.js:294` but has **0 call sites** across `backend/src/routes/` and `backend/src/services/`. |
| **RLS Policy Design & Coverage (`002_rls_and_workspace_isolation.sql`)** | **PASS** | All `21` tenant tables have `relrowsecurity = true` and `relforcerowsecurity = true` with `21` active policies targeting `smart_inventory_app`. Verified in both live Supabase catalog and isolated PostgreSQL (`4/4` tests in `backend/test/rls_runtime_security.test.js`). |
| **Isolated PostgreSQL Workspace & User Isolation (All 21 Tables)** | **PASS** | Under `smart_inventory_app`, Workspace A cannot read or modify (`INSERT`/`UPDATE`/`DELETE`/move) Workspace B across all 21 tables; User A cannot impersonate User B; missing context denies access; revoked/expired membership denies access. |
| **Isolated PostgreSQL Transaction Context, Rollback & Pool Isolation** | **PASS** | `SET LOCAL ROLE` and `set_config(..., true)` reset completely on `COMMIT` and `ROLLBACK`; pooled connection reuse and Workspace A ↔ B switching leak zero role or tenant context (`backend/test/rls_runtime_security.test.js` + `streamlit_admin/tests/test_rls_runtime_security.py`). |
| **Streamlit `DB_USE_APP_ROLE=true` Operational Readiness (`RLS-DEF-001` Fixed)** | **PASS** | Phase 1/2 discovered and fixed `RLS-DEF-001` (4 pre-workspace bootstrap/discovery calls deadlocking under `smart_inventory_app` when `workspace_id` is `NULL`). All 33 workspace-scoped Streamlit transactions remain fail-closed under `smart_inventory_app` (`33/33` pytest PASS). |
| **Public Streamlit Deployment Gate (with DB-Enforced RLS)** | **BLOCKED** | Blocked pending Owner execution of `docs/final_security/proposed_004_grant_app_role.sql` in Supabase SQL Editor and enabling `DB_USE_APP_ROLE = "true"` in Streamlit Secrets. |

---

## 2. Phase 1 — Read-Only Inspection Answers (Items 1–8)

### 2.1 Actual Connection Role & Effective Runtime Role

Read-only inspection of `streamlit_admin/config/settings.py`, `backend/src/config/env.js`, and live Supabase PostgreSQL 17.12 (`aws-0-eu-central-1.pooler.supabase.com:5432`, `sslmode=require`, `read_only=True`) established:

| Property | Streamlit Web Admin (`streamlit_admin/`) | Node.js Backend (`backend/`) |
|---|---|---|
| **Connection String User** | `postgres.<project-ref>` (Supavisor pooler) | `postgres.<project-ref>` (Supavisor pooler) |
| **Actual PostgreSQL `session_user`** | `postgres` | `postgres` |
| **Actual Role Attributes (`pg_roles`)** | `rolsuper = false`, **`rolbypassrls = true`**, `rolcanlogin = true` | `rolsuper = false`, **`rolbypassrls = true`**, `rolcanlogin = true` |
| **Connects using Supabase `postgres` role?** | **YES** | **YES** |
| **`DB_USE_APP_ROLE` Implemented?** | **YES** (`settings.py:183`, default `False`; `supabase_client.py:271–278`) | **NO** (not present in `env.js` or routes) |
| **`SET LOCAL ROLE smart_inventory_app` Executed Today?** | **NO** (`DB_USE_APP_ROLE` defaults `False`; if enabled before Owner GRANT, fails with SQLSTATE `42501`) | **NO** (`withWorkspaceContext` has 0 runtime callers in `backend/src/`) |
| **Effective Runtime Role Today** | `postgres` (**bypasses RLS**) | `postgres` (**bypasses RLS**) |
| **Effective Runtime Role After Owner GRANT + `DB_USE_APP_ROLE=true`** | `smart_inventory_app` (`rolbypassrls = false`) on all 33 workspace-scoped transactions; `postgres` only on 4 explicit pre-workspace bootstrap calls (`force_app_role=False`) | Still `postgres` until Node.js routes adopt `withWorkspaceContext` + `DB_USE_APP_ROLE` (`RLS-DEF-002`) |

### 2.2 Exact Live PostgreSQL 17 Root Cause for `42501`

Live read-only query of `pg_auth_members` and `pg_has_role(...)` on Supabase PostgreSQL 17.12 revealed the exact PostgreSQL 16/17 mechanism:

```text
IDENTITY:        {'cur_user': 'postgres', 'sess_user': 'postgres'}
PG_HAS_ROLE:     {'has_member': True, 'has_usage': False, 'has_set': False}
PG_AUTH_MEMBERS: [{'role': 'smart_inventory_app', 'member': 'postgres',
                   'grantor': 'supabase_admin',
                   'admin_option': True, 'inherit_option': False, 'set_option': False}]
SET LOCAL ROLE:  SQLSTATE 42501 (permission denied to set role "smart_inventory_app")
```

- When migration `002_rls_and_workspace_isolation.sql` executed `CREATE ROLE smart_inventory_app NOLOGIN;` under Supabase's non-superuser `postgres` role (`CREATEROLE`), PostgreSQL 17 granted `postgres` `ADMIN OPTION` (`admin_option = true`) with **`inherit_option = false` and `set_option = false`**.
- Therefore, `pg_has_role('postgres', 'smart_inventory_app', 'MEMBER')` is `True`, **but `pg_has_role('postgres', 'smart_inventory_app', 'SET')` is `False`**, which is why `SET LOCAL ROLE smart_inventory_app` fails with SQLSTATE `42501`.
- Because `admin_option = true`, the project owner running as `postgres` in Supabase SQL Editor is authorized to execute `GRANT smart_inventory_app TO postgres WITH INHERIT FALSE, SET TRUE;`.

### 2.3 Placement of `proposed_004_grant_app_role.sql`

- `backend/supabase/migrations/` contains ONLY `001_initial_schema.sql`, `002_rls_and_workspace_isolation.sql`, and `003_seed_reference_data.sql`.
- `proposed_004_grant_app_role.sql` is intentionally stored at **`docs/final_security/proposed_004_grant_app_role.sql`** (NOT inside `backend/supabase/migrations/`) so `migrationRunner.js` / `AUTO_MIGRATE` can NEVER auto-apply role privilege grants without explicit Owner approval.

### 2.4 Transaction Context Lifecycle & Pooled Connection Safety

- **Streamlit (`streamlit_admin/services/supabase_client.py`):**
  - Uses `psycopg` with `autocommit=False` and an internal LIFO connection pool (`DatabaseClient._pool`).
  - Inside every `transaction(...)`: optionally runs `SET LOCAL ROLE smart_inventory_app`, then sets `set_config('app.current_workspace_id', ..., true)` and `set_config('app.current_user_id', ..., true)` with `is_local = true`.
  - Context survives the complete multi-statement query workflow inside the `with self.db.transaction(...) as tx:` block (single transaction on one checked-out connection).
  - On exit: `read_only=True` calls `conn.rollback()`; write transactions call `conn.commit()`; any exception calls `conn.rollback()`; `_release_connection()` calls an extra defensive `conn.rollback()`, resets `conn.read_only = False`, and closes/evicts broken non-`DomainError` connections rather than returning them to the pool.
  - Because `SET LOCAL ROLE` and `set_config(..., true)` are strictly transaction-local in PostgreSQL, pooled connections carry **zero** residual role, workspace, or user context between checkouts.
- **Node.js Backend (`backend/src/db/databaseAdapter.js`):**
  - `PostgresDatabaseAdapter.withWorkspaceContext` properly checks out a dedicated `pg.Pool` client, runs `BEGIN`, `SET LOCAL ROLE smart_inventory_app`, `set_config(..., true)`, `COMMIT`/`ROLLBACK`, and `client.release()`.
  - However, **zero** production routes in `backend/src/routes/` call `withWorkspaceContext` today (`RLS-DEF-002`).

### 2.5 Coverage of All 21 RLS Policies

Live Supabase `pg_class` & `pg_policies` inspection verified `26` total `public` tables:
- **`21` RLS-Enabled & Forced Tables (`relrowsecurity = true`, `relforcerowsecurity = true`), `21` Policies (100% targeting `TO smart_inventory_app`):**
  - `19` workspace-scoped tables (`workspace_isolation_policy`): `audit_logs`, `categories`, `custom_roles`, `inventory_balances`, `inventory_reservations`, `notifications`, `physical_batches`, `product_packaging_configurations`, `products`, `stock_transactions`, `stock_transfers`, `storage_locations`, `sync_cursors`, `sync_idempotency_keys`, `transaction_reversals`, `transaction_unit_snapshots`, `uploaded_files`, `warehouses`, `workspace_memberships`.
  - `1` workspaces table (`workspaces_member_access`): `workspaces`.
  - `1` self-scoped table (`notification_reads_self_policy`): `notification_reads`.
- **`5` Non-RLS Global/Auth Tables (expected by design):** `schema_migrations`, `units_of_measure`, `unit_conversions`, `users`, `refresh_tokens`.
- **Policy Applicability:** All 21 policies apply to **`smart_inventory_app`**, and **0 policies apply to `postgres`** (which also has `rolbypassrls = true`). Therefore, RLS applies **only** when the effective runtime role is switched to `smart_inventory_app`.

---

## 3. Phase 2 — Isolated PostgreSQL Security Test Results

Executed against an isolated PostgreSQL engine (`@electric-sql/pglite` in `backend/test/rls_runtime_security.test.js`) with migrations `001`–`003` applied and rows populated across **all 21 RLS tables** for two isolated tenants (`ws_a`/`u_a` + second owner `u_a2` + revoked member `u_revoked`; `ws_b`/`u_b`), plus Python `DatabaseClient` pooling/role-switching regression tests (`streamlit_admin/tests/test_rls_runtime_security.py`).

| Test Scenario | Status | Verified Result & Evidence |
|---|---|---|
| **Workspace A cannot read Workspace B records** | **PASS** | Under `smart_inventory_app`, `u_a` scoped to `ws_a` queried all 19 workspace-scoped tables + `workspaces` + `notification_reads`: returned `ws_a`/`u_a` rows ONLY and `0` rows from `ws_b`. |
| **Workspace A cannot modify Workspace B records** | **PASS** | Cross-workspace `INSERT` rejected (`42501 RLS_POLICY_DENIED`); cross-workspace `UPDATE` and `DELETE` affected `0` rows (Beta row untouched); `UPDATE categories SET workspace_id = 'ws_b'` rejected (`42501 RLS_POLICY_DENIED`). |
| **User A cannot impersonate User B** | **PASS** | Setting `workspaceId = 'ws_b'` with `userId = 'u_a'` returned `0` rows from `categories`/`products` (failed `app_is_active_workspace_member`); inserting `notification_reads` for `u_b` rejected (`42501`); inserting `workspaces` with `created_by_user_id = 'u_b'` rejected (`42501`). |
| **Missing RLS context denies access** | **PASS** | Tested all 3 incomplete contexts (`ws=NULL, uid=NULL`; `ws='ws_a', uid=NULL`; `ws=NULL, uid='u_a'`): `0` rows returned across all 19 workspace-scoped tables; all `INSERT` attempts rejected (`42501`). |
| **Expired / revoked membership denies access** | **PASS** | `u_revoked` (`workspace_memberships.status = 'REVOKED'`) with valid `workspaceId='ws_a'` and `userId='u_revoked'` received `0` rows across all 20 tenant/workspace tables and `42501` on write attempts. |
| **Switching pooled connections does not leak context** | **PASS** | Sequential transactions on the exact same pooled connection reset `current_user` back to parent role and `app_current_workspace_id()` / `app_current_user_id()` to `NULL` immediately upon `COMMIT`; `DatabaseClient` (`pool_size=1`) verified zero state leakage and broken-connection eviction. |
| **Switching workspaces does not leak previous workspace context** | **PASS** | Switching `ws_a (u_a)` → `ws_b (u_b)` → no-context on the same pooled connection returned exclusively `cat_a`, then exclusively `cat_b`, then `0` rows. |
| **Transaction rollback does not leave stale context** | **PASS** | Mid-transaction exception rollback after `SET LOCAL ROLE smart_inventory_app` + `set_config('ws_a', 'u_a', true)` cleanly cleared role, GUCs, and uncommitted rows; subsequent no-context checkout saw `0` rows. |
| **Supabase `BYPASSRLS` & PG17 `SET FALSE` → `WITH INHERIT FALSE, SET TRUE` Simulation** | **PASS** | Simulated `sim_supabase_postgres` (`NOSUPERUSER CREATEROLE BYPASSRLS`, `ADMIN TRUE, INHERIT FALSE, SET FALSE`): reproduced both cross-workspace RLS bypass without `SET LOCAL ROLE` AND `42501` error on `SET LOCAL ROLE`, then proved `GRANT smart_inventory_app TO sim_supabase_postgres WITH INHERIT FALSE, SET TRUE` enables `SET LOCAL ROLE smart_inventory_app` (`has_usage=false, has_set=true`) and enforces strict tenant isolation. |

### 3.1 Confirmed Defects Discovered & Remediated in Phase 2

| Defect ID | Severity | Component | Finding & Resolution | Regression Test | Status |
|---|---|---|---|---|---|
| **`RLS-DEF-001`** | **High** | `streamlit_admin/services/auth_service.py`, `streamlit_admin/services/admin_service.py` | Enabling `DB_USE_APP_ROLE=true` broke `authenticate_admin`, `verify_live_session`, `list_user_admin_workspaces` (returned `0` workspaces under `smart_inventory_app` because `app.current_workspace_id` is `NULL` pre-login) and `create_workspace` (initial `OWNER` membership `INSERT` failed with `42501`). **Fixed** by explicitly passing `force_app_role=False` ONLY on those 4 pre-workspace/bootstrap transactions while keeping all 33 workspace-scoped transactions strictly under `smart_inventory_app`. | `test_rls_def_001_bootstrap_vs_workspace_scoped_app_role_contract` + `backend/test/rls_runtime_security.test.js` | **PASS** (Fixed & Verified) |
| **`RLS-DEF-002`** | **High** | `backend/src/config/env.js`, `backend/src/routes/*` | Node.js User/Admin Backends do not implement `DB_USE_APP_ROLE` and never call `withWorkspaceContext` during HTTP requests; tenant isolation in Node.js is application-layer only (`WHERE workspace_id = ?` + RBAC middleware). Preserved existing Node.js route architecture without unrequested large refactor; tracked as remaining risk. | `backend/test/rls_runtime_security.test.js` (verifies `withWorkspaceContext` itself works) | **FAIL** (Open Architectural Gap) |
| **`RLS-DEF-003`** | **Medium** | `backend/supabase/migrations/002_rls_and_workspace_isolation.sql` (`workspaces_member_access`) | Policy `FOR ALL ... WITH CHECK (created_by_user_id = app_current_user_id())` blocks a **second promoted `OWNER`** (`user_id != created_by_user_id`) from running `UPDATE workspaces SET status = ...` under `smart_inventory_app` (`42501`). Original workspace creator succeeds. Documented for future Owner-approved migration (splitting `FOR INSERT` vs `FOR UPDATE` policies); production RLS policies were NOT modified. | Reproduced in `backend/test/rls_runtime_security.test.js` | **BLOCKED** (Requires Owner Schema Approval) |

### 3.2 Full Automated Regression Suite Results After Fixes

- **Python Streamlit (`python -m compileall -q streamlit_admin; python -m pytest streamlit_admin/tests -v`):** **`33 / 33` PASS** (`10.79s`, includes 4 new tests in `streamlit_admin/tests/test_rls_runtime_security.py`).
- **Node.js Backend (`backend/: npm.cmd test`):** **`39 / 39` PASS** (`9.62s`, includes 4 new isolated PostgreSQL tests in `backend/test/rls_runtime_security.test.js`).

---

## 4. Security Implications of `proposed_004_grant_app_role.sql` & Owner Verification Steps

### 4.1 Exact SQL Proposed (`docs/final_security/proposed_004_grant_app_role.sql`)

```sql
GRANT smart_inventory_app TO postgres WITH INHERIT FALSE, SET TRUE;
```

### 4.2 Security Implications Analysis

- **Does this grant widen privileges?** **NO.** `postgres` already holds `BYPASSRLS`, full schema ownership, and `ADMIN OPTION` over `smart_inventory_app`.
- **Why `WITH INHERIT FALSE, SET TRUE`?**
  - `SET TRUE` permits `postgres` to **step DOWN** per transaction via `SET LOCAL ROLE smart_inventory_app` into the non-`BYPASSRLS` least-privilege role where all 21 forced RLS policies are strictly evaluated by PostgreSQL.
  - `INHERIT FALSE` ensures zero implicit privilege inheritance when `SET LOCAL ROLE` is not invoked.
- **No Breaking Schema Changes:** Does not alter tables, columns, triggers, data, or existing RLS policies. Reversing it is a single command (`REVOKE SET OPTION FOR smart_inventory_app FROM postgres;` or setting `DB_USE_APP_ROLE = "false"`).
- **Important Interaction with `RLS-DEF-003`:** After enabling `DB_USE_APP_ROLE = "true"`, the original workspace creator (`created_by_user_id`) can archive/reactivate workspaces normally, whereas a second promoted `OWNER` cannot run `UPDATE workspaces` until a future Owner-approved policy splits `workspaces_member_access` into separate `INSERT` and `UPDATE` policies.

### 4.3 Remaining Risks

1. **Live Production RLS Currently Bypassed (`SEC-ST-003` — High):** Until the Owner executes `proposed_004_grant_app_role.sql` and sets `DB_USE_APP_ROLE = "true"`, Streamlit connects as `postgres` (`rolbypassrls = true`) and relies solely on application-layer RBAC + `SEC-ST-002` BOLA guards.
2. **Node.js Backend Application-Layer Only (`RLS-DEF-002` — High):** Even after the Owner runs `proposed_004_grant_app_role.sql`, Node.js Backend routes do not yet wrap requests in `withWorkspaceContext(..., { asAppRole: true })`.
3. **Second-OWNER Workspace Lifecycle Update under RLS (`RLS-DEF-003` — Medium):** `workspaces_member_access` `WITH CHECK (created_by_user_id = app_current_user_id())` rejects `UPDATE workspaces` from non-creator `OWNER`s once `DB_USE_APP_ROLE = "true"` is active.
4. **Minor Function Hardening Note (Low):** `app_is_active_workspace_member(TEXT)` (`SECURITY DEFINER`) does not include `SET search_path = public` or check `users.is_active = 1` (currently mitigated by application-layer `resolve_actor` and `REVOKE ALL FROM PUBLIC`, recommended in a future Owner-approved hardening migration).
5. **Global Non-RLS Tables (`users`, `refresh_tokens`):** Protected by application-layer controls rather than RLS because authentication must look up users before a workspace context exists.

---

## 5. Owner Approval Requirement & Exact Recommended Next Actions

**Owner Approval Required?** **YES** — Required before executing `docs/final_security/proposed_004_grant_app_role.sql` on production Supabase PostgreSQL 17.12 and before proceeding with public Streamlit Community Cloud deployment.

### Exact Recommended Next Action Sequence

1. **Review & Commit Local `RLS-DEF-001` Fix + Regression Tests (Owner / Git Action):**
   - Review the uncommitted changes on `feature/streamlit-web-admin-migration` (`auth_service.py`, `admin_service.py`, `proposed_004_grant_app_role.sql`, `backend/test/rls_runtime_security.test.js`, `streamlit_admin/tests/test_rls_runtime_security.py`, and this report), commit cleanly, and push `feature/streamlit-web-admin-migration` to GitHub.
2. **Execute Approved Role-Switch Grant in Supabase Dashboard → SQL Editor:**
   - Run `docs/final_security/proposed_004_grant_app_role.sql`:
     ```sql
     GRANT smart_inventory_app TO postgres WITH INHERIT FALSE, SET TRUE;
     ```
3. **Verify Live Production Role Switching (Read-Only Rolled-Back Transaction in SQL Editor):**
   ```sql
   BEGIN;
   SELECT pg_has_role('postgres', 'smart_inventory_app', 'SET') AS has_set_option;
   SET LOCAL ROLE smart_inventory_app;
   SELECT current_user, session_user, current_setting('app.current_workspace_id', true);
   -- Must return 0 rows with NULL workspace context:
   SELECT count(*) AS leaked_rows_without_context FROM products;
   ROLLBACK;
   ```
   Confirm: `has_set_option = true`, `current_user = 'smart_inventory_app'`, `session_user = 'postgres'`, `leaked_rows_without_context = 0`.
4. **Enable `DB_USE_APP_ROLE = "true"` and Deploy Streamlit Community Cloud:**
   - In Streamlit Community Cloud Secrets, set `DATABASE_URL`, `SUPABASE_DB_SSL = "require"`, and `DB_USE_APP_ROLE = "true"`.
   - Deploy `streamlit_admin/app.py` from `feature/streamlit-web-admin-migration` and verify authorized `OWNER`/`ADMIN`/`MANAGER` login, workspace switching, and `STAFF`/`GUEST` rejection live over HTTPS.
5. **Follow-Up Hardening (Post-Deployment / Next Iteration):**
   - Schedule Owner-approved migration for `RLS-DEF-003` (`workspaces_member_access` `INSERT` vs `UPDATE` policy split + `SET search_path = public` on `app_is_active_workspace_member`).
   - Adopt `withWorkspaceContext(..., { asAppRole: env.dbUseAppRole })` across Node.js Backend routes (`RLS-DEF-002`) so both mobile API and Streamlit Web Admin enforce PostgreSQL RLS uniformly.
