# Smart Inventory — Independent Defect & Security Findings Register

**Audit Date/Time:** `2026-12-16 12:14–12:25 +08:00`  
**Git HEAD:** `74ed22bd697e4a723507c10784daeb5af4b47a3b` (`74ed22b`)  
**Policy:** Strictly read-only audit — **none** of these findings were modified or patched during this audit.

---

## 1. Severity Breakdown

| Severity | Count | IDs |
| --- | --- | --- |
| **CRITICAL** | **0** | — |
| **HIGH** | **0** | — |
| **MEDIUM** | **4** | `DEF-01`, `DEF-02`, `SEC-01`, `SEC-02` |
| **LOW** | **6** | `SEC-03`, `SEC-04`, `SEC-05`, `DEF-03`, `DEF-04`, `DEF-05` |
| **INFORMATIONAL** | **2** | `INFO-01`, `INFO-02` |
| **TOTAL** | **12** | — |

---

## 2. Detailed Defect & Findings Register

### MEDIUM Findings

#### `DEF-01` — Mobile Cold-Start Wipes Valid Refresh Token When Access Token Is Expired
- **Severity:** `MEDIUM` | **Domain:** Authentication / Flutter Mobile
- **Location:** `lib/services/auth_service_impl.dart:99-102`
- **Evidence:** On app startup, `getCurrentSession()` checks whether the 1-hour access token has expired and immediately calls `await signOut()`, clearing the valid 7-day `refreshToken` from `FlutterSecureStorage` instead of attempting `refreshSession()` first.
- **Impact:** Users who reopen the Flutter app more than 1 hour after login are unexpectedly forced to log in again despite holding a valid 7-day refresh token.
- **Recommended Fix:** In `getCurrentSession()`, if the access token is expired and a non-empty `refreshToken` exists, attempt `refreshSession()` first and call `signOut()` only if refresh fails with `401`/`403` (preserving session offline if network is unavailable).

#### `DEF-02` — Mobile Offline Sync Lacks Continuous OS Connectivity Listener & Persists Retry Backoff Only in RAM
- **Severity:** `MEDIUM` | **Domain:** Offline Sync / Flutter Mobile
- **Locations:** `lib/main.dart`, `lib/services/connectivity_service_impl.dart`, `lib/services/offline_sync_engine.dart:71,237-246`
- **Evidence:** (a) `ConnectivityServiceImpl` does not attach to Android's `ConnectivityManager.NetworkCallback` (or `connectivity_plus`), so `onConnectivityChanged` only fires on manual `setOnline()` / `Check Network` invocation; (b) `_diagnostics` (`attemptCount`, `lastErrorMessage`, `lastStatusCode`, `nextRetryAt`) is stored exclusively in an in-memory map and resets on app cold restart.
- **Impact:** Outbox items do not automatically flush when a device physically regains Wi-Fi/cellular signal without user interaction, and retry/error diagnostics are lost across restarts (queued payloads themselves ARE preserved on disk).
- **Recommended Fix:** Integrate a live platform network observer + health probe into `ConnectivityServiceImpl`, and persist outbox retry/backoff diagnostics inside `LocalFileInventoryRepository` (and future Drift tables).

#### `SEC-01` — Stateless Access Tokens Remain Accepted Until 1h Expiry After Logout or Password Change
- **Severity:** `MEDIUM` | **Domain:** Security / Backend Auth
- **Locations:** `backend/src/routes/authRoutes.js`, `backend/src/security/rbac.js`
- **Evidence:** Logout and password change revoke refresh tokens in `refresh_tokens`, but HMAC-SHA256 JWT access tokens (`3600s` TTL) contain no `token_version` or `jti` revocation check. (Disabled users and removed workspace memberships ARE blocked immediately via live DB lookup.)
- **Impact:** A compromised access token remains valid for up to 1 hour even after the user logs out or changes their password.
- **Recommended Fix:** Add `token_version` to `users` (incremented on password change / global logout) and validate it inside `authenticateRequest`, or enforce a `jti` denylist and shorten access token TTL.

#### `SEC-02` — Web Admin Stores JWT Access & Refresh Tokens in Browser `sessionStorage`
- **Severity:** `MEDIUM` | **Domain:** Security / React Web Admin
- **Location:** `web_admin/src/App.tsx:33-46,115`
- **Evidence:** Full session object (`smart_inventory_session_v1`, including access and refresh tokens) is persisted in `window.sessionStorage`.
- **Impact:** Tokens are readable by JavaScript if any XSS vulnerability is ever introduced in the web app or a dependency.
- **Recommended Fix:** For production deployment, move refresh tokens into `HttpOnly; Secure; SameSite=Strict` cookies and keep short-lived access tokens in memory only, paired with strict CSP headers.

---

### LOW Findings

#### `SEC-03` — Guest Demo Endpoint Remains Active & Auto-Seeds in `NODE_ENV=production`
- **Severity:** `LOW` | **Domain:** Security / Backend
- **Location:** `backend/src/routes/authRoutes.js:183`
- **Evidence:** `POST /api/v1/auth/guest` unconditionally calls `ensureGuestDemoSeeded(db)` without checking `NODE_ENV` or an `ENABLE_GUEST_DEMO` feature flag.
- **Impact:** In production, an unauthenticated request to `/api/v1/auth/guest` will seed and expose the demo workspace even when startup demo seeding is disabled.
- **Recommended Fix:** Gate `/api/v1/auth/guest` behind an explicit `ENABLE_GUEST_DEMO` env flag defaulting to `false` in production.

