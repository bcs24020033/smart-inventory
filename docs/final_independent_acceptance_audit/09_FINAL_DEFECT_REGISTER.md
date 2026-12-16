# 09 — Final Independent Defect Register

Every finding recorded below includes all 11 mandatory audit fields: **Unique ID**, **Severity**, **Affected Subsystem**, **File or API Location**, **Actual Evidence**, **Expected Behavior**, **Actual Behavior**, **Reproduction Steps**, **Impact**, **Recommended Correction**, and **Human Approval Required**.

---

## Summary Table

| Severity | Count | IDs |
| :--- | :---: | :--- |
| **CRITICAL** | 4 | `FAUD-CRIT-01`, `FAUD-CRIT-02`, `FAUD-CRIT-03`, `FAUD-CRIT-04` |
| **HIGH** | 7 | `FAUD-HIGH-01` .. `FAUD-HIGH-07` |
| **MEDIUM** | 9 | `FAUD-MED-01` .. `FAUD-MED-09` |
| **LOW** | 5 | `FAUD-LOW-01` .. `FAUD-LOW-05` |
| **TOTAL** | **25** | |

---

## CRITICAL DEFECTS (4)

### FAUD-CRIT-01 — Flutter Production Offline Fallback Grants Unauthenticated `OWNER` Access
- **Unique ID:** `FAUD-CRIT-01`
- **Severity:** `CRITICAL`
- **Affected Subsystem:** Flutter Mobile / Security
- **File or API Location:** `lib/main.dart:60,74,83`; `lib/services/auth_service_impl.dart:123-155`
- **Actual Evidence:** `main.dart` passes `allowLocalFallback: true` unconditionally in `buildSmartInventoryProviders()`. In `AuthServiceImpl.signIn()`, catching `NetworkApiException` when `_allowLocalFallback == true` mints a synthetic `AuthSession` with `userId: _defaultUserId` (`usr_owner_01` — `OWNER`) for any identifier containing `@` and any string >= 6 characters.
- **Expected Behavior:** Production authentication must never mint an elevated session without verified cryptographic credentials; offline usage must only resume a previously authenticated, securely stored session.
- **Actual Behavior:** Disconnecting network connectivity (or pointing at an unreachable host) lets any arbitrary email/password gain local `OWNER` access.
- **Reproduction Steps:** 1) Turn off backend or disable device network. 2) Open Flutter app `LoginView`. 3) Enter `attacker@invalid.test` + `123456`. 4) Tap Sign In -> authenticated as `usr_owner_01` (`OWNER`).
- **Impact:** Complete authentication bypass and privilege escalation on mobile devices.
- **Recommended Correction:** Default `allowLocalFallback` to `false` in production builds (gate only behind `kDebugMode && kEnableQaTools` or remove entirely; support offline re-entry only via existing persisted `FlutterSecureStorage` session).
- **Human Approval Required:** No (direct security bug fix).

### FAUD-CRIT-02 — Backend Cross-Workspace Tenant Isolation Breaches (`CM-01` / `OPEN-WS-04`)
- **Unique ID:** `FAUD-CRIT-02`
- **Severity:** `CRITICAL`
- **Affected Subsystem:** Backend API / Multi-Tenant Security
- **File or API Location:** `backend/src/routes/syncRoutes.js:58-78`; `backend/src/routes/workspaceRoutes.js:230-240`; `backend/src/security/rbac.js:97-101`
- **Actual Evidence:** Live tests against isolated SQLite reproduced all 3 breaches:
  1. `POST /api/v1/sync/mutations` (`PRODUCT_CREATE` in `ws_apex` with `categoryId: 'cat_leg'` from `ws_legacy`) -> **HTTP `200`**; product row persisted referencing `ws_legacy`'s category.
  2. `PATCH /api/v1/workspaces/:workspaceId/members/:memberId` assigning `ws_apex`'s `crole_qa_auditor` to a member of a different workspace -> **HTTP `200`** (violates CONFIRMED `OPEN-WS-04`).
  3. `GET /api/v1/workspaces/ws_legacy/members` sent by `STAFF` (not a member of `ws_legacy`) with header `X-Workspace-Id: ws_apex` -> **HTTP `200`** returning `ws_apex` members because `rbac.js:97-101` prefers `X-Workspace-Id` over `:workspaceId` without validating equality.
- **Expected Behavior:** Every workspace-scoped foreign key (`categoryId`, `customRoleId`, `baseUnitId`, etc.) must be validated against `ctx.workspace.id`; mismatched `:workspaceId` path param and `X-Workspace-Id` header must be rejected with `400`/`403`.
- **Actual Behavior:** Cross-tenant entity linking and path-vs-header workspace substitution succeed with `200 OK`.
- **Reproduction Steps:** Execute `audit_backend_live.mjs` checks #14, #15, #16 (or `audit_cross_platform_e2e.mjs` Scenario F check #3) against local backend.
- **Impact:** Cross-tenant data corruption, privilege/role leakage (`OPEN-WS-04`), and authorization boundary confusion (`CM-01`).
- **Recommended Correction:** 1) Validate `categoryId` belongs to `ctx.workspace.id` (and `baseUnitId` is non-packaging) in `syncRoutes.js:PRODUCT_CREATE` (better: share `catalogRoutes` service logic). 2) Validate `customRoleId` exists in `custom_roles WHERE id = ? AND workspace_id = ?` in `workspaceRoutes.js:PATCH members`. 3) In `rbac.js:resolveWorkspaceContext`, if both `request.params.workspaceId` and `X-Workspace-Id` are present and unequal, throw `400 WORKSPACE_MISMATCH`.
- **Human Approval Required:** No (enforces confirmed `CM-01` & `OPEN-WS-04`).

