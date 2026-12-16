# Smart Inventory — Defect-by-Defect Remediation Report

- **Date:** 2026-12-16
- **Scope:** All 10 findings from `docs/final_independent_acceptance/DEFECT_REGISTER.md` (4 Medium, 6 Low)

---

## MEDIUM Findings

### 1. `DEF-01` — Flutter Cold-Start Session Refresh
- **Original Finding:** On app startup, `AuthServiceImpl.getCurrentSession()` checked whether the 1-hour access token had expired and immediately called `signOut()`, wiping a valid 7-day refresh token from `FlutterSecureStorage` instead of refreshing.
- **Root Cause:** `getCurrentSession()` checked `session.isExpired` without inspecting `session.refreshToken` or attempting `POST /api/v1/auth/refresh`.
- **Files Inspected:** `lib/services/auth_service_impl.dart`, `lib/services/http_rest_api_service.dart`, `lib/viewmodels/auth_workspace_viewmodel.dart`.
- **Files Modified:** `lib/services/auth_service_impl.dart`, `lib/services/http_rest_api_service.dart`, `test/remediation_auth_ui_parity_test.dart`.
- **Fix Implemented:**
  - Added optional `requireAuth` parameter (default `true`) on `HttpRestApiService.postJson` so `/auth/refresh` never injects a stale `Authorization: Bearer` header.
  - Added single-flight `_inFlightRefresh` guard and a 5-second `_lastNetworkRefreshFailureAt` cooldown in `AuthServiceImpl` to prevent infinite refresh loops.
  - Updated `getCurrentSession()` to attempt `refreshSession()` when the access token is expired and a non-empty refresh token is stored:
    - On HTTP `200`, persists and returns the rotated session.
    - On HTTP `401`/`403` (`AuthorizationApiException`), calls `signOut()` safely and returns `null`.
    - On transport/network failure (`NetworkApiException` or transient error), preserves the stored 7-day refresh token and returns the offline session so offline-first workflows continue uninterrupted.
  - Zero credentials/tokens logged anywhere.
- **Tests Added (`test/remediation_auth_ui_parity_test.dart`):**
  1. Valid refresh token + expired access token -> successful session restoration on cold start.
  2. Expired refresh token (`401`) -> safe logout & storage cleared.
  3. Invalid/revoked refresh token (`403`) -> safe logout & storage cleared.
  4. Network unavailable during refresh -> preserves refresh token on disk, returns offline session, and avoids infinite retry loops via cooldown.
- **Test Results:** **4/4 PASS** (part of `90/90` Flutter suite).
- **Remaining Limitations:** If an offline user stays offline past the 7-day refresh token expiry, the server will reject refresh with `401` upon reconnect and prompt re-authentication (intended security behavior).
- **Final Status:** **FIXED**

---

### 2. `DEF-02` — Offline Connectivity Monitoring & Persisted Retry Diagnostics
- **Original Finding:** Mobile offline synchronization lacked a continuous Android `NetworkCallback` connectivity listener, and retry/backoff diagnostics (`attemptCount`, `lastErrorMessage`, `lastStatusCode`, `nextRetryAt`) existed only in RAM.
- **Root Cause:** `MainActivity.kt` only exposed an on-demand `MethodChannel` check (`isNetworkConnected`) without a streaming `EventChannel`; `SyncQueueItemSnapshot` did not serialize diagnostic/backoff fields to disk.
- **Files Inspected:** `android/app/src/main/kotlin/com/smartinventory/smart_inventory/MainActivity.kt`, `lib/services/device_features_service.dart`, `lib/core/domain/sync_queue_scheduler.dart`, `lib/data/repositories/local_file_inventory_repository.dart`, `lib/data/repositories/local_state_serializer.dart`, `lib/services/offline_sync_engine.dart`, `lib/main.dart`, `lib/viewmodels/sync_viewmodel.dart`.
- **Files Modified:** `android/app/src/main/kotlin/com/smartinventory/smart_inventory/MainActivity.kt`, `lib/services/device_features_service.dart`, `lib/core/domain/sync_queue_scheduler.dart`, `lib/services/offline_sync_engine.dart`, `lib/main.dart`, `lib/viewmodels/sync_viewmodel.dart`, `test/remediation_offline_sync_test.dart`.
- **Fix Implemented:**
  - Added Android `EventChannel("com.smartinventory/connectivity_events")` in `MainActivity.kt` registering `ConnectivityManager.registerDefaultNetworkCallback(...)` (API 24+), deduplicating emissions on the main looper, checking active sink lifecycle, and cleanly unregistering in `onCancel` and `onDestroy` (**zero `pubspec.yaml` changes**).
  - Exposed `DeviceFeaturesService.nativeConnectivityStream` (degrading gracefully in headless/unit tests) and bound it into `ConnectivityServiceImpl` in `lib/main.dart` with deduplication.
  - Added `_autoSyncQueued` + single-worker `_mutex` duplicate-sync prevention, live connectivity checks inside the dispatch loop, and `_onNetworkReconnected()` to release pure transport-error (`lastStatusCode == null`) backoff windows upon offline-to-online recovery while preserving HTTP `429`/`5xx` server backoffs.
  - Persisted `attemptCount`, `lastErrorMessage`, `lastStatusCode`, and `nextRetryAt` directly inside `SyncQueueItemSnapshot` (automatically serialized to disk by `LocalFileInventoryRepository`) with `hydrateDiagnosticsFromRepository()` called on startup/refresh.
  - Subscribed `SyncViewModel` to `connectivityChanges` (cancelled in `dispose()`).
