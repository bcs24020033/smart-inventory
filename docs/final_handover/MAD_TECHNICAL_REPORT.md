# CSS3344 Mobile Application Development — Technical Report
## Smart Inventory: Offline-First Multi-Tenant Inventory & Expiration Management Platform

- **Course:** CSS3344 Mobile Application Development (SEP 2025/2026)
- **Project Name:** Smart Inventory — Offline-First Inventory & Expiration Tracker
- **Target Mobile Platform:** Android (Flutter / Dart + SQLite/Drift v2 + Android Kotlin Native Platform Channels)
- **Compulsory Web Admin Platform:** React + TypeScript + Vite Admin Portal (`web_admin/`, Port `5173`)
- **Backend Architecture:** Architecture A Dual-Backend Topology (**User Backend `:4000`** + **Independent Admin Backend `:4001`**) over Unified Async `DatabaseAdapter` (**Live Supabase PostgreSQL 17.12 Frankfurt Cloud** primary + **SQLite WAL** local test parity)
- **GitHub Repository URL:** https://github.com/bcs24020033/smart-inventory
- **Deliverable Package Date:** December 2026

> **Academic Integrity & Submission Notice:** Team member names, student IDs, and individual contribution percentages below are intentionally preserved as explicit placeholders so group members can supply verified academic details without fabricated data. Public cloud backend/web hosting status is stated transparently: **Supabase PostgreSQL 17.12 (Frankfurt)** is **LIVE & MIGRATED** (`001`–`003`); local/emulator Dual Backends (`:4000` / `:4001`) and React Web Admin (`:5173`) are verified against live Supabase Cloud, while public HTTPS hosting manifests (`render.yaml`, `backend/Dockerfile`, `web_admin/vercel.json`) are prepared and ready for free-tier activation.

---

## 1. Team and Project Overview (CLO 1)

### 1.1 Team Composition & Contributions

| # | Full Name | Student ID | Assigned Role | Key Contributions |
|---|---|---|---|---|
| 1 | `[Group Member 1 Name]` | `[Student ID]` | `[Project Lead / Mobile & Drift Architecture]` | `[To be completed by team]` |
| 2 | `[Group Member 2 Name]` | `[Student ID]` | `[Backend, Supabase PostgreSQL & Security]` | `[To be completed by team]` |
| 3 | `[Group Member 3 Name]` | `[Student ID]` | `[Web Admin & Reporting]` | `[To be completed by team]` |
| 4 | `[Group Member 4 Name]` | `[Student ID]` | `[UI/UX, Testing & Documentation]` | `[To be completed by team]` |

### 1.2 Problem Statement
Small-to-medium laboratories, clinics, and warehouse teams frequently struggle to track stock quantities, batch expiration dates, inter-warehouse transfers, and quality-assurance quarantines accurately—especially in cold-storage vaults, basements, and remote staging areas where mobile connectivity is intermittent. Paper logs and disconnected spreadsheets cause stockouts, unrecorded disposals, expired items remaining in circulation, and weak auditability.

### 1.3 Project Objectives
1. Deliver an **offline-first Flutter Android mobile application** (`Smart Inventory`) backed by a relational **SQLite + Drift v2** local database (`21` tables, `3` DAOs, WAL mode) supporting exact fixed-point inventory math (`SCALE = 1,000,000`), FEFO expiration monitoring, native GPS nearest-facility mapping, camera/gallery photo submission, and automatic FIFO offline synchronization.
2. Provide **Mobile Dual-Portal Authentication** inside the same Flutter app:
   - **User Login** connecting to the **User Backend (`:4000`, `smart-inventory-user`)** for normal staff/manager offline-first field operations, registration, and isolated Guest Demo access.
   - **Admin Login** connecting exclusively to the **Independent Admin Backend (`:4001`, `smart-inventory-admin`)**, opening a dedicated 4-tab Liquid Glass **Mobile Admin Console** (`Overview`, `Inventory`, `Governance`, `Reports`) gated server-side to `OWNER`, `ADMIN`, and `MANAGER` roles (normal `STAFF` and `GUEST` accounts are rejected with HTTP `403`).
3. Provide a **compulsory React + TypeScript Web Admin Portal** targeting the Independent Admin Backend (`:4001`) with strictly in-memory JWT handling, multi-tenant governance, FEFO expiration oversight, audit logs, and formula-safe CSV exports.
4. Deploy and verify the production **Supabase PostgreSQL 17.12 Cloud Database** (Frankfurt Session Pooler) with transactional migrations `001`–`003`, `26` tables, PL/pgSQL immutability triggers, partial unique indexes, and `21` forced Row-Level Security (RLS) policies under the least-privilege `smart_inventory_app` role.

