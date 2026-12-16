# Smart Inventory — Mobile App Independent Implementation Audit
## 07. Prioritized Remediation Roadmap & Decision Gate Plan

To honor all project preservation rules and the **§7 Database Approval Gate**, remediation is strictly divided into **4 sequenced tracks**:
1. **Track 1 — Immediate Safe Code Corrections** *(Require user approval to begin edits; zero F2.1/F2.2 database or Gradle mutations)*
2. **Track 2 — Authorized Build Config Fix** *(Requires explicit user authorization to edit `android/settings.gradle.kts`)*
3. **Track 3 — User Governance Approvals Required Before Persistence / Backend** *(F2.1 Gate 1 + Tier-2 Gate 2 + Backend API Contract)*
4. **Track 4 — Phase F2.2 Drift/SQLite Persistence & Real Backend Integration** *(Locked until explicit F2.2 authorization)*

---

## Track 1: Immediate Safe Corrections (Zero DB / Zero Gradle Changes)

*Can be executed immediately once the user approves fixing the audit defects:*

### Stage 1A — Async Repository Contract & Security Hardening (P0)
1. **Refactor `IInventoryRepository` to Async (`AUD-CRIT-02`):**
   - Convert all `35` methods in `lib/data/repositories/inventory_repository_contract.dart` to `Future<...>` (and optional `Stream<...>` where appropriate).
   - Update `InMemoryInventoryRepository`, all `4` ViewModels (`AuthWorkspaceViewModel`, `InventoryViewModel`, `OperationsViewModel`, `SyncViewModel`), `OfflineSyncEngine`, and UI submit handlers with proper async loading/error states.
2. **Remove / Guard Production Privilege-Escalation & Demo Controls (`AUD-CRIT-03`):**
   - Gate "Live RBAC Role Preview", "Transport Response Mode", `FoundationHomeView` settings link, and pre-filled `LoginView` credentials strictly behind `kDebugMode` + an explicit `bool enableQaTools` compile-time flag (`defaultValue: false`).
   - Replace hardcoded `usr_owner_01` lookup in `AuthServiceImpl` with a clear `DemoAuthService` (debug-only) vs. `HttpAuthService` boundary so production builds cannot sign in with arbitrary credentials.

### Stage 1B — Confirmed Business-Rule Invariant Fixes (P1)
3. **Enforce `availableQuantityScaled` in `_adjustBalance` (`AUD-HIGH-02`):**
   - Reject stock deductions when `existing.availableQuantityScaled + deltaScaled < 0` (`D06`).
4. **Fix `postReversal` Security & Integrity (`AUD-HIGH-03`):**
   - Enforce active-membership RBAC permission check (`RBAC-03`).
   - Block chained reversal-of-reversal (`original.type == StockTransactionType.reversal`).
   - Block direct ledger reversal of `transferOut`/`transferIn`/`transferVarianceAdj` unless coordinated atomically with `StockTransferRecord` in-transit state (`D19`/`D20`).
5. **Fix Multi-Event Transfer Completion & Fractional Validation (`AUD-HIGH-04`):**
   - In `receiveTransfer`, only transition to `completed` / `closedWithVariance` when `tr.shippedQuantityScaled == tr.requestedQuantityScaled` AND `remainingInTransit == 0`; otherwise remain `partiallyReceived` / `inTransit`.
   - Enforce `QuantityMath.validateFractionalPolicy` (`D21`) in `shipTransfer` and `receiveTransfer`.
6. **Fix Repository RBAC, Workspace Isolation & Terminal `DELETED` Guard (`AUD-HIGH-05`, `AUD-HIGH-06`, `AUD-MED-01`, `AUD-MED-02`):**
   - Replace hardcoded `isMembershipActive: true` with real `getActiveMembership(workspaceId, actorUserId)` validation.
   - Add RBAC checks & `AuditLogEntry` writes to catalog, batch, and transfer mutations; add RBAC check to `getAuditLogs`.
   - Validate `locationId`, `sourceLocationId`, `destinationLocationId`, and `categoryId` belong to `workspaceId` (`CM-01`).
   - Block transitions out of `WorkspaceOperationalState.deleted` (`D08`) and enqueue a sync operation on `updateWorkspaceOperationalState`.
   - Pass `MovementUnitChoice.sourceDimension` to `QuantityMath.convertExact` (`D12`).