### FAUD-CRIT-03 — Flutter Live Backend Login Locks Out All Real Users (`availableWorkspaces == []`)
- **Unique ID:** `FAUD-CRIT-03`
- **Severity:** `CRITICAL`
- **Affected Subsystem:** Flutter Mobile / Cross-Platform Auth Integration
- **File or API Location:** `lib/services/auth_service_impl.dart:119`; `lib/viewmodels/auth_workspace_viewmodel.dart:115-198`; `lib/data/repositories/demo_seed_data.dart`
- **Actual Evidence:** Live execution of `audit_flutter_live_verify_test.dart` (`AUDIT-FLUTTER-1`) against real backend `http://127.0.0.1:4199/api/v1` printed: `signIn=true, sessionUserId=usr_owner, availableWorkspacesCount=0, serverWorkspacesCount=2`. `AuthServiceImpl.lastServerWorkspaces` has zero callers anywhere in `lib/`.
- **Expected Behavior:** Signing in against the real backend should populate `availableWorkspaces` from the server's `/auth/login` (and `/auth/me`) workspace list so the user can select their workspace and enter the app.
- **Actual Behavior:** `AuthWorkspaceViewModel._hydrateState()` queries local seed memberships for `usr_owner`, which never matches seed IDs (`usr_owner_01`..`usr_staff_04`), rendering `"No Active Workspaces"` with only a `"Sign Out"` button.
- **Reproduction Steps:** Start backend; run Flutter app pointed at backend; sign in with `owner@smartinventory.app` + `<DEMO_PASSWORD>`; observe empty `WorkspaceSelectorView`.
- **Impact:** Total functional lockout of the Flutter mobile client against the real backend.
- **Recommended Correction:** Hydrate repository workspaces & active user memberships from `authService.lastServerWorkspaces` (and `/auth/me` on `bootstrapSession`) immediately after login before calling `_hydrateState()`; align seed user IDs or remove seed coupling when online.
- **Human Approval Required:** No.

### FAUD-CRIT-04 — Flutter-to-Backend Sync Protocol Contract Mismatch (12 Broken/Missing Operations + Corrupted Seed Queue)
- **Unique ID:** `FAUD-CRIT-04`
- **Severity:** `CRITICAL`
- **Affected Subsystem:** Flutter Mobile <-> Backend Sync Protocol
- **File or API Location:** `lib/data/repositories/in_memory_inventory_repository.dart:310-1865`; `lib/data/repositories/demo_seed_data.dart`; `backend/src/routes/syncRoutes.js:35-123`
- **Actual Evidence:**
  1. Live proof (`AUDIT-FLUTTER-3A`): Fresh `LocalFileInventoryRepository` seeds `op_seed_01` (`operationType: 'STOCK_MOVEMENT'`, `payload: {}`, fake hash `'sha256_seed_disposal_02'`), which immediately fails on live sync (`attempted=1, failed=1, status=failed`, HTTP `422`).
  2. Live proof (`AUDIT-FLUTTER-3B`): Enqueuing `MEMBER_INVITE` via `repo.inviteMember()` and syncing against live backend fails (`attempted=1, failed=1, status=failed`, HTTP `400 UNSUPPORTED_OPERATION`). Same applies to `MEMBER_ROLE_UPDATE`, `MEMBER_REVOKE`, `WORKSPACE_STATUS`, `PACKAGING_CREATE`, and `BATCH_CREATE` (6 unsupported ops total).
  3. Code audit: `createWarehouse`, `createLocation`, `createCustomRole`, `updateCategory`, `updateProduct`, and `markNotificationRead` (6 write methods) never enqueue any sync operation, causing silent data loss on next `/sync/pull`.
  4. Offline local IDs (`tx_local_*`, `tr_local_*`) do not match backend-generated UUIDs, breaking chained offline ops (`DISPOSAL_DECISION`, `TRANSFER_SHIP`, `REVERSAL`).
- **Expected Behavior:** Every offline-permitted mobile mutation must have an agreed backend sync handler (or explicit online-only restriction), clean initial queue (no broken seed op), and stable client-generated UUIDs or ID reconciliation.
- **Actual Behavior:** First sync fails immediately on `op_seed_01`; 6 operations permanently fail with `400`; 6 operations silently drop on next pull.
- **Reproduction Steps:** Run `audit_flutter_live_verify_test.dart` (`AUDIT-FLUTTER-3`).
- **Impact:** Offline-first mobile sync is non-functional for most workflows beyond basic single-step stock movements.
- **Recommended Correction:** Remove `op_seed_01` from live mode; implement backend sync handlers (or direct online REST calls) for all supported operations; adopt client-generated UUIDv4 IDs validated by backend for offline-created aggregates; add contract tests covering every `operationType`.
- **Human Approval Required:** No (unless changing public API contracts requires team review; adding missing sync handlers aligns to existing contracts).

---

## HIGH DEFECTS (7)

