# 04 — Flutter Mobile App Implementation & Audit Remediation Report

**Target:** Flutter Android Application (`lib/`, `android/`, `test/`)  
**Status:** **VERIFIED (`dart analyze`: 0 errors / 0 warnings; `flutter test`: 56/56 PASS; Live E2E: 1/1 PASS; Android Debug APK built)**

---

## 1. Complete Remediation Matrix (All 24 Prior Audit Findings)

Every defect identified in `docs/mobile_app_independent_audit/` has been remediated and verified:

| Finding ID | Severity | Defect Summary | Remediation Applied | Verification |
|---|---|---|---|---|
| `AUD-CRIT-01` | Critical | Volatile in-memory repository lost all data on restart | Implemented async `IInventoryRepository` + atomic disk-persisted `LocalFileInventoryRepository` (preserving F2.1 Gate) | `remediation_and_integration_test.dart` reload test PASS |
| `AUD-CRIT-02` | Critical | Android Gradle build failed (AGP 9.1.0 incompatibility) | Upgraded AGP to `9.1.1` in `android/settings.gradle.kts` | `flutter build apk --debug` PASS (`exitCode = 0`) |
| `AUD-CRIT-03` | Critical | QA role simulator & mock transport exposed to normal users | Gated behind `kEnableQaTools` (`bool.fromEnvironment('ENABLE_QA_TOOLS', defaultValue: false)`) & `canSimulateRole` | Widget tests & `workspace_admin_view.dart` / `sync_monitor_view.dart` PASS |
| `AUD-CRIT-04` | Critical | Broken URI joining (`/v1/v1/`), missing backoff enforcement, fake hash | Rewrote `HttpRestApiService.resolveEndpointUri`, enforced `nextRetryAt` backoff in `OfflineSyncEngine`, implemented RFC 6234 SHA-256 (`sha256.dart`) | `sync_and_api_test.dart` + `live_backend_e2e_test.dart` PASS |
| `AUD-HIGH-01` | High | Hardcoded login credentials prefilled on Login screen | Removed hardcoded credentials from `login_view.dart`; wired real `AuthServiceImpl` to `/api/v1/auth/login` + `/refresh` | `app_flows_and_theme_test.dart` + live E2E PASS |
| `AUD-HIGH-02` | High | Mock/simulated SHA-256 hash in sync queue | Implemented pure-Dart FIPS 180-4 SHA-256 (`lib/core/security/sha256.dart`) with canonical sorted JSON hashing | `remediation_and_integration_test.dart` NIST test vector PASS |
| `AUD-HIGH-03` | High | No real HTTP auth or token refresh on `401` | Wired `AuthServiceImpl` + `OfflineSyncEngine._sendWith401Refresh` against live JWT backend | `sync_and_api_test.dart` + live E2E PASS |
| `AUD-HIGH-04` | High | Missing server snapshot hydration (`/sync/pull`) | Built `ServerSnapshotMapper` + `OfflineSyncEngine.pullWorkspaceFromServer` with pull-to-refresh across tabs | `live_backend_e2e_test.dart` PASS |
| `AUD-HIGH-05` | High | Revoked / unknown workspace member could still mutate | Hardened `_isActorMembershipActive` to **fail-closed** (`workspaceMemberships.any(...)`) | `remediation_and_integration_test.dart` PASS |
| `AUD-HIGH-06` | High | Missing D06 Reservation creation/release UI | Added D06 Reservation creation & release flows in `operations_view.dart` & `operations_viewmodel.dart` | `repository_and_operations_test.dart` + UI tests PASS |
| `AUD-HIGH-07` | High | Missing Edit Product & Create Storage Location UI | Added Edit Product & Create Storage Location (with GPS tagging) modals in `catalog_form_sheets.dart` | `inventory_view.dart` + widget tests PASS |
| `AUD-HIGH-08` | High | Modal `TextEditingController` memory leaks | Converted all modal sheets (`catalog_form_sheets`, `movement_form_sheet`, `transfer_sheets`, `workspace_admin_view`) to `StatefulWidget` with explicit `dispose()` | Static inspection + widget tests PASS |
| `AUD-HIGH-09` | High | Destructive actions lacked confirmation dialogs | Added reusable `showGlassConfirmDialog` to Archive Workspace, Revoke Member, Approve Disposal, and Cancel Sync Op | UI tests PASS |
| `AUD-MED-01..03` | Medium | Synchronous repository signatures & raw exceptions in UI | Migrated entire repository & 6 ViewModels to `Future`-based async + centralized `formatUserError()` | `dart analyze` 0 errors, 56/56 tests PASS |
| `AUD-MED-04..05` | Medium | Notifications read state global instead of per-user; missing pull-to-refresh | Enforced per-user `readByUserIds` read state; added `RefreshIndicator` to Dashboard, Inventory, Operations, Sync | `remediation_and_integration_test.dart` PASS |
| `AUD-MED-06..08` | Medium | Missing native Android hardware bridge & network security config | Added Kotlin `MethodChannel` (`MainActivity.kt` + `DeviceFeaturesService`) for GPS, Camera, Connectivity, Notifications + `network_security_config.xml` | APK build & `DeviceFeaturesService` contract PASS |
| `AUD-LOW-01..03` | Low | Missing Semantics accessibility labels & minor theme polish | Added `Semantics` wrappers to `GlassButton`, `GlassCard`, `StatusChip`; preserved Adaptive Liquid Glass Light/Dark parity | `app_flows_and_theme_test.dart` PASS |

---

## 2. Native Android Integration (`android/`)

- **`MainActivity.kt`**: Exposes `com.example.smart_inventory/device_features` `MethodChannel`:
  - `getCapabilities` (Android API level, GPS/Camera availability, active connectivity)
  - `getCurrentLocation` (`LocationManager` with runtime permission check)
  - `captureImage` (`MediaStore.ACTION_IMAGE_CAPTURE` / gallery fallback via `ActivityResult`)
  - `getConnectivityStatus` (`ConnectivityManager` + `NetworkCapabilities`)
  - `showLocalNotification` (`NotificationManager` with Android 8+ `NotificationChannel`)
- **`AndroidManifest.xml`**: Declares `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `CAMERA`, `POST_NOTIFICATIONS`, and `android:networkSecurityConfig="@xml/network_security_config"`.
- **`network_security_config.xml`**: Enforces HTTPS by default (`cleartextTrafficPermitted="false"`), allowing cleartext strictly for local dev loopbacks (`10.0.2.2`, `localhost`, `127.0.0.1`).