- **Tests Added (`test/remediation_offline_sync_test.dart`):**
  1. Offline-to-online transition auto-triggers sync and updates `SyncViewModel`.
  2. Online-to-offline transition deduplicates signals and prevents dispatch while offline.
  3. Application cold restart via `LocalFileInventoryRepository` preserves pending items and persisted `503` `Retry-After` diagnostics, enforcing backoff before `nextRetryAt` and clearing diagnostics on acknowledgment.
  4. Retry after network recovery clears pure transport backoff on reconnect and dispatches immediately.
  5. Duplicate synchronization prevention under rapid reconnect signals and concurrent `runSyncCycle()` calls (exactly 1 HTTP dispatch).
  6. Failed synchronization recovery persists `422` diagnostics across cold restart and recovers cleanly upon explicit user retry.
- **Test Results:** **6/6 PASS** (plus Android Debug APK compiled cleanly in `37.8s` and ran cleanly on Android 17 emulator).
- **Remaining Limitations:** Real hardware Wi-Fi/cellular radio handoff remains unverified on a physical Android device (verified on Android 17 emulator and via deterministic stream tests).
- **Final Status:** **FIXED**

---

### 3. `SEC-01` — JWT Access Token Revocation
- **Original Finding:** Stateless HMAC-SHA256 JWT access tokens (`3600s` TTL) remained accepted after logout or password change until expiry.
- **Root Cause:** `issueTokenPair` signed access tokens without binding them to a revocable session record, and `authenticateRequest` never validated whether the session had been revoked in SQLite.
- **Files Inspected:** `backend/src/db/schema.js` (read-only), `backend/src/routes/authRoutes.js`, `backend/src/security/rbac.js`, `backend/src/security/auth.js`.
- **Files Modified:** `backend/src/routes/authRoutes.js`, `backend/src/security/rbac.js`, `backend/test/targeted_remediation.test.js`.
- **Fix Implemented:**
  - Bound every issued access token via a `sid` claim referencing the **existing** `refresh_tokens.id` column in SQLite (**zero modifications to `backend/src/db/schema.js`**).
  - Updated `authenticateRequest` in `backend/src/security/rbac.js` to verify `SELECT id, revoked_at, expires_at FROM refresh_tokens WHERE id = ? AND user_id = ?` on every authenticated request, rejecting revoked/expired/missing sessions immediately with `401 TOKEN_REVOKED`.
  - Updated `/auth/logout` to revoke by `refreshToken` body AND/OR the caller's `Bearer` access token `sid`.
  - `/auth/change-password` revokes all prior `refresh_tokens` rows for the user (immediately invalidating all prior access tokens across all devices/sessions) and issues a freshly bound session.
  - `/auth/refresh` revokes the rotated `refresh_tokens` row immediately, invalidating the old access token too.
  - Database-backed in SQLite -> survives server restarts.
- **Tests Added (`backend/test/targeted_remediation.test.js`):**
  1. Logout immediately revokes access token (both by `refreshToken` and by `Bearer` header alone).
  2. Password change immediately revokes all prior access tokens across multiple concurrent sessions while newly issued token succeeds.
- **Test Results:** **2/2 PASS** (part of `21/21` Backend suite).
- **Remaining Limitations:** Adds one indexed primary-key SQLite lookup per authenticated API request (negligible overhead on local/single-node SQLite; future multi-region Architecture A scaling can layer Redis/short-TTL tokens under Gate 5).
- **Final Status:** **FIXED**

---