### FAUD-HIGH-01 — Flutter `LocalFileInventoryRepository` Writes to Volatile `systemTemp` & Loses Offline Domain Entities on Restart
- **Unique ID:** `FAUD-HIGH-01`
- **Severity:** `HIGH`
- **Affected Subsystem:** Flutter Mobile / Offline Persistence
- **File or API Location:** `lib/main.dart:133-137`; `lib/data/repositories/local_file_inventory_repository.dart:54-69`
- **Actual Evidence:** `main.dart:136` stores `smart_inventory_offline_state_v1.json` in `Directory.systemTemp` (OS cache dir) instead of `getApplicationDocumentsDirectory()`. `_flushToDisk()` writes ONLY `syncQueue` and `lastServerPull`. Live cold-restart proof (`AUDIT-FLUTTER-2`): `beforeBal=0`, `afterOfflineBal1=3000000`, **`balAfterRestartOffline=0`**, `queueAfterRestart=1`.
- **Expected Behavior:** Offline state must be persisted in non-evictable app storage and retain locally mutated balances/products/transactions across cold restarts while still offline.
- **Actual Behavior:** Restarting offline resets UI inventory balances/entities back to seed/stale state until online pull occurs, and Android OS can evict `systemTemp` cache wiping even the pending queue.
- **Reproduction Steps:** Run `audit_flutter_live_verify_test.dart` (`AUDIT-FLUTTER-2`).
- **Impact:** Offline user confusion, stale local balance checks allowing over-allocation after restart, and potential queue loss on OS cache eviction.
- **Recommended Correction:** Use `path_provider`'s `getApplicationDocumentsDirectory()` immediately; persist full workspace snapshot + local mutations on every write (until formally replaced by approved Drift F2.2).
- **Human Approval Required:** No for temporary JSON directory/serialization fix; **Yes** (F2.1 Gate 1 + Tier-2 Gate 2 + F2.2 sign-off) before starting Drift F2.2.

### FAUD-HIGH-02 — Violation of CONFIRMED `RBAC-01` & `OPEN-WS-07` (`ADMIN` Granted `OWNER`-Only Actions)
- **Unique ID:** `FAUD-HIGH-02`
- **Severity:** `HIGH`
- **Affected Subsystem:** Backend, Web Admin, Flutter Mobile
- **File or API Location:** `backend/src/security/rbac.js:10`; `backend/src/routes/workspaceRoutes.js:77`; `web_admin/src/pages/AdminGovernancePage.tsx:37`; `lib/features/workspace/workspace_admin_view.dart:498`; `lib/data/repositories/in_memory_inventory_repository.dart:606`
- **Actual Evidence:** Live backend tests confirmed `ADMIN` received `201 Created` on `POST /api/v1/workspaces/ws_apex/custom-roles` (violating CONFIRMED `OPEN-WS-07`: OWNER-only) and `200 OK` on `PATCH /api/v1/workspaces/ws_apex/status` (`ARCHIVED`, violating CONFIRMED `RBAC-01`: OWNER-only). Web Admin exposes both controls to `ADMIN`, and Flutter exposes `+ New Role` (Custom Roles) to `ADMIN`.
- **Expected Behavior:** Only `OWNER` may archive/reactivate/delete workspaces (`RBAC-01`) or create/administer Workspace Custom Roles (`OPEN-WS-07`). `ADMIN` must receive HTTP `403` and not see those actions.
- **Actual Behavior:** `ADMIN` succeeds on Backend and sees the controls in UI.
- **Reproduction Steps:** Sign in as `admin@smartinventory.app`, call `POST /api/v1/workspaces/ws_apex/custom-roles` and `PATCH /api/v1/workspaces/ws_apex/status` with `{ status: 'ARCHIVED' }`.
- **Impact:** Privilege escalation violating formally approved governance rules `RBAC-01` and `OPEN-WS-07`.
- **Recommended Correction:** Restrict `role:manage` and `workspace:lifecycle` strictly to `OWNER` in `backend/src/security/rbac.js`, `workspaceRoutes.js`, `AdminGovernancePage.tsx`, `workspace_admin_view.dart`, and `in_memory_inventory_repository.dart`.
- **Human Approval Required:** No (enforces already-confirmed `RBAC-01` and `OPEN-WS-07`).

### FAUD-HIGH-03 — Backend Transfer Variance Approval Writes Zero `TRANSFER_VARIANCE` Ledger Rows (`D20` / `OPEN-TR-07`)
- **Unique ID:** `FAUD-HIGH-03`
- **Severity:** `HIGH`
- **Affected Subsystem:** Backend Inventory Ledger
- **File or API Location:** `backend/src/services/transferService.js:234-277`
- **Actual Evidence:** Both `audit_backend_live.mjs` and `audit_cross_platform_e2e.mjs` (Scenario E) queried SQLite after `POST /api/v1/transfers/:id/approve-variance` (`200 OK`): `SELECT COUNT(*) FROM stock_transactions WHERE transaction_type = 'TRANSFER_VARIANCE' AND reference_id = ?` returned **`0`**, despite `'TRANSFER_VARIANCE'` being declared in `schema.js` CHECK constraint.
- **Expected Behavior:** Per `D20` / `OPEN-TR-07`, approving a transfer variance must write an immutable `TRANSFER_VARIANCE` ledger entry in `stock_transactions` so `TRANSFER_OUT + TRANSFER_IN + TRANSFER_VARIANCE = 0`.
- **Actual Behavior:** Only `stock_transfers.status` and `audit_logs` are updated; the stock ledger is permanently unbalanced by the variance quantity.
- **Reproduction Steps:** Create transfer (`4`), ship (`4`), receive (`2`), receive (`1` + `varianceQuantityScaled: 1`), approve variance; query `stock_transactions`.
- **Impact:** Breaks ledger conservation and financial/inventory auditability (`D20`).
- **Recommended Correction:** Insert a `POSTED` `TRANSFER_VARIANCE` row into `stock_transactions` inside the same `withTransaction` block in `approveTransferVariance()`.
- **Human Approval Required:** No (enforces confirmed `D20`).

