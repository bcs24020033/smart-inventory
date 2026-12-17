# Smart Inventory — SEC-ST-003 Complete RLS Remediation Report

**Document ID:** `SEC-ST-003-COMPLETE-REMEDIATION`  
**Date:** 2026-12-17  
**Branch:** `feature/streamlit-web-admin-migration`  
**Git HEAD (unchanged):** `b1bf23630ecec97c9072854cf85f5b2f7f5f3746`  
**Production Database Modified:** **NO** (zero SQL executed on live Supabase; proposed SQL files stored outside `backend/supabase/migrations/`)  
**Git History Modified:** **NO** (no commit, push, merge, rebase, or reset performed)

---

## 1. Executive Summary & Overall Status Matrix

This report documents the complete application-level and proposed-policy remediation for **SEC-ST-003 (PostgreSQL Row Level Security Runtime Enforcement)** across all three server-side PostgreSQL consumers in Smart Inventory:
- **Node.js User Backend** (`:4000`, `SERVICE_ROLE=user`)
- **Node.js Admin Backend** (`:4001`, `SERVICE_ROLE=admin`)
- **Python Streamlit Web Admin** (`streamlit_admin/`)

| Area / Defect ID | Scope | Status | Summary |
| :--- | :--- | :---: | :--- |
| **RLS-DEF-001** | Streamlit Web Admin bootstrap vs. workspace-scoped RLS | **PASS** | Preserved and re-verified (`33/33` Streamlit pytest PASS). Pre-workspace auth/discovery/creation uses `force_app_role=False`; all workspace-scoped reads/writes run under `SET LOCAL ROLE smart_inventory_app` when `DB_USE_APP_ROLE=true`. |
| **RLS-DEF-002** | Node.js User & Admin Backend route-level RLS adoption | **PASS** | Added `DB_USE_APP_ROLE` (`env.dbUseAppRole`), pool-safe `PostgresDatabaseAdapter.transaction()` / `withWorkspaceContext()`, and `withAuthorizedWorkspace()`. All **44** unique workspace-scoped `(METHOD, path)` endpoints (**43** unconditionally RLS-scoped + **1** dual-branch `GET /api/v1/uploads/:fileId` Bearer-RLS / HMAC-signed-URL), totaling **78** route registrations across User (`36`) and Admin (`42`) Backends, execute inside single RLS transactions using server-validated `ctx.workspace.id` and `ctx.user.id`. See reconciled breakdown in `SEC_ST_003_DOCUMENTATION_CONSISTENCY_AUDIT.md`. |
| **RLS-DEF-003** | Promoted second `OWNER` workspace lifecycle RLS policy | **PASS** | Authored `docs/final_security/proposed_005_workspaces_owner_rls_policy.sql` (outside auto-migrations) splitting `workspaces` into `SELECT` (active member), `INSERT` (active creator), `UPDATE` (active `OWNER` + matching `app.current_workspace_id`), default-deny `DELETE`, and creator immutability trigger. Verified in isolated PostgreSQL 17. |
| **Isolated PG17 Security Regression (16/16)** | End-to-end HTTP + direct PostgreSQL 17 RLS verification | **PASS** | All 16 mandatory security scenarios verified in isolated PostgreSQL 17 (`PGlite`): `42/42` Node.js backend tests PASS, `33/33` Streamlit tests PASS. |
| **Live Production Supabase RLS Activation** | Applying `proposed_004` + `proposed_005` on live Supabase & enabling `DB_USE_APP_ROLE=true` | **BLOCKED** | Intentionally blocked pending explicit owner approval and manual SQL execution in Supabase Dashboard (out of scope for this task). |

---

## 2. Repository & Environment Baseline

- **Workspace Path:** `C:\Users\Ling\StudioProjects\smart_inventory`
- **Active Branch:** `feature/streamlit-web-admin-migration`
- **HEAD Commit:** `b1bf23630ecec97c9072854cf85f5b2f7f5f3746` (verified unchanged before and after remediation)
- **Prior Verification Baseline:** `docs/final_security/SEC_ST_003_RLS_RUNTIME_FINAL_VERIFICATION.md`
- **Isolated Verification Engine:** Embedded PostgreSQL 17 (`@electric-sql/pglite`) executing actual Supabase migrations `001_initial_schema.sql`, `002_rls_and_workspace_isolation.sql`, `003_seed_uoms_and_conversions.sql`, plus `docs/final_security/proposed_005_workspaces_owner_rls_policy.sql`.
- **No Production Side Effects:** Neither `proposed_004_grant_app_role.sql` nor `proposed_005_workspaces_owner_rls_policy.sql` was placed in `backend/supabase/migrations/` or executed against production Supabase.

