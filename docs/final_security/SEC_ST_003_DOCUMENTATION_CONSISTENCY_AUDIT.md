# Smart Inventory — SEC-ST-003 Documentation Consistency Audit

**Document ID:** `SEC-ST-003-DOC-CONSISTENCY-AUDIT`  
**Audit Date:** 2026-12-17  
**Branch:** `feature/streamlit-web-admin-migration`  
**Git HEAD (verified read-only):** `b1bf23630ecec97c9072854cf85f5b2f7f5f3746`  
**Production Database Changes Executed:** **NONE**  
**Proposed SQL Approval Status:** **UNAPPROVED — PROPOSED PRODUCTION CHANGES ONLY**

---

## 1. Audit Scope

This audit independently verifies all claims made in `docs/final_security/SEC_ST_003_RLS_RUNTIME_FINAL_VERIFICATION.md` and `docs/final_security/SEC_ST_003_COMPLETE_REMEDIATION_REPORT.md` directly against source code, resolves the prior route-count discrepancy (`30` in executive summary vs. `44` in detailed table; `12` vs. `15` catalog routes), audits all RLS runtime invariants across Node.js and Streamlit, and reviews both proposed SQL migration files without modifying production databases or Git history.

---

## 2. Source Files Inspected

- **Node.js Backend Application & Routing:**
  - `backend/src/app.js`
  - `backend/src/config/env.js`, `backend/.env.example`
  - `backend/src/db/databaseAdapter.js`, `backend/src/db/postgresConnection.js`
  - `backend/src/security/rbac.js`
  - `backend/src/routes/authRoutes.js`
  - `backend/src/routes/workspaceRoutes.js`
  - `backend/src/routes/catalogRoutes.js`
  - `backend/src/routes/inventoryRoutes.js`
  - `backend/src/routes/reportRoutes.js`
  - `backend/src/routes/syncRoutes.js`
  - `backend/src/routes/uploadRoutes.js`
  - `backend/src/services/inventoryService.js`, `backend/src/services/transferService.js`
- **Database Schema & Proposed SQL:**
  - `backend/supabase/migrations/001_initial_schema.sql`
  - `backend/supabase/migrations/002_rls_and_workspace_isolation.sql`
  - `backend/supabase/migrations/003_seed_uoms_and_conversions.sql`
  - `docs/final_security/proposed_004_grant_app_role.sql` *(PROPOSED — UNAPPROVED)*
  - `docs/final_security/proposed_005_workspaces_owner_rls_policy.sql` *(PROPOSED — UNAPPROVED)*
- **Streamlit Web Admin:**
  - `streamlit_admin/config/settings.py`
  - `streamlit_admin/services/supabase_client.py`
  - `streamlit_admin/services/auth_service.py`
  - `streamlit_admin/services/admin_service.py`
  - `streamlit_admin/services/catalog_service.py`
  - `streamlit_admin/services/inventory_service.py`
  - `streamlit_admin/services/report_service.py`
- **Security & Regression Tests:**
  - `backend/test/rls_runtime_security.test.js`
  - `backend/test/rls_complete_remediation.test.js`
  - `backend/test/postgres_supabase_db.test.js`
  - `backend/test/architecture_a.test.js`
  - `backend/test/security_remediation.test.js`
  - `backend/test/final_audit_remediation.test.js`
  - `streamlit_admin/tests/test_rls_runtime_security.py`

---

## 3. Reconciled Route Statistics (Extracted Directly from Source)

### 3.1 Root Cause of Previous Discrepancy
In the initial draft of `SEC_ST_003_COMPLETE_REMEDIATION_REPORT.md`:
- Section 1 and Section 3.1 prose stated `"30 workspace-scoped routes"` (an outdated rough estimate) and Section 9 stated `"12 catalog routes"`, while Section 3.1's table actually listed **44** rows (matching the true count of 44 unique workspace-scoped `(METHOD, path)` endpoints across `workspaceRoutes.js` [10], `catalogRoutes.js` [15], `inventoryRoutes.js` [13], `reportRoutes.js` [2], `syncRoutes.js` [2], and `uploadRoutes.js` [2]).
- That discrepancy has now been corrected in `SEC_ST_003_COMPLETE_REMEDIATION_REPORT.md` so all sections report the exact source-verified counts below.

### 3.2 Exact Source-Verified Route Counts

