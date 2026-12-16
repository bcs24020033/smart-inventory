# Smart Inventory — Mobile & Web Admin UI/UX Audit Report

**Audit Date/Time:** `2026-12-16 12:14–12:25 +08:00`  
**Git HEAD:** `74ed22bd697e4a723507c10784daeb5af4b47a3b` (`74ed22b`)  

---

## 1. React Web Admin Audit (`web_admin/`)

### Build & Code Quality
- **TypeScript Strict Check:** `.\node_modules\.bin\tsc.cmd --noEmit` → **0 errors**.
- **Unit & Integration Tests:** `npm.cmd test` (Vitest, 4 test suites) → **15/15 PASS** (`1.85s`).
- **Production Bundle:** `npm.cmd run build` (Vite) → **PASS** (`861ms`, `dist/assets/index-CKJPx1PR.js` `307.00 kB`, gzip `88.62 kB`).

### Functional & UI/UX Review
| Surface / Feature | Status | Independent Verification Notes |
| --- | --- | --- |
| **Auth Screen (Login / Register / Continue as Guest)** | **PASS** | Tabbed Login & Create Account modes plus clear **Continue as Guest (Demo Mode)** action; displays structured API errors (`409 EMAIL_EXISTS`, invalid credentials, rate-limit feedback). |
| **Theme & Liquid Glass Design System** | **PASS** | Light & Dark mode themes supported with translucent frosted cards, crisp contrast, responsive grid layouts, and clear status badges. |
| **Guest Read-Only Mode & Sign-In Prompt** | **PASS** | Guest session displays read-only demo banner (`Demo Logistics Sandbox`), hides/disables mutating controls, hides Change Password modal trigger, and provides direct exit to Sign In / Register. |
| **Dashboard & Reports (`DashboardPage.tsx`)** | **PASS** | Renders KPI cards, low-stock alerts, movement summaries, valuation metrics, and CSV report export download. |
| **Inventory & Operations (`InventoryOperationsPage.tsx`)** | **PASS** | Full product search/create/edit/soft-archive, location management, and stock ledger operations (`STOCK_IN`, `STOCK_OUT`, `ADJUSTMENT`, `TRANSFER`). |
| **Admin Governance (`AdminGovernancePage.tsx`)** | **PASS** | Workspace switcher, member invitations, role management, Change Password modal, and filterable Audit Logs view. |
| **Session Storage Security (`App.tsx`)** | **MEDIUM (`SEC-02`)** | Session tokens stored in `sessionStorage` (`smart_inventory_session_v1`); acceptable for local demo, should move to `HttpOnly` cookie + in-memory access token for production. |

---

## 2. Flutter Mobile Application Audit (`lib/`)

### Static Analysis, Tests & Build
- **Static Analysis:** `dart analyze lib/ test/` → **0 errors, 0 warnings**, `32` info notices (deprecation notices under **Flutter `3.50.1` • channel `stable`**, `Dart 3.14.0 (stable)`, regarding `package:flutter/material.dart` post-`v3.47.0-0.0.pre`).
- **Automated Tests:** `flutter test --no-pub --no-version-check --reporter expanded` → **74/74 PASS**, **1 SKIPPED** (`test/live_e2e_offline_restart_test.dart`, env-gated on `LIVE_E2E_URL`, executed during Cross-Platform E2E Scenario 5).
- **Android Debug APK:** `flutter build apk --debug --no-pub --no-version-check` → **PASS** (`4.6s`, `build/app/outputs/flutter-apk/app-debug.apk`, `200,261,767` bytes).
- **Android Release APK/AAB:** **BLOCKED (Gate 5)** — `android/app/build.gradle.kts` binds release signing to `debug`.

### Live Android 17 Emulator Verification (`emulator-5554`, API 37)
Installed and executed the freshly built Debug APK against an ephemeral local Fastify backend (`10.0.2.2:4000`):
- **Login Screen:** Verified Light & Dark Liquid Glass styling, Email/Password sign-in, Create Account tab, **Continue as Guest (Demo Mode)** button, and Configure Server URL option.
- **Live Guest Flow:** Tapped **Continue as Guest** → Backend logged `POST /api/v1/auth/guest` `200` (`7.43ms`) followed by `GET /api/v1/sync/pull` `200` (`2.32ms`).
- **Dashboard & Navigation:** App shell loaded `Demo Logistics Sandbox` cleanly with `GUEST (READ-ONLY)` indicator in AppBar and responsive bottom navigation (Dashboard, Inventory, Operations, Sync, Admin) in both Light and Dark modes.
- **Guest Restrictions Verified Live:** Admin screen hid Change Password, displayed read-only state, and disabled Archive/mutating controls.
- **Runtime Stability:** `INDEPENDENT_AUDIT_LOGCAT_ERRORS=0` (zero Flutter exceptions, crashes, or ANRs).

### Independently Discovered Mobile UI/UX & Parity Findings
1. **`DEF-01` (MEDIUM — Auth UX):** Cold-starting the app after the 1-hour access token expires silently logs the user out instead of automatically refreshing with the valid 7-day refresh token (`lib/services/auth_service_impl.dart:99-102`).
2. **`DEF-02` (MEDIUM — Sync UX):** Sync queue relies on manual **Sync Now** / **Check Network** triggers rather than continuous OS `NetworkCallback` detection, and retry backoff diagnostics reset on cold restart.
3. **`DEF-03` (LOW — Guest UI Consistency):** In `lib/features/dashboard/dashboard_view.dart:78-112`, the Guest Mode workspace hero card displays the `STAFF` role chip and a `Switch` button instead of `GUEST (READ-ONLY)` and `Sign In`. (Tapping `Switch` only opens `WorkspaceSelectorView` listing `Demo Logistics Sandbox`, so there is **no security bypass**, only a visual inconsistency against `AppShellView`'s AppBar.)
4. **`DEF-04` (LOW — Cross-Platform Feature Parity):** Product soft-archiving (`status: 'ARCHIVED'`) and CSV report export (`GET /api/v1/reports/export`) are available in Backend + Web Admin, but not exposed in Flutter Mobile UI.
5. **`SEC-05` (LOW — Operational UX):** Android `network_security_config.xml` blocks cleartext HTTP to arbitrary LAN IPs (`192.168.x.x`), meaning physical-device local demos using Mobile's **Configure Server URL** require HTTPS or `adb reverse tcp:4000 tcp:4000` (not documented in `DEMONSTRATION_GUIDE.md`).

---

## 3. Physical Android Hardware QA Status

> **PHYSICAL ANDROID HARDWARE QA: `NOT VERIFIED`**

Only `emulator-5554` (`sdk_gphone16k_x86_64`, Android 17 / API 37) was connected during this independent audit. The following hardware-dependent behaviors remain unverified on a real handset:
- Real camera autofocus, low-light barcode/QR scanning via `mobile_scanner` / ML Kit
- Real GPS / Fused Location Provider lock & permission prompts
- Physical Wi-Fi / cellular network loss and recovery transitions
- Hardware-backed Android Keystore persistence across reboots for `flutter_secure_storage`
- Real-device frame pacing, thermal behavior, and Glass blur rendering performance