### 1.4 Target Users & Role Model
- **OWNER:** Full workspace governance, user invitation/role updates/revocation, custom RBAC role creation, workspace archive/reactivation (`HTTP 423` read-only protection), audit log oversight, and disposal approvals.
- **ADMIN / MANAGER:** Operational oversight across catalog, warehouses, FEFO batches, transfers, quarantine releases, reports, and Mobile/Web Admin consoles (`:4001`).
- **STAFF:** Mobile-first field operations (stock IN/OUT/TRANSFER/ADJUST, batch tracking, photo capture, GPS facility lookup, offline queue) on User Backend (`:4000`); explicitly blocked (`HTTP 403`) from Admin Login (`:4001`).
- **GUEST (READ-ONLY):** Zero-friction sandbox access on User Backend (`:4000`) to an isolated Demo Workspace (`ws_guest_demo`) with strict server- and client-side write guards; explicitly blocked (`HTTP 403`) on Admin Backend (`:4001`).

---

## 2. Six Essential MAD Features & Mobile Dual Login Mapping (CLO 2 & CLO 3)

| # | Essential Capability | Implementation Summary | Primary Modules | Verification Status |
|---|---|---|---|---|
| 1 | **Secure Authentication + Dual User/Admin Login** | Dual login portal (`User Login :4000` vs `Admin Login :4001`) with cryptographically isolated JWT secrets, audiences (`smart-inventory-user` vs `smart-inventory-admin`), refresh prefixes (`rft_u_` vs `rft_a_`), isolated `FlutterSecureStorage` keys per realm, scrypt password hashing, `/auth/register`, `/auth/refresh`, `/auth/logout` immediate revocation, `/auth/change-password`, rate-limiting, server-side 403 blocking of `STAFF`/`GUEST` on Admin Login, and strictly in-memory tokens on Web Admin. | `backend/src/routes/authRoutes.js`, `lib/services/auth_service_impl.dart`, `lib/features/auth/login_view.dart`, `lib/features/admin/mobile_admin_console_view.dart`, `web_admin/src/api/client.ts` | **VERIFIED** (Backend, Web Admin, Flutter, Live Emulator) |
| 2 | **MVVM Reactive Dashboard & Mobile Admin Console** | `Provider` + `ChangeNotifier` MVVM architecture binding `DashboardView` (User Portal) and `MobileAdminConsoleView` (Admin Portal) reactively to `InventoryViewModel`, `OperationsViewModel`, `SyncViewModel`, `AuthWorkspaceViewModel`, and `AdminPortalViewModel`. Supports pull-to-refresh sync, KPI tiles, FEFO expiry urgency (`EXPIRED` vs `Exp in Xd`), and CSV exports. | `lib/features/dashboard/dashboard_view.dart`, `lib/features/admin/mobile_admin_console_view.dart`, `lib/viewmodels/*.dart` | **VERIFIED** (Widget, Dual-Login Suite, Live Emulator) |
| 3 | **Location-Aware GPS Map & Nearest Facility Locator** | Native Android Kotlin `LocationManager.getCurrentLocation` (API 30+ active GPS/FUSED fix with timeout + `getLastKnownLocation` fallback) via `MethodChannel`, pure-Dart Haversine distance & bearing engine (`GeoDistance`), and interactive `CustomPainter` coordinate map ranking facilities (`#1 NEAREST`). | `android/.../MainActivity.kt`, `lib/core/domain/geo_distance.dart`, `lib/features/inventory/facility_locator_sheet.dart`, `lib/services/device_features_service.dart` | **VERIFIED** (Unit, Widget, Live Emulator FUSED GPS) |
| 4 | **Interactive Data Submission (Camera/Gallery + Validation)** | Product Creation & Edit forms enforce SKU/Name/Barcode/Low-Stock-Threshold validation plus native **Camera Capture** and **Gallery Picker** photo attachment with safe JPEG downscaling (`<=1024px`), live `Image.memory` preview, and magic-byte verified `/uploads/images` upload with offline fallback. | `android/.../MainActivity.kt`, `lib/features/inventory/catalog_form_sheets.dart`, `backend/src/routes/uploadRoutes.js` | **VERIFIED** (Widget, Backend Magic-Byte Tests, APK) |
| 5 | **Local Offline Caching & Persistence (SQLite + Drift v2)** | `DriftInventoryRepository` over `SmartInventoryDatabase` (`schemaVersion = 2`, `21` tables, `3` DAOs, SQLite WAL + FK, `v1 -> v2` migration, automatic corrupt-file quarantine/rebuild). FIFO `sync_queue_items` with IETF `Idempotency-Key`, SHA-256 `X-Payload-Hash`, incremental `?since=` cursors, `409` Keep-Server/Rebase-Retry conflict resolution, and auto-sync on Android `ConnectivityManager.NetworkCallback`. | `lib/data/local/app_database.dart`, `lib/data/local/daos/*.dart`, `lib/data/repositories/drift_inventory_repository.dart`, `lib/services/offline_sync_engine.dart` | **VERIFIED** (Gate 4 Drift Suite, Cold Restart, Live E2E) |
| 6 | **Asynchronous Notifications** | `SyncViewModel` broadcasts structured `SyncNotificationEvent` updates and dispatches native Android `NotificationCompat` alerts (`smart_inventory_alerts` channel + `POST_NOTIFICATIONS`). `AppShellView` listens asynchronously and renders floating Liquid Glass SnackBars for offline/reconnect/sync ACK/conflict transitions. | `lib/viewmodels/sync_viewmodel.dart`, `lib/features/shell/app_shell_view.dart`, `lib/services/device_features_service.dart`, `android/.../MainActivity.kt` | **VERIFIED** (Integration, Widget, APK) |

