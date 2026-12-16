# 08 — Final Technical Presentation & Local Startup Guide

- **Date:** 2026-12-15
- **Phase:** Phase I — Final Demonstration Preparation
- **Offline/Local Guarantee:** Runs 100% locally on `127.0.0.1` (Node.js + SQLite + Vite + Flutter) with **zero dependency on external cloud services**.

---

## 1. Prerequisites

- **Node.js:** v22+ (built-in `node:sqlite` support; verified on Node.js v26.13.0) + `npm`
- **Flutter SDK & Dart:** Installed and available on `PATH` (`flutter --version`)
- **Android Studio / ADB (Optional for Android Demo):** Connected Android device or emulator (or run Flutter on Windows/Chrome for live workstation demo)
- **Windows PowerShell Note:** Use `npm.cmd` and `.\node_modules\.bin\tsc.cmd` if PowerShell script execution policy is restricted.

---

## 2. Local Environment Configuration (Zero Secrets Exposed)

### Backend (`backend/`)
Start in local development/demo mode (auto-seeds local demo workspaces `ws_apex` ACTIVE and `ws_legacy` ARCHIVED when `NODE_ENV` is not `production`):

```powershell
# Terminal 1 — Backend API (http://127.0.0.1:4000)
cd C:\Users\Ling\StudioProjects\smart_inventory\backend
$env:PORT = "4000"
$env:DB_PATH = ".\local_demo.db"
$env:JWT_SECRET = "<set-a-local-32+-character-random-secret>"
$env:CORS_ORIGIN = "http://localhost:5173"
node src/server.js
```

> **Production Mode Reminder:** When `NODE_ENV=production`, the backend refuses to start if `JWT_SECRET` is weak/default (<32 chars) or if `CORS_ORIGIN="*"`, and demo seeding is disabled by default (`FAUD-HIGH-04`). Never reuse local demo secrets in staging or production.

### React Web Admin (`web_admin/`)
```powershell
# Terminal 2 — React Liquid Glass Web Admin (http://localhost:5173)
cd C:\Users\Ling\StudioProjects\smart_inventory\web_admin
$env:VITE_API_BASE_URL = "http://127.0.0.1:4000/api/v1"
$env:VITE_SHOW_DEMO_HINTS = "true"
npm.cmd run dev
```

### Flutter Mobile / Desktop Client (Project Root)
```powershell
# Terminal 3 — Flutter Client pointed at local backend
cd C:\Users\Ling\StudioProjects\smart_inventory
# On Android Emulator, use http://10.0.2.2:4000/api/v1
# On Windows / Chrome desktop demo, use http://127.0.0.1:4000/api/v1
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:4000/api/v1 --dart-define=USE_LIVE_HTTP=true
```

---

## 3. Demo Account Setup (Credential-Free Reference)

In local development mode (`SEED_DEMO` active in `backend/src/db/seed.js`), four RBAC test personas are provisioned for `ws_apex` (Active) and `ws_legacy` (Archived):

| Role | Email Identifier | Intended Demo Scope |
| :--- | :--- | :--- |
| **OWNER** | `owner@smartinventory.app` | Full governance, `RBAC-01` archive/reactivate, `OPEN-WS-07` custom roles, all inventory & approvals. |
| **ADMIN** | `admin@smartinventory.app` | Member management, audit logs, inventory & catalog; explicitly blocked from archive & custom roles. |
| **MANAGER** | `manager@smartinventory.app` | Catalog, warehouse/location, disposal approval, reversals, transfer variance approval. |
| **STAFF** | `staff@smartinventory.app` | Operational stock movements, transfers, reservations, disposal requests (pending approval). |

*Demo passwords are configured locally in `backend/src/db/seed.js` (excluded from documentation per security policy). Never use demo accounts in production.*

---

## 4. Automated Verification Commands

```powershell
# 1. Backend tests (12/12 PASS)
cd C:\Users\Ling\StudioProjects\smart_inventory\backend
npm.cmd test

# 2. Web Admin TypeScript, build & Vitest (9/9 PASS)
cd C:\Users\Ling\StudioProjects\smart_inventory\web_admin
.\node_modules\.bin\tsc.cmd --noEmit
npm.cmd run build
npm.cmd test

# 3. Flutter static analysis, unit/widget tests (67/67 PASS) & debug APK
cd C:\Users\Ling\StudioProjects\smart_inventory
dart analyze lib/ test/
flutter test --no-pub --no-version-check
flutter build apk --debug --no-pub --no-version-check
```

