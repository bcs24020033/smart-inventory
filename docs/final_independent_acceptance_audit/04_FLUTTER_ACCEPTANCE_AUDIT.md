# 04 — Flutter Mobile Independent Acceptance Audit

- **Subsystem:** Flutter Android Mobile Application (`lib/`, `android/`, `test/`)
- **Toolchain Verified:** Flutter `3.50.1` (stable), Dart `3.14.0`
- **Connected Devices Checked (`flutter devices --machine`):** Windows, Chrome, Edge ONLY. **Zero physical Android devices or booted Android emulators were connected.** No physical-device runtime verification is claimed.

---

## 1. Static Analysis, Test Suite & APK Build Verification

| Check | Command | Exit Code | Result & Concrete Evidence |
| :--- | :--- | :---: | :--- |
| Static Analysis | `dart analyze lib/ test/` | `0` | **0 errors, 0 warnings, 62 info lints:** 28 `deprecated_member_use` (`package:flutter/material.dart` in Flutter 3.47+ SDK), 20 `prefer_initializing_formals`, and **14 `use_build_context_synchronously`** across `catalog_form_sheets.dart` (6), `movement_form_sheet.dart` (3), `transfer_sheets.dart` (3), `workspace_admin_view.dart` (2) (`FAUD-MED-09`). |
| Default Test Suite | `flutter test --no-pub --no-version-check --reporter expanded` | `0` | **56 passed, 1 skipped, 0 failed** across 11 test files. |
| Skipped Test Inspection | `test/live_backend_e2e_test.dart` | — | **1 skipped test:** `"Live Flutter <-> Backend SQLite E2E..."` skipped when `LIVE_E2E_URL` env var is unset. Re-executed live with `LIVE_E2E_URL=http://127.0.0.1:4199/api/v1` -> **1/1 PASS** (but see critical bypass caveat in §2). |
| Debug APK Build | `flutter build apk --debug --no-pub --no-version-check` | `0` | **PASS** (36.3s). Artifact verified on disk: `build\app\outputs\flutter-apk\app-debug.apk`, **232,931,463 bytes (222.1 MiB)**, SHA-256: `ED975A2482D463730EAEFABAEECCDB22BD8D52FD09D7B04A2348A48034FC3E54`. Emits Gradle 9.3.1 / AGP 9.1.1 / Kotlin 2.4.10 deprecation warnings from Flutter 3.50.1. |

---

## 2. Critical Flutter Runtime & Integration Failures (Live-Reproduced)

### 2.1 Complete Real-User Lockout After Live Backend Login (`FAUD-CRIT-03`)
- **Code Locations:** `lib/services/auth_service_impl.dart:119`, `lib/viewmodels/auth_workspace_viewmodel.dart:170-198`, `lib/data/repositories/demo_seed_data.dart`
- **Root Cause:**
  1. `AuthServiceImpl.signIn()` authenticates via `POST /api/v1/auth/login` and stores the backend's `workspaces` array in `_lastServerWorkspaces`.
  2. `_lastServerWorkspaces` is **never read anywhere in `lib/`**.
  3. The backend assigns user IDs `usr_owner`, `usr_admin`, `usr_manager`, `usr_staff`, whereas Flutter's `DemoSeedData` uses `usr_owner_01`, `usr_admin_02`, `usr_mgr_03`, `usr_staff_04`.
  4. `AuthWorkspaceViewModel.signIn()` calls `_repository.getWorkspacesForUser(_session!.userId)` with `usr_owner`, returning **`[]`**.
  5. `WorkspaceSelectorView` renders `"No Active Workspaces"` with only a `"Sign Out"` button—completely blocking entry into the app!
- **Live Proof (`audit_flutter_live_verify_test.dart`, `AUDIT-FLUTTER-1`):**
  `signIn=true, sessionUserId=usr_owner, availableWorkspacesCount=0, serverWorkspacesCount=2`
- **Why `test/live_backend_e2e_test.dart` Missed It:** That test bypassed `AuthWorkspaceViewModel` entirely and manually invoked `auth.switchActiveWorkspace('ws_apex')` + `syncEngine.pullWorkspaceFromServer('ws_apex')`.

### 2.2 Offline Fallback Grants Unauthenticated `OWNER` Access (`FAUD-CRIT-01`)
- **Code Locations:** `lib/main.dart:60,74,83`, `lib/services/auth_service_impl.dart:123-155`
- **Finding:** Production `main()` instantiates `AuthServiceImpl(..., allowLocalFallback: true)`. Whenever the backend is unreachable (`NetworkApiException`), `signIn()` accepts **any** email containing `@` and **any** password >= 6 chars and mints a synthetic local session as `usr_owner_01` (**OWNER** role) with full local privileges.