---

## 3. Complete Route-to-Database-Operation RLS Mapping

Every HTTP endpoint registered across `backend/src/app.js` (both **User Backend** `:4000` and **Admin Backend** `:4001`) and every database service path in `streamlit_admin/` was audited and classified below.

### 3.1 Workspace-Scoped Routes (Enforcing PostgreSQL RLS via `withAuthorizedWorkspace` + `DB_USE_APP_ROLE`)

*(Statistics reconciled in `SEC_ST_003_DOCUMENTATION_CONSISTENCY_AUDIT.md`: **54** unique `(METHOD, path)` endpoints across **45** URL path templates; **98** total route registrations across User Backend (`46`) and Admin Backend (`52`); **44** unique workspace-scoped endpoints = **43** unconditionally RLS-scoped + **1** dual-branch `GET /api/v1/uploads/:fileId`; **78** workspace-scoped route registrations = `36` User + `42` Admin; **10** non-workspace endpoints = `20` registrations.)*

All 44 unique workspace-scoped endpoints below validate JWT signature/expiry/audience/realm, live `users.is_active = 1`, live non-revoked `refresh_tokens` session (`SEC-01`), header/param/query `workspaceId` agreement, Guest isolation, workspace status (`ACTIVE`/`ARCHIVED`/`DELETED`), live `ACTIVE` membership, and RBAC permission, then execute **all** SQL operations inside a single transaction with `SET LOCAL ROLE smart_inventory_app` (when `DB_USE_APP_ROLE=true`) and transaction-local `app.current_workspace_id` + `app.current_user_id` (with `GET /api/v1/uploads/:fileId` additionally supporting a non-user HMAC-signed URL branch documented in Section 3.2).