#### `SEC-04` — Unbounded In-Memory `loginAttempts` Map & Unthrottled Refresh/Password-Change Endpoints
- **Severity:** `LOW` | **Domain:** Security / Backend Availability
- **Locations:** `backend/src/security/rbac.js:76-86`, `backend/src/routes/authRoutes.js`
- **Evidence:** Expired keys in the in-memory `loginAttempts` `Map` are never pruned, and `/auth/change-password` and `/auth/refresh` lack rate limiting.
- **Impact:** Minor memory growth over long server uptime under high distinct-key brute-force traffic; lack of throttling on password-change attempts.
- **Recommended Fix:** Periodically prune expired entries (or adopt Redis-backed `@fastify/rate-limit`) and add rate limiting to `/auth/change-password` and `/auth/refresh`.

#### `SEC-05` — Undocumented Cleartext HTTP Restriction for Mobile Custom Server URL on Physical Devices
- **Severity:** `LOW` | **Domain:** Security / Mobile Operations
- **Locations:** `android/app/src/main/res/xml/network_security_config.xml`, `docs/final_project_completion/DEMONSTRATION_GUIDE.md`
- **Evidence:** Android correctly restricts cleartext HTTP to `10.0.2.2`, `localhost`, and `127.0.0.1`, but `DEMONSTRATION_GUIDE.md` does not warn that LAN HTTP URLs (e.g. `http://192.168.x.x:4000`) entered in Mobile's **Configure Server URL** will be rejected by Android on physical phones.
- **Impact:** Operational confusion during physical-device local demos if HTTPS or `adb reverse` is not used.
- **Recommended Fix:** Retain strict `network_security_config.xml` and update demonstration docs to specify `adb reverse tcp:4000 tcp:4000` or HTTPS for physical devices.

#### `DEF-03` — Mobile Guest Dashboard Hero Card Displays `STAFF` Badge and `Switch` Button
- **Severity:** `LOW` | **Domain:** UI/UX Consistency / Flutter Mobile
- **Location:** `lib/features/dashboard/dashboard_view.dart:78-112`
- **Evidence:** While `AppShellView`'s AppBar correctly shows `GUEST (READ-ONLY)` and `Sign In`, `DashboardView`'s workspace hero card still renders `STAFF` and `Switch` in Guest Mode. (Tapping `Switch` opens `WorkspaceSelectorView` with only `Demo Logistics Sandbox`; no privilege escalation occurs.)
- **Impact:** Minor visual inconsistency for Guest users on the mobile Dashboard tab.
- **Recommended Fix:** Pass/read `isGuest` in `DashboardView` to render `GUEST (READ-ONLY)` badge and replace `Switch` with `Sign In` matching `AppShellView`.

#### `DEF-04` — Cross-Platform Feature Parity Gaps (CSV Export & Product Soft-Archive Missing in Flutter UI)
- **Severity:** `LOW` | **Domain:** Functional Parity / Flutter Mobile
- **Locations:** `lib/features/inventory/`, `lib/features/dashboard/` vs. `web_admin/src/pages/`
- **Evidence:** Backend and React Web Admin expose CSV report export (`GET /api/v1/reports/export`) and product soft-archiving (`PATCH /api/v1/products/:id` with `status: 'ARCHIVED'`), whereas Flutter Mobile UI does not expose either control.
- **Impact:** Mobile managers/admins must switch to Web Admin to soft-archive a product or export CSV reports.
- **Recommended Fix:** Add mobile Archive action (for `OWNER`/`ADMIN`/`MANAGER`, disabled for Guests) and optional CSV share/export trigger if required in mobile scope.

#### `DEF-05` — Factual Inaccuracies in Prior `docs/final_project_completion/` Reports
- **Severity:** `LOW` | **Domain:** Documentation Accuracy
- **Locations:** `docs/final_project_completion/TEST_RESULTS.md`, `BUILD_RESULTS.md`, `MOBILE_COMPLETION_REPORT.md`, `FINAL_PROJECT_AUDIT.md`, `FINAL_ACCEPTANCE_REPORT.md`, `REMAINING_BLOCKERS.md`
- **Evidence:** (1) Misattributed skipped test `test/live_e2e_offline_restart_test.dart` as a `"governance-gated F2.2 Drift test"`; (2) Mislabeled `Flutter 3.50.1 • channel stable` as `"Flutter SDK (master)"`; (3) Implied `drift`/`build_runner` were absent from `pubspec.yaml` when they have been declared since the `16a735d` hold baseline (with 0 Drift code/generated files).
- **Impact:** Misleads technical reviewers relying solely on prior completion reports without independent verification.
- **Recommended Fix:** Rely on `docs/final_independent_acceptance/` as the authoritative acceptance record or issue a post-audit errata commit if desired by the owner.

---

### INFORMATIONAL Notes

#### `INFO-01` — Local Dev Default Secret & Demo Password Constants
- **Locations:** `backend/src/config/env.js`, `backend/src/db/seed.js`
- **Detail:** `DEFAULT_DEV_JWT_SECRET` and `DEMO_PASSWORD` exist for zero-config local execution. Production fail-fast guards reject default/weak secrets and disable startup seeding when `NODE_ENV=production`.

#### `INFO-02` — Pre-Existing Foundation Drift Dependencies in `pubspec.yaml`
- **Location:** `pubspec.yaml`
- **Detail:** `drift: ^2.24.0`, `sqlite3_flutter_libs: ^0.5.28`, `drift_dev: ^2.24.0`, and `build_runner: ^2.4.15` have been unchanged since `hold-baseline-20261216` (`SHA-256: 2D1A4CD8...`); `0` `.g.dart`/`.drift` files exist and `database_service.dart` remains a stub.