### 4. `SEC-02` — Web Admin Token Storage
- **Original Finding:** React Web Admin persisted full JWT access and refresh tokens in browser `window.sessionStorage` (`smart_inventory_session_v1`), readable by any JavaScript running in the origin if an XSS vulnerability occurred.
- **Root Cause:** `web_admin/src/App.tsx` read/wrote the entire `AuthSession` object to `sessionStorage` to preserve sessions across page reloads.
- **Files Inspected:** `web_admin/src/App.tsx`, `web_admin/src/api/client.ts`, `backend/src/app.js`, `backend/src/routes/authRoutes.js`, `backend/src/config/env.js`.
- **Files Modified:** `web_admin/src/App.tsx`, `web_admin/src/__tests__/targeted_remediation.test.tsx`.
- **Fix Implemented:**
  - Removed all `sessionStorage.setItem` / `sessionStorage.getItem` credential persistence from `web_admin/src/App.tsx`.
  - Access and refresh tokens now reside strictly in React/JS memory and are cleared immediately from both React state and `apiClient` on logout.
  - Added startup and logout cleanup purging any pre-existing legacy `smart_inventory_session_v1` key from `sessionStorage` / `localStorage`.
  - Did **not** introduce an insecure workaround or unilaterally alter backend CORS/cookie architecture outside Gate 5 and Architecture A.
- **Tests Added (`web_admin/src/__tests__/targeted_remediation.test.tsx`):**
  1. Purges any legacy `smart_inventory_session_v1` entry on mount and never restores credentials from Web Storage.
  2. Keeps `accessToken` and `refreshToken` strictly in memory after login and writes zero tokens to Web Storage during login and logout.
- **Test Results:** **2/2 PASS** (part of `17/17` Web Admin suite; `tsc --noEmit` 0 errors; Vite build PASS).
- **Remaining Limitations:**
  - Tokens still exist in JavaScript memory during an active tab session (eliminates Web Storage exfiltration & reload persistence, but full XSS immunity for refresh credentials requires `HttpOnly; Secure; SameSite=Strict` cookies + CSRF protection + explicit `credentials: true` CORS).
  - Full page reload (`F5`) in Web Admin now requires signing in again until HttpOnly cookie refresh is implemented under Owner Gate 5 and Future Architecture A (Independent Admin Backend).
- **Final Status:** **PARTIALLY FIXED**

---

## LOW Findings

### 5. `SEC-03` — Guest Route Production Hardening
- **Original Finding:** `POST /api/v1/auth/guest` remained unconditionally active and auto-seeded demo data in `NODE_ENV=production`.
- **Root Cause:** No `enableGuestDemo` configuration guard existed on `/auth/guest`.
- **Files Inspected:** `backend/src/config/env.js`, `backend/src/routes/authRoutes.js`, `backend/src/db/seed.js`.
- **Files Modified:** `backend/src/config/env.js`, `backend/src/routes/authRoutes.js`, `backend/test/targeted_remediation.test.js`.
- **Fix Implemented:** Added `enableGuestDemo` to `loadEnvConfig()` (defaults `false` when `NODE_ENV === 'production'`, `true` in dev/test; explicit `ENABLE_GUEST_DEMO=true` required to opt in). `/auth/guest` rejects with `403 GUEST_DISABLED` **before** `ensureGuestDemoSeeded(db)` executes when disabled.
- **Tests Added:** `SEC-03: /auth/guest is disabled in production and does not auto-seed guest demo data` in `backend/test/targeted_remediation.test.js`.
- **Test Results:** **PASS** (verified `403 GUEST_DISABLED` and `0` rows seeded in `workspaces` for `ws_guest_demo`).
- **Remaining Limitations:** None within current scope.
- **Final Status:** **FIXED**

---

### 6. `SEC-04` — Authentication Rate Limiting and Memory Management
- **Original Finding:** `loginAttempts` used an unpruned in-memory `Map`, and `/auth/refresh` and `/auth/change-password` lacked rate limiting.
- **Root Cause:** `checkLoginRateLimit` never evicted expired entries or capped map cardinality, and only `/auth/login` and `/auth/register` invoked it.
- **Files Inspected:** `backend/src/security/rbac.js`, `backend/src/routes/authRoutes.js`.
- **Files Modified:** `backend/src/security/rbac.js`, `backend/src/routes/authRoutes.js`, `backend/test/targeted_remediation.test.js`.
- **Fix Implemented:**
  - Updated `checkLoginRateLimit` to store per-bucket `windowMs`, automatically prune expired buckets (`pruneLoginRateLimits`), and enforce a `10,000`-entry cap with oldest-bucket eviction.
  - Applied throttling to `/auth/refresh` (`30` req/min per IP/client) and `/auth/change-password` (`10` req/min per user+IP) while preserving legitimate usage.