| # | Method & Endpoint | Backend(s) | Route File | Primary Tables Touched | RLS Enforcement |
| :-: | :--- | :--- | :--- | :--- | :---: |
| 1 | `GET /api/v1/notifications` | User, Admin | `workspaceRoutes.js` | `notifications`, `notification_reads` | **PASS** |
| 2 | `POST /api/v1/notifications/:notificationId/read` | User, Admin | `workspaceRoutes.js` | `notifications`, `notification_reads` | **PASS** |
| 3 | `GET /api/v1/admin/overview` | Admin | `workspaceRoutes.js` | `workspace_memberships`, `custom_roles`, `audit_logs` | **PASS** |
| 4 | `PATCH /api/v1/workspaces/:workspaceId/status` | Admin | `workspaceRoutes.js` | `workspaces`, `audit_logs` | **PASS** |
| 5 | `GET /api/v1/workspaces/:workspaceId/members` | Admin | `workspaceRoutes.js` | `workspace_memberships`, `users`, `custom_roles` | **PASS** |
| 6 | `POST /api/v1/workspaces/:workspaceId/members` | Admin | `workspaceRoutes.js` | `users`, `workspace_memberships`, `custom_roles`, `audit_logs` | **PASS** |
| 7 | `PATCH /api/v1/workspaces/:workspaceId/members/:memberId` | Admin | `workspaceRoutes.js` | `workspace_memberships`, `custom_roles`, `users`, `audit_logs` | **PASS** |
| 8 | `GET /api/v1/workspaces/:workspaceId/custom-roles` | Admin | `workspaceRoutes.js` | `custom_roles` | **PASS** |
| 9 | `POST /api/v1/workspaces/:workspaceId/custom-roles` | Admin | `workspaceRoutes.js` | `custom_roles`, `audit_logs` | **PASS** |
| 10 | `GET /api/v1/audit-logs` | Admin | `workspaceRoutes.js` | `audit_logs`, `users` | **PASS** |
| 11 | `GET /api/v1/units` | User, Admin | `catalogRoutes.js` | `units_of_measure`, `unit_conversions` | **PASS** |
| 12 | `POST /api/v1/unit-conversions` | User, Admin | `catalogRoutes.js` | `units_of_measure`, `unit_conversions`, `audit_logs` | **PASS** |
| 13 | `GET /api/v1/warehouses` | User, Admin | `catalogRoutes.js` | `warehouses`, `storage_locations` | **PASS** |
| 14 | `POST /api/v1/warehouses` | User, Admin | `catalogRoutes.js` | `warehouses`, `audit_logs` | **PASS** |
| 15 | `POST /api/v1/locations` | User, Admin | `catalogRoutes.js` | `warehouses`, `storage_locations`, `audit_logs` | **PASS** |
| 16 | `GET /api/v1/categories` | User, Admin | `catalogRoutes.js` | `categories` | **PASS** |
| 17 | `POST /api/v1/categories` | User, Admin | `catalogRoutes.js` | `categories`, `audit_logs` | **PASS** |
| 18 | `PATCH /api/v1/categories/:categoryId` | User, Admin | `catalogRoutes.js` | `categories`, `audit_logs` | **PASS** |
| 19 | `GET /api/v1/products` | User, Admin | `catalogRoutes.js` | `products`, `product_packaging_configurations` | **PASS** |
| 20 | `POST /api/v1/products` | User, Admin | `catalogRoutes.js` | `categories`, `units_of_measure`, `products`, `audit_logs` | **PASS** |
| 21 | `PATCH /api/v1/products/:productId` | User, Admin | `catalogRoutes.js` | `products`, `categories`, `inventory_balances`, `physical_batches`, `stock_transactions`, `audit_logs` | **PASS** |
| 22 | `POST /api/v1/products/:productId/packaging` | User, Admin | `catalogRoutes.js` | `products`, `units_of_measure`, `product_packaging_configurations`, `audit_logs` | **PASS** |
| 23 | `GET /api/v1/batches` | User, Admin | `catalogRoutes.js` | `physical_batches` | **PASS** |
| 24 | `POST /api/v1/batches` | User, Admin | `catalogRoutes.js` | `products`, `physical_batches`, `audit_logs` | **PASS** |
| 25 | `PATCH /api/v1/batches/:batchId/quarantine` | User, Admin | `catalogRoutes.js` | `physical_batches`, `audit_logs` | **PASS** |
| 26 | `GET /api/v1/inventory/balances` | User, Admin | `inventoryRoutes.js` | `inventory_reservations`, `inventory_balances`, `products`, `units_of_measure`, `storage_locations`, `physical_batches` | **PASS** |
| 27 | `GET /api/v1/inventory/transactions` | User, Admin | `inventoryRoutes.js` | `stock_transactions`, `products`, `storage_locations`, `physical_batches`, `units_of_measure`, `users`, `transaction_reversals` | **PASS** |
| 28 | `POST /api/v1/inventory/movements` | User, Admin | `inventoryRoutes.js` | `inventory_reservations`, `products`, `storage_locations`, `physical_batches`, `inventory_balances`, `stock_transactions`, `notifications`, `audit_logs` | **PASS** |
| 29 | `POST /api/v1/inventory/disposals/:transactionId/decision` | User, Admin | `inventoryRoutes.js` | `inventory_reservations`, `stock_transactions`, `inventory_balances`, `audit_logs` | **PASS** |
| 30 | `POST /api/v1/inventory/reversals` | User, Admin | `inventoryRoutes.js` | `inventory_reservations`, `stock_transactions`, `products`, `transaction_reversals`, `inventory_balances`, `audit_logs` | **PASS** |
| 31 | `GET /api/v1/inventory/reservations` | User, Admin | `inventoryRoutes.js` | `inventory_reservations`, `inventory_balances`, `products`, `storage_locations`, `physical_batches`, `users` | **PASS** |
| 32 | `POST /api/v1/inventory/reservations` | User, Admin | `inventoryRoutes.js` | `inventory_reservations`, `products`, `storage_locations`, `physical_batches`, `inventory_balances`, `audit_logs` | **PASS** |
| 33 | `POST /api/v1/inventory/reservations/:reservationId/release` | User, Admin | `inventoryRoutes.js` | `inventory_reservations`, `inventory_balances`, `audit_logs` | **PASS** |
| 34 | `GET /api/v1/transfers` | User, Admin | `inventoryRoutes.js` | `stock_transfers`, `products`, `physical_batches`, `storage_locations` | **PASS** |
| 35 | `POST /api/v1/transfers` | User, Admin | `inventoryRoutes.js` | `products`, `storage_locations`, `physical_batches`, `stock_transfers`, `audit_logs` | **PASS** |
| 36 | `POST /api/v1/transfers/:transferId/ship` | User, Admin | `inventoryRoutes.js` | `inventory_reservations`, `stock_transfers`, `products`, `physical_batches`, `inventory_balances`, `stock_transactions`, `audit_logs` | **PASS** |
| 37 | `POST /api/v1/transfers/:transferId/receive` | User, Admin | `inventoryRoutes.js` | `inventory_reservations`, `stock_transfers`, `products`, `inventory_balances`, `stock_transactions`, `notifications`, `audit_logs` | **PASS** |
| 38 | `POST /api/v1/transfers/:transferId/approve-variance` | User, Admin | `inventoryRoutes.js` | `stock_transfers`, `stock_transactions`, `products`, `audit_logs` | **PASS** |
| 39 | `GET /api/v1/reports/dashboard` | User, Admin | `reportRoutes.js` | `inventory_reservations`, `products`, `warehouses`, `storage_locations`, `workspace_memberships`, `inventory_balances`, `physical_batches`, `stock_transactions`, `stock_transfers`, `categories` | **PASS** |
| 40 | `GET /api/v1/reports/export` | User (`balances`/`transactions`), Admin (`+audit`) | `reportRoutes.js` | `inventory_reservations`, `inventory_balances`, `stock_transactions`, `audit_logs`, `products`, `storage_locations`, `physical_batches`, `users` | **PASS** |
| 41 | `GET /api/v1/sync/pull` | User | `syncRoutes.js` | `inventory_reservations`, `sync_cursors`, + all 14 tenant snapshot tables | **PASS** |
| 42 | `POST /api/v1/sync/mutations` | User | `syncRoutes.js` | `sync_idempotency_keys` + savepoint-isolated domain mutation tables | **PASS** |
| 43 | `POST /api/v1/uploads/images` | User, Admin | `uploadRoutes.js` | `uploaded_files`, `audit_logs` (auth gate runs before reading stream; DB writes run inside `withWorkspaceContext` with disk cleanup on rollback) | **PASS** |
| 44 | `GET /api/v1/uploads/:fileId` (**Bearer Auth branch**) | User, Admin | `uploadRoutes.js` | `uploaded_files` (strictly RLS-scoped via `withAuthorizedWorkspace`) | **PASS** |

