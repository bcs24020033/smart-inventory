# Smart Inventory — Security Remediation Report (Phase 2)

**Branch:** `feature/streamlit-web-admin-migration`  
**Audit Reference:** `docs/final_security/FINAL_READ_ONLY_SECURITY_AUDIT.md`  
**Regression Verification:** `29/29` pytest tests PASSED (`streamlit_admin/tests/test_security_remediation.py` adds `9` dedicated security tests on top of the `20` baseline tests).

---

## 1. Remediation Summary Table

| Finding ID | Severity | Status | Files Modified / Added | Regression Test Coverage |
|---|---|---|---|---|
| `SEC-ST-001` | HIGH | **FIXED** | `streamlit_admin/app.py` | `test_sec_st_001_sidebar_escapes_html_in_display_name` |
| `SEC-ST-002` | HIGH | **FIXED** | `streamlit_admin/services/catalog_service.py`, `streamlit_admin/services/admin_service.py`, `streamlit_admin/services/inventory_service.py` | `test_sec_st_002_update_product_blocks_cross_workspace_category`, `test_sec_st_002_update_member_blocks_cross_workspace_custom_role`, `test_sec_st_002_reservation_and_transfer_block_cross_workspace_refs` |
| `SEC-ST-003` | HIGH | **PENDING OWNER ACTION** (Proposed SQL Authored; Not Auto-Executed on Prod DB) | `docs/final_security/proposed_004_grant_app_role.sql` | Owner manual verification script included inside SQL comments |
| `SEC-ST-004` | MEDIUM | **FIXED** | `streamlit_admin/utils/crypto.py`, `streamlit_admin/services/auth_service.py`, `streamlit_admin/services/admin_service.py` | `test_sec_st_004_password_length_limit_enforced` |
| `SEC-ST-005` | MEDIUM | **FIXED** | `streamlit_admin/auth/rbac.py`, `streamlit_admin/services/auth_service.py` | `test_sec_st_005_rate_limiter_bounds_tracked_keys`, `test_sec_st_005_unknown_email_executes_dummy_scrypt` |
| `SEC-ST-006` | MEDIUM | **FIXED** | `streamlit_admin/services/auth_service.py`, `streamlit_admin/app.py` | `test_sec_st_006_gotrue_client_signed_out_and_not_saved_on_rbac_failure`, `test_sec_st_006_live_session_auto_cleared_when_admin_revoked` |
| `SEC-ST-007` | LOW / INFO | **DOCUMENTED** (Pre-Play-Store Dev Signing Config) | No keystores committed; documented in release guidance | N/A (external Play Store keystore policy) |

---

## 2. Detailed Remediation Notes

### `SEC-ST-001` — Stored XSS Prevention in Sidebar Identity
- **Fix Applied:** Escaped `session.display_name` and `session.email` using `html.escape(...)` prior to Markdown rendering with `unsafe_allow_html=True` in `streamlit_admin/app.py`.
- **Verification:** `AppTest` confirmed an `<img src=x onerror="alert(1)">` display name renders strictly as escaped text (`&lt;img src=x onerror=&quot;alert(1)&quot;&gt;`).

### `SEC-ST-002` — Cross-Workspace Foreign-Key / BOLA Hardening
- **Fixes Applied:**
  - `CatalogService.update_product`: verifies target `category_id` exists in `categories` for the caller's `workspace_id` before updating (`404 NOT_FOUND` otherwise).
  - `AdminService.update_member`: verifies target `custom_role_id` exists in `custom_roles` for the caller's `workspace_id` before updating (`404 NOT_FOUND` otherwise).
  - `InventoryService.create_reservation`: verifies `location_id` (`status = 'ACTIVE'`), `product_id` (`status = 'ACTIVE'`), fractional policy, and `physical_batch_id` (`workspace_id` + `product_id` binding) inside the transaction.
  - `InventoryService.create_transfer`: verifies both `source_location_id` and `destination_location_id` (`status = 'ACTIVE'`) belong to `workspace_id`, and validates `physical_batch_id` (`workspace_id` + `product_id` binding).
- **Verification:** Dedicated cross-workspace tests (`ws_beta` entity IDs passed into `ws_alpha` write calls) and cross-product batch tests all failed closed with `404 NOT_FOUND`.

### `SEC-ST-003` — Proposed Database RLS App-Role Grant (`OWNER APPROVAL REQUIRED`)
- **Action Taken:** Created `docs/final_security/proposed_004_grant_app_role.sql` (intentionally outside `backend/supabase/migrations/` so automated migration runners never auto-apply it) containing idempotent `GRANT smart_inventory_app TO postgres;`.
- **Safety Guarantee:** **NOT executed** against the live production Supabase PostgreSQL instance in compliance with the strict production-DB non-modification rule. Application-layer workspace isolation (`resolve_actor` + explicit `WHERE workspace_id = ?`) remains active immediately, and once the owner runs `proposed_004_grant_app_role.sql` in Supabase SQL Editor and sets `DB_USE_APP_ROLE = "true"`, PostgreSQL will enforce all 21 forced RLS policies at the DB engine layer as defense-in-depth.

### `SEC-ST-004` — Password Max-Length DoS Protection (`128` Characters)
- **Fix Applied:** Added `MAX_PASSWORD_LENGTH = 128` in `streamlit_admin/utils/crypto.py` (`hash_password` rejects `>128`, `verify_password` immediately returns `False` for `>128`), and enforced `400 PASSWORD_TOO_LONG` in `AuthService.authenticate_admin`, `AuthService.change_password`, and `AdminService.invite_or_add_member` to match the Node.js backend and Flutter app.

### `SEC-ST-005` — Bounded Rate Limiter Memory & Timing Equalization
- **Fixes Applied:**
  - `LoginRateLimiter` now avoids inserting empty buckets on `check_allowed`, deletes empty buckets on prune, sweeps expired entries, and enforces a bounded `max_tracked_keys = 5000` ceiling with oldest-key eviction.
  - `AuthService.authenticate_admin` executes `verify_password(password, DUMMY_SCRYPT_HASH)` when an email is not found in `postgres_scrypt` mode, equalizing scrypt computation time against known-email failures.

### `SEC-ST-006` — Atomic GoTrue Session Assignment & Live Session Re-Validation
- **Fixes Applied:**
  - `AuthService.authenticate_admin` holds `pending_sb_client` locally and calls `sign_out()` on any post-GoTrue authorization failure (`GUEST_ADMIN_FORBIDDEN`, `ACCOUNT_DISABLED`, `ADMIN_ROLE_REQUIRED`, or DB error), storing `SUPABASE_CLIENT_KEY` into `session_state` only after all RBAC checks succeed.
  - Added `AuthService.verify_live_session(user_id)` and wired `streamlit_admin/app.py` to refresh active workspaces on render and immediately clear `st.session_state` if an administrator is disabled or revoked in PostgreSQL.