---

## 3. UI/UX Design & Multi-Device Adaptation

- **Liquid Glass (Balanced Glass) Design System:** Implemented consistently in `lib/core/theme/` and `web_admin/src/styles/` using a soft blue gradient backdrop, translucent `GlassCard` panels with crisp hairline borders, semantic urgency chips (`EXPIRED`, `Exp in Xd`, `Low Stock`, `Quarantined`, `OWNER/ADMIN/MANAGER`, `JWT Isolated`), and instant **Light / Dark Mode** switching (`ThemeViewModel`).
- **Responsive Multi-Form-Factor Layout:**
  - **Compact Phones (`360x640` and standard Android phones):** Floating bottom navigation bar (`Home`, `Inventory`, `Ops`, `Sync`, `Admin` in User Mode; `Overview`, `Inventory`, `Governance`, `Reports` in Mobile Admin Mode) with zero overflow across Light & Dark themes.
  - **Tablets (`>=720dp` / `1024x768`):** Automatic adaptive vertical `NavigationRail` in both `AppShellView` and `MobileAdminConsoleView` alongside multi-column KPI grids.

---

## 4. System Architecture (Architecture A + Live Supabase Cloud PostgreSQL 17.12)

```
+-----------------------------------------+       +-----------------------------------------+
|     Flutter Android Mobile App          |       |       React + TS Web Admin Portal       |
|  - User Login  -> :4000 (Drift Offline) |       |   - Admin Login -> :4001 (In-Memory)    |
|  - Admin Login -> :4001 (Admin Console) |       |   - Governance, FEFO, Audit & CSV       |
+--------------------+--------------------+       +--------------------+--------------------+
                     |                                                 |
       aud: smart-inventory-user                         aud: smart-inventory-admin
       (User Login on Mobile)                            (Admin Login on Mobile & Web Admin)
                     v                                                 v
+-----------------------------------------+       +-----------------------------------------+
|        User Backend (:4000)             |       |      Independent Admin Backend (:4001)  |
|  - Register, Login, Guest Demo          |       |  - OWNER/ADMIN/MANAGER Login Gate ONLY  |
|  - Inventory, Ops, Transfers, Uploads   |       |  - Blocks Guest/Register/STAFF (403)    |
|  - Offline /sync/pull & /sync/mutations |       |  - /admin/overview, /audit-logs, CSV    |
|  - Excludes /admin/* (404)              |       |  - Excludes /sync/* (404)               |
+--------------------+--------------------+       +--------------------+--------------------+
                     \                                                 /
                      \___ Unified Async DatabaseAdapter (Shared) ____/
                                            |
                                            v
+-------------------------------------------------------------------------------------------+
|       LIVE Supabase Cloud PostgreSQL 17.12 — Central EU (Frankfurt) Session Pooler        |
|  - Migrations 001–003 APPLIED & IDEMPOTENT (public.schema_migrations = 3 rows)            |
|  - 26 tables, 242 columns, 21 FORCED RLS policies (role: smart_inventory_app)             |
|  - Partial unique indexes (Groups A/B/C & non-empty barcodes), PL/pgSQL immutability      |
|  - 7 seeded UOMs + 4 rational unit conversions (0 demo credentials seeded in cloud)       |
+-------------------------------------------------------------------------------------------+
```