### Stage 1C — Sync Engine Core & UI Memory/UX Fixes (P1–P2)
7. **Fix `OfflineSyncEngine` & `HttpRestApiService` Core Bugs (`AUD-CRIT-04`, `AUD-MED-03`, `AUD-HIGH-09`):**
   - Extend `SyncQueueItemSnapshot` with canonical `payloadJson`, `httpMethod`, and `endpointPath`.
   - Replace `String.hashCode` with real cryptographic SHA-256 over canonical JSON (`D24`).
   - Enforce `nextRetryAt` (and `TransientServerApiException.retryAfter`) before dispatching retries (`D27`).
   - Separate HTTP `401 Unauthorized` from `400/403/422` terminal failures to trigger `IAuthService.refreshSession()` + single retry before pausing/requiring re-auth.
   - Fix `HttpRestApiService._resolveUri` trailing-slash `/v1/v1/` bug and fail fast when bearer token is missing.
   - Subscribe `OfflineSyncEngine` / `SyncViewModel` to `IConnectivityService.connectivityChanges` for auto-sync on reconnect; connect `configuredApiBaseUrl` to real transport configuration.
8. **Fix `21` Leaked `TextEditingController`s & UI Polish (`AUD-HIGH-07`, `AUD-MED-05`, `AUD-MED-06`, `AUD-MED-07`, `AUD-LOW-01`, `AUD-LOW-02`):**
   - Refactor all modal form sheets into `StatefulWidget`s with `dispose()`.
   - Add confirmation dialogs for Archive Workspace, Revoke Member, Approve Disposal, and Cancel Sync Operation.
   - Add `Semantics` labels to `GlassButton`, `GlassCard`, `GlassBottomNavBar`, `GlassMetricTile`, and `StatusChip`.
   - Format user-facing errors cleanly (strip raw `DomainRuleException:` prefixes) and log secure storage failures cleanly.
   - Resolve `13` `prefer_initializing_formals` info notices.
9. **Expand Automated Test Suite (`AUD-MED-08`):**
   - Add direct unit tests for all `4` ViewModels, regression tests for `AUD-HIGH-02`–`AUD-HIGH-06`, `401`/backoff/URI-join sync tests, multi-workspace isolation tests, and modal form submission widget tests.

---

## Track 2: Android Build Configuration Fix (Requires Explicit Gradle Authorization)

- **`AUD-CRIT-01`:** Upgrade `id("com.android.application")` from `9.1.0` to `9.1.1` in `android/settings.gradle.kts:20` (confirming Gradle `9.3.1` compatibility).
- Verify normal `flutter build apk --debug` and Android Studio `Run main.dart` succeed **without** `--android-skip-build-dependency-validation`.
- Boot an Android emulator / connect an Android device to capture live visual verification across Light & Dark Mode (`AUD-INFO-03`).

---

## Track 3: Required Human Governance Decisions (Before F2.2 & Backend)

1. **Decision Gate 1 (F2.1 Logical Sign-Off):** Formally approve Revision 12A.6 + Review Suite (`12a6_r1`–`12a6_r7`).
2. **Decision Gate 2 (Tier-2 Batch Confirmation from `12a6_r5` / `12a6_r7`):** Approve recommended defaults (or specify overrides) for all `19` pre-DDL Tier-2 `OPEN-*` items + `POLICY-GAP-INV-01` (including `OPEN-WS-08`, `OPEN-PC-06`, `OPEN-INV-11` negative stock/expiry/`D06` reservation lease table vs. server cache, `OPEN-LED-06`, `OPEN-REV-04`, `OPEN-TR-01`/`02`, `OPEN-NOTIF-01`/`02`).
3. **Backend REST API Specification:** Confirm live backend base URL, auth endpoints (`/auth/login`, `/auth/refresh`), sync mutation endpoints, and inbound delta pull contract.

---

## Track 4: Phase F2.2 Persistence & Real Backend Integration (STRICTLY LOCKED Until Gate 3)

*Do NOT start until explicit user authorization is granted:*
1. Implement `Drift` tables, composite Workspace-scoped FKs, partial unique indexes (Group A/B/C), triggers, and `DriftInventoryRepository implements IInventoryRepository` (`AUD-HIGH-01`).
2. Persist `SyncQueue`, `pausedWorkspaces`, `stoppedWorkspaces`, and `SyncOperationDiagnostic` in SQLite so `D25` crash recovery and `D29`/`D30` local purge work durably across process restarts.
3. Implement `HttpAuthService`, wire `HttpRestApiService` in `main.dart` via environment config, add inbound delta pull sync, and implement remaining workflows (`AUD-HIGH-08`: Product/Category edit & archive, Warehouse/Location CRUD, physical `UnitConversion` UI, `D06` reservation flow, multi-line transactions, Custom Roles/Permissions Matrix, per-user `NotificationReadState`).
