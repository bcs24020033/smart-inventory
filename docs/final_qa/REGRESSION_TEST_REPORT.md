# Smart Inventory — Regression Test Report

**Audit Date:** 2026-12-16  
**Scope:** Full post-repair regression verification after fixing `QA-DEF-001`, `QA-DEF-002`, `QA-DEF-003`, and `QA-DEF-004`  
**Regression Verdict:** **PASS — 194 / 194 AUTOMATED TESTS PASSING, 0 FAILURES, 0 NEW DEFECTS INTRODUCED**

---

## 1. Repaired Files Under Regression Scope

| File Modified | Associated Defect | Lines Changed |
| :--- | :---: | :---: |
| `lib/viewmodels/admin_portal_viewmodel.dart` | `QA-DEF-001` | `+54 / -...` (fixed REST paths, PACKAGING filter, `categories` fetch + fallback, `categoryId` + `batchTrackingEnabled`) |
| `lib/features/admin/mobile_admin_console_view.dart` | `QA-DEF-002` | `+118 / -...` (fixed KPI derivation, `available_quantity_scaled`, `base_unit_code`, `batch_number`, `batch_tracking_enabled`) |
| `android/app/src/main/kotlin/com/smartinventory/smart_inventory/MainActivity.kt` | `QA-DEF-003` | `+31 / -...` (queued `pendingNotifTitle`/`pendingNotifBody` on `REQ_NOTIF` grant + concurrency guards) |
| `web_admin/src/pages/LoginPage.tsx` | `QA-DEF-004` | `+1 / -1` (clarified `:4001` HTTP `403` policy banner) |
| `test/mobile_dual_login_admin_test.dart` | `QA-DEF-001` Regression | `+143` (added live loopback `HttpServer` wire-contract test for `AdminPortalViewModel`) |

---

## 2. Continuous Post-Repair Regression Execution Log

| Suite | Command Executed | Environment | Result | Duration |
| :--- | :--- | :--- | :---: | :---: |
| **Dart Static Analyzer** | `dart analyze lib/ test/` | Flutter SDK / Dart Analyzer | **PASS** (0 errors, 0 warnings; 42 SDK deprecation infos) | ~5s |
| **Flutter Unit & Widget Suite** | `flutter test --reporter compact` | Dart VM / Flutter Test Runner | **PASS (116 passed, 1 env-gated skipped, 0 failed)** | 17.8s |
| **Flutter Live Backend E2E** | `node .../run_live_flutter_e2e.mjs` -> `test/live_backend_e2e_test.dart` | Ephemeral Node.js + SQLite (`127.0.0.1:4199`) | **PASS (1/1)** | 5.6s |
| **Backend Automated Suite** | `npm.cmd test` (`backend/`) | Node.js Test Runner (SQLite + PG17 `PGlite`) | **PASS (35/35)** | ~6s |
| **Web Admin Unit & Component Suite** | `npm.cmd test -- --run` (`web_admin/`) | Vitest + React Testing Library | **PASS (21/21)** | ~4s |
| **Web Admin Typecheck & Production Build** | `npx tsc --noEmit; npm.cmd run build` (`web_admin/`) | TypeScript + Vite (`307.66 kB` JS, `8.18 kB` CSS) | **PASS (0 errors)** | ~4s |
| **Isolated PG 17 Dual-Backend QA Suite** | `node .../qa_comprehensive_suite.mjs` | `PGlite` PG 17 (Migrations 001–003, `:4100` & `:4101`) | **PASS (21/21)** | 3.03s |
| **Android APK Gradle Build** | `flutter build apk --debug` | Gradle 9.3.1 / AGP 9.1.1 / Kotlin 2.4.10 | **PASS** (`200,261,767` bytes) | 13.6s |
| **Live Android 17 Emulator Verification** | `emulator-5554` + Isolated `:4000`/`:4001` | Pixel 10 Pro XL API 37 | **PASS (0 crashes, 0 overflows, 11/11 Admin HTTP 200)** | Live E2E |

---

## 3. Regression Bug Caught & Resolved During Suite Development

- During the initial execution of the new `QA-DEF-001 Regression` loopback HTTP test inside `test/mobile_dual_login_admin_test.dart`, `TestWidgetsFlutterBinding`'s default `HttpOverrides.global` intercepted `HttpClient` requests and returned synthetic HTTP `400`.
- **Resolution:** Temporarily cleared and restored `HttpOverrides.global` via `addTearDown` inside that single loopback unit test. Subsequent full `flutter test` returned **116 passed, 1 env-gated skipped (verified separately via `run_live_flutter_e2e.mjs`), 0 failed**.
