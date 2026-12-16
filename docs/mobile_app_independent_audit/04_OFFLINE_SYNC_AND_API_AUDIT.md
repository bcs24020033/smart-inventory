# Smart Inventory — Mobile App Independent Implementation Audit
## 04. Offline-First Persistence, Sync Engine, Auth & REST API Audit

This report separates **real wired infrastructure** from **simulated/stubbed demo adapters** and documents every barrier preventing real backend integration today.

---

## 1. Persistence Reality Check (What Survives App Restart vs. What Is Lost)

| State Category | Storage Mechanism | Survives App Restart? | Forensic Evidence |
| :--- | :--- | :---: | :--- |
| **Theme Preference (`ThemeMode`)** | `FlutterSecureStorage` (`ThemeViewModel`) | **YES** | `lib/viewmodels/theme_viewmodel.dart` + `secure_storage_service.dart` |
| **Auth Session JSON & `activeWorkspaceId`** | `FlutterSecureStorage` (`AuthServiceImpl`) | **YES** *(fake local token)* | `lib/services/auth_service_impl.dart:155-169` (silently catches storage errors) |
| **Products, Categories, Packaging, Batches** | `InMemoryInventoryRepository` RAM `List` | **NO — 100% LOST** | `lib/main.dart:27`, `in_memory_inventory_repository.dart:33-46` |
| **Unified `InventoryBalance` Rows** | `InMemoryInventoryRepository` RAM `List` | **NO — 100% LOST** | Resets to `DemoSeedData.build()` on every cold launch |
| **Ledger Transactions, Reversals, Transfers** | `InMemoryInventoryRepository` RAM `List` | **NO — 100% LOST** | Resets to `DemoSeedData.build()` on every cold launch |
| **Memberships, Workspace State, Audit Logs, Notifications** | `InMemoryInventoryRepository` RAM `List` | **NO — 100% LOST** | Resets to `DemoSeedData.build()` on every cold launch |
| **Outbound `SyncQueue`, Paused/Stopped Workspaces & Retry Diagnostics** | RAM `List` + `OfflineSyncEngine` RAM `Set`/`Map` | **NO — 100% LOST** | `offline_sync_engine.dart:64-66`, `in_memory_inventory_repository.dart:46` |

**Impact on `D25`, `D29`, `D30`:** Although `SyncQueueScheduler.recoverStaleProcessing` (`D25`) and `SyncCleanupPolicy.canPurgeLocalWorkspace` (`D29`/`D30`) are implemented as pure functions, **neither can operate across an actual app crash or restart** until F2.2 Drift/SQLite persistence is authorized and implemented (`AUD-HIGH-01`).

---

## 2. Repository Contract Coupling Audit (`AUD-CRIT-02`)

`docs/MOBILE_DEV_PROGRESS_REPORT.md:86` claims:
> *"Once F2.1 is formally approved, implementing `DriftInventoryRepository implements IInventoryRepository` requires **zero UI or ViewModel rewrites**."*

**Audit Finding: FALSE / ARCHITECTURALLY IMPOSSIBLE.**
Inspecting `lib/data/repositories/inventory_repository_contract.dart:30-209` confirms that **all `35` methods on `IInventoryRepository` are strictly synchronous** (returning `List<T>`, `T`, `int`, or `void` — **zero** `Future<...>` or `Stream<...>` signatures).
- Drift (`package:drift`) on Flutter/SQLite executes queries asynchronously (`Future<List<T>>`, `Future<T>`, `Stream<List<T>>`) on background isolates or async futures.
- Dart cannot block an async `Future` synchronously to satisfy a sync `IInventoryRepository` method.
- **Consequence:** Introducing Drift in F2.2 will force a breaking refactor of `IInventoryRepository` to `Future`/`Stream`, rewriting `AuthWorkspaceViewModel`, `InventoryViewModel`, `OperationsViewModel`, `SyncViewModel`, `OfflineSyncEngine`, and synchronous UI form callbacks/getters. Fixing `IInventoryRepository` to `async` *now* (before adding more screens/tests) dramatically lowers refactoring blast radius.

---

## 3. Authentication & Security Audit (`AUD-CRIT-03`, `AUD-MED-06`)

| Component | Exact Location | Audit Finding |
| :--- | :--- | :--- |
| **Sign-In Credential Check** | `auth_service_impl.dart:66-92` | No HTTP call; accepts ANY email containing `@` and ANY password `>= 6` chars; always assigns hardcoded `_defaultUserId = 'usr_owner_01'` (`Alex Chen`) and mints fake token `'si_jwt_<ms>_<hash>'`. |
| **Token Refresh** | `auth_service_impl.dart:95-115` | Mints fake `'si_jwt_refreshed_<ms>'` locally without server verification or refresh-token exchange. |
| **Pre-Filled Credentials** | `login_view.dart:25-28` | Pre-populates `'alex.chen@smartinventory.app'` and `'SmartInv2026!'` directly in production widget state without `kDebugMode`. |
| **Silent Storage Failures** | `auth_service_impl.dart:62,150,166` | Bare `catch (_) {}` blocks silently ignore `FlutterSecureStorage` keystore failures (e.g., Android Keystore reset/biometric lock), masking session persistence failures. |
| **Live RBAC Role Override** | `workspace_admin_view.dart:256-281`, `auth_workspace_viewmodel.dart:47-50` | Production UI allows any user to elevate `effectiveRole` to `OWNER` with one tap. |