### 2.3 Sync Protocol Contract Mismatch & Corrupted Seed Queue (`FAUD-CRIT-04`)
- **6 Unsupported Queued Operations (`400 UNSUPPORTED_OPERATION` -> terminal `FAILED`):** `in_memory_inventory_repository.dart` enqueues `MEMBER_INVITE` (L444), `MEMBER_ROLE_UPDATE` (L490), `MEMBER_REVOKE` (L535), `WORKSPACE_STATUS` (L585), `PACKAGING_CREATE` (L904), and `BATCH_CREATE` (L962). None are handled by `backend/src/routes/syncRoutes.js:dispatchSyncMutation`. Live-verified (`AUDIT-FLUTTER-3B`): `MEMBER_INVITE` -> `status=failed`.
- **6 Local-Only Mutations (Zero Sync Enqueue — Silently Lost on Next Pull):** `createWarehouse` (L310), `createLocation` (L350), `createCustomRole` (L596), `updateCategory` (L672), `updateProduct` (L793), `markNotificationRead` (L1855).
- **Corrupted Seed Sync Item (`op_seed_01`):** `DemoSeedData` seeds `op_seed_01` (`operationType: 'STOCK_MOVEMENT'`, `payload: {}`, fake `payloadHash: 'sha256_seed_disposal_02'`), causing immediate `422 PAYLOAD_HASH_MISMATCH` -> terminal `FAILED` on the first live sync (`AUDIT-FLUTTER-3A`). Note `test/live_backend_e2e_test.dart:74` manually wiped the queue to hide this failure.
- **Offline ID Desynchronization:** Creating a `DISPOSAL_REQUEST` or `TRANSFER` offline generates local IDs (`tx_local_*`, `tr_local_*`), while the backend generates server UUIDs on sync, breaking follow-up offline mutations (`DISPOSAL_DECISION`, `TRANSFER_SHIP`, `REVERSAL`) referencing local IDs.

---

## 3. Local Persistence & Restart Audit (`FAUD-HIGH-01`)

- **Volatile Cache Storage (`lib/main.dart:133-137`):** `LocalFileInventoryRepository` writes `smart_inventory_offline_state_v1.json` to `Directory.systemTemp` (Android OS cache directory, evictable at any time) instead of `getApplicationDocumentsDirectory()`, even though `path_provider` is already declared in `pubspec.yaml`.
- **Entity State Lost on Restart (`lib/data/repositories/local_file_inventory_repository.dart:54-69`):** `_flushToDisk()` serializes ONLY `syncQueue` and `lastServerPull`—NOT locally modified `balances`, `transactions`, `products`, `batches`, `transfers`, `reservations`, or `auditLogs`.
- **Live Proof (`audit_flutter_live_verify_test.dart`, `AUDIT-FLUTTER-2`):**
  - Before offline Stock In (+3): `beforeBal = 0`
  - Immediately after offline Stock In: `afterOfflineBal1 = 3000000`, `queueBeforeRestart = 1`
  - After simulated cold restart (new `LocalFileInventoryRepository` on same 19,058-byte JSON file): **`queueAfterRestart = 1` (PASS)**, but **`balAfterRestartOffline = 0` (DATA LOSS IN LOCAL UI)**!
  - Only after reconnecting online + running sync + pulling server snapshot did balance recover to `3000000`.
- **F2.1/F2.2 Distinction:** This file-backed JSON wrapper (`LocalFileInventoryRepository`) is **NOT** equivalent to the planned Drift SQLite layer (`F2.2`). `lib/services/database_service.dart` remains an untouched stub (`0` `.g.dart` files).

---

## 4. UI, RBAC & Native Android Verification

- **Verified Positives:**
  - `AppShellView` switches cleanly between `GlassBottomNavBar` (mobile) and `NavigationRail` (>= 720dp tablet/desktop), verified by widget test.
  - Light/Dark/System theme persisted via `FlutterSecureStorage` (`ThemeViewModel`).
  - `kEnableQaTools` defaults to `false`, hiding QA role simulator and simulated transport dropdowns in normal builds.
  - All modal forms in `catalog_form_sheets.dart`, `movement_form_sheet.dart`, `transfer_sheets.dart`, and `workspace_admin_view.dart` use `StatefulWidget` with proper `TextEditingController.dispose()`.
  - Destructive actions (Archive Workspace, Revoke Member, Approve Disposal) use `showGlassConfirmDialog`.
  - Pure-Dart `Sha256.canonicalPayloadHash` (`lib/core/domain/sha256.dart`) agrees byte-for-byte with Node.js backend `canonicalPayloadHash`.
  - Native Kotlin `MainActivity.kt` implements MethodChannel `com.smartinventory/device_features` (`checkConnectivity`, `getCurrentLocation`, `showLocalNotification`, `capturePhoto`).
- **Confirmed Flutter UI/Domain Defects:**
  - **Custom Roles Violate `OPEN-WS-07` & Permission Naming Mismatch (`FAUD-HIGH-02`, `FAUD-MED-06`):** `workspace_admin_view.dart:498` and `in_memory_inventory_repository.dart:606` allow `ADMIN` to create Custom Roles (must be `OWNER`-only), and `_CreateCustomRoleSheetState._availablePerms` uses dot-notation (`stock.in`, `audit.read`) instead of backend colon-notation (`stock:write`, `audit:read`).
  - **No Disposal Rejection UI/Method:** Flutter only implements `approveDisposalRequest` (no reject flow, unlike backend/Web Admin).
  - **Camera Feature Unwired (`FAUD-HIGH-07`):** `DeviceFeaturesService.capturePhotoBase64()` has **zero callers** anywhere in `lib/`.
  - **Fractional Policy Hardcoded to 3 Decimals (`catalog_form_sheets.dart:238`):** `maxDecimalPlaces: _allowFractional ? 3 : 0` restricts `D21` (which permits up to 6 decimals).
  - **Report Drift (`04_FLUTTER_IMPLEMENTATION_REPORT.md`):** Cites wrong MethodChannel name (`com.example.smart_inventory/device_features` vs actual `com.smartinventory/device_features`), non-existent `getCapabilities`/`captureImage` methods, and wrong path `lib/core/security/sha256.dart` (actual: `lib/core/domain/sha256.dart`).

---

## 5. Flutter Mobile Verdict

**NOT ACCEPTED** due to `FAUD-CRIT-01`, `FAUD-CRIT-03`, `FAUD-CRIT-04`, `FAUD-HIGH-01`, `FAUD-HIGH-02`, and `FAUD-HIGH-07`, plus lack of physical/emulator Android runtime verification.