---

## 5. 14-Topic Technical Demonstration Checklist

| # | Presentation Topic | Live Demo Action / Talking Point |
| :---: | :--- | :--- |
| 1 | **System Architecture** | Walk through 3-tier offline-first design: Flutter (`LocalFileInventoryRepository` + `OfflineSyncEngine`), React Web Admin (`SmartInventoryApiClient`), Node.js/Fastify + central SQLite. |
| 2 | **Flutter Application** | Show Liquid Glass Balanced Glass UI, Soft Blue Gradient, instant Light/Dark toggle, and responsive bottom nav vs tablet `NavigationRail` with live badges. |
| 3 | **React Web Admin** | Open `http://localhost:5173`, show unified Liquid Glass parity in Light & Dark Mode, KPI dashboard, SVG charts, and confirmation modals. |
| 4 | **Backend API** | Hit `GET /api/v1/health` showing active policy & 49 Fastify endpoints with WAL + FK-enforced SQLite. |
| 5 | **Authentication** | Sign in cleanly (no prefilled credentials), highlight fail-closed auth (`FAUD-CRIT-01`), scrypt hashes, JWT + refresh token rotation. |
| 6 | **Multi-Workspace** | Switch between `ws_apex` (ACTIVE) and `ws_legacy` (ARCHIVED); demonstrate HTTP `423` read-only protection (D08) and strict tenant isolation (`400 WORKSPACE_MISMATCH`). |
| 7 | **RBAC** | Compare `OWNER` vs `ADMIN` vs `MANAGER` vs `STAFF`: show `OWNER`-only workspace archive (`RBAC-01`) & custom roles (`OPEN-WS-07`) with allowlist, and maker-checker disposal approval (`RBAC-02`). |
| 8 | **Inventory Operations** | Create SKU (up to 6 decimal precision, D21), Warehouse & GPS Location, Stock In, Stock Out, D06 Reservation + Release, and D07 Partial Reversal. |
| 9 | **Transfers** | Create multi-event transfer (D19), partial ship, partial receive with variance, approve variance (D20) proving `TRANSFER_OUT + TRANSFER_IN + TRANSFER_VARIANCE == 0`. |
| 10 | **Offline-First Functionality** | Toggle Offline in Flutter Sync Monitor, post a Stock In movement, restart the app offline to prove lossless atomic disk persistence (`LocalFileInventoryRepository`). |
| 11 | **Synchronization** | Reconnect network -> tap **Sync Now** -> show D22 FIFO+Skip, D24 SHA-256 `X-Payload-Hash` + `Idempotency-Key`, D26 ACK receipt, and live balance appearing in Web Admin. |
| 12 | **Database Architecture** | Clearly distinguish (a) Central Backend SQLite, (b) Flutter `LocalFileInventoryRepository` (current), and (c) Planned Drift F2.2 (explicitly gated on Owner F2.1/F2.2 approval). |
| 13 | **Security** | Highlight immutable SQLite ledger/audit triggers, live revocation checks, HMAC-signed upload URLs, magic-byte validation, and production fail-fast guards. |
| 14 | **Testing Evidence** | Reference `docs/phase_2_finalization/06_TESTING_AND_BUILD_VERIFICATION.md`: 12 backend, 9 web admin, 67 flutter offline, 9/9 live E2E scenarios, and clean APK build. |

---

## 6. Known Limitations (Transparent Disclosure)

1. **Flutter Local Persistence:** Uses atomic JSON persistence (`LocalFileInventoryRepository`) until Owner authorizes F2.2 Drift SQLite migration.
2. **Physical Android Hardware QA:** Camera, GPS, ConnectivityManager, and Android 13+ local notifications require a final smoke test on an attached Android device/emulator.
3. **Production Deployment:** Requires persistent volume hosting for SQLite DB & uploaded images, production TLS, release Android signing keystore, and non-default secrets.