### 3.2 Narrowly Classified Pre-Workspace Auth / Bootstrap / Non-User Endpoints

These endpoints legitimately operate outside a single tenant `app.current_workspace_id` context (pre-authentication, cross-workspace membership discovery, initial workspace creation bootstrap, or HMAC-signed media token delivery). None weaken RLS for tenant operations.

| Endpoint | Backend(s) | Route File | Classification & Justification |
| :--- | :--- | :--- | :--- |
| `GET /api/v1/health` | User, Admin | `app.js` | Public liveness probe (`SELECT 1`); zero tenant data accessed. |
| `POST /api/v1/auth/login` | User, Admin | `authRoutes.js` | Pre-workspace authentication: validates `users`, creates `refresh_tokens`, discovers all active memberships across workspaces (`getUserWorkspaces`). |
| `POST /api/v1/auth/register` | User | `authRoutes.js` | Pre-workspace bootstrap: creates `users`, initial `workspaces`, initial `OWNER` `workspace_memberships`, default warehouse/location/category, and `audit_logs`. |
| `POST /api/v1/auth/guest` | User | `authRoutes.js` | Pre-workspace Guest Demo session issuance (disabled in production unless `ENABLE_GUEST_DEMO=true`). |
| `POST /api/v1/auth/refresh` | User, Admin | `authRoutes.js` | Pre-workspace refresh token rotation (`refresh_tokens`, `users`, cross-workspace discovery). |
| `POST /api/v1/auth/logout` | User, Admin | `authRoutes.js` | Session revocation (`refresh_tokens`). |
| `GET /api/v1/auth/me` | User, Admin | `authRoutes.js` | Authenticated user identity + cross-workspace active membership discovery. |
| `POST /api/v1/auth/change-password` | User, Admin | `authRoutes.js` | Global user credential rotation (`users`, `refresh_tokens`). |
| `GET /api/v1/workspaces` | User, Admin | `workspaceRoutes.js` | Cross-workspace discovery: lists all active non-deleted workspaces belonging to `user.id`. |
| `POST /api/v1/workspaces` | User, Admin | `workspaceRoutes.js` | Initial workspace bootstrap: inserts new `workspaces` + first `OWNER` `workspace_memberships` + `WORKSPACE_CREATED` audit row (mirrors `RLS-DEF-001` bootstrap contract). |
| `GET /api/v1/uploads/:fileId` (**HMAC Signed-URL branch**) | User, Admin | `uploadRoutes.js` | Non-user HMAC-authenticated media download (`?ws=...&exp=...&sig=...` used by `<img src>` / Flutter `Image.network` where no Bearer JWT is sent). Verifies `HMAC-SHA256` (`timingSafeEqual`) over `upload:${fileId}:${workspaceId}:${exp}`, expiry timestamp, non-`DELETED` workspace status, and `uploaded_files.id = ? AND workspace_id = ?`. |

