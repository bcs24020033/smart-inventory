# Smart Inventory — Mobile App Independent Implementation Audit
## 06. Master Forensic Defect & Observation Register

- **Total Entries:** `28` (`24` Confirmed Defects + `4` Governance/Informational Observations)
- **Breakdown:** `4` CRITICAL • `9` HIGH • `8` MEDIUM • `3` LOW • `4` INFORMATIONAL
- **Note:** Confirmed Defects (`AUD-CRIT-*`, `AUD-HIGH-*`, `AUD-MED-*`, `AUD-LOW-*`) are strictly separated from Governance/Informational Observations (`AUD-INFO-*`). Zero defects were modified or fixed during this read-only audit.

---

## 1. CRITICAL Defects (`4`)

### `AUD-CRIT-01` — Normal Android Build & IDE Run Fails Out of the Box (`AGP 9.1.0 < 9.1.1`)
- **Severity:** `CRITICAL` | **Type:** Confirmed Defect | **Approval Needed:** User authorization to edit `android/settings.gradle.kts`
- **Location:** `android/settings.gradle.kts:20`, `android/gradle/wrapper/gradle-wrapper.properties:5`
- **Evidence:** `settings.gradle.kts:20` pins `id("com.android.application") version "9.1.0"`. Flutter `3.50.1`'s Gradle plugin requires AGP `>= 9.1.1`. User's IDE `Run main.dart` failed (`success=false`); normal `flutter build apk` fails unless `--android-skip-build-dependency-validation` is passed.
- **Repro:** Run `flutter build apk --debug` or click Run `main.dart` in Android Studio.
- **Impact:** Developers/testers cannot run or debug the Android app normally via Android Studio or CI.
- **Remediation:** With explicit user approval, upgrade AGP from `9.1.0` to `9.1.1` (and validate Gradle wrapper compatibility) in `android/settings.gradle.kts`, then verify normal `flutter build apk --debug`.

### `AUD-CRIT-02` — Synchronous `IInventoryRepository` Contract (`35` Sync Methods) Blocks F2.2 Drift Plug-In
- **Severity:** `CRITICAL` | **Type:** Confirmed Architectural Defect | **Approval Needed:** No (safe pre-F2.2 contract refactor; does not touch Drift/DB)
- **Location:** `lib/data/repositories/inventory_repository_contract.dart:30-209` (contradicts `docs/MOBILE_DEV_PROGRESS_REPORT.md:86`)
- **Evidence:** All `35` repository methods return synchronous values (`List<T>`, `T`, `int`, `void`) instead of `Future<...>`/`Stream<...>`.
- **Repro:** Attempt to implement `DriftInventoryRepository implements IInventoryRepository` backed by async Drift `select(...).get()` queries — impossible in Dart without breaking the interface.
- **Impact:** Directly invalidates the claim of "zero UI or ViewModel rewrites" for F2.2 and guarantees a high-blast-radius refactor across all `4` ViewModels, `OfflineSyncEngine`, and UI screens.
- **Remediation:** Convert `IInventoryRepository` to `Future<...>` (plus optional `Stream` watchers for reactive tables) and update `InMemoryInventoryRepository`, all `4` ViewModels, `OfflineSyncEngine`, and UI submit handlers with loading/error states.

### `AUD-CRIT-03` — Production UI Exposes Unguarded RBAC Privilege-Escalation Simulator & Fake Hardcoded Auth
- **Severity:** `CRITICAL` | **Type:** Confirmed Security Defect | **Approval Needed:** No (backend auth contract needed for real login)
- **Location:** `lib/features/workspace/workspace_admin_view.dart:256-281`, `lib/viewmodels/auth_workspace_viewmodel.dart:47-50,159-162`, `lib/services/auth_service_impl.dart:33,66-115`, `lib/features/auth/login_view.dart:25-28`
- **Evidence:** (1) `WorkspaceAdminView` renders "Live RBAC Role Preview (QA Verification)" in production UI allowing any user to tap `OWNER` and elevate `effectiveRole`; (2) `AuthServiceImpl.signIn` accepts any `@` email + 6-char password locally, always assigns hardcoded `usr_owner_01`, and mints fake JWT strings; (3) `LoginView` pre-fills hardcoded credentials.
- **Repro:** Sign in with `staff@test.com` / `123456`, open Admin → Workspace → tap `OWNER` chip → Archive Workspace & view AuditLog succeed.
- **Impact:** Complete client-side RBAC bypass and non-functional authentication security.
- **Remediation:** Gate QA role preview, fault-injection dropdown, design inspector link, and demo credentials behind `kDebugMode` + explicit dev flavor flag (or remove from production build); implement real backend `/auth/login` & `/auth/refresh` in `AuthServiceImpl`.

