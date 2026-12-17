# Smart Inventory — Final Read-Only Security Audit Report

**Audit Scope:** Full-stack security audit covering Python Streamlit Web Admin (`streamlit_admin/`), Node.js Fastify User/Admin Backends (`backend/`), Flutter Android Application (`lib/`, `android/`), Supabase PostgreSQL 17.12 schema & Row Level Security (`backend/supabase/migrations/`), dependency hygiene, secrets & Git history, and deployment configuration.  
**Audit Mode:** Strictly **READ-ONLY** (zero source code, database schema, dependency, configuration, or Git modifications performed during this audit).  
**Audited Branch & Baseline Commit:** `feature/streamlit-web-admin-migration` @ `bfd4671` (base `main`: `7b19f77f5b2645188f8b74a2c4a62df7c93c9c55`).

---

## 1. Executive Summary

The Smart Inventory codebase demonstrates strong foundational engineering: parameterized SQL everywhere (zero dynamic SQL string interpolation of user values), `scrypt` password hashing with constant-time comparison (`hmac.compare_digest` / `crypto.timingSafeEqual`), JWT audience isolation between user and admin realms, per-session Streamlit `st.session_state` isolation (stateless `@st.cache_resource`), strict upload magic-byte verification, `allowBackup="false"` and release cleartext blocking on Android, zero vulnerable runtime npm dependencies (`0` vulnerabilities in `backend` and `web_admin`), and zero real secrets committed anywhere in Git history.

This read-only audit identified **7 concrete, verified security findings** (`0` Critical, `3` High, `3` Medium, `1` Low/Informational) requiring targeted remediation in Phase 2 (code fixes) and one owner-approved database grant proposal (`SEC-ST-003`).

| Severity | Count | Finding IDs |
|---|---|---|
| Critical | 0 | — |
| High | 3 | `SEC-ST-001`, `SEC-ST-002`, `SEC-ST-003` |
| Medium | 3 | `SEC-ST-004`, `SEC-ST-005`, `SEC-ST-006` |
| Low / Informational | 1 | `SEC-ST-007` |

---

## 2. Detailed Verified Findings

### `SEC-ST-001` — Stored XSS via Unescaped `unsafe_allow_html=True` in Streamlit Sidebar
- **Severity:** **HIGH**
- **Location:** `streamlit_admin/app.py` lines 153–158
- **Evidence:**
  ```python
  st.markdown(
      f"**{session.display_name}**  \n"
      f"`{session.email}`  \n"
      f"{status_badge_html(session.active_role)}",
      unsafe_allow_html=True,
  )
  ```
  While `components/ui.py` properly calls `html.escape(...)` on all dynamic arguments (`render_page_header`, `render_kpi_card`, `status_badge_html`), `app.py` interpolates `session.display_name` and `session.email` directly into HTML-enabled Markdown without escaping.
- **Risk:** A crafted display name (for example, registered through the mobile/backend registration endpoint containing `<img src=x onerror=...>` or `<script>` tags) can inject arbitrary HTML/JavaScript into an administrator's browser session.
- **Recommended Fix:** Escape `session.display_name` and `session.email` via `html.escape(...)` (or render user identity using standard Streamlit text elements without `unsafe_allow_html=True` and render only the escaped role badge HTML separately). Add an automated regression test verifying HTML payloads are escaped.

---

### `SEC-ST-002` — Cross-Workspace Foreign-Key / BOLA Reference Bypass in Streamlit Write Services
- **Severity:** **HIGH**
- **Locations:**
  1. `streamlit_admin/services/catalog_service.py` line 556 (`update_product`): assigns `new_cat = category_id or existing["category_id"]` without verifying `SELECT id FROM categories WHERE id = ? AND workspace_id = ?`.
  2. `streamlit_admin/services/admin_service.py` line 365 (`update_member`): updates `custom_role_id` without verifying `SELECT id FROM custom_roles WHERE id = ? AND workspace_id = ?` (whereas `invite_or_add_member` at lines 231–237 does validate workspace ownership).
  3. `streamlit_admin/services/inventory_service.py` lines 776–825 (`create_reservation`): does not verify that `location_id` and `product_id` exist in and belong to `workspace_id`, does not validate fractional policy on the product, and when `physical_batch_id` is supplied, does not reject a missing/cross-workspace batch or a batch belonging to a different `product_id`.
  4. `streamlit_admin/services/inventory_service.py` lines 955–985 (`create_transfer`): does not verify that `source_location_id` and `destination_location_id` belong to `workspace_id` (and are active), and when `physical_batch_id` is supplied, does not reject a missing/cross-workspace batch or a batch belonging to a different `product_id`.
- **Risk:** If database-level RLS is bypassed (see `SEC-ST-003`) or a crafted service/UI call supplies a foreign ID from another tenant workspace, records could be linked across workspace boundaries (Broken Object Level Authorization / tenant boundary leakage).
- **Recommended Fix:** Explicitly validate `workspace_id` ownership (and active status / product-batch binding) for `category_id`, `custom_role_id`, `location_id`, `source_location_id`, `destination_location_id`, `product_id`, and `physical_batch_id` inside every write transaction. Add cross-workspace negative regression tests.