| Metric | Exact Count | Breakdown / Notes |
| :--- | :---: | :--- |
| **1. Total unique HTTP `(METHOD, path)` endpoints** | **54** | Across **45** distinct URL path templates (9 paths serve both `GET` and `POST`: `/workspaces`, `/warehouses`, `/categories`, `/products`, `/batches`, `/inventory/reservations`, `/transfers`, `/workspaces/:workspaceId/members`, `/workspaces/:workspaceId/custom-roles`). |
| **2. Total registered route instances (User + Admin Backends)** | **98** | **46** in User Backend (`buildUserApp`, port `4000`) + **52** in Admin Backend (`buildAdminApp`, port `4001`). *(In `combined` test-compat mode: 54.)* |
| **3. Total workspace-scoped `(METHOD, path)` endpoints** | **44** | **43** unconditionally RLS-scoped + **1** dual-branch endpoint (`GET /api/v1/uploads/:fileId`: Bearer branch RLS-scoped; HMAC signed-URL branch workspace-bound without user context). |
| **4. Total workspace-scoped route registrations (User + Admin)** | **78** | **36** in User Backend (`35` unconditional + `1` dual-branch upload) + **42** in Admin Backend (`41` unconditional + `1` dual-branch upload). |
| **5. Shared `(METHOD, path)` endpoints registered in BOTH User & Admin** | **44** | `health` (1) + `auth` (7) + `userWorkspace` (4) + `catalog` (15) + `inventory` (13) + `report` (2) + `upload` (2) = **44** shared endpoints (`88` registrations). Backend-exclusive endpoints = **10** (`2` User-only sync + `8` Admin-only governance). *(Note: `POST /auth/register` and `POST /auth/guest` are registered in both apps but immediately return `403` inside the handler on Admin Backend; `GET /reports/export?type=audit` returns `403` on User Backend.)* |
| **6. Upload endpoint authentication branches** | **2 endpoints / 3 auth branches** | `POST /api/v1/uploads/images` (1 branch: Bearer JWT -> `resolveWorkspaceContext` + `db.withWorkspaceContext` RLS); `GET /api/v1/uploads/:fileId` (2 branches: **Branch A** Bearer JWT -> `withAuthorizedWorkspace` RLS; **Branch B** HMAC-SHA256 signed URL `?ws=...&exp=...&sig=...` -> workspace-bound non-user DB read). |
| **7. Routes NOT requiring workspace context** | **10 unique endpoints (20 registrations)** | `GET /api/v1/health` (1 public) + `authRoutes.js` (7 pre-workspace auth/session/bootstrap) + `GET /api/v1/workspaces` & `POST /api/v1/workspaces` (2 pre-workspace cross-tenant discovery / initial workspace bootstrap). |

**Arithmetic Cross-Check:**
- Unique endpoints: `44` workspace-scoped + `10` non-workspace-scoped = **`54`**.
- Registrations: `44 shared × 2` (`88`) + `2 User-only` + `8 Admin-only` = **`98`** (`46` User + `52` Admin).
- Workspace-scoped vs. non-workspace registrations: `78` + `20` = **`98`**.

---

## 4. Complete Corrected Route-to-Database Mapping Table

### 4.1 Non-Workspace / Pre-Workspace Routes (10 Unique Endpoints / 20 Registrations)