---

## 4. `OfflineSyncEngine` & `HttpRestApiService` Audit (`AUD-CRIT-04`, `AUD-HIGH-09`, `AUD-MED-03`)

### 4.1 Real vs. Stubbed Transport Wiring
- `lib/main.dart:29-39` instantiates `SimulatedOfflineRestApiService()` by default. `HttpRestApiService` is **never instantiated** in production app execution (used only in `test/sync_and_api_test.dart`).
- `SyncViewModel.configuredApiBaseUrl` (`sync_viewmodel.dart:25,94-99`, defaulting to `'https://api.smartinventory.local/v1'`) is **purely cosmetic UI text** displayed in `SyncMonitorView` (`line 111`) — updating it does not reconfigure any HTTP client (`AUD-HIGH-09`).

### 4.2 Six Concrete Defects Blocking Real Backend Integration (`AUD-CRIT-04`)
1. **No Real Domain Mutation Payload:** `SyncQueueItemSnapshot` (`sync_queue_scheduler.dart:54-83`) has **no `payloadJson` field**. `OfflineSyncEngine.runSyncCycle` (`offline_sync_engine.dart:164-175`) sends only 4 synthetic fields (`operationId`, `aggregateType`, `aggregateId`, `sequenceOrder`) to a fabricated path `/v1/sync/${op.aggregateType.toLowerCase()}`. A real backend receives zero product SKU, quantity, location, unit snapshot, or transfer data.
2. **Non-Cryptographic Collidable `X-Payload-Hash` (`D24` Violation):** `in_memory_inventory_repository.dart:1435` computes:
   ```dart
   final hash = 'sha256_${payloadSummary.hashCode.abs().toRadixString(16)}';
   ```
   Dart's `String.hashCode` is a 30-bit non-cryptographic hash that is neither SHA-256 nor deterministic across Dart VM runs, and it hashes a display summary string rather than the canonical JSON body.
3. **Unenforced Exponential Backoff (`D27` Violation):** `OfflineSyncEngine` computes `nextRetryAt = now.add(Duration(seconds: backoffSecs))` on `retryWithBackoff` (`offline_sync_engine.dart:183-197`), **but never checks `nextRetryAt` before dispatching** on subsequent `runSyncCycle()` calls — causing immediate retry storms on HTTP `503`/`429`.
4. **HTTP `401 Unauthorized` Treated as Terminal Failure (`D27` / Auth Defect):** `SyncHttpClassifier.classify(statusCode: 401)` (`lifecycle_models.dart:163`) falls into `statusCode >= 400 && statusCode <= 499 -> terminalFailure`, permanently marking queued mutations `FAILED` when a JWT expires instead of invoking `IAuthService.refreshSession()` and retrying!
5. **`HttpRestApiService` URI Resolution & Empty Bearer Header Bugs (`http_rest_api_service.dart:68,131-136`):**
   - If `baseUri` is `https://api.example.com/v1/` (with trailing slash) and `path` is `/v1/sync/product`, `_resolveUri` strips the leading `/` and calls `baseUri.resolve('v1/sync/product')`, producing **`https://api.example.com/v1/v1/sync/product`** (duplicate `/v1/`).
   - `sendMutation` (`line 68`) defaults a `null` token to `''`, emitting a malformed header `Authorization: Bearer ` instead of failing fast with `401 UNAUTHENTICATED`.
6. **No Inbound / Pull Sync & No Reconnect Trigger (`AUD-MED-03`):** There is no server-to-client delta pull/bootstrap mechanism (only outbound `POST` push), and neither `OfflineSyncEngine` nor `SyncViewModel` subscribes to `IConnectivityService.connectivityChanges` to auto-resume sync when the device returns online.

---

## 5. Backend Integration Readiness Summary

| Requirement for Live Backend Integration | Current State | Ready? |
| :--- | :--- | :---: |
| Real auth login / token refresh / 401 retry interceptor | Stubbed local tokens; 401 marks ops `FAILED` | **NO** |
| Real domain JSON payload serialization + canonical SHA-256 `X-Payload-Hash` | Stub 4-field metadata + `String.hashCode` | **NO** |
| Enforced exponential backoff + `Retry-After` respect | Recorded only, never checked | **NO** |
| Durable offline SQLite `SyncQueue` & operational tables | In-memory only (blocked on F2.1/F2.2 Gate) | **NO** |
| Server-to-client pull / delta hydration & conflict merge UI | Not implemented (only Retry/Cancel buttons) | **NO** |
| `D24` header formatting (no `X-Fencing-Token`) & `D22` FIFO+Skip scheduler | Implemented & tested | **YES** |