---

### `SEC-ST-003` — Live Supabase `postgres` Role Bypasses RLS (`rolbypassrls = true`) and Lacks `GRANT smart_inventory_app TO postgres`
- **Severity:** **HIGH** (Defense-in-Depth Database Control)
- **Locations:**
  - Live Supabase PostgreSQL 17.12 `pg_roles`
  - `backend/supabase/migrations/002_rls_and_workspace_isolation.sql`
  - `streamlit_admin/config/settings.py` (`db_use_app_role: bool = False` default)
- **Read-Only Live Evidence:**
  - `pg_roles` verified: `postgres` has `rolsuper = False`, `rolbypassrls = True`; `smart_inventory_app` has `rolsuper = False`, `rolbypassrls = False`.
  - All 21 tenant tables have `ENABLE ROW LEVEL SECURITY` and `FORCE ROW LEVEL SECURITY` configured with policies targeting `smart_inventory_app`.
  - Attempting read-only `SET LOCAL ROLE smart_inventory_app` as `postgres` returns PostgreSQL error `42501: permission denied to set role "smart_inventory_app"`.
- **Risk:** Application-level tenant isolation (`resolve_actor` + explicit `WHERE workspace_id = ?`) currently protects cross-workspace access, but database-enforced RLS is bypassed while connecting as `postgres` without role switching.
- **Recommended Fix (Requires Owner Approval — Do NOT Auto-Apply to Production DB):**
  - Author a proposed migration SQL file (`docs/final_security/proposed_004_grant_app_role.sql`) containing `GRANT smart_inventory_app TO postgres;` (plus privilege verification) for owner review and execution in Supabase SQL Editor. Once granted, set `DB_USE_APP_ROLE=true` in Streamlit Secrets and Node.js production config.

---

### `SEC-ST-004` — Missing Password Maximum-Length Guard (`> 128` chars) in Streamlit Auth & Member Provisioning
- **Severity:** **MEDIUM**
- **Locations:**
  - `streamlit_admin/utils/crypto.py` (`hash_password`, `verify_password`)
  - `streamlit_admin/services/auth_service.py` (`authenticate_admin`, `change_password`)
  - `streamlit_admin/services/admin_service.py` (`invite_or_add_member`)
- **Evidence:** The Node.js backend (`backend/src/routes/authRoutes.js`) and Flutter client (`lib/services/auth_service_impl.dart`) enforce a maximum password length of `128` characters, whereas `streamlit_admin` enforces only a minimum of `8` characters and allows arbitrarily long passwords into `hashlib.scrypt(...)`.
- **Risk:** Submitting multi-megabyte password strings can amplify CPU and memory consumption per authentication or user-creation request (algorithmic DoS).
- **Recommended Fix:** Enforce `MAX_PASSWORD_LENGTH = 128` consistently across `crypto.py`, `auth_service.py`, and `admin_service.py`, returning `400 PASSWORD_TOO_LONG` (or returning `False` immediately in `verify_password`).

---

### `SEC-ST-005` — Unbounded Memory Growth in `LoginRateLimiter` & User-Enumeration Timing Differential
- **Severity:** **MEDIUM**
- **Locations:**
  - `streamlit_admin/auth/rbac.py` (`LoginRateLimiter`, lines 187–224)
  - `streamlit_admin/services/auth_service.py` (`authenticate_admin`, lines 124–148)
- **Evidence:**
  1. `LoginRateLimiter._attempts` only prunes timestamps for the currently queried key and never evicts stale keys or bounds total dictionary cardinality. Spraying thousands of unique random email strings causes unbounded memory growth in the long-running Streamlit process.
  2. In `authenticate_admin`, when `not user`, the function returns `401 INVALID_CREDENTIALS` immediately (~1 ms) without running `scrypt`, whereas an existing user with a wrong password executes `scrypt(N=16384, r=8, p=1)` (~30–60 ms), creating an email-enumeration timing side channel.
- **Recommended Fix:**
  1. Add periodic global expired-key cleanup and a bounded maximum key cap (`max_tracked_keys = 5000`) with oldest-key eviction in `LoginRateLimiter`.
  2. Run a dummy constant-parameter `verify_password(password, _DUMMY_SCRYPT_HASH)` when `not user` (in `postgres_scrypt` mode) to equalize response timing.

---

### `SEC-ST-006` — Orphaned Per-Session Supabase GoTrue Client on Post-Auth RBAC Failure & Stale Sidebar Session After Live Role Revocation
- **Severity:** **MEDIUM**
- **Locations:**
  - `streamlit_admin/services/auth_service.py` lines 95–107
  - `streamlit_admin/app.py` lines 142–188