### `AUD-CRIT-04` — Offline Sync Engine & REST API Layer Are Structurally Broken for Real Backends
- **Severity:** `CRITICAL` | **Type:** Confirmed Defect (`D24`/`D27`) | **Approval Needed:** Backend API contract confirmation
- **Location:** `lib/data/repositories/in_memory_inventory_repository.dart:1435`, `lib/services/offline_sync_engine.dart:164-215`, `lib/services/http_rest_api_service.dart:68,131-136`, `lib/core/domain/lifecycle_models.dart:163`, `lib/main.dart:29-39`
- **Evidence:** (1) `OfflineSyncEngine` sends only 4 synthetic metadata fields to `/v1/sync/<type>` with zero domain payload; (2) `enqueueSyncOperation` computes fake `sha256_${payloadSummary.hashCode.abs().toRadixString(16)}`; (3) `nextRetryAt` backoff is stored but never checked before dispatch; (4) `SyncHttpClassifier` classifies HTTP `401` as `terminalFailure` instead of token refresh; (5) `HttpRestApiService._resolveUri` creates `/v1/v1/` when `baseUri` ends in `/v1/`, and `sendMutation` emits empty `Authorization: Bearer ` when token is null; (6) `HttpRestApiService` is unwired in `main.dart`.
- **Impact:** Outbound sync cannot transmit real mutations, violates `D24` payload integrity & `D27` retry/auth semantics, and fails against live REST servers.
- **Remediation:** Add `payloadJson` + `endpointPath` + `httpMethod` to `SyncQueueItemSnapshot`; compute real cryptographic SHA-256 (canonical JSON) for `X-Payload-Hash`; enforce `nextRetryAt` + `Retry-After`; add `401` token-refresh retry loop; fix `_resolveUri` join & null-token fail-fast; add inbound delta pull sync.

---

## 2. HIGH Defects (`9`)

