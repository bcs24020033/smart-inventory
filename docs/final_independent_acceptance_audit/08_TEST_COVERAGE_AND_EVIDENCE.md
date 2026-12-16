# 08 — Independent Test Coverage and Execution Evidence

---

## 1. Summary of All Executed Automated & Live Verification Suites

| Suite / Command | Scope | Pass | Fail | Skip | Exit Code | Independent Assessment |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| `backend`: `npm.cmd test` | 2 test files (`api.test.js`, `domain_edge_cases.test.js`) | 7 | 0 | 0 | `0` | Covers core happy paths & selected edge cases; missed cross-workspace sync/member leaks, `OPEN-WS-07`/`RBAC-01` violations, missing `TRANSFER_VARIANCE` ledger rows, and optional `X-Payload-Hash`. |
| Independent Backend Live Audit (`audit_backend_live.mjs`) | 21 live HTTP + direct SQLite row/pragma checks | 13 | **8** | 0 | `0` (report) | Independently reproduced all 8 backend defects directly against SQLite. |
| `web_admin`: `.\node_modules\.bin\tsc.cmd --noEmit` | Full TypeScript type-check | PASS | 0 | 0 | `0` | Clean compile. |
| `web_admin`: `npm.cmd run build` | Production Vite bundle | PASS | 0 | 0 | `0` | 37 modules, 279.86 kB JS + 9.65 kB CSS. |
| `web_admin`: `npm.cmd test` | Vitest (`src/__tests__/app.test.tsx`) | 4 | 0 | 0 | `0` | **Severely inadequate coverage:** only tests `formatScaled`, `client.configure()`, and static renders of `LoginPage`/`DashboardPage` with mocked props. Emits React `act(...)` warnings. |
| `flutter`: `dart analyze lib/ test/` | Static analysis | 0 err / 0 warn | 0 | — | `0` | **62 info lints** (28 Flutter 3.47+ `material.dart` deprecation, 20 `prefer_initializing_formals`, **14 `use_build_context_synchronously`**). |
| `flutter`: `flutter test --no-pub --no-version-check --reporter expanded` | 11 test files | 56 | 0 | **1** | `0` | 56 unit/widget tests pass against in-memory/simulated mocks; 1 live E2E test skipped by default (`LIVE_E2E_URL` unset). |
| `flutter`: `LIVE_E2E_URL=http://127.0.0.1:4199/api/v1 flutter test test/live_backend_e2e_test.dart` | Existing live E2E test | 1 | 0 | 0 | `0` | Passes ONLY because it bypasses `AuthWorkspaceViewModel.signIn()` and manually clears `op_seed_01` from the queue. |
| `flutter`: `flutter build apk --debug --no-pub --no-version-check` | Debug Android APK | PASS | 0 | 0 | `0` | Reproducible APK generated (`232,931,463 bytes`, 36.3s). No Android device/emulator available to install or execute APK. |
| Independent Cross-Platform E2E (`audit_cross_platform_e2e.mjs`) | Real `SmartInventoryApiClient` + Backend + SQLite (Scenarios A, C, D, E, F) | 15 | **3** | 0 | `0` | Confirmed Scenario A/D core flow + proved Scenario C (`OPEN-WS-07`), Scenario E (`TRANSFER_VARIANCE=0`), and Scenario F (header/path mismatch) failures. |
| Independent Flutter Live Proof (`audit_flutter_live_verify_test.dart`) | Real `AuthWorkspaceViewModel`, `LocalFileInventoryRepository` cold restart, live sync contract | 3 (defect proofs) | 0 | 0 | `0` | Live-proved `availableWorkspacesCount=0` lockout, `balAfterRestartOffline=0` offline entity loss, `op_seed_01` `422` failure, and `MEMBER_INVITE` `400` failure. |

---

## 2. Skipped Test Explanation

- **Skipped Test:** `test/live_backend_e2e_test.dart` — `"Live Flutter <-> Backend SQLite E2E: Login -> Pull -> Offline Stock In -> Sync ACK -> Duplicate Idempotency -> Web Admin Visibility"`
- **Reason Skipped in Default Run:** Conditionally gated by `skip: liveUrl == null || liveUrl.isEmpty` (`Platform.environment['LIVE_E2E_URL']`) so `flutter test` can run offline without a live server.
- **Independent Live Execution Result:** Re-run by this audit against our isolated backend (`http://127.0.0.1:4199/api/v1`) -> **PASSED (1/1)** in 6.48s.
- **Audit Critique of Test Design:** Lines 65–74 bypass `AuthWorkspaceViewModel` (`auth.switchActiveWorkspace('ws_apex')`) and wipe the default sync queue (`repo.replaceSyncQueue(const [])`), masking two CRITICAL defects (`FAUD-CRIT-03` and `FAUD-CRIT-04`) that break real users immediately on first launch.

---

## 3. Critical Test Coverage Gaps

1. **Web Admin UI & Integration Tests (Near-Zero Coverage):** Zero tests for `App.tsx`, `CatalogPage`, `InventoryOperationsPage`, `AdminGovernancePage`, `SmartInventoryApiClient.request` (HTTP 401 refresh, 403/423 handling), or RBAC/archived UI visibility.
2. **Flutter Real-Backend ViewModel & Cold-Restart Tests:** Zero tests exercising `AuthWorkspaceViewModel.signIn()` against a real backend, zero tests verifying domain entity persistence across `LocalFileInventoryRepository` restarts, and zero tests syncing all 17 repository mutation types against real `syncRoutes.js`.
3. **Backend Multi-Tenant & RBAC Negative Security Tests:** Zero negative tests attempting cross-workspace FK injection via `/sync/mutations`, cross-workspace `customRoleId` PATCH, `:workspaceId` vs `X-Workspace-Id` mismatch, `ADMIN` attempting `OWNER`-only operations, or asserting `TRANSFER_VARIANCE` rows in `stock_transactions`.
4. **Physical Android / Emulator Verification:** **Not performed** (no Android device or emulator connected to host; only Windows, Chrome, Edge reported by `flutter devices --machine`). Native Kotlin MethodChannel runtime paths (`MainActivity.kt` GPS, Camera, Local Notifications, ConnectivityManager) are therefore **unverified on Android hardware/emulator**.