| Backend App(s) | Method | Endpoint Path | Auth Requirement | Workspace Context | DB Tables / Operations | RLS Tx Required | Actor Identity Source | Verification Test Reference |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| User, Admin | `GET` | `/api/v1/health` | None (Public) | None | None (static config/service status) | No | Anonymous | `architecture_a.test.js` |
| User, Admin | `POST` | `/api/v1/auth/login` | Email + Password (rate-limited) | Pre-workspace | `SELECT users`, `SELECT workspace_memberships` (Admin gate & discovery), `INSERT refresh_tokens`, `SELECT workspaces` | No (pre-workspace) | Verified credentials (`users.id`) | `api.test.js`, `architecture_a.test.js`, `rls_complete_remediation.test.js` |
| User *(Admin returns 403)* | `POST` | `/api/v1/auth/register` | Public self-signup (rate-limited; Admin `403`) | Pre-workspace bootstrap | `INSERT users`, `workspaces`, `workspace_memberships` (`OWNER`), starter `warehouses`/`storage_locations`/`categories`, `audit_logs`, `notifications`, `refresh_tokens` | No (bootstrap tx) | Newly created `users.id` | `auth_guest_registration.test.js`, `rls_complete_remediation.test.js` |
| User *(Admin returns 403)* | `POST` | `/api/v1/auth/guest` | Public demo toggle (`enableGuestDemo`; Admin `403`) | Pre-workspace demo | `SELECT users`, `INSERT refresh_tokens`, `SELECT workspaces`/`workspace_memberships` (`ws_guest_demo`) | No (pre-workspace) | Fixed `usr_guest_demo` | `auth_guest_registration.test.js`, `security_remediation.test.js`, `rls_complete_remediation.test.js` |
| User, Admin | `POST` | `/api/v1/auth/refresh` | Opaque refresh token (rate-limited, realm-bound) | Pre-workspace | `SELECT/UPDATE refresh_tokens`, `SELECT users`, `SELECT workspace_memberships`/`workspaces` | No (pre-workspace) | Validated `refresh_tokens.user_id` | `api.test.js`, `architecture_a.test.js`, `security_remediation.test.js` |
| User, Admin | `POST` | `/api/v1/auth/logout` | Refresh token and/or Bearer JWT | None | `UPDATE refresh_tokens SET revoked_at` | No | Verified JWT `sid` / token hash | `security_remediation.test.js` |
| User, Admin | `GET` | `/api/v1/auth/me` | Bearer JWT + live session | Pre-workspace discovery | `SELECT users`, `SELECT refresh_tokens`, `SELECT workspace_memberships JOIN workspaces` | No (cross-ws discovery) | Server-verified JWT `sub` + `sid` | `api.test.js`, `architecture_a.test.js` |
| User, Admin | `POST` | `/api/v1/auth/change-password` | Bearer JWT + current password (rate-limited; Guest `403`) | None | `SELECT/UPDATE users`, `UPDATE refresh_tokens` (revoke all prior), `INSERT refresh_tokens` | No | Server-verified JWT `sub` | `continuation_and_integrity.test.js`, `security_remediation.test.js` |
| User, Admin | `GET` | `/api/v1/workspaces` | Bearer JWT + live session | Pre-workspace discovery | `SELECT workspace_memberships JOIN workspaces` (`status='ACTIVE'`, `w.status!='DELETED'`) | No (cross-ws discovery) | Server-verified JWT `sub` | `api.test.js`, `postgres_supabase_db.test.js` |
| User, Admin | `POST` | `/api/v1/workspaces` | Bearer JWT + live session (Guest `403`) | Pre-workspace bootstrap | `INSERT workspaces`, `INSERT workspace_memberships` (`OWNER`), `INSERT audit_logs` | No (bootstrap tx) | Server-verified JWT `sub` | `rls_complete_remediation.test.js`, `postgres_supabase_db.test.js` |

### 4.2 Workspace-Scoped Routes (44 Unique Endpoints / 78 Registrations)

In every row below (except Branch B of `GET /api/v1/uploads/:fileId`), **Actor Identity Source** is `Server-validated JWT (sub, sid, aud) + live users.is_active=1 + live ACTIVE workspace_memberships` resolved by `resolveWorkspaceContext()` inside `withAuthorizedWorkspace()`, and **RLS Tx Required** is **Yes** (`SET LOCAL ROLE smart_inventory_app` when `DB_USE_APP_ROLE=true` + transaction-local `app.current_workspace_id` & `app.current_user_id`).