- **Tests Added:** `SEC-04: rate limiter prunes expired entries and throttles /auth/refresh and /auth/change-password` in `backend/test/targeted_remediation.test.js`.
- **Test Results:** **PASS** (verified pruning back to `0` after window expiry and `429 RATE_LIMITED` enforcement on both endpoints).
- **Remaining Limitations:** Single-process in-memory limiter (no external Redis added per mission boundary); multi-instance horizontal scaling in production (Gate 5) should adopt shared store rate limiting at the reverse proxy or Redis layer.
- **Final Status:** **FIXED**

---

### 7. `SEC-05` — LAN HTTP Documentation
- **Original Finding:** Documentation did not explain Android's `network_security_config.xml` cleartext HTTP restrictions or how **Configure Server URL** behaves on physical Android devices over LAN.
- **Root Cause:** `DEMONSTRATION_GUIDE.md` only mentioned the default emulator URL without explaining Android cleartext enforcement.
- **Files Inspected:** `android/app/src/main/res/xml/network_security_config.xml`, `docs/final_project_completion/DEMONSTRATION_GUIDE.md`, `docs/final_project_completion/MOBILE_COMPLETION_REPORT.md`, `lib/viewmodels/sync_viewmodel.dart`.
- **Files Modified:** `docs/final_project_completion/DEMONSTRATION_GUIDE.md`, `docs/final_project_completion/MOBILE_COMPLETION_REPORT.md`.
- **Fix Implemented:** Preserved strict `network_security_config.xml` unchanged (`cleartextTrafficPermitted="false"` globally; allowed strictly for `10.0.2.2`, `localhost`, `127.0.0.1`) and added an explicit **Android Network Security & Supported Server URLs** table documenting emulator default, USB `adb reverse tcp:4000 tcp:4000`, LAN cleartext rejection, and HTTPS expectations.
- **Tests Added:** Verified `network_security_config.xml` remains unchanged and matches documentation verbatim.
- **Test Results:** **PASS** (verified against actual XML config).
- **Remaining Limitations:** Physical device HTTPS verification depends on TLS infrastructure provisioning under Owner Gate 5.
- **Final Status:** **FIXED**

---

### 8. `DEF-03` — Guest Dashboard Badge
- **Original Finding:** Mobile `DashboardView` hero card displayed `STAFF` and `Switch` during Guest Mode instead of `GUEST (READ-ONLY)` and `Sign In`.
- **Root Cause:** `DashboardView` unconditionally rendered `authVm.effectiveRole.label` and a `Switch` button without branching on `authVm.isGuestSession`.
- **Files Inspected:** `lib/features/dashboard/dashboard_view.dart`, `lib/features/shell/app_shell_view.dart`, `lib/viewmodels/auth_workspace_viewmodel.dart`.
- **Files Modified:** `lib/features/dashboard/dashboard_view.dart`, `test/remediation_auth_ui_parity_test.dart`.
- **Fix Implemented:** Branched hero card badge and CTA on `authVm.isGuestSession`: Guest sessions show `GUEST (READ-ONLY)` (`StatusChipType.warning`) and a `Sign In` button invoking `authVm.signOut()`; authenticated users retain their role badge and `Switch` workspace selector. Server-side guest read-only enforcement remains untouched.
- **Tests Added (`test/remediation_auth_ui_parity_test.dart`):**
  1. Guest session shows `GUEST (READ-ONLY)` and `Sign In` (asserts `STAFF` and `Switch` are absent).
  2. Authenticated session retains role badge (`OWNER`) and `Switch` workspace button.
- **Test Results:** **2/2 PASS** + live verified on Android 17 emulator (`emulator-5554`).
- **Remaining Limitations:** None.
- **Final Status:** **FIXED**

---

