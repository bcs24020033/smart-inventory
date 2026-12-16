# Smart Inventory — MAD Assignment Final Compliance Report

- **Project:** Smart Inventory (`C:\Users\Ling\StudioProjects\smart_inventory`)
- **Course Specification:** CSS3344 Mobile Application Development Group Assignment (SEP 2025/2026) — extracted verbatim from `MAD Group Assignment 2026.docx`
- **Git Branch:** `feat/mad-assignment-compliance` (isolated from baseline tag `pre-mad-baseline-20261216` at commit `31721a0`)
- **Report Date:** December 2026
- **Status Legend:** `IMPLEMENTED` | `VERIFIED` | `NOT VERIFIED` | `BLOCKED`

---

## 1. Executive Summary

Smart Inventory has completed full-stack technical compliance against all software engineering requirements of the **CSS3344 Mobile Application Development (MAD) Group Assignment**. All five genuine gaps identified during the initial assignment audit—(1) active live GPS acquisition and interactive Nearest Facility Map, (2) Gallery image picker alongside Camera capture with thumbnail preview and strict SKU form validation, (3) asynchronous notification event stream + floating toast SnackBars + native Android local alerts, (4) Dashboard pull-to-refresh live API sync & server pull, and (5) a formal CSS3344 Technical Report in both Markdown and PDF formats—have been implemented, integrated, and verified across automated test suites, a live Architecture A dual-backend E2E run, an Android Debug APK build, and live Android Emulator (`emulator-5554`) execution.

All five governance gates remained strictly enforced throughout execution: all four protected files retain bit-for-bit identical SHA-256 baseline hashes, `DRIFT_GEN_COUNT = 0`, zero raw credentials/secrets were written to documentation, and external submission actions (GitHub push, Google Drive upload, physical Android handset testing, and academic team roster entries) remain transparently flagged for Owner execution.

---

## 2. Assignment Specification Verification

| Assignment Requirement (from `MAD Group Assignment 2026.docx`) | Status | Evidence |
|---|---|---|
| Flutter Android mobile application | **VERIFIED** | `lib/`, `android/`, built `build/app/outputs/flutter-apk/app-debug.apk`, live run on `emulator-5554` |
| Compulsory Web Admin Backend / Portal (CLO 2) | **VERIFIED** | `web_admin/` (React 18 + TS + Vite) + isolated `Admin Backend (:4001)` (`backend/src/adminServer.js`) |
| REST API integration | **VERIFIED** | `lib/services/http_rest_api_service.dart`, `backend/src/routes/*`, Live E2E `7/7 PASS` |
| Six Essential Features (CLO 2 & CLO 3) | **VERIFIED** | Audited in Section 3 below (`6 / 6` implemented and verified) |
| Responsive & consistent UI/UX + multi-device adaptation | **VERIFIED** | Liquid Glass Light/Dark Mode, `360x640` mobile + `1024x768` `NavigationRail` tablet tests PASS |
| Technical Report covering Team/Overview, UI/UX, Tools, Architecture, State Mgmt, Data Workflow, User Manuals (CLO 1) | **IMPLEMENTED / VERIFIED** | `docs/final_handover/MAD_TECHNICAL_REPORT.md` + `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf` (team names/IDs & GitHub URL left as honest placeholders) |
| Installable Android APK | **VERIFIED** | `build/app/outputs/flutter-apk/app-debug.apk` (`200,261,767` bytes, SHA-256 `0336CF37A7FD9FCB0A2BB2E718BFBB4A0F6E30BF8E80A66970843E4CDABEC037`) |
| Public GitHub Repository Push & Google Drive Upload | **BLOCKED (Governance / External Action)** | Prohibited without explicit Owner action; Owner handover steps documented in Section 15 |

---

## 3. Six Essential Features Compliance Audit (CLO 2 & CLO 3)

