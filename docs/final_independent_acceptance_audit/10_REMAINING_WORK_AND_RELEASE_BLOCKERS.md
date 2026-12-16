# 10 — Remaining Work, Release Blockers & Remediation Plan

---

## 1. Mandatory Release Blockers (Must Fix Before Re-Audit / Demo / Release)

### Priority P0 — Critical Blockers (Fix Immediately)
1. **Fix Flutter Live Backend Login Lockout (`FAUD-CRIT-03`):**
   - Hydrate Flutter workspaces and user memberships directly from `AuthServiceImpl.lastServerWorkspaces` (and `/api/v1/auth/me` on startup) inside `AuthWorkspaceViewModel.signIn()` and `bootstrapSession()`.
   - Remove dependency on hardcoded `DemoSeedData` user IDs (`usr_owner_01`) when authenticated against a live backend.
2. **Disable Production Offline `OWNER` Auth Bypass (`FAUD-CRIT-01`):**
   - Change `allowLocalFallback` in `lib/main.dart` to `false` by default (only allow in explicit debug QA builds if needed, or remove completely and rely strictly on persisted authenticated `FlutterSecureStorage` sessions for offline work).
3. **Close All 3 Backend Multi-Tenant Isolation Leaks (`FAUD-CRIT-02`):**
   - Validate `categoryId` belongs to `ctx.workspace.id` (and `baseUnitId` is physical/non-packaging) inside `syncRoutes.js:PRODUCT_CREATE`.
   - Validate `customRoleId` belongs to `ctx.workspace.id` inside `workspaceRoutes.js:PATCH members`.
   - Reject mismatched `:workspaceId` path parameter vs. `X-Workspace-Id` header in `security/rbac.js:resolveWorkspaceContext` with `400 WORKSPACE_MISMATCH`.
4. **Repair Flutter <-> Backend Sync Protocol Contract (`FAUD-CRIT-04`):**
   - Remove broken `op_seed_01` from default Flutter state (only seed in isolated unit tests).
   - Either implement backend sync dispatch handlers for `MEMBER_INVITE`, `MEMBER_ROLE_UPDATE`, `MEMBER_REVOKE`, `WORKSPACE_STATUS`, `PACKAGING_CREATE`, `BATCH_CREATE` (and enqueue sync ops for `createWarehouse`, `createLocation`, `createCustomRole`, `updateCategory`, `updateProduct`, `markNotificationRead`), OR clearly mark admin/catalog edits as online-only direct REST calls with explicit offline feedback.
   - Adopt client-generated UUIDs (accepted/validated by backend) for offline-created disposals and transfers so chained offline actions reference valid IDs.

### Priority P1 — High Blockers (Required for Acceptance)
5. **Fix Flutter Offline Persistence Durability (`FAUD-HIGH-01`):**
   - Move `LocalFileInventoryRepository` state file from `Directory.systemTemp` to `path_provider`'s `getApplicationDocumentsDirectory()`.
   - Serialize and restore locally mutated workspace entities (balances, transactions, products, batches, transfers, reservations) alongside `syncQueue` so offline cold restart preserves exact UI state until Drift F2.2 is authorized.
6. **Enforce CONFIRMED `RBAC-01` & `OPEN-WS-07` Across All 3 Layers (`FAUD-HIGH-02`):**
   - Restrict Workspace Archive/Reactivate/Delete (`RBAC-01`) and Custom Role management (`OPEN-WS-07`) strictly to `OWNER` on Backend (`rbac.js`, `workspaceRoutes.js`), Web Admin (`AdminGovernancePage.tsx`), and Flutter (`workspace_admin_view.dart`, `in_memory_inventory_repository.dart`).
7. **Fix Backend `D20` Transfer Variance Ledger Entry (`FAUD-HIGH-03`):**
   - Insert a `POSTED` `TRANSFER_VARIANCE` row into `stock_transactions` inside `transferService.js:approveTransferVariance()`.
8. **Harden Backend Production Startup & Invite Security (`FAUD-HIGH-04`):**
   - Fail fast in `env.js` if `NODE_ENV=production` and `JWT_SECRET` is default/weak or `CORS_ORIGIN='*'`.
   - Never run `seedDatabase()` in `NODE_ENV=production` without explicit opt-in flag.
   - Replace hardcoded `<DEFAULT_INVITE_PASSWORD>` in `workspaceRoutes.js:144` with secure invite token / random one-time password generation.
