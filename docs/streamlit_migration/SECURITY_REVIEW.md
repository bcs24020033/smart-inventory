# Smart Inventory — Streamlit Web Admin Security Review

---

## 1. Threat Model & Key Security Controls

| Control Area | Implementation in `streamlit_admin/` | Verification Status |
|---|---|---|
| **Admin Portal Gate** | `auth_service.py#authenticate_admin` rejects `GUEST` (`usr_guest_demo`), disabled users (`is_active = 0`), and `STAFF` / standard users without `OWNER`/`ADMIN`/`MANAGER` (or custom `audit:read`/`member:manage`/`workspace:manage`) membership | Verified by `pytest` + `AppTest` UI tests |
| **Password Cryptography** | `utils/crypto.py` uses `hashlib.scrypt` (`N=16384, r=8, p=1, dklen=64`) with constant-time `hmac.compare_digest` — verified byte-for-byte compatible with Node.js `backend/src/security/crypto.js` | Verified by bidirectional Node <-> Python test |
| **Brute-Force Protection** | `auth/rbac.py#LoginRateLimiter` enforces thread-safe sliding-window throttling (8 failed attempts / 300s per email) | Verified by `pytest` |
| **Per-Session Isolation** | All authenticated sessions (`AdminSession`) and optional Supabase Auth SDK clients live exclusively in `st.session_state` (`auth/session.py`). `@st.cache_resource` caches **only** the stateless DB pool (zero user identity). | Verified by multi-session isolation test |
| **Session Idle Timeout** | `auth/session.py#get_session` expires inactive sessions after `SESSION_IDLE_TIMEOUT_MINUTES` (default 60 min) and clears state | Verified by `pytest` |
| **Authoritative Per-Request RBAC** | Every service method re-fetches `users` + active `workspace_memberships` + `custom_roles` inside the DB transaction (`resolve_actor`) instead of trusting UI navigation state | Verified by `pytest` |
| **Segregation of Duties (`RBAC-02`)** | `inventory_service.py#review_disposal` blocks `created_by_user_id == actor.user_id` | Verified by `pytest` |
| **Privilege Escalation Prevention (`RBAC-01`, `OPEN-WS-08`)** | Only `OWNER` may change workspace status, create custom roles, or assign/modify `OWNER` memberships; sole active `OWNER` cannot be demoted or revoked | Verified by `pytest` |
| **Cross-Workspace Isolation & RLS** | Every query filters explicitly by `workspace_id` AND sets transaction-local `set_config('app.current_workspace_id', ..., true)` + `set_config('app.current_user_id', ..., true)` | Verified on live Supabase PG 17.12 |
| **TLS Transport** | `psycopg` enforces `sslmode=require` (configurable to `verify-full`) for remote Supabase hosts | Verified on live Supabase PG 17.12 |
| **Spreadsheet Formula Injection** | `utils/csv_export.py` prefixes cells starting with `=`, `+`, `-`, `@`, `\t`, `\r` with `'` | Verified by `pytest` |
| **Secret Hygiene** | `config/settings.py` reads `st.secrets` -> env -> local `.env` without logging secrets; explicitly ignores `SUPABASE_SERVICE_ROLE_KEY`; `.gitignore` excludes `.streamlit/secrets.toml` and `streamlit_admin/.env` | Verified via `git status` & code audit |
| **Streamlit Hardening** | `.streamlit/config.toml` sets `enableXsrfProtection = true`, `showErrorDetails = "none"`, `showSidebarNavigation = false`, `gatherUsageStats = false` | Verified |

---

## 2. Live Supabase PostgreSQL RLS Role Observation & Hardening Option

During read-only inspection of the live Supabase PostgreSQL 17.12 database, we verified:
- **26 tables** and **21 RLS policies** are active in `public`.
- `app_current_workspace_id()`, `app_current_user_id()`, and `app_is_active_workspace_member(workspace_id)` work cleanly with transaction-local `set_config(..., true)`.
- Current `pg_roles` attributes on live Supabase:
  - `postgres`: `rolsuper = false`, `rolbypassrls = true` (Supabase managed default; lacks membership in `smart_inventory_app`, so `SET LOCAL ROLE smart_inventory_app` returns `42501 permission denied` until granted).
  - `smart_inventory_app`: `rolsuper = false`, `rolbypassrls = false` (least-privilege role subject to all 21 forced RLS policies).

**Current Defense-in-Depth Posture:**
- Every query in `streamlit_admin/services/` enforces `resolve_actor` + explicit `WHERE workspace_id = ?` + transaction-local `set_config('app.current_workspace_id', ..., true)` + `set_config('app.current_user_id', ..., true)`.
- **Optional Zero-Code Hardening for Production Deployment:** In the Supabase SQL Editor, the project owner can optionally run:
  ```sql
  GRANT smart_inventory_app TO postgres;
  ```
  and set `DB_USE_APP_ROLE = "true"` in Streamlit Community Cloud Secrets. Once enabled, `DatabaseClient.transaction()` automatically issues `SET LOCAL ROLE smart_inventory_app` on every workspace transaction, engaging database-level forced RLS even on pooled `postgres` connections.