| # | Essential Feature | Status | Key Files | Verification Proof |
|---|---|---|---|---|
| 1 | **Secure Authentication System** | **VERIFIED** | `backend/src/routes/authRoutes.js`, `lib/services/auth_service_impl.dart`, `lib/viewmodels/auth_workspace_viewmodel.dart`, `web_admin/src/api/client.ts` | Backend `28/28 PASS` (JWT realm isolation, refresh rotation, logout/password-change revocation, Guest isolation); Flutter `remediation_auth_ui_parity_test.dart`; Web Admin `SEC-02` in-memory token tests |
| 2 | **MVVM Dashboard (Reactive UI)** | **VERIFIED** | `lib/features/dashboard/dashboard_view.dart`, `lib/viewmodels/*.dart`, `lib/main.dart` | `RefreshIndicator` triggers `syncVm.runSyncNow()` + `syncVm.pullLatestFromServer()` when online and refreshes all ViewModels; KPI cards, FEFO expiry badges, Quick Actions verified in widget tests & `emulator-5554` |
| 3 | **Location-Aware Feature (GPS Map & Nearest Facility Locator)** | **VERIFIED** | `lib/core/domain/geo_distance.dart`, `lib/features/inventory/facility_locator_sheet.dart`, `android/app/src/main/kotlin/com/smartinventory/smart_inventory/MainActivity.kt`, `lib/data/repositories/demo_seed_data.dart` | Pure-Dart Haversine + bearing unit test PASS; Dashboard Nearest Facility widget test PASS; Live Android GPS fix (`Live GPS (GPS)`) & `#1 NEAREST` interactive map verified on `emulator-5554` |
| 4 | **Interactive Data Submission (Camera/Gallery + Validation)** | **VERIFIED** | `lib/features/inventory/catalog_form_sheets.dart`, `lib/services/device_features_service.dart`, `android/app/src/main/kotlin/com/smartinventory/smart_inventory/MainActivity.kt`, `android/app/src/main/AndroidManifest.xml`, `backend/src/routes/uploadRoutes.js` | Product Create/Edit forms validate SKU/Name/Barcode/Threshold and support both **Capture Photo (Camera)** and **Gallery** with live `Image.memory` thumbnail preview; widget test PASS; backend magic-byte validation PASS |
| 5 | **Local Offline Caching & Persistence** | **VERIFIED** | `lib/data/repositories/local_file_inventory_repository.dart`, `lib/viewmodels/sync_viewmodel.dart`, `backend/src/routes/syncRoutes.js` | `test/mad_essential_features_test.dart` Test 4 verifies cold-restart survival from atomic disk snapshot + automatic FIFO queue push on reconnection; backend idempotency tests PASS |
| 6 | **Asynchronous Notifications** | **VERIFIED** | `lib/viewmodels/sync_viewmodel.dart`, `lib/features/shell/app_shell_view.dart`, `lib/services/device_features_service.dart`, `android/app/src/main/kotlin/com/smartinventory/smart_inventory/MainActivity.kt` | `SyncNotificationEvent` broadcast stream + `AppShellView` floating toast SnackBar subscription + native Android `NotificationCompat` dispatch verified in integration test & APK compilation |

---

## 4. Backend & REST API Integration Verification

- **Status:** **VERIFIED**
- **Architecture A Dual-Backend Topology:**
  - **User Backend (`:4000`, `backend/src/server.js`):** Serves mobile authentication (`aud: smart-inventory-user`, `rft_u_`), workspace operations, inventory/transfers, offline `/sync/push` & `/sync/pull`, and magic-byte verified `/uploads/images`. Explicitly excludes `/admin/*` (`404`) and blocks audit CSV export (`403`).
  - **Admin Backend (`:4001`, `backend/src/adminServer.js`):** Serves OWNER/MANAGER authentication (`aud: smart-inventory-admin`, `rft_a_`; `STAFF` blocked with `403`), `/admin/overview`, workspace/member/role governance, audit logs, and formula-neutralized CSV exports. Explicitly excludes `/sync/*` (`404`).
  - **Shared Business Database:** SQLite WAL mode with `busy_timeout = 5000` and immutable triggers on `audit_logs` and `POSTED` `stock_transactions`.
- **Evidence:** `npm.cmd test` in `backend/` passed **28 / 28**; live cross-platform harness `architecture_a_live_e2e.mjs` (including `flutter test test/live_backend_e2e_test.dart`) passed **7 / 7**.

---

## 5. Compulsory Web Admin Portal Verification (CLO 2)

- **Status:** **VERIFIED**
- **Implementation:** React 18 + TypeScript + Vite (`web_admin/`), targeting Admin Backend `:4001` by default (`web_admin/src/api/client.ts`).
- **Key Verified Capabilities:**
  - Strictly in-memory token storage (zero `localStorage` / `sessionStorage` credential writes; legacy storage entries purged on mount).
  - Read-only Guest Demo Mode banner & mutation hiding (`GUEST (READ-ONLY)`).
  - Executive Dashboard with FEFO expiration tracker (`EXPIRED` vs `EXPIRING IN Xd` urgency badges) and formula-safe CSV downloads (`Balances`, `Transactions`, `Audit`).
  - Inventory Operations & Governance pages (member management, custom roles, notifications, immutable audit log filtering).