---

## 4. `RLS-DEF-001` Review & Preservation (Streamlit Web Admin)

The completed `RLS-DEF-001` remediation in `streamlit_admin/` was reviewed and re-tested with zero regressions:
- `streamlit_admin/services/auth_service.py`: `authenticate_admin`, `verify_live_session`, and `list_user_admin_workspaces` explicitly pass `force_app_role=False` for legitimate pre-workspace authentication and cross-workspace discovery.
- `streamlit_admin/services/admin_service.py`: `create_workspace` explicitly passes `force_app_role=False` for initial workspace + `OWNER` membership bootstrap; all workspace-scoped governance, catalog, inventory, transfer, and report operations use `db.transaction(workspace_id=..., user_id=...)`, which executes `SET LOCAL ROLE smart_inventory_app` and transaction-local `set_config` when `DB_USE_APP_ROLE=true`.
- `streamlit_admin/tests/test_rls_runtime_security.py` (`4/4` tests) and full Streamlit suite (`33/33` tests) remain **PASS**.

---

## 5. `RLS-DEF-002` Remediation Details (Node.js User & Admin Backends)

1. **Runtime Flag (`backend/src/config/env.js`, `backend/.env.example`):**
   - Added `dbUseAppRole` (`overrides.dbUseAppRole ?? process.env.DB_USE_APP_ROLE === 'true'`, defaulting to `false` for backward compatibility with local SQLite and un-granted PostgreSQL databases, and strictly enforceable when set to `true`).
2. **Pool-Safe Transaction & Fail-Closed RLS Context (`backend/src/db/databaseAdapter.js`):**
   - Hardened `PostgresDatabaseAdapter.transaction()`: if `ROLLBACK` itself throws (e.g., broken TCP socket), `client.release(rbErr)` is invoked so `pg.Pool` destroys the connection rather than returning a potentially dirty session/role to the pool.
   - Hardened `PostgresDatabaseAdapter.withWorkspaceContext({ workspaceId, userId, asAppRole })`: always sets BOTH `app.current_workspace_id` and `app.current_user_id` transaction-locally via `set_config(..., true)` (passing `''` when omitted, which `NULLIF(..., '')` normalizes to `NULL` so missing context fails closed under PostgreSQL RLS).
3. **Authoritative Workspace RLS Wrapper (`backend/src/security/rbac.js`):**
   - Added `withAuthorizedWorkspace(request, db, env, options, handler)` which runs `resolveWorkspaceContext(...)` first to obtain server-validated `ctx.workspace.id` and `ctx.user.id` (rejecting mismatched client headers/params/queries, revoked sessions, disabled users, revoked memberships, and unauthorized roles), then executes `handler(ctx, tx)` inside `db.withWorkspaceContext({ workspaceId: ctx.workspace.id, userId: ctx.user.id, asAppRole: Boolean(env.dbUseAppRole) })`.