| ID | Summary & Exact Location | Impact & Required Remediation | Approval Required? |
| :--- | :--- | :--- | :---: |
| **`AUD-HIGH-01`** | **Zero Durable Operational/Sync Persistence (`lib/main.dart:27`, `in_memory_inventory_repository.dart:33-46`)** — All inventory, ledger, transfer, workspace, audit, and `SyncQueue` data is lost on app restart; prevents real `D25`/`D29`/`D30` crash/purge testing. | App cannot function as an offline-first product across restarts. **Fix:** Implement Drift/SQLite repository in Phase F2.2. | **YES — Blocked by F2.1 Gate & F2.2 Auth** |
| **`AUD-HIGH-02`** | **`_adjustBalance` Ignores `reservedQuantityScaled` (`in_memory_inventory_repository.dart:152-203`)** — Line `168` checks `existing.quantityScaled + deltaScaled < 0` instead of `availableQuantityScaled + deltaScaled < 0`. | Outbound Stock Out, Disposal, and Transfer Ship can spend reserved stock (`bal_01` has `12 EA` reserved), violating `D06`. **Fix:** Enforce `availableQuantityScaled` on deductions. | No (confirmed `D06`) |
| **`AUD-HIGH-03`** | **`postReversal` Lacks RBAC, Permits Chained Reversals & Breaks Transfer Conservation (`in_memory_inventory_repository.dart:978-1070`)** — Ignores `actorRole`, lets you reverse a `reversal` tx, and reversing a `transferOut`/`transferIn` alters location stock without updating `StockTransferRecord`. | Unauthorized users can reverse ledger entries; double-reversals & corrupted `D19`/`D20` in-transit totals. **Fix:** Enforce RBAC, reject `type == reversal`, and disallow or coordinate transfer-tx reversals. | Partial (`OPEN-REV-04`/`07` confirmation) |
| **`AUD-HIGH-04`** | **`receiveTransfer` Prematurely Marks Partially-Shipped Transfers `COMPLETED` & Omits `D21` Check (`in_memory_inventory_repository.dart:1132-1305`)** — Line `1282` sets `completed` whenever `shipped - received == 0`, even if `shipped < requested`; `shipTransfer`/`receiveTransfer` skip `QuantityMath.validateFractionalPolicy`. | Partial shipments close prematurely leaving unshipped requested units stranded; fractional quantities bypass `D21`. **Fix:** Require `shipped == requested` (or explicit close) before `completed`, and validate `D21` on ship/receive/variance. | No (confirmed `D19`/`D21`) |
| **`AUD-HIGH-05`** | **Hardcoded `isMembershipActive: true` & Missing RBAC / Cross-Workspace Validation (`in_memory_inventory_repository.dart:548-735,852,925,1079-1129,1319`)** — `postStockMovement`, `approveDisposalRequest`, `approveTransferVariance` hardcode `isMembershipActive: true`; catalog/batch/transfer creates check zero RBAC and zero workspace ownership on `locationId`/`categoryId`. | Revoked actors or unauthorized roles can mutate repository state; cross-workspace location/category IDs are not rejected (`CM-01`, `RBAC-03`). **Fix:** Lookup `getActiveMembership`, enforce role permissions, and validate workspace ownership on all foreign IDs. | No (confirmed `CM-01`/`RBAC-03`) |
| **`AUD-HIGH-06`** | **`updateWorkspaceOperationalState` Allows Terminal `DELETED -> ACTIVE` & Omits Sync Enqueue (`in_memory_inventory_repository.dart:500-539`)** — No guard preventing transitions out of `deleted`, and zero `enqueueSyncOperation` call. | Violates `D08` terminal deletion invariant; workspace archival never syncs to backend. **Fix:** Block transitions from `deleted`, clarify `archived -> active` policy, and enqueue sync operation. | Partial (`D08` reactivation policy) |
| **`AUD-HIGH-07`** | **`21` Leaked `TextEditingController`s Across Modal Sheets (`catalog_form_sheets.dart`, `movement_form_sheet.dart`, `transfer_sheets.dart`, `workspace_admin_view.dart`)** — All controllers allocated in `Future` sheet helpers are never disposed. | Steady memory leak every time a modal form is opened and closed. **Fix:** Extract each modal body into a `StatefulWidget` with proper `dispose()`. | No |
| **`AUD-HIGH-08`** | **Missing Core Operational & Admin Workflows** — No Product/Category edit or soft-archive (`OPEN-PC-06`), no Warehouse/Location management UI, no physical `UnitConversion` creation UI, no `D06` 5-min reservation lease flow, no multi-line transactions (`D28`), no Custom Roles/Permissions Matrix (`D04`/`D18`). | Incomplete functional parity with Smart Inventory requirements. **Fix:** Implement after Gate 2 approves remaining Tier-2 schemas. | Partial (`OPEN-PC-06`, `OPEN-INV-11`, `OPEN-LED-01`) |
| **`AUD-HIGH-09`** | **Overstated Progress Report Claims & Cosmetic `configuredApiBaseUrl` (`docs/MOBILE_DEV_PROGRESS_REPORT.md:86,90`, `lib/viewmodels/sync_viewmodel.dart:25,94-99`)** — Progress report claims "zero UI or ViewModel rewrites" for Drift and "production-ready" `HttpRestApiService`; `SyncViewModel.configuredApiBaseUrl` is display-only text. | Misleads stakeholders about F2.2 & backend readiness. **Fix:** Reconcile documentation after remediation and wire URL configuration to real transport. | No |

---

## 3. MEDIUM Defects (`8`)