- **Evidence:**
  1. When `use_supabase_auth_sdk=True` succeeds against Supabase GoTrue, `authenticate_admin` writes `session_state[SUPABASE_CLIENT_KEY] = sb_client` *before* checking `is_active`, `GUEST_USER_ID`, and `admin_workspaces`. If the user is subsequently rejected with `403 ADMIN_ROLE_REQUIRED` or `403 ACCOUNT_DISABLED`, the signed-in GoTrue SDK client remains stored in `session_state`.
  2. After login, `app.py` renders sidebar metadata (`session.active_role`, `session.workspaces`) from the cached `AdminSession` without re-validating live workspace membership status on page render. While individual write/read services re-verify via `resolve_actor` and block revoked admins, the sidebar remains visually stale until logout.
- **Recommended Fix:**
  1. Hold `sb_client` in a local variable during `authenticate_admin`; if any post-GoTrue authorization check fails, call `sb_client.auth.sign_out()` and discard it. Only store `session_state[SUPABASE_CLIENT_KEY] = sb_client` after all RBAC checks succeed.
  2. Add lightweight live session re-validation in `app.py` (refreshing eligible admin workspaces from DB; if the user is disabled or loses all admin memberships, immediately clear the session and return to the login screen).

---

### `SEC-ST-007` — Android Release Signing Placeholder Configuration (Informational / Pre-Store)
- **Severity:** **LOW / INFORMATIONAL**
- **Location:** `android/app/build.gradle.kts` line 39
- **Evidence:**
  ```kotlin
  buildTypes {
      release {
          signingConfig = signingConfigs.getByName("debug")
      }
  }
  ```
- **Risk:** Acceptable for internal/academic debug & emulator testing, but a Play Store production release must use an external release keystore injected via CI/local `key.properties` (never committed to Git).
- **Recommended Action:** Retain zero keystores in repository; document external release-signing requirement in release documentation. No code change required for debug/emulator distribution.

---

## 3. Verified Security Controls (PASS Baseline)

| Security Domain | Component(s) | Status | Verified Evidence |
|---|---|---|---|
| SQL Injection Prevention | `streamlit_admin/`, `backend/` | **PASS** | 100% parameterized queries (`%s` / `?` placeholders); zero raw user input interpolated into SQL strings. |
| Password Storage & Hashing | `streamlit_admin/utils/crypto.py`, `backend/src/security/crypto.js` | **PASS** | `scrypt(N=16384, r=8, p=1, keylen=64)` with per-user random salt and constant-time digest comparison (`hmac.compare_digest` / `crypto.timingSafeEqual`). |
| JWT & Realm Isolation | `backend/src/routes/authRoutes.js`, `lib/services/auth_service_impl.dart` | **PASS** | Strict audience separation (`smart-inventory-user` vs `smart-inventory-admin`); `AuthServiceImpl.getSessionForRealm` blocks cross-realm token reuse. |
| Streamlit Session Isolation | `streamlit_admin/app.py`, `streamlit_admin/auth/session.py` | **PASS** | `@st.cache_resource` caches only the stateless DB pool/service container; all user auth state lives strictly in per-browser `st.session_state` with idle timeout. |
| Role-Based Access Control | `streamlit_admin/auth/rbac.py`, `backend/src/security/rbac.js` | **PASS** | Guest (`usr_guest_demo`) and standard `STAFF` users rejected from Web Admin; sole active `OWNER` demotion/revocation blocked (`OPEN-WS-08`); custom roles restricted to `OWNER`. |
| Upload Security | `backend/src/routes/uploadRoutes.js` | **PASS** | 5 MB cap, JPEG/PNG/WEBP magic-byte verification, `path.basename`, workspace-scoped HMAC-SHA256 signed URLs (`timingSafeEqual`), `X-Content-Type-Options: nosniff`. |
| Android Manifest & Network Security | `android/app/src/main/AndroidManifest.xml`, `network_security_config.xml` | **PASS** | `android:allowBackup="false"`, `cleartextTrafficPermitted="false"` in release config, debug-only loopback cleartext (`10.0.2.2`, `127.0.0.1`, `localhost`). |
| Secrets & Git History Hygiene | Full Git repository + `.gitignore` | **PASS** | Full history scan found `0` real secret files (only `streamlit_admin/.streamlit/secrets.toml.example` placeholder). `.env`, `secrets.toml`, `*.db`, `*.sqlite` properly gitignored. |
| Dependency Vulnerability Scan | `backend/`, `web_admin/`, `streamlit_admin/` | **PASS** | `npm audit --omit=dev`: `0` vulnerabilities in both `backend` and `web_admin` (`critical: 0, high: 0, moderate: 0, low: 0`). Python runtime uses current stable `streamlit 1.52.2`, `psycopg 3.3.10`, `cryptography 51.0.1`, `PyJWT 2.15.1`, `urllib3 2.6.2`. |
| Row Level Security Schema | `backend/supabase/migrations/002_rls_and_workspace_isolation.sql` | **PASS (Schema)** / **WARN (Runtime Role — see `SEC-ST-003`)** | 21 tenant tables have forced RLS policies; requires `GRANT smart_inventory_app TO postgres;` + `DB_USE_APP_ROLE=true` for runtime enforcement on Supabase `postgres` connection. |