### FAUD-HIGH-04 — Backend Production Security Hardening Gaps (Fallback JWT Secret, Auto-Seeded Demo Accounts, Wildcard CORS, Default Invite Password)
- **Unique ID:** `FAUD-HIGH-04`
- **Severity:** `HIGH`
- **Affected Subsystem:** Backend Security / Deployment Config
- **File or API Location:** `backend/src/config/env.js:18-21,32`; `backend/src/app.js:23,34`; `backend/src/routes/workspaceRoutes.js:144`
- **Actual Evidence:** Code inspection confirmed: (1) `env.js:21` falls back to a hardcoded development `jwtSecret` with no fail-fast when `NODE_ENV=production`; (2) `app.js:23` unconditionally runs `seedDatabase(db)` even in `NODE_ENV=production`, seeding 4 active accounts with known `<DEMO_PASSWORD>`; (3) `env.js:32` defaults `CORS_ORIGIN` to `'*'` (`origin: true`); (4) `workspaceRoutes.js:144` assigns hardcoded `<DEFAULT_INVITE_PASSWORD>` when inviting a new user without specifying a password.
- **Expected Behavior:** Production mode must refuse startup without strong `JWT_SECRET` and explicit `CORS_ORIGIN`, must never auto-seed demo accounts, and invited users must receive one-time invite tokens or cryptographically random reset flows (never a hardcoded shared password).
- **Actual Behavior:** Deploying `backend` with default/minimal env vars exposes predictable JWT signing, wildcard CORS, and known demo/invite passwords.
- **Reproduction Steps:** Start backend with `NODE_ENV=production` and unset `JWT_SECRET`/`CORS_ORIGIN`; server boots, seeds 4 demo accounts, and signs JWTs with hardcoded dev secret.
- **Impact:** Critical compromise risk if deployed to any network-accessible environment.
- **Recommended Correction:** Add `NODE_ENV === 'production'` fail-fast assertions in `loadEnv()`, guard `seedDatabase` behind `env.nodeEnv !== 'production' && process.env.SEED_DEMO === 'true'`, and replace default invite passwords with random one-time password/invite-token onboarding.
- **Human Approval Required:** No.

### FAUD-HIGH-05 — Web Admin Missing `D08` Archived Locks, Violates `RBAC-03` Staff Read-Only, & Omits 5 Claimed CRUD Flows
- **Unique ID:** `FAUD-HIGH-05`
- **Severity:** `HIGH`
- **Affected Subsystem:** React Web Admin
- **File or API Location:** `web_admin/src/pages/InventoryOperationsPage.tsx`; `web_admin/src/pages/AdminGovernancePage.tsx`; `web_admin/src/pages/CatalogPage.tsx`; `web_admin/src/api/client.ts:132`
- **Actual Evidence:** Source audit confirmed: (1) `InventoryOperationsPage` does not receive `workspace.status`, leaving all write buttons active on `ARCHIVED` workspaces; (2) `AdminGovernancePage` leaves Invite, Revoke, and `+ Custom Role` active on `ARCHIVED` workspaces; (3) `InventoryOperationsPage` exposes `+ Reserve`, `+ Transfer`, `+ Stock Movement`, `Ship`, `Receive`, `Release` to `STAFF` (violating `RBAC-03` Staff read-only Web Admin subset); (4) Product Edit, Batch Creation, Product Image Upload (`uploadImageBase64` is dead code), Partial Reversals quantity input, and Member Role Edit do not exist despite being claimed complete in `05_WEB_ADMIN_IMPLEMENTATION_REPORT.md`.
- **Expected Behavior:** Web Admin UI must disable all mutations on `ARCHIVED` workspaces (`D08`), enforce `RBAC-03` read-only view for `STAFF`, and deliver all documented admin CRUD flows.
- **Actual Behavior:** Users see active write buttons that fail with `423`/`403` on backend, `STAFF` sees write actions in Web Admin, and 5 claimed CRUD features are absent.
- **Reproduction Steps:** Log into Web Admin as `OWNER` on `ws_legacy` (`ARCHIVED`) -> open Operations/Admin tabs -> mutation buttons are enabled. Log in as `STAFF` on `ws_apex` -> open Operations -> write controls are visible.
- **Impact:** Inconsistent RBAC/lifecycle UX and incomplete admin feature set vs. completion claims.
- **Recommended Correction:** Pass `isArchived` to all pages and disable mutations; hide write controls for `STAFF` per `RBAC-03`; implement the missing CRUD modals or formally descope them.
- **Human Approval Required:** No for `D08`/`RBAC-03` alignment; Yes if formally descoping missing CRUD features.

### FAUD-HIGH-06 — Web Admin Automated Test Coverage Is Severely Inadequate (4 Shallow Tests)
- **Unique ID:** `FAUD-HIGH-06`
- **Severity:** `HIGH`
- **Affected Subsystem:** React Web Admin / Quality Assurance
- **File or API Location:** `web_admin/src/__tests__/app.test.tsx`
- **Actual Evidence:** `npm.cmd test` ran only 4 tests covering `formatScaled`, `client.configure()`, static `LoginPage` render, and static `DashboardPage` render with mocked props (plus React `act(...)` stderr warnings). Zero tests cover `App.tsx`, `CatalogPage`, `InventoryOperationsPage`, `AdminGovernancePage`, `SmartInventoryApiClient.request()` 401 refresh, RBAC gating, or error handling.
- **Expected Behavior:** Web Admin acceptance requires meaningful automated tests covering auth/refresh, workspace switching, RBAC/archived UI gating, and core CRUD/operations pages.
- **Actual Behavior:** Only 4 trivial unit/render assertions exist; regressions across all operational pages go undetected.
- **Reproduction Steps:** Inspect `web_admin/src/__tests__/app.test.tsx` and run `npm.cmd test` in `web_admin/`.
- **Impact:** High regression risk and false confidence from "4/4 passing" claims.
- **Recommended Correction:** Add Vitest + React Testing Library integration tests for all 5 pages, API client 401/403/423 handling, RBAC matrix, and archived workspace lockouts; fix React `act(...)` test setup.
- **Human Approval Required:** No.