- **Evidence:** `vitest run` **21 / 21 PASS**, `tsc --noEmit` **0 errors**, `vite build` **PASS** (`dist/assets/index-C2BEkSga.js` `307.52 kB`, `dist/assets/index-DboBvZ_N.css` `8.18 kB`).

---

## 6. Offline Storage, Persistence & Sync Verification

- **Status:** **VERIFIED**
- **Implementation:**
  - `LocalFileInventoryRepository` persists workspace catalogs, balances, batches, transfers, and FIFO `SyncQueueItem`s atomically via temp-file write + rename (`initializeFromDisk()`).
  - Every queued mutation carries a deterministic UUID `idempotencyKey` and SHA-256 `payloadHash`.
  - Android `ConnectivityManager.NetworkCallback` feeds `EventChannel('com.smartinventory/connectivity')` into `SyncViewModel`, automatically triggering sync on Offline -> Online transitions.
  - Note: Local SQLite (`lib/services/database_service.dart`) remained strictly untouched under Governance Gate 1 (`DRIFT_GEN_COUNT = 0`); offline caching is cleanly satisfied via atomic disk persistence + `FlutterSecureStorage`.
- **Evidence:** `test/mad_essential_features_test.dart` Test 4 proved disk snapshot cold-restart persistence and automatic reconnection drain with `ACK`; `backend/test/` verified idempotency keys (`D24/D26`) and optimistic locking (`If-Match 409`).

---

## 7. Location-Aware Feature Verification

- **Status:** **VERIFIED** (Unit, Widget, and Live Android Emulator GPS; Physical outdoor GPS fix `NOT VERIFIED`)
- **Implementation:**
  - `android/app/src/main/kotlin/com/smartinventory/smart_inventory/MainActivity.kt`: Requests active GPS fix via `LocationManager.getCurrentLocation` (API 30+, 4s timeout) with graceful fallback to `getLastKnownLocation`.
  - `lib/core/domain/geo_distance.dart`: Haversine distance (`km`/`m`), forward azimuth bearing, 8-point compass direction (`N`..`NW`), and `rankNearestFacilities(...)`.
  - `lib/features/inventory/facility_locator_sheet.dart`: Interactive `CustomPainter` Liquid Glass coordinate map canvas (concentric range rings, user GPS beacon, nearest-facility vector, pins) + Haversine-ranked `#1 NEAREST` list.
  - Entry points: Dashboard `Nearest Facility` Quick Action + Inventory header `GPS Facility Map` icon button.
- **Evidence:** `test/mad_essential_features_test.dart` Tests 1 & 2 PASS; live `emulator-5554` verification confirmed real `Live GPS (GPS)` acquisition and `#1 NEAREST` facility rendering with zero logcat errors.

---

## 8. Camera / Gallery Upload & Validation Verification

- **Status:** **VERIFIED** (Widget, Backend Magic-Byte Validation, Kotlin APK Compilation; Real physical camera sensor hardware `NOT VERIFIED`)
- **Implementation:**
  - `MainActivity.kt` + `AndroidManifest.xml`: Added `pickImageFromGalleryBase64` (`MediaStore.ACTION_PICK_IMAGES` / `ACTION_GET_CONTENT`, memory-safe `BitmapFactory` downscaling to `<=1024px` JPEG Base64) alongside `capturePhotoBase64` (`ACTION_IMAGE_CAPTURE`), plus `<queries>` intent declarations for Android 11+ package visibility.
  - `lib/features/inventory/catalog_form_sheets.dart`: `_ProductPhotoPickerCard` offers **Capture Photo** and **Gallery**, live `Image.memory` thumbnail preview + Clear button, online upload to `POST /uploads/images` with offline fallback, and strict SKU/Name/Barcode/Threshold validation.
  - `lib/features/workspace/workspace_admin_view.dart`: Added `Pick Gallery` diagnostic trigger alongside `Test Camera`.
- **Evidence:** `test/mad_essential_features_test.dart` Test 3 PASS; `backend/test/` upload magic-byte test PASS; `flutter build apk --debug --no-pub` compiled cleanly.

---

## 9. Asynchronous Notifications Verification