### Live Supabase Cloud Migration Evidence (Gate 7)
- **Host & Pooler:** `aws-0-eu-central-1.pooler.supabase.com:5432`, `SSL=require`, `PG_POOL_MAX=5` (shared pool in `backend/src/startAll.js` for both `:4000` and `:4001` to respect Nano compute limits).
- **Migrations Applied:** `001_initial_schema.sql`, `002_rls_and_workspace_isolation.sql`, `003_seed_reference_data.sql` executed atomically via `cd backend && npm run db:migrate`; re-run verified idempotent (`newlyApplied: []`, `alreadyApplied: 3`).
- **Secret Hygiene:** `backend/.env` is strictly excluded by `.gitignore` (`git check-ignore -v backend/.env` verified) and never printed or committed.

---

## 5. Testing, Verification & Live Emulator Quality Assurance Results

All verification suites below were executed directly against the final codebase (**172 / 172 automated tests PASS, 0 failures**):

| Verification Suite | Command / Target | Result | Verified Coverage |
|---|---|---|---|
| **Backend Automated Suite (SQLite + PG 17 + Architecture A)** | `npm.cmd test` (`backend/`) | **35 / 35 PASS** | Auth, RBAC, BOLA/BFLA, exact fixed-point math, idempotent sync, SQLite triggers, CSV formula neutralization, uploads, SEC-01..04 hardening, **Admin Backend 403 blocks for Guest/Register/demoted refresh**, **Supabase migrations 001–003**, **PG 17 RLS isolation**, and **Real PG 17 Full HTTP E2E** |
| **Web Admin Typecheck, Tests & Build** | `npx tsc --noEmit`, `npm test`, `npm run build` (`web_admin/`) | **21 / 21 PASS (0 TS errors)** | Auth, Guest read-only guards, SEC-02 in-memory tokens, FEFO urgency badges, catalog/ops workflows, Vite production bundle (`307.52 kB` JS, `8.18 kB` CSS) |
| **Flutter Static Analysis** | `dart analyze lib/ test/` | **PASS (0 errors, 0 warnings)** | Clean analysis across all `lib/` and `test/` modules (only upstream Flutter 3.47+ `material.dart` SDK deprecation infos) |
| **Flutter Unit, Widget, Drift v2 & Dual-Login Suite** | `flutter test` (22 test files) | **115 / 115 PASS** (1 env-gated live test run separately below) | All 6 MAD Features, **Mobile Dual Login (4000 vs 4001) & MobileAdminConsoleView**, Drift v2 21-table CRUD/WAL/corruption recovery, FIFO queue/conflict resolution, Phone (`360x640`) & Tablet (`1024x768`) Light/Dark UI |
| **Live Cross-Platform Flutter <-> Backend HTTP E2E** | Live Fastify (`:4199`) + `flutter test test/live_backend_e2e_test.dart` | **1 / 1 PASS** | Real TCP HTTP Flutter `HttpRestApiService` -> live backend -> offline stock-in -> cold restart -> sync ACK -> idempotent replay -> D08 archived 423 |
| **Live Dual-Backend Supabase Cloud Verification** | `npm run start:all` (`:4000` & `:4001`) on live Frankfurt PG 17.12 | **PASS** | Both `/api/v1/health` return `status: "ok"`, `dbDriver: "postgres"`, isolated `authAudience`; `26` tables & `21` forced RLS policies confirmed live |
| **Android Debug APK Build** | `flutter build apk --debug` | **PASS** | `build/app/outputs/flutter-apk/app-debug.apk` (**200,261,767 bytes / 190.98 MB**, SHA-256 `626003110924C1B68E553A6A6828FFCC4CEF8AE3378DD5AF4D3291DF9F58C03D`) |
| **Live Android Emulator Verification** | `emulator-5554` (`Pixel 10 Pro XL API 37.0`) | **PASS (0 crashes)** | Installed & launched new Debug APK; verified User Login (`10.0.2.2:4000`), Admin Login (`10.0.2.2:4001`, `OWNER/ADMIN/MANAGER` badge, hidden Register/Guest), and live emulator-to-backend-to-Supabase round-trip |
| **Public Cloud Hosting (Backends & Web Admin)** | Render Free / Vercel Hobby / Cloudflare Pages | **PREPARED (NOT YET PUBLICLY DEPLOYED)** | `render.yaml`, `backend/Dockerfile`, `web_admin/vercel.json`, and `docs/DEPLOYMENT_GUIDE.md` ready; no public URLs claimed without live activation |
| **Physical Android Device Hardware QA** | Real physical Android handset | **PENDING OWNER CHECK** | No physical handset connected to build workstation |

---

## 6. User, Mobile Admin & Web Admin System Manuals (CLO 1)