### FAUD-HIGH-07 — Native Android Camera Capture Unwired & Zero Physical Device/Emulator Runtime Verification
- **Unique ID:** `FAUD-HIGH-07`
- **Severity:** `HIGH`
- **Affected Subsystem:** Flutter Mobile / Native Android Integration
- **File or API Location:** `lib/services/device_features_service.dart:68`; `android/app/src/main/kotlin/com/smartinventory/smart_inventory/MainActivity.kt`
- **Actual Evidence:** Project-wide grep confirms `DeviceFeaturesService.capturePhotoBase64()` has **zero callers** in `lib/`. Additionally, `flutter devices --machine` shows no connected Android physical device or emulator; native Kotlin MethodChannel features (GPS, Camera, ConnectivityManager, NotificationManager) have never been verified on Android runtime during this audit.
- **Expected Behavior:** Documented native Android camera integration should be wired to product/evidence workflows, and the APK must be verified on an actual Android emulator or device before final release acceptance.
- **Actual Behavior:** Camera capture is unreachable dead code in Flutter UI; native runtime remains unverified on Android hardware/emulator.
- **Reproduction Steps:** Grep `capturePhotoBase64` across `lib/` -> only definition found. Run `flutter devices --machine` -> no Android target connected.
- **Impact:** Claimed native camera workflow is non-functional and Android runtime defects (permissions, MethodChannel serialization, Activity result handling) remain untested.
- **Recommended Correction:** Wire `capturePhotoBase64()` + `/api/v1/uploads/images` into Product/Operations UI (or remove claim) and execute a full smoke test on an Android API 34+ emulator/device.
- **Human Approval Required:** No.

---

## MEDIUM DEFECTS (9)

### FAUD-MED-01 — Backend `approveOrRejectDisposal` Lacks Explicit Creator != Approver Self-Approval Guard
- **Unique ID:** `FAUD-MED-01`
- **Severity:** `MEDIUM`
- **Affected Subsystem:** Backend / RBAC-02 Separation of Duties
- **File or API Location:** `backend/src/services/inventoryService.js:318-360`
- **Actual Evidence:** `approveOrRejectDisposal` checks `disposal:approve` permission but never checks `tx.created_by_user_id !== ctx.user.id`.
- **Expected Behavior:** No user (even via custom role or `MANAGER` requesting disposal) should be able to self-approve their own pending disposal request.
- **Actual Behavior:** Only `STAFF` is blocked (indirectly by lacking `disposal:approve`); any user granted `disposal:approve` via built-in or custom role could approve their own pending request.
- **Reproduction Steps:** Inspect `backend/src/services/inventoryService.js:318-360`.
- **Impact:** Weakens separation of duties under custom roles.
- **Recommended Correction:** Add `if (tx.created_by_user_id === ctx.user.id) throw new DomainError(403, 'SELF_APPROVAL_FORBIDDEN', ...)` inside `approveOrRejectDisposal`.
- **Human Approval Required:** No.

### FAUD-MED-02 — Quarantined Batch Allows Upward `ADJUSTMENT` & Transfer Shipment Skips Quarantine Re-Check
- **Unique ID:** `FAUD-MED-02`
- **Severity:** `MEDIUM`
- **Affected Subsystem:** Backend / Batch Governance (`D05`)
- **File or API Location:** `backend/src/services/inventoryService.js:231`; `backend/src/services/transferService.js:shipTransfer`
- **Actual Evidence:** Live test `audit_backend_live.mjs` posted an upward `ADJUSTMENT` on quarantined batch `batch_quar_01` -> **HTTP `201 Created`** (code only checks `transactionType === 'STOCK_OUT'`, contradicting its own inline comment). `shipTransfer()` never re-queries `physical_batches.is_quarantined` before shipping a `REQUESTED` transfer.
- **Expected Behavior:** Quarantined batches must reject non-disposal operational stock movements and must be blocked from shipping if quarantined after transfer creation.
- **Actual Behavior:** Upward adjustments and post-request transfer shipments bypass quarantine controls.
- **Reproduction Steps:** Run `audit_backend_live.mjs` check #19; or create transfer for active batch -> quarantine batch -> call `/ship`.
- **Impact:** Compromises cold-chain/regulatory quarantine containment (`D05`).
- **Recommended Correction:** Block `ADJUSTMENT` (or all non-`DISPOSAL`/non-`REVERSAL`) on quarantined batches in `inventoryService.js`, and re-verify `is_quarantined === 0` inside `shipTransfer()`.
- **Human Approval Required:** No.

