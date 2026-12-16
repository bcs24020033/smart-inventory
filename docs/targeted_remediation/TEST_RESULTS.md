# Smart Inventory — Post-Remediation Test & Verification Results

- **Execution Date:** 2026-12-16
- **All test, build, static analysis, and emulator smoke results below were freshly executed on the remediated codebase.**

---

## 1. Consolidated Scorecard vs. Prior Independent Audit (`74ed22b`)

| Suite / Check | Command Executed | Prior Audit (`74ed22b`) | Post-Remediation Result | Duration | Status |
| --- | --- | --- | --- | --- | --- |
| **Backend API & Security** (`backend/`) | `npm.cmd test` (`node --test test/*.test.js`) | `17/17 PASS` | **`21/21 PASS`** (`0` fail, `0` skip) | `1.77s` | **PASS** (+4) |
| **Web Admin Unit & UI** (`web_admin/`) | `npm.cmd test` (`vitest run`, 5 files) | `15/15 PASS` | **`17/17 PASS`** (`0` fail, `0` skip) | `1.82s` | **PASS** (+2) |
| **Web Admin TypeScript & Prod Build** | `npm.cmd run build` (`tsc --noEmit && vite build`) | `0` TS errors, PASS (`307.00 kB`) | **`0` TS errors, PASS** (`dist/assets/index-P4iQM8SW.js` `306.61 kB`, gzip `88.43 kB`) | `655ms` | **PASS** |
| **Flutter Unit, Domain & Widget** (`test/`) | `flutter test --no-pub --no-version-check --reporter compact` | `74/74 PASS` (`1` skipped) | **`90/90 PASS`** (`0` fail, `1` skipped*) | `9s` | **PASS** (+16) |
| **Dart Static Analysis** | `dart analyze lib/ test/` | `0` errors, `0` warnings (32 infos) | **`0` errors, `0` warnings** (33 Flutter `3.50.1` deprecation infos) | `4.7s` | **PASS** |
| **Cross-Platform Live E2E (Phase 2 Core)** | `node .../scratch/phase2_scenarios_e2e.mjs` | `9/9 PASS` | **`9/9 PASS`** | `6.20s` | **PASS** |
| **Cross-Platform Live E2E (Auth/Guest)** | `node .../scratch/final_completion_auth_guest_e2e.mjs` | `4/4 PASS` | **`4/4 PASS`** | `1.68s` | **PASS** |
| **Android Debug APK Build** | `flutter build apk --debug --no-pub --no-version-check` | PASS (`200,261,767` bytes) | **PASS** (`200,261,767` bytes, Kotlin `MainActivity.kt` compiled cleanly) | `37.8s` | **PASS** |
| **Android 17 Emulator Smoke + Logcat** | `emulator-5554` (`sdk_gphone16k_x86_64`) | PASS | **PASS** (Cold launch `2118ms`, Guest `200`, Sync pull `200`, `GUEST (READ-ONLY)` + `Sign In` hero card, live CSV export `200`, `0` crashes/exceptions/RenderFlex errors) | — | **PASS** |
| **Physical Android Hardware QA** | *(No physical device attached)* | `NOT VERIFIED` | **`NOT VERIFIED`** | — | **PENDING** |
| **Total Automated Assertions/Cases** | **All Automated Suites Combined** | **119 PASS / 1 skipped** | **141 PASS / 0 FAIL / 1 skipped*** | — | **PASS** (+22) |

*\*The single skipped test in `flutter test` is `test/live_e2e_offline_restart_test.dart`, which is environment-gated on `LIVE_E2E_URL` (and IS actively executed against a live Fastify + SQLite server inside Scenario 5 of `phase2_scenarios_e2e.mjs`, which passed).*

---

## 2. Newly Added Remediation Test Coverage (+22 Tests)

### Backend (`backend/test/targeted_remediation.test.js` — 4 tests)
1. `SEC-01`: Logout immediately revokes access token (both by `refreshToken` and by `Bearer` header alone).
2. `SEC-01`: Password change immediately revokes all prior access tokens across concurrent sessions while new token succeeds.
3. `SEC-03`: `/auth/guest` returns `403 GUEST_DISABLED` in `NODE_ENV=production` and seeds `0` guest demo rows.
4. `SEC-04`: Rate limiter prunes expired entries back to `0` and throttles `/auth/refresh` and `/auth/change-password` with `429 RATE_LIMITED`.

### Web Admin (`web_admin/src/__tests__/targeted_remediation.test.tsx` — 2 tests)
1. `SEC-02`: Purges any legacy `smart_inventory_session_v1` entry from `sessionStorage` on mount and never restores credentials from Web Storage.
2. `SEC-02`: Keeps `accessToken` and `refreshToken` strictly in memory after login and writes zero tokens to Web Storage across login and logout.

### Flutter Mobile — Auth, Guest UI & Feature Parity (`test/remediation_auth_ui_parity_test.dart` — 10 tests)
1. `DEF-01`: Cold-start refresh restores session when access token is expired and refresh token is valid.
2. `DEF-01`: Expired refresh token (`401`) triggers safe logout and clears storage.
3. `DEF-01`: Invalid/revoked refresh token (`403`) triggers safe logout and clears storage.
4. `DEF-01`: Network unavailable during cold-start refresh preserves 7-day refresh token on disk, returns offline session, and prevents infinite refresh loops via cooldown.
5. `DEF-03`: Guest Dashboard renders `GUEST (READ-ONLY)` and `Sign In` (not `STAFF` or `Switch`).
6. `DEF-03`: Authenticated Dashboard retains role badge (`OWNER`) and `Switch` workspace CTA.
7. `DEF-04`: Manager/Owner can soft-archive and restore a product in `ProductDetailSheet` (queuing `PRODUCT_UPDATE`).
8. `DEF-04`: `CsvExportService` neutralizes formula injection, supports live server & offline export, and enforces `auditLogRead` RBAC.
9. `DEF-04`: `STAFF` role cannot soft-archive products in repository (RBAC preserved).
10. *(Plus helper assertions covering CSV sanitization & RBAC matrix across roles.)*

### Flutter Mobile — Offline Connectivity & Persisted Diagnostics (`test/remediation_offline_sync_test.dart` — 6 tests)
1. `DEF-02`: Offline-to-online transition auto-triggers sync and updates `SyncViewModel`.
2. `DEF-02`: Online-to-offline transition deduplicates signals and prevents dispatch while offline.
3. `DEF-02`: Application restart (`LocalFileInventoryRepository`) preserves pending sync items and persisted `503` `Retry-After` backoff diagnostics.
4. `DEF-02`: Retry after network recovery clears pure transport backoff on reconnect and dispatches immediately.
5. `DEF-02`: Duplicate synchronization prevention under rapid reconnect signals and concurrent cycles (1 exact HTTP dispatch).
6. `DEF-02`: Failed (`422`) synchronization persists diagnostics across cold restart and recovers cleanly after manual retry.

---

## 3. Regression Investigation Note

During full Flutter suite verification, `test/app_flows_and_theme_test.dart:82` initially failed because adding the **Archive Product** button inside `ProductDetailSheet` pushed `Unified Inventory Balances (Group A)` slightly below the default 600px test sheet fold (`initialChildSize: 0.78`). Adjusting `DraggableScrollableSheet.initialChildSize` to `0.85` resolved the layout cleanly and brought the full suite to **`90/90 PASS`**.