### 6.1 Startup Runbook (Dual Backends on Live Supabase + Web Admin + Mobile)
1. **Start Dual Backends (Ports 4000 & 4001 on Live Supabase PostgreSQL):**
   ```powershell
   cd backend
   npm ci
   npm run start:all
   ```
   - User Backend: `http://localhost:4000/api/v1` (Android Emulator: `http://10.0.2.2:4000/api/v1`)
   - Independent Admin Backend: `http://localhost:4001/api/v1` (Android Emulator: `http://10.0.2.2:4001/api/v1`)
2. **Start React Web Admin Portal (Port 5173 -> Port 4001):**
   ```powershell
   cd web_admin
   npm ci
   npm run dev
   ```
3. **Install & Launch Android Mobile App:**
   - Install `build/app/outputs/flutter-apk/app-debug.apk` (`adb install -r build/app/outputs/flutter-apk/app-debug.apk`) or run `flutter run`.
   - Tap **Configure Server URL** on the Login screen if connecting from a physical phone over LAN or after cloud deployment to configure both User Backend (`:4000`) and Admin Backend (`:4001`) endpoints.

### 6.2 Mobile User Portal Manual (User Login — Port 4000)
1. Select **User Login** (default) to **Sign In**, **Register** a personal workspace, or tap **Continue as Guest** for the isolated read-only demo workspace.
2. **Home Dashboard:** Inspect KPI cards, FEFO expiry warnings, pull-to-refresh sync, and Quick Actions.
3. **Nearest Facility GPS Map:** Tap **Nearest Facility** to acquire a live Android GPS/FUSED fix and view Haversine-ranked facilities (`#1 NEAREST`).
4. **Inventory & Camera/Gallery:** Search/filter SKUs and tap **Add SKU** to validate inputs and attach **Camera** or **Gallery** photos.
5. **Operations & Offline Sync:** Record stock movements/transfers offline into Drift SQLite; monitor FIFO queue, auto-sync on reconnect, and resolve `409` conflicts via **Keep Server** or **Rebase & Retry**.

### 6.3 Mobile Admin Console Manual (Admin Login — Port 4001)
1. Toggle **Admin Login** on the Login screen (Register & Guest are disabled; endpoint switches to `http://10.0.2.2:4001/api/v1`).
2. Sign in with an authorized **OWNER**, **ADMIN**, or **MANAGER** account (`STAFF`/`GUEST` accounts are rejected server-side with `HTTP 403`).
3. Navigate the dedicated 4-tab Liquid Glass **Mobile Admin Console**:
   - **Overview:** Isolated admin session telemetry (`smart-inventory-admin`), live oversight KPIs, low-stock & FEFO expiring alerts.
   - **Inventory:** Stock balances, FEFO batch monitoring, catalog product creation, and warehouse management.
   - **Governance (OWNER/ADMIN):** Invite members, update roles, revoke memberships, create custom RBAC roles, and archive/reactivate workspaces (`OWNER` only).
   - **Reports:** Filterable immutable audit logs and one-tap formula-safe CSV exports (`Balances`, `Transactions`, `Audit Logs`).

### 6.4 React Web Admin Portal Manual (Port 5173 -> Port 4001)
1. Open `http://localhost:5173` and sign in with an `OWNER`, `ADMIN`, or `MANAGER` account.
2. Manage Dashboard KPIs, FEFO expiration alerts, Catalog/Warehouses, Inventory Operations, Members/Custom Roles, Audit Logs, and CSV Exports with zero Web Storage token persistence.

---

## 7. Final Submission Deliverables Checklist

| Deliverable | Format | Current Location / Status | Owner Final Action |
|---|---|---|---|
| **Source Code Repository** | GitHub Repo | `https://github.com/bcs24020033/smart-inventory` (local feature branch verified; `origin/main` preserved) | Review & approve merge/push to `main` |
| **Installable Mobile App** | Android `.apk` | `build/app/outputs/flutter-apk/app-debug.apk` (**190.98 MB**, SHA-256 `626003110924C1B68E553A6A6828FFCC4CEF8AE3378DD5AF4D3291DF9F58C03D`) | Copy/upload to course Google Drive folder |
| **Technical Report (PDF)** | `.pdf` | `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf` (**REGENERATED**) | Fill team member names & Student IDs, re-export PDF, upload to Google Drive |
| **Cloud Hosting Manifests** | YAML / JSON / Dockerfile | `render.yaml`, `backend/Dockerfile`, `web_admin/vercel.json`, `docs/DEPLOYMENT_GUIDE.md` | Optional: activate free Render + Vercel deployment via GitHub |