| ID | Location | Finding & Remediation |
| :--- | :--- | :--- |
| **`AUD-MED-01`** | `in_memory_inventory_repository.dart:835-840`, `operations_viewmodel.dart:66-70` | Passes `product.unitConfig.dimension` as both `sourceDimension` and `targetDimension` to `QuantityMath.convertExact`, bypassing runtime `D12` cross-dimension checks. Pass actual unit choice's `UnitDimension`. |
| **`AUD-MED-02`** | `in_memory_inventory_repository.dart:548-735,1079-1305,1406-1408` | Catalog (`createProduct`, `createCategory`, `addPackagingConfiguration`, `createBatch`) and transfer (`createTransfer`, `shipTransfer`, `receiveTransfer`) mutations write zero `AuditLogEntry` records; `getAuditLogs` has no repo-level RBAC check. |
| **`AUD-MED-03`** | `offline_sync_engine.dart`, `sync_viewmodel.dart` | `IConnectivityService.connectivityChanges` is never subscribed to; returning online does not automatically trigger `runSyncCycle()`. |
| **`AUD-MED-04`** | `domain_entities.dart`, `in_memory_inventory_repository.dart:1417-1424` | `NotificationRecord.isReadByCurrentUser` is a single boolean rather than per-user read-receipt tracking (`D03`/`OPEN-NOTIF-01`). |
| **`AUD-MED-05`** | `workspace_admin_view.dart:152-171,334-340`, `sync_monitor_view.dart:317-321` | Zero confirmation dialogs before destructive actions (Archive Workspace, Soft-Revoke Member, Approve Disposal, Cancel Sync Op). |
| **`AUD-MED-06`** | `auth_service_impl.dart:62,150,166`, `theme_viewmodel.dart` | Bare `catch (_) {}` silently swallows `FlutterSecureStorage` failures without logging or surfacing recovery feedback. |
| **`AUD-MED-07`** | `lib/views/components/*` (`0` matches in `lib/`) | Zero custom `Semantics` annotations on custom Liquid Glass controls (`GlassButton`, `GlassCard`, `GlassBottomNavBar`, `StatusChip`). |
| **`AUD-MED-08`** | `test/` | Zero direct ViewModel unit tests, zero modal form submission widget tests, zero multi-workspace isolation tests, zero regression tests for `AUD-HIGH-02..06`. |

---

## 4. LOW Defects (`3`)

| ID | Location | Finding & Remediation |
| :--- | :--- | :--- |
| **`AUD-LOW-01`** | `lib/services/*`, `lib/viewmodels/*`, `lib/features/*` | `42` `dart analyze` info notices (`29` Flutter 3.50.1 `material.dart` deprecations + `13` `prefer_initializing_formals`). Clean up `prefer_initializing_formals` and address deprecated APIs. |
| **`AUD-LOW-02`** | `lib/features/inventory/*`, `lib/viewmodels/*` | Manual barcode text field only (no hardware scanner); no pull-to-refresh or user-friendly error formatting (raw `Exception.toString()` shown in snackbars/banners). |
| **`AUD-LOW-03`** | `C:\Users\Ling\StudioProjects\smart_inventory` | Workspace is not initialized as a Git repository (`HAS_GIT = False`), preventing automated SCM diff tracking. |

---

## 5. INFORMATIONAL / Governance Observations (`4` — Non-Defects)

- **`AUD-INFO-01` — §7 Database Gate & Historical Preservation Verified 100% Intact:** Zero Drift tables, `.g.dart`, or SQL schemas exist; `database_service.dart` & `pubspec.yaml` hashes match untouched baseline; all `34` historical + `7` review `.md` docs untouched.
- **`AUD-INFO-02` — Provisional Tier-2 Assumptions Present in Demo Repository:** `OPEN-WS-08`, `OPEN-INV-03`/`04`/`11`, `OPEN-LED-06`, `OPEN-TR-01`/`02` behaviors are provisional until formal user approval of `12a6_r5` / Decision Gate 2.
- **`AUD-INFO-03` — No Connected Android Device / Booted Emulator:** `flutter devices` returned Windows, Chrome, Edge only; live Android visual screenshot inspection could not be performed during this read-only audit.
- **`AUD-INFO-04` — Strong Reusable Pure Domain Core:** `lib/core/domain/` (`quantity_math.dart`, `rbac_policy.dart`, `lifecycle_models.dart`, `sync_queue_scheduler.dart`) is clean, well-tested, and requires only the minor HTTP `401` classifier refinement.
