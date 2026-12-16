# Smart Inventory — Independent Audit Evidence Index

**Audit Date/Time:** `2026-12-16 12:14–12:25 +08:00`  
**Project Root:** `C:\Users\Ling\StudioProjects\smart_inventory`  
**Git HEAD Verified:** `74ed22bd697e4a723507c10784daeb5af4b47a3b` (`74ed22b`)  
**Hold Baseline Tag:** `hold-baseline-20261216` (tag object `88eb79b2580a30ff5fc3c84f561085b9d744bc82` → commit `16a735d756c1c6220b3045bb8227807b686d59b8`)  

---

## 1. Git & Integrity Verification Evidence

| Evidence ID | Command / Artifact Inspected | Observed Output / Hash |
| --- | --- | --- |
| `EV-GIT-01` | `git rev-parse HEAD` & `git branch --show-current` | `master` @ `74ed22bd697e4a723507c10784daeb5af4b47a3b` |
| `EV-GIT-02` | `git log --oneline -n 6` | `74ed22b`, `32bbb86`, `b347d84`, `27af1ab`, `0ece19e`, `16a735d` (`hold-baseline-20261216`) |
| `EV-GIT-03` | `git ls-files \| Measure-Object -Line` | `270` tracked files; `git status --short` empty before audit doc creation |
| `EV-GIT-04` | `git diff hold-baseline-20261216..HEAD -- lib/services/database_service.dart pubspec.yaml android/settings.gradle.kts backend/src/db/schema.js` | Empty output (zero lines modified) |
| `EV-HASH-01` | SHA-256 `lib/services/database_service.dart` | `802D6E8A1A6053CE0E9D0EE1422E7A356F0E3A393EFA3BAFC223988FBEE66B1F` |
| `EV-HASH-02` | SHA-256 `pubspec.yaml` | `2D1A4CD8063036A42AEA7C4F8AA00DB818D9C86FD4EB8309107CFBCA7F6FE070` |
| `EV-HASH-03` | SHA-256 `android/settings.gradle.kts` | `C83DE861FFA4F0BA8F833426CA3256641B4D3FB54E5DDF91B3306E4C5DB4F819` |
| `EV-HASH-04` | SHA-256 `backend/src/db/schema.js` | `41CA14E49BE46A097BD03A9231B40BAAF288647DA43B2F8728557A8A3A923B91` |
| `EV-DRIFT-01` | Workspace search for `*.g.dart` and `*.drift` | `0` files found |

---

## 2. Environment & Device Evidence

| Evidence ID | Command | Observed Output |
| --- | --- | --- |
| `EV-ENV-01` | `node -v` & `npm.cmd -v` | Node `v26.13.0`, npm `11.20.0` |
| `EV-ENV-02` | `flutter --version` & `dart --version` | Flutter `3.50.1` • channel `stable`; Dart `3.14.0 (stable)` |
| `EV-DEV-01` | `adb devices -l` | `emulator-5554 device product:sdk_gphone16k_x86_64 ...` (Android 17 / API 37). Zero physical devices attached. |

---

## 3. Automated Test, Build & Live Runtime Evidence

| Evidence ID | Suite / Target | Command | Observed Result |
| --- | --- | --- | --- |
| `EV-TST-01` | Backend Tests | `npm.cmd test` (`backend/`) | `17/17 PASS` (`1.68s`) |
| `EV-TST-02` | Web Admin TypeScript | `.\node_modules\.bin\tsc.cmd --noEmit` (`web_admin/`) | `0 errors` |
| `EV-TST-03` | Web Admin Vitest | `npm.cmd test` (`web_admin/`) | `15/15 PASS` across 4 test files (`1.85s`) |
| `EV-BLD-01` | Web Admin Vite Build | `npm.cmd run build` (`web_admin/`) | `PASS` (`861ms`, `dist/assets/index-CKJPx1PR.js` `307.00 kB`, gzip `88.62 kB`) |
| `EV-TST-04` | Flutter Analyze | `dart analyze lib/ test/` | `0 errors, 0 warnings`, `32` info notices |
| `EV-TST-05` | Flutter Unit & Widget | `flutter test --no-pub --no-version-check --reporter expanded` | `74/74 PASS`, `1 SKIPPED` (`test/live_e2e_offline_restart_test.dart`: `Skip: Set LIVE_E2E_URL ...`) |
| `EV-E2E-01` | Core Cross-Platform E2E | `node .../scratch/phase2_scenarios_e2e.mjs` | `9/9 PASS` |
| `EV-E2E-02` | Auth & Guest Cross-Platform E2E | `node .../scratch/final_completion_auth_guest_e2e.mjs` | `4/4 PASS` (Combined: `13/13 PASS`) |
| `EV-BLD-02` | Android Debug APK | `flutter build apk --debug --no-pub --no-version-check` | `PASS` (`4.6s`, `build/app/outputs/flutter-apk/app-debug.apk`, `200,261,767` bytes) |
| `EV-EMU-01` | Android 17 Emulator Live Run | Ephemeral Fastify backend + `adb` + interactive guest/sync/theme verification | `POST /api/v1/auth/guest` `200` (`7.43ms`), `GET /api/v1/sync/pull` `200` (`2.32ms`), Login/Dashboard/Admin/Dark Mode visually verified, `INDEPENDENT_AUDIT_LOGCAT_ERRORS=0`, temp server terminated cleanly |

---

## 4. Key Source Files Inspected Directly

- **Backend:**
  - `backend/src/config/env.js`
  - `backend/src/db/schema.js`, `backend/src/db/database.js`, `backend/src/db/seed.js`
  - `backend/src/security/password.js`, `backend/src/security/rbac.js`
  - `backend/src/routes/authRoutes.js`, `backend/src/routes/workspaceRoutes.js`, `backend/src/routes/inventoryRoutes.js`, `backend/src/routes/reportRoutes.js`
- **Web Admin:**
  - `web_admin/src/App.tsx`, `web_admin/src/api/client.ts`
  - `web_admin/src/pages/DashboardPage.tsx`, `web_admin/src/pages/InventoryOperationsPage.tsx`, `web_admin/src/pages/AdminGovernancePage.tsx`
- **Flutter Mobile & Android:**
  - `pubspec.yaml`, `lib/main.dart`, `lib/services/database_service.dart`
  - `lib/services/auth_service_impl.dart`, `lib/services/connectivity_service_impl.dart`, `lib/services/offline_sync_engine.dart`
  - `lib/data/local_file_inventory_repository.dart`
  - `lib/features/dashboard/dashboard_view.dart`, `lib/features/shell/app_shell_view.dart`, `lib/features/admin/workspace_admin_view.dart`
  - `android/settings.gradle.kts`, `android/app/build.gradle.kts`, `android/app/src/main/res/xml/network_security_config.xml`
- **Prior Completion Documentation Reviewed (15 files):**
  - All 15 Markdown reports in `docs/final_project_completion/`