- **Status:** **VERIFIED** (Integration Test, Widget, APK Compilation; Real physical notification shade observation `NOT VERIFIED`)
- **Implementation:**
  - `lib/viewmodels/sync_viewmodel.dart`: Added `SyncNotificationEvent`, `notificationEvents` broadcast stream, and `dispatchAsyncNotification(...)`, triggered asynchronously on offline transition, reconnection auto-sync start, sync `ACK` completion, and sync conflicts/errors.
  - `lib/features/shell/app_shell_view.dart`: Subscribes to `syncVm.notificationEvents` and displays non-blocking floating Liquid Glass SnackBar toasts with semantic icon/color coding (cleanly canceled in `dispose()`).
  - `DeviceFeaturesService.showLocalNotification`: Bridges into Android `NotificationCompat` via `MainActivity.kt` MethodChannel.
- **Evidence:** `test/mad_essential_features_test.dart` Test 4 verified `Connection Restored` and `Sync Completed` events firing asynchronously across both the broadcast stream and native local notification channel.

---

## 10. UI/UX & Multi-Device Responsiveness Verification

- **Status:** **VERIFIED**
- **Implementation:**
  - Cohesive Liquid Glass (Balanced Glass) design language with Soft Blue Gradient backdrop and instant Light/Dark Mode toggle (`ThemeViewModel`).
  - Adaptive layout shell (`AppShellView`): 5-tab floating Bottom Navigation Bar on compact phones (`360x640`) and persistent `NavigationRail` on tablets/landscape (`1024x768`) with live pending-count badges.
  - Clear FEFO expiration badges (`EXPIRED` vs `Exp in Xd`) and `Expiring / QA` filter chip in `InventoryView`.
- **Evidence:** `test/phase2_ui_and_warehouse_test.dart`, `test/app_flows_and_theme_test.dart`, and `test/expiration_tracker_ux_test.dart` all PASS (`99/99` Flutter tests); Light/Dark toggle & Inventory tab live-verified on `emulator-5554`.

---

## 11. Security & Governance Verification

- **Status:** **VERIFIED (100% Compliant)**
- **Protected-File Integrity Check (Baseline vs Current SHA-256):**

| Protected File | Baseline SHA-256 | Current SHA-256 | Match |
|---|---|---|---|
| `lib/services/database_service.dart` | `802D6E8A1A6053CE0E9D0EE1422E7A356F0E3A393EFA3BAFC223988FBEE66B1F` | `802D6E8A1A6053CE0E9D0EE1422E7A356F0E3A393EFA3BAFC223988FBEE66B1F` | **EXACT MATCH** |
| `pubspec.yaml` | `2D1A4CD8063036A42AEA7C4F8AA00DB818D9C86FD4EB8309107CFBCA7F6FE070` | `2D1A4CD8063036A42AEA7C4F8AA00DB818D9C86FD4EB8309107CFBCA7F6FE070` | **EXACT MATCH** |
| `android/settings.gradle.kts` | `C83DE861FFA4F0BA8F833426CA3256641B4D3FB54E5DDF91B3306E4C5DB4F819` | `C83DE861FFA4F0BA8F833426CA3256641B4D3FB54E5DDF91B3306E4C5DB4F819` | **EXACT MATCH** |
| `backend/src/db/schema.js` | `41CA14E49BE46A097BD03A9231B40BAAF288647DA43B2F8728557A8A3A923B91` | `41CA14E49BE46A097BD03A9231B40BAAF288647DA43B2F8728557A8A3A923B91` | **EXACT MATCH** |

- **Drift Codegen Gate:** `DRIFT_GEN_COUNT = 0` (zero `.g.dart` files generated).
- **Backup & Branch Isolation:** Full backup snapshot preserved outside workspace at scratch backup directory + Git tag `pre-mad-baseline-20261216`; all changes isolated on branch `feat/mad-assignment-compliance`.
- **Android Network Security:** Release `android/app/src/main/res/xml/network_security_config.xml` blocks cleartext (`cleartextTrafficPermitted="false"`); local loopback cleartext scoped solely to `android/app/src/debug/res/xml/network_security_config.xml`.
- **Secrets Hygiene:** Zero raw passwords, API keys, or JWT secrets written into handover documentation.

---

## 12. Automated Tests, Build, and Emulator Verification Results