### FAUD-MED-03 — `POLICY-GAP-INV-01` Incomplete Check Allows Disabling `batchTrackingEnabled` When Batches Exist
- **Unique ID:** `FAUD-MED-03`
- **Severity:** `MEDIUM`
- **Affected Subsystem:** Backend / Governance (`POLICY-GAP-INV-01`)
- **File or API Location:** `backend/src/routes/catalogRoutes.js:264-315`
- **Actual Evidence:** Live test created a batch-tracked product, created a `physical_batches` row (with 0 balance), then `PATCH /api/v1/products/:id` with `batchTrackingEnabled: false` -> **HTTP `200 OK`** (`batch_tracking_enabled` flipped to `0`). Code only checks `inventory_balances` non-zero count, not `physical_batches` or `stock_transactions`.
- **Expected Behavior:** Under provisional `POLICY-GAP-INV-01`, `batch_tracking_enabled` should be immutable once any `physical_batches`, `inventory_balances`, or `stock_transactions` exist for the product (final rule pending Gate 2 human confirmation).
- **Actual Behavior:** Product switches to non-batched while orphaned `physical_batches` rows remain linked.
- **Reproduction Steps:** Create batched product -> create batch -> PATCH `batchTrackingEnabled: false` -> returns `200`.
- **Impact:** Mixed batched/non-batched ledger history and orphaned batch records.
- **Recommended Correction:** Check `physical_batches`, `inventory_balances`, and `stock_transactions` existence before permitting `batchTrackingEnabled` change; confirm final rule at Gate 2.
- **Human Approval Required:** **Yes** (part of Revision 12A.6 `POLICY-GAP-INV-01` Gate 2 ratification).

### FAUD-MED-04 — Backend `/sync/mutations` Treats `X-Payload-Hash` as Optional, Returns `422` vs Documented `409`, & Ignores `If-Match`
- **Unique ID:** `FAUD-MED-04`
- **Severity:** `MEDIUM`
- **Affected Subsystem:** Backend / Sync Protocol (`D24`)
- **File or API Location:** `backend/src/routes/syncRoutes.js:171-270`
- **Actual Evidence:** Live test sent `POST /api/v1/sync/mutations` without `X-Payload-Hash` -> **HTTP `200 OK`**. Sending mismatched hash returned `422` (whereas execution docs claim `409`). `If-Match` header is never read in `syncRoutes.js`.
- **Expected Behavior:** Per `D24`, `X-Payload-Hash` must be mandatory on `/sync/mutations`, payload conflict on reused `Idempotency-Key` should use consistent status (`409` or `422` aligned with client classifier), and `If-Match` optimistic concurrency checks must be enforced on mutable aggregate updates.
- **Actual Behavior:** Missing hash bypasses integrity check; `If-Match` is silently dropped.
- **Reproduction Steps:** Run `audit_backend_live.mjs` check #13 (omit `X-Payload-Hash`).
- **Impact:** Weakens `D24` tamper/idempotency integrity and optimistic concurrency protection.
- **Recommended Correction:** Require `X-Payload-Hash` (`400`/`422` if missing), standardize idempotency-key-reuse conflict status across backend & Flutter, and wire `If-Match` version checks into sync handlers.
- **Human Approval Required:** No.

### FAUD-MED-05 — Missing `audit_logs` Entries for Reservations & Sync `CATEGORY_CREATE`/`BATCH_QUARANTINE`
- **Unique ID:** `FAUD-MED-05`
- **Severity:** `MEDIUM`
- **Affected Subsystem:** Backend / Audit Trail (`D02`, `D06`)
- **File or API Location:** `backend/src/services/inventoryService.js:488-555`; `backend/src/routes/syncRoutes.js:97-118`
- **Actual Evidence:** Code and live SQLite inspection confirmed `createReservation`, `releaseReservation`, sync `CATEGORY_CREATE`, and sync `BATCH_QUARANTINE` write **0 rows** to `audit_logs`.
- **Expected Behavior:** All state-mutating inventory and catalog actions must record an append-only `audit_logs` entry (`D02`).
- **Actual Behavior:** Operations succeed with no audit trail.
- **Reproduction Steps:** Create/release reservation or sync `BATCH_QUARANTINE`; query `audit_logs` for entity ID -> 0 rows.
- **Impact:** Incomplete compliance audit trail.
- **Recommended Correction:** Call `recordAuditLog(...)` inside `createReservation`, `releaseReservation`, and the sync `CATEGORY_CREATE`/`BATCH_QUARANTINE` branches.
- **Human Approval Required:** No.

### FAUD-MED-06 — Unvalidated Custom Role Permissions & Flutter/Backend Permission Naming Mismatch
- **Unique ID:** `FAUD-MED-06`
- **Severity:** `MEDIUM`
- **Affected Subsystem:** Backend & Flutter / Custom Roles (`D04`, `D18`)
- **File or API Location:** `backend/src/routes/workspaceRoutes.js:276-303`; `lib/features/workspace/workspace_admin_view.dart:765-775`
- **Actual Evidence:** Backend stores any arbitrary strings passed in `permissions[]` without allowlist validation. Meanwhile, Flutter's `_CreateCustomRoleSheetState._availablePerms` uses dot-notation (`stock.in`, `audit.read`) while Backend's `security/rbac.js` checks colon-notation (`stock:write`, `audit:read`).
- **Expected Behavior:** Backend must validate custom role permissions against a canonical allowlist; Flutter and Web Admin must use the exact same permission identifiers.
- **Actual Behavior:** Arbitrary invalid strings are persisted; Flutter-created custom roles would grant zero permissions on the backend.
- **Reproduction Steps:** Compare `backend/src/security/rbac.js` permission keys against `workspace_admin_view.dart:765-775`.
- **Impact:** Broken custom-role authorization across platforms.
- **Recommended Correction:** Export a canonical permission catalog endpoint or shared constant set and validate against it in `POST /custom-roles`.
- **Human Approval Required:** No.