4. **Route-Level Adoption Across All 6 Workspace Route Modules:**
   - Updated `workspaceRoutes.js`, `catalogRoutes.js`, `inventoryRoutes.js`, `reportRoutes.js`, `syncRoutes.js`, and `uploadRoutes.js` so zero workspace-scoped SQL queries touch the unscoped top-level `db` handle.
   - Added explicit `updateRes.rowCount === 0` detection on `UPDATE workspaces` in both `PATCH /api/v1/workspaces/:workspaceId/status` and sync `WORKSPACE_STATUS` so RLS denials surface cleanly as `403 WORKSPACE_UPDATE_DENIED`.
   - **Savepoint-Safe Offline Sync Idempotency (`syncRoutes.js`):**
     - `POST /api/v1/sync/mutations` runs entirely inside `withAuthorizedWorkspace`.
     - Claiming `PROCESSING` in `sync_idempotency_keys` uses a nested savepoint (`tx.transaction`), translating cross-workspace primary-key collisions (where RLS hides the other tenant's row) cleanly into `403 IDEMPOTENCY_KEY_SCOPE_MISMATCH`.
     - Executing `dispatchSyncMutation` uses a nested savepoint (`tx.transaction`): `4xx` `DomainError`s roll back all domain writes to the savepoint while committing `state = 'FAILED'` in `sync_idempotency_keys` before re-throwing; `5xx` errors roll back the entire outer transaction atomically.

---

## 6. `RLS-DEF-003` Policy Design & Security Analysis

**File:** `docs/final_security/proposed_005_workspaces_owner_rls_policy.sql` (intentionally placed outside `backend/supabase/migrations/`).

### Root Cause of Original Defect
In `002_rls_and_workspace_isolation.sql`, `workspaces_member_access` used a single `FOR ALL` policy with `WITH CHECK (created_by_user_id = app_current_user_id())`. Under `smart_inventory_app`, this:
1. Blocked a promoted second active `OWNER` from performing legitimate `UPDATE workspaces` lifecycle transitions (`42501`).
2. Allowed a demoted original creator to still satisfy `created_by_user_id = app_current_user_id()` at the database layer.
3. Permitted physical `DELETE FROM workspaces` for any active member under `FOR ALL`.

### Proposed Replacement Design (`proposed_005_workspaces_owner_rls_policy.sql`)
1. **Hardened `app_is_active_workspace_member(target_workspace_id TEXT)`:** `SECURITY DEFINER`, `SET search_path = public, pg_temp`, verifies `workspace_memberships.status = 'ACTIVE'` **and** `users.is_active = 1`.
2. **New `app_is_active_workspace_owner(target_workspace_id TEXT)`:** `SECURITY DEFINER`, `SET search_path = public, pg_temp`, verifies `workspace_memberships.role = 'OWNER'`, `status = 'ACTIVE'`, **and** `users.is_active = 1`. `REVOKE ALL FROM PUBLIC`, `GRANT EXECUTE TO smart_inventory_app`.
3. **Explicit Per-Command RLS Policies on `workspaces` (`TO smart_inventory_app`):**
   - `workspaces_select_member` (`FOR SELECT`): `USING (public.app_is_active_workspace_member(id))`
   - `workspaces_insert_creator` (`FOR INSERT`): `WITH CHECK (public.app_current_user_id() IS NOT NULL AND created_by_user_id = public.app_current_user_id() AND active user exists)`
   - `workspaces_update_owner` (`FOR UPDATE`): `USING (id = public.app_current_workspace_id() AND public.app_is_active_workspace_owner(id)) WITH CHECK (id = public.app_current_workspace_id() AND public.app_is_active_workspace_owner(id))`
   - **`DELETE` Policy:** Intentionally omitted (PostgreSQL RLS default-denies physical `DELETE FROM workspaces` for all roles including `OWNER`, enforcing soft-delete `status = 'DELETED'`).
4. **Immutability Trigger (`trg_workspaces_immutable_creator`):** Blocks any `UPDATE` attempting to alter `workspaces.id` or `workspaces.created_by_user_id` (`SQLSTATE 42501`).

---

## 7. Isolated PostgreSQL 17 Verification Matrix (16/16 Mandatory Scenarios)

| # | Mandatory Security Requirement | Verification Test(s) | Status |
| :-: | :--- | :--- | :---: |
| 1 | Workspace A cannot read Workspace B | `rls_runtime_security.test.js` (all 21 tables) + `rls_complete_remediation.test.js` (HTTP User/Admin Backends) | **PASS** |
| 2 | Workspace A cannot modify Workspace B | `rls_runtime_security.test.js` (all 21 tables) + `rls_complete_remediation.test.js` (cross-ws product/upload/workspace UPDATE) | **PASS** |
| 3 | User A cannot impersonate User B | `rls_runtime_security.test.js` (`notification_reads`, non-member context spoofing) | **PASS** |
| 4 | Missing workspace context denies protected access | `rls_runtime_security.test.js` + `rls_complete_remediation.test.js` (`workspaceId: '', userId: ''` -> 0 rows / `42501`) | **PASS** |
| 5 | Expired/revoked membership denies access | `rls_runtime_security.test.js` + `rls_complete_remediation.test.js` (live HTTP `403` + direct RLS 0 rows + disabled user `is_active = 0` -> 0 rows) | **PASS** |
| 6 | Client-supplied workspace ID cannot override authenticated context | `rls_complete_remediation.test.js` (header/query mismatch `400`, cross-tenant header `403`, cross-tenant body FK `404`) | **PASS** |
| 7 | User Backend requests enforce RLS (`dbUseAppRole=true`) | `rls_complete_remediation.test.js` (instrumented `current_user === 'smart_inventory_app'` + GUC assertions across catalog, inventory, reports, notifications, uploads, sync) | **PASS** |
| 8 | Admin Backend requests enforce RLS (`dbUseAppRole=true`) | `rls_complete_remediation.test.js` (instrumented `current_user === 'smart_inventory_app'` + GUC assertions across overview, audit logs, audit CSV export, members, lifecycle status) | **PASS** |
| 9 | Streamlit continues enforcing RLS when `DB_USE_APP_ROLE=true` | `streamlit_admin/tests/test_rls_runtime_security.py` (4/4 PASS) + full Streamlit pytest (`33/33` PASS) | **PASS** |
| 10 | Pooled connection reuse does not leak role or context | `rls_runtime_security.test.js` + `rls_complete_remediation.test.js` (workspace switch + `pg.Pool` broken-rollback client destruction) | **PASS** |
| 11 | Rollback clears role and transaction-local settings | `rls_runtime_security.test.js` + `rls_complete_remediation.test.js` (`current_user` restored, GUCs reset to `NULL`) | **PASS** |
| 12 | Offline sync remains idempotent under RLS | `rls_complete_remediation.test.js` (`POST /api/v1/sync/mutations` first run, exact replay, payload mismatch `409`, cross-workspace key collision `403`, `4xx` savepoint rollback + `FAILED` replay, `GET /api/v1/sync/pull` + `sync_cursors`) | **PASS** |
| 13 | Original OWNER can perform permitted lifecycle operations | `rls_complete_remediation.test.js` (`PATCH /api/v1/workspaces/:id/status` `ARCHIVED` & `ACTIVE` -> `200` under `smart_inventory_app`) | **PASS** |
| 14 | Promoted second OWNER can perform permitted lifecycle operations | `rls_complete_remediation.test.js` (promote co-owner -> `PATCH /api/v1/workspaces/:id/status` `ARCHIVED` & `ACTIVE` -> `200` under `proposed_005`) | **PASS** |
| 15 | Non-OWNER roles (`ADMIN`, `MANAGER`, `STAFF`, `GUEST`, demoted creator) cannot perform OWNER-only lifecycle operations | `rls_complete_remediation.test.js` (HTTP `403 OWNER_REQUIRED` + direct PostgreSQL RLS `rowCount === 0` for `ADMIN`/`MANAGER`/`STAFF`/`GUEST`/demoted creator + `DELETE` denied + `created_by_user_id` mutation `42501`) | **PASS** |
| 16 | GUEST remains read-only and isolated under RLS | `rls_complete_remediation.test.js` (`ws_guest_demo` reads `200` under `smart_inventory_app`, cross-tenant `403 GUEST_WORKSPACE_ISOLATED`, writes `403 GUEST_READ_ONLY`) | **PASS** |

---

## 8. Full Automated Regression Suite Results

| Test Suite | Command | Result | Status |
| :--- | :--- | :--- | :---: |
| **Node.js Backend (All Suites)** | `npm.cmd test` (in `backend/`) | **42 / 42 PASS** (`0` failed, `0` skipped, ~20.7s) | **PASS** |
| **Python Streamlit Admin (Compile + Pytest)** | `python -m compileall -q streamlit_admin; python -m pytest streamlit_admin/tests -v` | **33 / 33 PASS** (`0` failed, `0` skipped, ~8.8s) | **PASS** |

---

## 9. Files Modified & Created

### Modified Application Files
- `backend/src/config/env.js` — Added `dbUseAppRole` (`DB_USE_APP_ROLE`).
- `backend/.env.example` — Documented `DB_USE_APP_ROLE=false`.
- `backend/src/db/databaseAdapter.js` — Hardened `PostgresDatabaseAdapter.transaction()` broken-rollback pool client eviction and fail-closed `withWorkspaceContext()` GUC assignment.
- `backend/src/security/rbac.js` — Added `withAuthorizedWorkspace()`.
- `backend/src/routes/workspaceRoutes.js` — Adopted `withAuthorizedWorkspace()` across all workspace-scoped user/admin governance routes + `rowCount === 0` guard.
- `backend/src/routes/catalogRoutes.js` — Adopted `withAuthorizedWorkspace()` across all 15 catalog/warehouse/unit/batch routes.
- `backend/src/routes/inventoryRoutes.js` — Adopted `withAuthorizedWorkspace()` across all 13 inventory/reservation/transfer routes.
- `backend/src/routes/reportRoutes.js` — Adopted `withAuthorizedWorkspace()` across dashboard & CSV export routes.
- `backend/src/routes/syncRoutes.js` — Adopted `withAuthorizedWorkspace()` + savepoint-safe offline sync idempotency & cross-workspace key collision handling.
- `backend/src/routes/uploadRoutes.js` — Adopted `withWorkspaceContext` for `POST /api/v1/uploads/images` (with disk cleanup on DB rollback) and `withAuthorizedWorkspace()` for Bearer `GET /api/v1/uploads/:fileId`.
- *(Preserved from RLS-DEF-001)* `streamlit_admin/services/auth_service.py`, `streamlit_admin/services/admin_service.py`, `docs/final_security/proposed_004_grant_app_role.sql`.

### Created Security & Verification Artifacts
- `docs/final_security/proposed_005_workspaces_owner_rls_policy.sql` — Proposed split `workspaces` RLS policy (owner-approved manual migration only; outside `backend/supabase/migrations/`).
- `backend/test/rls_complete_remediation.test.js` — End-to-end isolated PostgreSQL 17 HTTP + direct SQL RLS test suite covering `RLS-DEF-002`, `RLS-DEF-003`, and all 16 mandatory security scenarios.
- `docs/final_security/SEC_ST_003_COMPLETE_REMEDIATION_REPORT.md` — This report.

---

## 10. Residual Risks & Operational Boundaries

1. **HMAC-Signed Upload Download (`GET /api/v1/uploads/:fileId?ws=...&exp=...&sig=...`):** Because browser `<img src>` and Flutter `Image.network` requests do not attach user Bearer JWTs, this non-user media download path authenticates via time-bounded `HMAC-SHA256` (`env.jwtSecret`) bound to `(fileId, workspaceId, exp)` and checks `workspaces.status != 'DELETED'` rather than `smart_inventory_app` user-membership RLS. All authenticated Bearer downloads (`Authorization: Bearer ...`) and all image uploads (`POST /api/v1/uploads/images`) enforce full `smart_inventory_app` PostgreSQL RLS.
2. **Production Supabase SQL Activation Not Yet Executed:** Until the project owner manually applies `proposed_004_grant_app_role.sql` and `proposed_005_workspaces_owner_rls_policy.sql` in Supabase Dashboard and flips `DB_USE_APP_ROLE=true` across Streamlit, User Backend, and Admin Backend environments, production runtime queries continue using the default `DB_USE_APP_ROLE=false` mode.

---

## 11. Production Activation Runbook (Owner-Only — Not Yet Executed)

When the owner is ready to activate runtime PostgreSQL RLS on production Supabase:

1. **Step 1 — Role Switch Permission (`proposed_004`):** Review and execute `docs/final_security/proposed_004_grant_app_role.sql` in Supabase Dashboard -> SQL Editor. Confirm `SELECT pg_has_role('postgres', 'smart_inventory_app', 'SET');` returns `true`.
2. **Step 2 — Split Workspaces Owner Policy (`proposed_005`):** Review and execute `docs/final_security/proposed_005_workspaces_owner_rls_policy.sql` in Supabase Dashboard -> SQL Editor. Confirm `workspaces_select_member`, `workspaces_insert_creator`, and `workspaces_update_owner` appear in `pg_policies` for `workspaces` (with no `DELETE` policy).
3. **Step 3 — Enable Runtime Enforcement:** Set `DB_USE_APP_ROLE=true` in:
   - Streamlit Community Cloud Secrets
   - Node.js User Backend environment (`:4000`)
   - Node.js Admin Backend environment (`:4001`)
4. **Step 4 — Post-Activation Smoke Test:** Verify login, workspace switching, catalog/inventory read+write, offline sync pull+push, original & promoted `OWNER` workspace archive/reactivate, and `ADMIN`/`MANAGER`/`STAFF` denial.

---

## 12. Final Readiness Sign-Off

| Gate | Status | Notes |
| :--- | :---: | :--- |
| Application-Level RLS Implementation (Streamlit + User Backend + Admin Backend) | **PASS** | `RLS-DEF-001`, `RLS-DEF-002`, and `RLS-DEF-003` implemented and verified (`42/42` backend + `33/33` Streamlit PASS). |
| Isolated PostgreSQL 17 Security Verification (16/16 Scenarios) | **PASS** | All 16 mandatory security scenarios verified with zero failures. |
| Production Supabase Runtime RLS Activation | **BLOCKED** | Awaiting owner review and manual execution of `proposed_004_grant_app_role.sql` + `proposed_005_workspaces_owner_rls_policy.sql` and `DB_USE_APP_ROLE=true` deployment toggle. |
