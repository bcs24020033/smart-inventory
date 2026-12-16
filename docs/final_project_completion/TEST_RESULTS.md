# Smart Inventory — Executed Test Results Evidence

- **Execution Date:** 2026-12-16
- **All test results below are from actual freshly executed commands on the final codebase.**

## 1. Consolidated Test Scorecard

| Test Suite | Command Executed | Passed | Failed | Skipped | Duration | Result |
| --- | --- | ---: | ---: | ---: | --- | --- |
| Backend API & Security (`backend/`) | `npm.cmd test` (`node --test test/*.test.js`) | **17** | 0 | 0 | `1.75s` | **PASS** |
| Web Admin Unit & UI (`web_admin/`) | `npm.cmd test` (`vitest run`, 4 test files) | **15** | 0 | 0 | `2.40s` | **PASS** |
| Flutter Unit, Domain & Widget (`test/`) | `flutter test --no-pub --no-version-check` | **74** | 0 | 1* | `10s` | **PASS** |
| Cross-Platform Live E2E (Phase 2 Core) | `node .../scratch/phase2_scenarios_e2e.mjs` | **9** | 0 | 0 | `8.26s` | **PASS** |
| Cross-Platform Live E2E (Auth/Register/Guest) | `node .../scratch/final_completion_auth_guest_e2e.mjs` | **4** | 0 | 0 | `1.89s` | **PASS** |
| **Total Automated Assertions/Cases** | **All Suites Combined** | **119** | **0** | **1*** | — | **PASS** |

*\*1 skipped test is the environment-gated live-backend E2E test (`test/live_e2e_offline_restart_test.dart`), which skips automatically when the `LIVE_E2E_URL` environment variable is unset. It is NOT a Drift database test. (F2.2 Drift remains unimplemented pending Owner Gate 4; see `docs/targeted_remediation/TEST_RESULTS.md` for post-remediation totals.)*

## 2. Key New Verification Coverage Added During Final Completion

1. **Backend (`backend/test/auth_register_guest.test.js` — 2 tests):**
   - Registration input validation (`INVALID_NAME`, `INVALID_EMAIL`, `WEAK_PASSWORD`, `PASSWORD_MISMATCH`), `201` user + personal workspace + starter warehouse/location/category provisioning, case-insensitive `409 EMAIL_EXISTS`, tenant isolation against `ws_apex` & `ws_guest_demo`, and re-login verification.
   - Guest Demo Access (`200`), `ws_guest_demo` sample inventory data, `GET /sync/pull` (`200`), `403 GUEST_WORKSPACE_ISOLATED` across real tenants, `403 GUEST_READ_ONLY` across product create, stock movements, `/sync/mutations`, workspace creation, password change, and `audit-logs`, direct login block (`401`), and refresh/logout rotation.
2. **Web Admin (`web_admin/src/__tests__/auth_and_guest.test.tsx` — 3 tests):**
   - Registration form validation & successful submission.
   - Duplicate email (`409`) error surfacing.
   - Continue as Guest launch, Guest Read-Only banner, disabled mutations, and Change Password button hidden.
3. **Flutter Mobile (`test/auth_register_guest_test.dart` — 3 tests):**
   - `LoginView` Register mode validation & successful account creation into personal workspace.
   - `LoginView` Continue as Guest flow, RBAC read-only guard enforcement, and Light/Dark mode banner verification.
   - `WorkspaceAdminView` Account & Security Settings Change Password visibility for authenticated users vs. Guest users.
4. **Live HTTP Auth/Guest E2E (`final_completion_auth_guest_e2e.mjs` — 4 scenarios):**
   - Live TCP Fastify + SQLite verification of Registration + Duplicate `409`, Personal Workspace product creation & `STOCK_IN` (`15_000_000` scaled exact balance), live Password Rotation + old credential rejection (`401`) + fresh login (`200`), and live Guest Demo isolation & read-only enforcement.

## 3. Live Device Verification Matrix

| Target | Status | Evidence |
| --- | --- | --- |
| Android 17 Emulator (`emulator-5554`, `sdk_gphone16k_x86_64`) | **PASS** | Installed fresh Debug APK; verified `POST /api/v1/auth/guest` (`200`), `GET /api/v1/sync/pull` (`200`), Guest Demo Dashboard (`3` SKUs), Sign In exit, `POST /api/v1/auth/register` (`201`), personal workspace auto-entry, Account & Security Settings, Dark Mode toggle; `LOGCAT_ERROR_HITS=0`. |
| Physical Android Device | **NOT VERIFIED** | No physical Android hardware connected during execution (`adb devices -l` showed `emulator-5554` only). |