### 9. `DEF-04` — Mobile Feature Parity (Product Soft-Archiving & CSV Export)
- **Original Finding:** Product soft-archiving and CSV export were implemented in Backend and Web Admin, but absent from Flutter Mobile UI.
- **Root Cause:** Mobile UI had `Product.isArchived` and backend `PATCH /products/:id` / `GET /reports/export` support, but no UI controls or CSV export service were wired.
- **Files Inspected:** `backend/src/routes/inventoryRoutes.js`, `backend/src/routes/reportRoutes.js`, `lib/data/repositories/in_memory_inventory_repository.dart`, `lib/viewmodels/inventory_viewmodel.dart`, `lib/features/inventory/inventory_view.dart`, `lib/features/inventory/product_detail_sheet.dart`, `lib/features/dashboard/dashboard_view.dart`, `lib/services/http_rest_api_service.dart`.
- **Files Modified:** `lib/viewmodels/inventory_viewmodel.dart`, `lib/features/inventory/inventory_view.dart`, `lib/features/inventory/product_detail_sheet.dart`, `lib/features/dashboard/dashboard_view.dart`, `lib/services/http_rest_api_service.dart`, `lib/services/csv_export_service.dart` (new), `test/remediation_auth_ui_parity_test.dart`.
- **Fix Implemented:**
  - **Product Soft-Archive / Restore:** Added Manager+ (`OWNER`/`ADMIN`/`MANAGER`) **Archive Product / Restore Product** action with confirmation dialog in `ProductDetailSheet`, syncing via `PRODUCT_UPDATE` (`status: 'ARCHIVED'|'ACTIVE'`, soft-archive only per `OPEN-PC-06`), plus **Archived** filter chip and badge in `InventoryView`. Hidden for Staff/Guests and blocked in repository RBAC.
  - **CSV Export:** Created `CsvExportService` + `HttpRestApiService.downloadCsv(...)` wired into `DashboardView` Quick Actions (**Export CSV**). Fetches live CSV from `GET /api/v1/reports/export?type=balances|transactions|audit` when online (falling back cleanly to sanitized offline snapshot), applies spreadsheet formula-injection neutralization (`=`, `+`, `-`, `@`, `\t`, `\r`), saves locally to app documents `/exports/`, and shows preview + clipboard copy. Enforces `auditLogRead` RBAC (`OWNER`/`ADMIN` only for Audit Log CSV; hidden for Staff/Manager/Guest).
- **Tests Added (`test/remediation_auth_ui_parity_test.dart`):**
  1. Manager/Owner can soft-archive and restore a product in `ProductDetailSheet` and queue `PRODUCT_UPDATE`.
  2. `CsvExportService` neutralizes formula injection, supports live server & offline export, and enforces `auditLogRead` RBAC.
  3. `STAFF` role cannot soft-archive products in repository (RBAC preserved).
- **Test Results:** **3/3 PASS** + live verified on Android 17 emulator (`GET /api/v1/reports/export?type=balances -> 200`, `4` rows saved to device storage; Audit CSV properly hidden in Guest Mode).
- **Remaining Limitations:** Mobile saves exported CSV files to app storage and supports clipboard copy without adding third-party `share_plus` plugins (preserving frozen `pubspec.yaml`).
- **Final Status:** **FIXED**

---

### 10. `DEF-05` — Completion Documentation Contradictions
- **Original Finding:** Prior reports in `docs/final_project_completion/` contained two contradictory claims (misattributing the skipped Flutter test to Drift and mislabeling Flutter `3.50.1 • channel stable` as `master`) and one imprecise claim (implying `pubspec.yaml` lacked pre-existing Drift declarations).
- **Root Cause:** Completion reports were summarized without cross-checking `flutter --version`, the skipped test filename (`test/live_e2e_offline_restart_test.dart`), and `hold-baseline-20261216`'s `pubspec.yaml`.
- **Files Inspected:** All 15 files in `docs/final_project_completion/`, `pubspec.yaml`, `test/live_e2e_offline_restart_test.dart`.
- **Files Modified:** `docs/final_project_completion/TEST_RESULTS.md`, `BUILD_RESULTS.md`, `MOBILE_COMPLETION_REPORT.md`, `FINAL_PROJECT_AUDIT.md`, `FINAL_ACCEPTANCE_REPORT.md`, `REMAINING_BLOCKERS.md`, `DEMONSTRATION_GUIDE.md`.
- **Fix Implemented:** Corrected all three inaccuracies across all 7 affected reports, explicitly distinguished Implemented / Tested / Partially Verified / Blocked by Governance / Not Physically Verified, aligned production status honestly to `NOT READY (BLOCKED BY GOVERNANCE & PHYSICAL QA)`, and documented Future Architecture A as a preserved non-implemented decision.
- **Tests Added:** Verified via regex search (`studio_grep`) that zero contradictory strings remain in `docs/final_project_completion/`.
- **Test Results:** **PASS** (`0` remaining contradictory matches).
- **Remaining Limitations:** None.
- **Final Status:** **FIXED**