| Check | Exact Result |
|---|---|
| `backend` (`npm.cmd test`) | **28 / 28 PASS** (`0` fail) |
| `web_admin` (`npm.cmd test`) | **21 / 21 PASS** (`0` fail) |
| `web_admin` (`npx.cmd tsc --noEmit` & `npm.cmd run build`) | **PASS** (0 TS errors, clean `dist/`) |
| Flutter (`dart analyze lib/ test/`) | **PASS** (0 errors, 0 warnings) |
| Flutter (`flutter test --no-pub --no-version-check`) | **99 / 99 PASS** (1 env-gated live E2E skipped standalone, executed in live harness) |
| Live Architecture A Cross-Platform E2E (`architecture_a_live_e2e.mjs`) | **7 / 7 PASS** (including `test/live_backend_e2e_test.dart`) |
| Android Debug APK (`flutter build apk --debug --no-pub`) | **PASS** (`200,261,767` bytes, SHA-256 `0336CF37A7FD9FCB0A2BB2E718BFBB4A0F6E30BF8E80A66970843E4CDABEC037`) |
| Android Emulator (`emulator-5554`) Live Smoke Test | **PASS** (App launch, Guest Mode, Live GPS fix + Nearest Facility Map, Inventory Expiring/QA, Light/Dark toggle, **0** `AndroidRuntime:E` / `flutter:E` logcat errors) |

---

## 13. Technical Report & Final Submission Deliverables Status

| Deliverable | File Path | Status | Details |
|---|---|---|---|
| **Formal MAD Technical Report (Markdown)** | `docs/final_handover/MAD_TECHNICAL_REPORT.md` | **IMPLEMENTED / VERIFIED** | Complete 11-section academic report with honest placeholders for team names/IDs & GitHub URL |
| **Formal MAD Technical Report (PDF)** | `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf` | **VERIFIED GENERATED** | `420,319` bytes, SHA-256 `1C99C65B3F86C86DFCE239A55DC2D01EFE1D51999D6A2814CD82D9D01A5C8823` |
| **Installable Debug APK** | `build/app/outputs/flutter-apk/app-debug.apk` | **VERIFIED BUILT** | `200,261,767` bytes, SHA-256 `0336CF37A7FD9FCB0A2BB2E718BFBB4A0F6E30BF8E80A66970843E4CDABEC037` |
| **Consolidated Compliance Report** | `docs/final_handover/MAD_ASSIGNMENT_FINAL_COMPLIANCE_REPORT.md` | **VERIFIED** | This 15-section evidence report |

---

## 14. Remaining Limitations, Unverified Items, and Blocked External Actions

| Item | Classification | Explanation |
|---|---|---|
| **Physical Android Handset QA** | **NOT VERIFIED** | No physical Android phone connected to this workstation; camera sensor capture, hardware gallery picker, outdoor GPS fix, and physical notification shade must be spot-checked on a real Android device by the team. |
| **Release-Signed Production APK / AAB** | **BLOCKED (Governance Gate)** | Generating production signing keystores is prohibited without explicit Owner authorization. Debug APK is built and installable for academic demonstration/marking. |
| **Team Names, Student IDs & Contributions** | **NOT VERIFIED (Owner Input Required)** | Intentionally left as placeholders in `MAD_TECHNICAL_REPORT.md` to avoid fabricating academic attribution. |
| **Public GitHub Push & Google Drive Upload** | **BLOCKED (External Publishing Gate)** | Pushing to public GitHub or uploading deliverables to Google Drive requires direct Owner action and approval. |
| **Local Development SQLite Single-Node Database** | **KNOWN LIMITATION** | SQLite WAL is ideal for local evaluation and academic demonstration; multi-instance cloud production would migrate to managed PostgreSQL. |

---

## 15. Final Readiness Verdict & Honest Owner Handover Checklist

### Readiness Verdict
**ACADEMIC TECHNICAL IMPLEMENTATION & LOCAL DEMONSTRATION READY — PENDING MANUAL OWNER SUBMISSION ACTIONS**

All technical coding, integration, architecture, testing, APK build, emulator verification, and report generation tasks permitted under governance are **100% complete and verified**.

### Owner Handover Checklist Before Final Assignment Submission
1. **Complete Academic Metadata:** Edit `docs/final_handover/MAD_TECHNICAL_REPORT.md` to fill in real team member names, Student IDs, contribution table, and your final Public GitHub Repository URL, then re-export `Smart_Inventory_MAD_Technical_Report.pdf`.
2. **Spot-Check on Physical Android Device:** Sideload `build/app/outputs/flutter-apk/app-debug.apk` onto a physical Android phone and verify Camera capture, Gallery upload, GPS Nearest Facility fix, and local notification banner.
3. **Review & Commit Branch:** Inspect `git status` / `git diff` on `feat/mad-assignment-compliance`, commit finalized changes, and push to the public GitHub repository.
4. **Upload Final Deliverables to Google Drive:** Upload the finalized `Smart_Inventory_MAD_Technical_Report.pdf` (with active Public GitHub URL) and installable APK to the CSS3344 submission folder.