| # | Backend App(s) | Method | Endpoint Path | Auth & RBAC Requirement | Workspace Context | DB Tables / Operations | RLS Tx Required | Actor Identity Source | Verification Test Reference |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | User, Admin | `GET` | `/api/v1/notifications` | Bearer JWT (Active member; Guest OK in demo ws) | Required (`requireActive: false`) | `SELECT notifications LEFT JOIN notification_reads` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `rls_complete_remediation.test.js`, `continuation_and_integrity.test.js` |
| 2 | User, Admin | `POST` | `/api/v1/notifications/:notificationId/read` | Bearer JWT (Active member; Guest `403`) | Required (`requireActive: false`) | `SELECT notifications`, `INSERT notification_reads` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `continuation_and_integrity.test.js`, `rls_runtime_security.test.js` |
| 3 | Admin | `GET` | `/api/v1/admin/overview` | Admin JWT (`audit:read`) | Required (`requireActive: false`) | `COUNT` on `workspace_memberships`, `custom_roles`, `audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `architecture_a.test.js`, `rls_complete_remediation.test.js` |
| 4 | Admin | `PATCH` | `/api/v1/workspaces/:workspaceId/status` | Admin JWT (`OWNER` only, RBAC-01) | Required (`requireActive: false`; mismatch `400`) | `UPDATE workspaces` (checks `rowCount > 0`), `INSERT audit_logs`, `SELECT workspaces` | Yes (`withAuthorizedWorkspace`; requires `proposed_005` for promoted 2nd OWNER) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `final_audit_remediation.test.js`, `rls_complete_remediation.test.js` |
| 5 | Admin | `GET` | `/api/v1/workspaces/:workspaceId/members` | Admin JWT (Active member) | Required (`requireActive: false`) | `SELECT workspace_memberships JOIN users LEFT JOIN custom_roles` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `architecture_a.test.js`, `rls_complete_remediation.test.js` |
| 6 | Admin | `POST` | `/api/v1/workspaces/:workspaceId/members` | Admin JWT (`member:manage`; `OWNER` to assign `OWNER`) | Required (`requireActive: true`) | `SELECT/INSERT users`, `SELECT custom_roles`, `INSERT workspace_memberships`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js`, `rls_complete_remediation.test.js` |
| 7 | Admin | `PATCH` | `/api/v1/workspaces/:workspaceId/members/:memberId` | Admin JWT (`member:manage`; `OWNER` for `OWNER`; sole-owner guard) | Required (`requireActive: true`) | `SELECT/UPDATE workspace_memberships`, `SELECT custom_roles`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `final_audit_remediation.test.js`, `rls_complete_remediation.test.js` |
| 8 | Admin | `GET` | `/api/v1/workspaces/:workspaceId/custom-roles` | Admin JWT (Active member) | Required (`requireActive: false`) | `SELECT custom_roles` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `continuation_and_integrity.test.js`, `final_audit_remediation.test.js` |
| 9 | Admin | `POST` | `/api/v1/workspaces/:workspaceId/custom-roles` | Admin JWT (`role:manage` — `OWNER` only) | Required (`requireActive: true`) | `INSERT custom_roles`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `final_audit_remediation.test.js` |
| 10 | Admin | `GET` | `/api/v1/audit-logs` | Admin JWT (`audit:read`) | Required (`requireActive: false`) | `SELECT audit_logs LEFT JOIN users` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `continuation_and_integrity.test.js`, `rls_complete_remediation.test.js` |
| 11 | User, Admin | `GET` | `/api/v1/units` | Bearer JWT (Active member; Guest OK) | Required (`requireActive: false`) | `SELECT units_of_measure`, `SELECT unit_conversions` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `continuation_and_integrity.test.js` |
| 12 | User, Admin | `POST` | `/api/v1/unit-conversions` | Bearer JWT (`catalog:write`) | Required (`requireActive: true`) | `SELECT units_of_measure`, `INSERT unit_conversions`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `continuation_and_integrity.test.js` |
| 13 | User, Admin | `GET` | `/api/v1/warehouses` | Bearer JWT (Active member; Guest OK) | Required (`requireActive: false`) | `SELECT warehouses`, `SELECT storage_locations` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `rls_complete_remediation.test.js` |
| 14 | User, Admin | `POST` | `/api/v1/warehouses` | Bearer JWT (`warehouse:write`) | Required (`requireActive: true`) | `INSERT warehouses`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `postgres_supabase_db.test.js` |
| 15 | User, Admin | `POST` | `/api/v1/locations` | Bearer JWT (`warehouse:write`) | Required (`requireActive: true`) | `SELECT warehouses`, `INSERT storage_locations`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `postgres_supabase_db.test.js` |
| 16 | User, Admin | `GET` | `/api/v1/categories` | Bearer JWT (Active member; Guest OK) | Required (`requireActive: false`) | `SELECT categories` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js` |
| 17 | User, Admin | `POST` | `/api/v1/categories` | Bearer JWT (`catalog:write`) | Required (`requireActive: true`) | `INSERT categories`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `rls_complete_remediation.test.js` |
| 18 | User, Admin | `PATCH` | `/api/v1/categories/:categoryId` | Bearer JWT (`catalog:write`) | Required (`requireActive: true`) | `SELECT/UPDATE categories`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js` |
| 19 | User, Admin | `GET` | `/api/v1/products` | Bearer JWT (Active member; Guest OK) | Required (`requireActive: false`) | `SELECT products`, `SELECT product_packaging_configurations` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `rls_complete_remediation.test.js` |
| 20 | User, Admin | `POST` | `/api/v1/products` | Bearer JWT (`catalog:write`) | Required (`requireActive: true`) | `SELECT categories`, `SELECT units_of_measure`, `INSERT products`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `rls_complete_remediation.test.js` |
| 21 | User, Admin | `PATCH` | `/api/v1/products/:productId` | Bearer JWT (`catalog:write`, `If-Match` optimistic lock) | Required (`requireActive: true`) | `SELECT/UPDATE products`, `SELECT categories`, `COUNT` balances/batches/txs, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `continuation_and_integrity.test.js` |
| 22 | User, Admin | `POST` | `/api/v1/products/:productId/packaging` | Bearer JWT (`catalog:write`) | Required (`requireActive: true`) | `SELECT products`, `SELECT units_of_measure`, `SELECT/UPDATE/INSERT product_packaging_configurations`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `continuation_and_integrity.test.js` |
| 23 | User, Admin | `GET` | `/api/v1/batches` | Bearer JWT (Active member; Guest OK) | Required (`requireActive: false`) | `SELECT physical_batches` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js` |
| 24 | User, Admin | `POST` | `/api/v1/batches` | Bearer JWT (`catalog:write`) | Required (`requireActive: true`) | `SELECT products`, `INSERT physical_batches`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js` |
| 25 | User, Admin | `PATCH` | `/api/v1/batches/:batchId/quarantine` | Bearer JWT (`batch:quarantine`) | Required (`requireActive: true`) | `SELECT/UPDATE physical_batches`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js`, `final_audit_remediation.test.js` |
| 26 | User, Admin | `GET` | `/api/v1/inventory/balances` | Bearer JWT (Active member; Guest OK) | Required (`requireActive: false`) | `sweepExpiredReservations`, `SELECT inventory_balances JOIN products/units/locations/batches` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `rls_complete_remediation.test.js` |
| 27 | User, Admin | `GET` | `/api/v1/inventory/transactions` | Bearer JWT (Active member; Guest OK) | Required (`requireActive: false`) | `SELECT stock_transactions JOIN products/locations/batches/units/users` + `transaction_reversals` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `continuation_and_integrity.test.js` |
| 28 | User, Admin | `POST` | `/api/v1/inventory/movements` | Bearer JWT (`inventory:move`) | Required (`requireActive: true`) | `sweepExpiredReservations`, `SELECT/INSERT/UPDATE inventory_balances`, `INSERT stock_transactions`, `notifications`, `audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js`, `postgres_supabase_db.test.js` |
| 29 | User, Admin | `POST` | `/api/v1/inventory/disposals/:transactionId/decision` | Bearer JWT (`disposal:approve`; self-approval blocked RBAC-02) | Required (`requireActive: true`) | `sweepExpiredReservations`, `SELECT/UPDATE stock_transactions`, `UPDATE inventory_balances`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js`, `final_audit_remediation.test.js` |
| 30 | User, Admin | `POST` | `/api/v1/inventory/reversals` | Bearer JWT (`reversal:post`) | Required (`requireActive: true`) | `sweepExpiredReservations`, `SELECT/INSERT stock_transactions`, `INSERT transaction_reversals`, `UPDATE inventory_balances`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js` |
| 31 | User, Admin | `GET` | `/api/v1/inventory/reservations` | Bearer JWT (Active member; Guest OK) | Required (`requireActive: false`) | `sweepExpiredReservations`, `SELECT inventory_reservations JOIN products/locations/batches/users` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js` |
| 32 | User, Admin | `POST` | `/api/v1/inventory/reservations` | Bearer JWT (`inventory:reserve`) | Required (`requireActive: true`) | `sweepExpiredReservations`, `UPDATE inventory_balances`, `INSERT inventory_reservations`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js`, `continuation_and_integrity.test.js` |
| 33 | User, Admin | `POST` | `/api/v1/inventory/reservations/:reservationId/release` | Bearer JWT (`inventory:reserve`) | Required (`requireActive: true`) | `sweepExpiredReservations`, `UPDATE inventory_reservations`, `UPDATE inventory_balances`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `continuation_and_integrity.test.js` |
| 34 | User, Admin | `GET` | `/api/v1/transfers` | Bearer JWT (Active member; Guest OK) | Required (`requireActive: false`) | `SELECT stock_transfers JOIN products/batches/locations` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js` |
| 35 | User, Admin | `POST` | `/api/v1/transfers` | Bearer JWT (`transfer:manage`) | Required (`requireActive: true`) | `SELECT products/locations/batches`, `INSERT stock_transfers`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js` |
| 36 | User, Admin | `POST` | `/api/v1/transfers/:transferId/ship` | Bearer JWT (`transfer:manage`) | Required (`requireActive: true`) | `sweepExpiredReservations`, `UPDATE inventory_balances`, `INSERT stock_transactions`, `UPDATE stock_transfers`, `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js`, `final_audit_remediation.test.js` |
| 37 | User, Admin | `POST` | `/api/v1/transfers/:transferId/receive` | Bearer JWT (`transfer:manage`) | Required (`requireActive: true`) | `sweepExpiredReservations`, `UPDATE inventory_balances`, `INSERT stock_transactions`, `UPDATE stock_transfers`, `INSERT notifications/audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js`, `final_audit_remediation.test.js` |
| 38 | User, Admin | `POST` | `/api/v1/transfers/:transferId/approve-variance` | Bearer JWT (`transfer:variance_approve`) | Required (`requireActive: true`) | `SELECT/UPDATE stock_transfers`, `INSERT stock_transactions` (`TRANSFER_VARIANCE`), `INSERT audit_logs` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `final_audit_remediation.test.js` |
| 39 | User, Admin | `GET` | `/api/v1/reports/dashboard` | Bearer JWT (`reports:read`; Guest OK) | Required (`requireActive: false`) | `sweepExpiredReservations`, aggregates across `products`, `warehouses`, `storage_locations`, `workspace_memberships`, `inventory_balances`, `physical_batches`, `stock_transactions`, `stock_transfers`, `categories` | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js`, `rls_complete_remediation.test.js` |
| 40 | User, Admin | `GET` | `/api/v1/reports/export` | Bearer JWT (`reports:read`; `?type=audit` requires Admin Backend + `audit:read`) | Required (`requireActive: false`) | `sweepExpiredReservations` (balances), `SELECT` balances/transactions/audit_logs | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `continuation_and_integrity.test.js`, `rls_complete_remediation.test.js` |
| 41 | User | `GET` | `/api/v1/sync/pull` | User JWT (Active member; Guest OK) | Required (`requireActive: false`) | `sweepExpiredReservations`, `UPSERT sync_cursors`, `SELECT` all 14 tenant snapshot tables | Yes (`withAuthorizedWorkspace`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `postgres_supabase_db.test.js`, `rls_complete_remediation.test.js` |
| 42 | User | `POST` | `/api/v1/sync/mutations` | User JWT + `Idempotency-Key` + `X-Payload-Hash` + per-op RBAC (Guest `403`) | Required (`requireActive` per op) | `SELECT/INSERT/UPDATE sync_idempotency_keys` + savepoint-isolated domain mutations | Yes (`withAuthorizedWorkspace` + nested `SAVEPOINT`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js`, `final_audit_remediation.test.js`, `rls_complete_remediation.test.js` |
| 43 | User, Admin | `POST` | `/api/v1/uploads/images` | Bearer JWT (`upload:write`) | Required (`requireActive: true`) | `INSERT uploaded_files`, `INSERT audit_logs` (with disk unlink cleanup on DB error) | Yes (`resolveWorkspaceContext` pre-stream + `db.withWorkspaceContext`) | Server-validated `ctx.user.id` + `ctx.workspace.id` | `api.test.js`, `rls_complete_remediation.test.js` |
| 44 | User, Admin | `GET` | `/api/v1/uploads/:fileId` | **Branch A:** Bearer JWT (Active member)<br>**Branch B:** HMAC-SHA256 signed URL (`?ws=&exp=&sig=`) | **Branch A:** Required (`requireActive: false`)<br>**Branch B:** HMAC-bound `ws` param | **Branch A:** `SELECT uploaded_files`<br>**Branch B:** `SELECT workspaces`, `SELECT uploaded_files` | **Branch A:** Yes (`withAuthorizedWorkspace`)<br>**Branch B:** No (non-user HMAC media token) | **Branch A:** Server-validated `ctx.user.id` + `ctx.workspace.id`<br>**Branch B:** HMAC signature (`env.jwtSecret`) bound to `(fileId, ws, exp)` | `final_audit_remediation.test.js`, `rls_complete_remediation.test.js` |

---

## 5. Independent Verification of RLS Runtime Claims (Phase A2)

Every claim below was re-verified directly against source code and isolated PostgreSQL 17 tests (not copied from prior reports):

| # | RLS Runtime Security Control | Verdict | Source & Runtime Evidence |
| :-: | :--- | :---: | :--- |
| 1 | **User Backend RLS adoption** | **PASS** | All 36 workspace-scoped User Backend route registrations (35 unconditional + Bearer branch of `GET /uploads/:fileId`) route SQL through `withAuthorizedWorkspace()` / `db.withWorkspaceContext()`. Verified with instrumented PG17 tests (`current_user === 'smart_inventory_app'`). |
| 2 | **Admin Backend RLS adoption** | **PASS** | All 42 workspace-scoped Admin Backend route registrations (41 unconditional + Bearer branch of `GET /uploads/:fileId`) route SQL through `withAuthorizedWorkspace()` / `db.withWorkspaceContext()`. Verified with instrumented PG17 tests. |
| 3 | **Streamlit pre-workspace bootstrap behavior (`RLS-DEF-001`)** | **PASS** | `auth_service.py` (`authenticate_admin`, `verify_live_session`, `list_user_admin_workspaces`) and `admin_service.py` (`create_workspace`) pass `force_app_role=False`. Note: `change_password` uses `db.transaction()` without `force_app_role=False`, which remains safe because `users` and `refresh_tokens` do not have RLS and `smart_inventory_app` holds table DML grants. |
| 4 | **Workspace-scoped database operations** | **PASS** | Zero unscoped `db.query*`/`db.execute` calls remain in any Node.js workspace-scoped route (verified via grep audit); all 45 workspace-scoped methods across Streamlit `admin_service.py`, `catalog_service.py`, `inventory_service.py`, and `report_service.py` pass `workspace_id=..., user_id=...` to `self.db.transaction(...)`. |
| 5 | **`SET LOCAL ROLE smart_inventory_app`** | **PASS** | Executed transaction-locally inside `PostgresDatabaseAdapter.withWorkspaceContext` (`backend/src/db/databaseAdapter.js:304`) when `asAppRole` (`env.dbUseAppRole`) is true, and inside `DatabaseClient.transaction` (`streamlit_admin/services/supabase_client.py:278`) when `db_use_app_role` is true. *(Requires `proposed_004` in production Supabase before enabling.)* |
| 6 | **Transaction-local user and workspace context** | **PASS** | Both Node.js (`databaseAdapter.js:308-315`) and Streamlit (`supabase_client.py:280-293`) invoke `set_config('app.current_workspace_id', ..., true)` and `set_config('app.current_user_id', ..., true)`. Node.js explicitly sets empty string `''` when omitted so `NULLIF(..., '')` fails closed. |
| 7 | **Server-validated actor identity** | **PASS** | Node.js derives `ctx.user.id` strictly from verified JWT `sub` + live `users.is_active = 1` + live non-revoked `refresh_tokens` session (`rbac.js:187-237`). Streamlit derives `user_id` strictly from server-side `st.session_state` re-validated against live DB on every call (`auth_service.py:resolve_actor`). |
| 8 | **No trust in client-supplied workspace/user identifiers** | **PASS** | Node.js rejects conflicting header/param/query `workspaceId` (`400 WORKSPACE_MISMATCH`), verifies active membership in DB before opening `withWorkspaceContext`, and never accepts a client-supplied `userId`. Cross-tenant header/FK tampering verified blocked (`400`/`403`/`404`). |
| 9 | **Connection-pool safety** | **PASS** | Node.js `PostgresDatabaseAdapter.transaction()` (`databaseAdapter.js:258-295`) checks out a dedicated client, runs `BEGIN` / `COMMIT` / `ROLLBACK`, and passes `releaseErr` to `client.release(releaseErr)` if `ROLLBACK` fails so `pg.Pool` destroys broken sockets. Streamlit `DatabaseClient` (`supabase_client.py:231-251`) rolls back before returning connections to its `LifoQueue` and closes broken/idle/closed sockets. |
| 10 | **Upload authorization behavior** | **PARTIAL** | `POST /api/v1/uploads/images` and Bearer `GET /api/v1/uploads/:fileId` enforce full `smart_inventory_app` RLS (**PASS**). The unauthenticated-header HMAC signed-URL branch of `GET /api/v1/uploads/:fileId?ws=&exp=&sig=` intentionally bypasses user-membership RLS (since `<img>` / `Image.network` sends no user JWT) and instead relies on time-bounded `HMAC-SHA256` (`timingSafeEqual`) + workspace non-`DELETED` check + `WHERE id = ? AND workspace_id = ?`. Classified **PARTIAL** strictly to reflect this documented non-user media exception transparently. |
| 11 | **Workspace `OWNER` lifecycle policies (`RLS-DEF-003`)** | **PASS** *(isolated PG17)* | `proposed_005_workspaces_owner_rls_policy.sql` replaces monolithic `FOR ALL` with `workspaces_select_member`, `workspaces_insert_creator`, and `workspaces_update_owner` (`id = app_current_workspace_id() AND app_is_active_workspace_owner(id)`). Verified in isolated PG17: original & promoted 2nd `OWNER` succeed; `ADMIN`/`MANAGER`/`STAFF`/`GUEST`/demoted creator get `0` rows. *(Pending owner approval for production Supabase.)* |
| 12 | **Creator immutability protection** | **PASS** *(isolated PG17)* | `trg_workspaces_immutable_creator` in `proposed_005` raises `SQLSTATE 42501` if `UPDATE workspaces` attempts to mutate `id` or `created_by_user_id`. Verified in `rls_complete_remediation.test.js`. *(Pending owner approval for production Supabase.)* |
| 13 | **Default-deny behavior where applicable** | **PASS** | All 21 RLS tables use `ENABLE` + `FORCE ROW LEVEL SECURITY` with no `PUBLIC` grants; missing context returns `0` rows / `42501`; `proposed_005` omits any `FOR DELETE` policy on `workspaces`, causing PostgreSQL to default-deny physical `DELETE FROM workspaces` (`rowCount === 0` even for active `OWNER`). |

---

## 6. Independent Review of Proposed SQL Files (Phase A3)

> **CRITICAL NOTICE:** Both SQL files below are **PROPOSED, UNAPPROVED PRODUCTION CHANGES**. They are stored intentionally under `docs/final_security/` (outside `backend/supabase/migrations/`), were **NOT** executed on production Supabase, and require explicit project-owner review and manual execution in Supabase Dashboard.

### 6.1 `docs/final_security/proposed_004_grant_app_role.sql` *(PROPOSED — UNAPPROVED)*
- **SQL Syntax & Behavior:** Valid PostgreSQL 16/17 `DO $$ ... GRANT smart_inventory_app TO postgres WITH INHERIT FALSE, SET TRUE ... $$`. Grants `SET` role-switching privilege to `postgres` without auto-inheriting `smart_inventory_app` on login.
- **Dependencies & Execution Order:** Requires `002_rls_and_workspace_isolation.sql` (role `smart_inventory_app` must already exist). Must be applied **first** (before `proposed_005` activation / before enabling `DB_USE_APP_ROLE=true`).
- **Safe for Independent Review:** **Yes** — idempotent, single-privilege grant, does not alter table schemas or data, includes optional read-only rolled-back verification snippet.
- **Production-Owner Confirmations Required:**
  1. Confirm production `DATABASE_URL` connects as the `postgres` role (if using a custom login role, substitute that role name in `GRANT smart_inventory_app TO <role>`).
  2. Confirm Supabase project runs PostgreSQL 16+ (previously observed as PostgreSQL 17.6).

### 6.2 `docs/final_security/proposed_005_workspaces_owner_rls_policy.sql` *(PROPOSED — UNAPPROVED)*
- **SQL Syntax & Behavior:** Valid PostgreSQL 17 SQL (`SECURITY DEFINER` helpers with `SET search_path = public, pg_temp`, `REVOKE ALL FROM PUBLIC`, `GRANT EXECUTE TO smart_inventory_app`, PL/pgSQL `BEFORE UPDATE` immutability trigger, explicit per-command `SELECT`/`INSERT`/`UPDATE` policies, default-deny `DELETE`).
- **Dependencies & Execution Order:** Requires `001_initial_schema.sql` and `002_rls_and_workspace_isolation.sql`. Apply **after** `proposed_004_grant_app_role.sql` and **before** enabling `DB_USE_APP_ROLE=true` in production.
- **Safe for Independent Review:** **Yes** — idempotent (`CREATE OR REPLACE`, `DROP ... IF EXISTS`), includes explicit rollback SQL reference in comments, tested end-to-end in isolated PostgreSQL 17.
- **Production-Owner Confirmations Required:**
  1. Confirm all legitimate active production user accounts have `users.is_active = 1` (enforced by schema default `SMALLINT NOT NULL DEFAULT 1`, but owner should confirm no legacy manual rows violate it).
  2. Confirm no external admin tool performs physical `DELETE FROM workspaces` or modifies `workspaces.created_by_user_id`.

---

## 7. Remaining Limitations & Production Activation Restrictions

1. **Production Supabase RLS Activation is NOT Active Yet (`BLOCKED` pending owner approval):** `DB_USE_APP_ROLE` remains `false` by default until the owner manually applies `proposed_004` + `proposed_005` in Supabase SQL Editor and sets `DB_USE_APP_ROLE=true` in deployment environments.
2. **HMAC Signed-URL Media Downloads (`GET /api/v1/uploads/:fileId?ws=...&exp=...&sig=...`):** Non-user media read path relies on HMAC-SHA256 verification and explicit `workspace_id` filtering rather than user-context PostgreSQL RLS.
3. **Streamlit `update_workspace_status` Minor Hardening Note:** `streamlit_admin/services/admin_service.py:176` enforces `actor.role != "OWNER"` before `UPDATE workspaces` (and `proposed_005` enforces it in PostgreSQL), though unlike Node.js (`workspaceRoutes.js:183`) it does not explicitly assert `rowcount > 0`. Low severity, non-blocking.

---

## 8. Final Security Status

- **Application-Level RLS Implementation & Documentation Consistency:** **PASS**
- **Isolated PostgreSQL 17 Security Regression (16/16 scenarios):** **PASS** (see freshly executed test results in `docs/final_qa/SMART_INVENTORY_FINAL_TEST_RESULTS.md`)
- **Production Supabase Runtime RLS Activation:** **BLOCKED** (requires explicit project-owner approval and manual execution of `proposed_004` + `proposed_005`)