### FAUD-MED-07 — Web Admin Lacks Confirmation Dialogs on Destructive Operations
- **Unique ID:** `FAUD-MED-07`
- **Severity:** `MEDIUM`
- **Affected Subsystem:** React Web Admin / Operational Safety
- **File or API Location:** `web_admin/src/pages/AdminGovernancePage.tsx`; `web_admin/src/pages/InventoryOperationsPage.tsx`
- **Actual Evidence:** Clicking `Archive Workspace`, `Revoke Member`, `Approve Disposal`, `Reject Disposal`, `Reverse`, or `Release Reservation` immediately fires the mutating API request with zero confirmation dialog.
- **Expected Behavior:** Destructive or irreversible ledger/governance actions must prompt explicit user confirmation (matching Flutter's `showGlassConfirmDialog`).
- **Actual Behavior:** Single accidental click archives a workspace, revokes a member, or posts an irreversible disposal/reversal.
- **Reproduction Steps:** Inspect `AdminGovernancePage.tsx` and `InventoryOperationsPage.tsx` button `onClick` handlers.
- **Impact:** High risk of accidental operator error in admin workflows.
- **Recommended Correction:** Add a reusable `GlassConfirmModal` before all destructive/irreversible actions.
- **Human Approval Required:** No.

### FAUD-MED-08 — Web Admin & Flutter `D21` 6-Decimal Truncation + Stale Batch Dropdown Selection in Web Admin
- **Unique ID:** `FAUD-MED-08`
- **Severity:** `MEDIUM`
- **Affected Subsystem:** React Web Admin & Flutter UI (`D21`)
- **File or API Location:** `web_admin/src/components/GlassUI.tsx:5`; `web_admin/src/pages/InventoryOperationsPage.tsx:50-120`; `lib/features/inventory/catalog_form_sheets.dart:238`
- **Actual Evidence:** `GlassUI.tsx:5` `formatScaled()` uses `.toFixed(3)`, truncating valid 4–6 decimal `D21` quantities. `catalog_form_sheets.dart:238` hardcodes `maxDecimalPlaces: _allowFractional ? 3 : 0`. In `InventoryOperationsPage.tsx`, changing selected product in Movement/Transfer/Reservation modals does not clear `mvBatchId`/`trBatchId`/`resBatchId`, risking submission of a stale batch ID from the previously selected product.
- **Expected Behavior:** Display/allow up to 6 decimal places per `D21`; reset batch selector whenever selected product changes.
- **Actual Behavior:** Precision >3 decimals is truncated; stale batch IDs persist across product switches in modals.
- **Reproduction Steps:** Pass `1_000_005` (`1.000005`) to `formatScaled` -> displays `1`. Switch product in Web Admin Movement modal after picking a batch.
- **Impact:** Precision loss for scientific/pharmaceutical quantities and failed/misdirected batch form submissions.
- **Recommended Correction:** Format up to 6 decimals (trimming trailing zeros); allow configuring `maxDecimalPlaces` (0..6); reset `batchId` state in product `onChange`.
- **Human Approval Required:** No.

### FAUD-MED-09 — 14 `use_build_context_synchronously` Lints in Flutter Form Sheets & Backend Schema Drift vs. Revision 12A.6
- **Unique ID:** `FAUD-MED-09`
- **Severity:** `MEDIUM`
- **Affected Subsystem:** Flutter UI Stability & Backend Schema Alignment
- **File or API Location:** `lib/features/inventory/catalog_form_sheets.dart` (6), `lib/features/operations/movement_form_sheet.dart` (3), `lib/features/operations/transfer_sheets.dart` (3), `lib/features/workspace/workspace_admin_view.dart` (2); `backend/src/db/schema.js`
- **Actual Evidence:** `dart analyze lib/ test/` reported 14 `use_build_context_synchronously` lints across modal async callbacks. Separately, `backend/src/db/schema.js` places `PACKAGING` inside `units_of_measure` (contradicting Revision 12A.6 `D12` §3.2) and omits normalized `transfer_items`, `transfer_shipments`, `transfer_receipts`, `stock_transaction_lines`, and `transaction_unit_snapshots` tables.
- **Expected Behavior:** Async UI callbacks should check `context.mounted` properly; central schema should align with Revision 12A.6 or document formal deviations.
- **Actual Behavior:** Potential deactivated-context exceptions on modal dismissal during slow network calls; undocumented schema divergence from Revision 12A.6.
- **Reproduction Steps:** Run `dart analyze lib/ test/`; inspect `backend/src/db/schema.js` vs `revision_12a6/12a6_b`.
- **Impact:** Possible UI crashes on async modal close; schema migration debt before F2.2/production.
- **Recommended Correction:** Fix all 14 `use_build_context_synchronously` guards; reconcile backend schema with Revision 12A.6 after Gate 2 approval.
- **Human Approval Required:** No for Flutter `mounted` fixes; **Yes** (Gate 2) for Revision 12A.6 schema changes.

---

## LOW DEFECTS (5)

### FAUD-LOW-01 — `GET /api/v1/workspaces` Returns `DELETED` Workspaces
- **Unique ID:** `FAUD-LOW-01`
- **Severity:** `LOW`
- **Affected Subsystem:** Backend API (`D08`)
- **File or API Location:** `backend/src/routes/workspaceRoutes.js:12-26`
- **Actual Evidence:** Unlike `GET /api/v1/auth/me` (which filters `WHERE w.status != 'DELETED'`), `GET /api/v1/workspaces` returns `DELETED` workspaces.
- **Expected Behavior:** Operational workspace listings should exclude `DELETED` workspaces consistently (`D08`).
- **Actual Behavior:** `DELETED` workspaces appear in `/api/v1/workspaces`.
- **Reproduction Steps:** Inspect `workspaceRoutes.js:16-24` vs `authRoutes.js:38-46`.
- **Impact:** Inconsistent workspace lists between `/auth/me` and `/workspaces`.
- **Recommended Correction:** Filter `AND w.status != 'DELETED'` in `GET /api/v1/workspaces` (unless an explicit audit/admin flag is approved).
- **Human Approval Required:** No.

### FAUD-LOW-02 — `GET /api/v1/uploads/:fileId` Cannot Be Loaded via Standard Browser `<img>` Tags
- **Unique ID:** `FAUD-LOW-02`
- **Severity:** `LOW`
- **Affected Subsystem:** Backend / Web Admin Media
- **File or API Location:** `backend/src/routes/uploadRoutes.js:100-116`
- **Actual Evidence:** Route enforces `Authorization: Bearer ...` and `X-Workspace-Id` headers on `GET /api/v1/uploads/:fileId`.
- **Expected Behavior:** Authorized clients should be able to render uploaded product images via short-lived signed URLs or authenticated Blob fetch helper.
- **Actual Behavior:** Plain `<img src="/api/v1/uploads/...">` fails with `401 Unauthorized`.
- **Reproduction Steps:** Request `GET /api/v1/uploads/:id` without custom headers.
- **Impact:** Blocks straightforward image display once product image UI is wired.
- **Recommended Correction:** Issue short-lived signed image URLs or fetch via authenticated `Blob` object URLs on clients.
- **Human Approval Required:** No.

### FAUD-LOW-03 — Web Admin `LoginPage` Displays Demo Account Emails in Production Bundle
- **Unique ID:** `FAUD-LOW-03`
- **Severity:** `LOW`
- **Affected Subsystem:** React Web Admin
- **File or API Location:** `web_admin/src/pages/LoginPage.tsx:89-92`
- **Actual Evidence:** Hardcoded JSX displays all 4 role emails (`owner@`, `admin@`, `manager@`, `staff@smartinventory.app`) on the login card without an `import.meta.env.DEV` guard.
- **Expected Behavior:** Demo credentials/hints should appear only in development/demo builds.
- **Actual Behavior:** Rendered in production `vite build` output.
- **Reproduction Steps:** Inspect `web_admin/src/pages/LoginPage.tsx:87-94`.
- **Impact:** Account enumeration hint if deployed publicly.
- **Recommended Correction:** Gate demo hint box behind `import.meta.env.DEV` or an explicit `VITE_SHOW_DEMO_HINTS` flag.
- **Human Approval Required:** No.

### FAUD-LOW-04 — Android Manifest Omits `android:allowBackup="false"` & Flutter Missing Disposal Rejection Flow
- **Unique ID:** `FAUD-LOW-04`
- **Severity:** `LOW`
- **Affected Subsystem:** Android Manifest & Flutter Operations UI
- **File or API Location:** `android/app/src/main/AndroidManifest.xml:12-16`; `lib/data/repositories/in_memory_inventory_repository.dart:1276`
- **Actual Evidence:** `<application>` does not declare `android:allowBackup="false"` (defaults to `true` on Android). Flutter repository/UI only implements `approveDisposalRequest` with no reject action (unlike backend & Web Admin).
- **Expected Behavior:** Disable unencrypted Android backup for sensitive enterprise inventory apps; provide disposal reject flow parity across Mobile and Web.
- **Actual Behavior:** Backup defaults to enabled; Mobile managers can only approve (not reject) disposals.
- **Reproduction Steps:** Inspect `AndroidManifest.xml` and `operations_view.dart`.
- **Impact:** Minor security hardening gap and mobile/web feature parity gap.
- **Recommended Correction:** Set `android:allowBackup="false"` (with formal Android config change approval) and add `rejectDisposalRequest` in Flutter.
- **Human Approval Required:** No (note: editing Android config was prohibited during this audit).

### FAUD-LOW-05 — Inaccurate Claims & Wrong File Paths Across Prior Execution Reports + Non-Git Workspace
- **Unique ID:** `FAUD-LOW-05`
- **Severity:** `LOW`
- **Affected Subsystem:** Documentation / Release Governance
- **File or API Location:** `docs/project_execution/02`–`06` & `FINAL_PROJECT_COMPLETION_REPORT.md`
- **Actual Evidence:** Reports claim 50 API routes (actual: 49), non-existent Web Admin filenames (`InventoryPage.tsx`, `OperationsPage.tsx`, etc.) & 5 unimplemented Web Admin features, wrong Flutter MethodChannel name (`com.example.smart_inventory/device_features` vs `com.smartinventory/device_features`) & wrong `sha256.dart` path (`lib/core/security/sha256.dart` vs `lib/core/domain/sha256.dart`), and claim offline domain persistence in `LocalFileInventoryRepository`. Additionally, workspace root has no `.git` repository for version/change provenance.
- **Expected Behavior:** Completion documentation must match actual source paths, route counts, and verified behavior; project should be under version control.
- **Actual Behavior:** Significant documentation drift masks real defects.
- **Reproduction Steps:** Compare `docs/project_execution/*.md` against actual codebase.
- **Impact:** Misleads stakeholders and reviewers regarding readiness.
- **Recommended Correction:** Supersede overstated execution reports with this independent audit and initialize Git version control.
- **Human Approval Required:** No.
