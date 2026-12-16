# Smart Inventory — Offline Synchronization Remediation Report (`DEF-02`)

- **Date:** 2026-12-16
- **Finding Addressed:** `DEF-02` (MEDIUM) — Continuous Android Connectivity Monitoring & Persisted Retry/Backoff Diagnostics
- **Protected Governance Boundaries Respected:** `pubspec.yaml`, `lib/services/database_service.dart`, `android/settings.gradle.kts`, and `backend/src/db/schema.js` remain **byte-for-byte unchanged** (`0` Drift files generated).

---

## 1. Root Cause Analysis

Prior to remediation:
1. `MainActivity.kt` exposed only an on-demand `MethodChannel` call (`isNetworkConnected`), so `ConnectivityServiceImpl.connectivityChanges` never fired automatically when Android regained Wi-Fi or cellular connectivity.
2. `OfflineSyncEngine._diagnostics` stored `attemptCount`, `lastErrorMessage`, `lastStatusCode`, and `nextRetryAt` solely in an in-memory Dart `Map<String, SyncOperationDiagnostic>`, causing retry/backoff telemetry to reset to zero after an app restart (even though the queued payload itself survived in `LocalFileInventoryRepository`).

---

## 2. Implemented Solution (Without Architecture Redesign)

### A. Native Android Continuous `NetworkCallback` Listener
- **File:** `android/app/src/main/kotlin/com/smartinventory/smart_inventory/MainActivity.kt`
- Added `EventChannel("com.smartinventory/connectivity_events")` using Android's `ConnectivityManager.registerDefaultNetworkCallback(...)` (guarded with `Build.VERSION.SDK_INT >= Build.VERSION_CODES.N`).
- Emits initial connectivity state immediately upon subscription, listens to `onAvailable`, `onLost` (re-checking `isNetworkConnected()` so multi-transport handoffs such as Wi-Fi -> cellular do not falsely drop offline), and `onCapabilitiesChanged`.
- Posts deduplicated boolean transitions on `Handler(Looper.getMainLooper())` only while `activeEventSink` matches, and unregisters cleanly in `onCancel` and `onDestroy` to prevent callback or Activity leaks.
- **Zero third-party plugin additions** (`pubspec.yaml` untouched).

### B. Flutter Connectivity Stream Binding & Deduplication
- **Files:** `lib/services/device_features_service.dart`, `lib/services/offline_sync_engine.dart`, `lib/main.dart`, `lib/viewmodels/sync_viewmodel.dart`
- `DeviceFeaturesService.nativeConnectivityStream` exposes the Android `EventChannel` broadcast stream and degrades cleanly to an empty stream when running in unit tests / headless environments (`MissingPluginException` / `PlatformException`).
- `ConnectivityServiceImpl` accepts `externalConnectivityStream`, suppresses duplicate consecutive identical values, and emits only real state transitions.
- `lib/main.dart` wires `deviceFeatures.nativeConnectivityStream` when `useLiveHttpTransport` is enabled.
- `SyncViewModel` subscribes to `connectivityChanges` (cancelled in `dispose()`) so the UI Online/Offline indicator updates immediately without manual polling.

### C. Duplicate-Sync Guard & Reconnect Recovery
- **File:** `lib/services/offline_sync_engine.dart`
- Added `_autoSyncQueued` guard alongside `SingleWorkerSyncMutex` so rapid reconnect bursts never queue redundant sync cycles.
- Added live `isOnline()` checks inside the dispatch loop so an online-to-offline drop stops dispatching mid-batch cleanly without losing pending operations.
- Added `_onNetworkReconnected()` triggered on offline -> online transitions: releases pure transport-error backoff timers (`lastStatusCode == null && nextRetryAt != null`) so queued operations retry promptly upon network recovery, while continuing to respect server-imposed HTTP `429`/`5xx` `Retry-After` backoff windows.

### D. Persisted Retry & Backoff Diagnostics
- **File:** `lib/core/domain/sync_queue_scheduler.dart`
- Added backward-compatible fields (`attemptCount`, `lastErrorMessage`, `lastStatusCode`, `nextRetryAt`) to `SyncQueueItemSnapshot` (`copyWith`, `toJson`, `fromJson`), automatically persisted to disk by `local_state_serializer.dart` and `LocalFileInventoryRepository`.
- Diagnostics are persisted on every `updateSyncItem(...)` call, hydrated on startup/refresh via `hydrateDiagnosticsFromRepository()`, enforced across cold restarts, and cleared cleanly upon server acknowledgment or explicit user retry.

---

## 3. Automated & Live Verification (`test/remediation_offline_sync_test.dart`)

| # | Scenario | Verification Result |
| --- | --- | --- |
| 1 | Offline to online transition auto-triggers sync & updates `SyncViewModel` | **PASS** |
| 2 | Online to offline transition deduplicates signals & halts dispatch | **PASS** |
| 3 | Cold restart (`LocalFileInventoryRepository`) preserves pending ops & `503` `Retry-After` backoff diagnostics | **PASS** |
| 4 | Retry after network recovery releases pure transport backoff & dispatches on reconnect | **PASS** |
| 5 | Duplicate synchronization prevention under rapid reconnect signals & concurrent cycles (`1` exact HTTP dispatch) | **PASS** |
| 6 | Failed (`422`) synchronization persists diagnostics across cold restart & recovers after user retry | **PASS** |
| 7 | Existing sync regression suites (`sync_and_api_test.dart`, `continuation_enhancements_test.dart`, `phase2_scenarios_e2e.mjs` Scenario 5) | **PASS** |
| 8 | Android Debug APK Kotlin compilation & Android 17 emulator (`emulator-5554`) live launch (`0` logcat errors) | **PASS** |

---

## 4. Remaining Limitations
- Live radio handoff (physical Wi-Fi toggle / cellular roaming / airplane mode) has **not** yet been verified on physical Android hardware (`BLK-HW-01`).
- Migration of `LocalFileInventoryRepository` to F2.2 Drift SQLite tables remains strictly held pending Owner Gates 1 and 4.