9. **Fix Web Admin `D08` Archived Locks, `RBAC-03` Staff Read-Only, Destructive Confirmations & Missing CRUD (`FAUD-HIGH-05`, `FAUD-MED-07`, `FAUD-MED-08`):**
   - Pass `isArchived` to `InventoryOperationsPage` and `AdminGovernancePage` and disable all write controls when archived.
   - Hide write buttons in `InventoryOperationsPage` for `STAFF` (`RBAC-03`).
   - Add confirmation modals for Archive, Revoke, Disposal Decision, Reversal, Release.
   - Fix `formatScaled` to support up to 6 decimal places (`D21`) and reset stale batch dropdowns on product change.
   - Implement (or formally descope) Product Edit, Batch Creation, Image Upload, Partial Reversals quantity input, and Member Role Edit.
10. **Build Real Web Admin & Cross-Platform Automated Tests (`FAUD-HIGH-06`):**
    - Expand Vitest coverage across all 5 Web Admin pages, `SmartInventoryApiClient` 401 refresh, RBAC & archived gating.
    - Add negative security tests to `backend/test/` for all 3 tenant isolation checks, `RBAC-01`, `OPEN-WS-07`, `D20` variance ledger row, and `X-Payload-Hash`.
    - Update Flutter `live_backend_e2e_test.dart` to sign in via real `AuthWorkspaceViewModel.signIn()`, test cold restart balance retention, and run without manually clearing the sync queue.
11. **Wire Camera Feature & Perform Real Android Emulator/Device Verification (`FAUD-HIGH-07`):**
    - Wire `DeviceFeaturesService.capturePhotoBase64()` into UI (or remove claim) and execute end-to-end verification of the built APK on an Android API 34+ emulator or physical device.

---

## 2. Priority P2 — Medium & Low Remediation Items

- Add explicit `tx.created_by_user_id !== ctx.user.id` check in `approveOrRejectDisposal` (`FAUD-MED-01`).
- Block upward `ADJUSTMENT` on quarantined batches and re-check quarantine inside `shipTransfer()` (`FAUD-MED-02`).
- Enforce `X-Payload-Hash` presence & `If-Match` concurrency checks on `/sync/mutations` (`FAUD-MED-04`).
- Add `audit_logs` writes for `createReservation`, `releaseReservation`, sync `CATEGORY_CREATE`, and sync `BATCH_QUARANTINE` (`FAUD-MED-05`).
- Enforce backend custom-role permission allowlist and align Flutter permission strings to colon-notation (`FAUD-MED-06`).
- Resolve all 14 `use_build_context_synchronously` lints in Flutter form sheets (`FAUD-MED-09`).
- Filter `DELETED` workspaces out of `GET /api/v1/workspaces` (`FAUD-LOW-01`), support authenticated image rendering (`FAUD-LOW-02`), gate Web Admin demo login hints to dev mode (`FAUD-LOW-03`), add `android:allowBackup="false"` & Flutter disposal rejection (`FAUD-LOW-04`), and initialize Git version control (`FAUD-LOW-05`).

---

## 3. Governance Items Requiring Formal Human Approval (Cannot Be Self-Approved by Agents)

1. **F2.1 Gate 1 Sign-Off:** Formal human approval of Revision 12A.6 F2.1 baseline.
2. **Tier-2 Gate 2 Decisions (35 Tier-2 OPEN items, including 19 schema-affecting items & `POLICY-GAP-INV-01`):** Formal human ratification of provisional defaults in `backend/src/config/policy.js` and `FAUD-MED-03`.
3. **Backend SQLite Schema Alignment to Revision 12A.6:** Human decision on whether to normalize `backend/src/db/schema.js` (`D12` §3.2 packaging separation, `transfer_items`/`shipments`/`receipts`, `stock_transaction_lines`, `transaction_unit_snapshots`) before v1 demo or defer to post-v1.
4. **Separate Formal F2.2 Drift Implementation Authorization:** Explicit human approval to unlock `lib/services/database_service.dart`, `pubspec.yaml`, and Drift code generation (`.g.dart`).
5. **Production Hosting Persistence Strategy:** Replacing ephemeral `/tmp` SQLite in `render.yaml` with a persistent volume or managed relational database before any live deployment.
