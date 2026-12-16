# CSS3344 Mobile Application Development — Technical Report
## Smart Inventory: Offline-First Multi-Tenant Inventory & Expiration Management Platform

- **Course:** CSS3344 Mobile Application Development (SEP 2025/2026)
- **Project Name:** Smart Inventory — Offline-First Inventory & Expiration Tracker
- **Target Mobile Platform:** Android (Flutter / Dart + SQLite/Drift v2 + Android Kotlin Native Platform Channels)
- **Compulsory Web Admin Platform:** React 18 + TypeScript + Vite Admin Portal
- **Backend Architecture:** Architecture A Dual-Backend Topology (User Backend `:4000` + Independent Admin Backend `:4001`) over Unified Async `DatabaseAdapter` (**Supabase PostgreSQL 17** primary cloud schema + **SQLite WAL** local dev/test parity)
- **Public GitHub Repository Link:** `[INSERT PUBLIC GITHUB REPOSITORY URL BEFORE FINAL SUBMISSION]`
- **Deliverable Package Date:** December 2026

> **Academic Integrity & Owner Submission Notice:** Team member names, student IDs, contribution percentages, and the public GitHub repository URL below are intentionally left as explicit placeholders so group members can supply verified academic details prior to final submission without fabricated data. External cloud deployment credentials (Supabase Cloud project URL/keys) and physical Android hardware testing are documented transparently as pending Owner-side actions.

---

## 1. Team and Project Overview (CLO 1)

### 1.1 Team Composition & Contributions

| # | Full Name | Student ID | Assigned Role | Key Contributions |
|---|---|---|---|---|
| 1 | `[Group Member 1 Name]` | `[Student ID]` | `[Project Lead / Mobile & Drift Architecture]` | `[To be completed by team]` |
| 2 | `[Group Member 2 Name]` | `[Student ID]` | `[Backend, PostgreSQL & Security Engineering]` | `[To be completed by team]` |
| 3 | `[Group Member 3 Name]` | `[Student ID]` | `[Web Admin & Reporting]` | `[To be completed by team]` |
| 4 | `[Group Member 4 Name]` | `[Student ID]` | `[UI/UX, Testing & Documentation]` | `[To be completed by team]` |

### 1.2 Problem Statement
Small-to-medium laboratories, clinics, and warehouse teams frequently struggle to track stock quantities, batch expiration dates, inter-warehouse transfers, and quality-assurance quarantines accurately—especially in cold-storage vaults, basements, and remote staging areas where mobile network connectivity is intermittent or unavailable. Paper logs and disconnected spreadsheets lead to stockouts, unrecorded disposals, expired consumables remaining in active circulation, and poor auditability.

### 1.3 Project Objectives
1. Deliver an **offline-first Flutter Android mobile application** (`Smart Inventory`) backed by a real relational **SQLite + Drift v2** local database (`21` tables, `3` DAOs, WAL mode) allowing warehouse staff and managers to inspect stock balances, record fixed-point exact-math movements, track FEFO expirations, locate the nearest storage facility via native GPS, and submit photo-verified catalog records even when completely offline.
2. Provide a **compulsory Web Admin Portal** backed by an **isolated Administrative REST API (`:4001`)** enabling owners and managers to oversee multi-tenant workspaces, enforce Role-Based Access Control (RBAC), inspect immutable audit logs, approve disposals/transfers, and export formula-safe CSV reports.
3. Deliver a **dual-driver async PostgreSQL 17 + SQLite backend** ready for **Supabase PostgreSQL 17** cloud hosting (with ordered SQL migrations `001`–`003`, PL/pgSQL immutability triggers, partial unique indexes, and least-privilege Row-Level Security policies).
4. Implement and verify all **six essential MAD capabilities** (Secure Authentication, MVVM Reactive Dashboard, Location-Aware GPS Facility Locator, Interactive Camera/Gallery Data Submission with Validation, Local Offline Caching & Auto-Sync, and Asynchronous Notifications) under strict security and clean architecture practices.

### 1.4 Target Users & Role Model
- **OWNER:** Full workspace governance, user invitation/revocation, custom role management, workspace archive/reactivation, audit log oversight, and disposal approvals.
- **ADMIN / MANAGER:** Operational supervision across catalog, warehouses, transfers, quarantine releases, reports, and Web Admin operational oversight.
- **STAFF:** Mobile-first operational execution (stock IN/OUT/TRANSFER/ADJUST, batch tracking, photo capture, GPS facility lookup) on the User Backend (`:4000`); explicitly blocked from signing into the Admin Backend (`:4001`).
- **VIEWER / GUEST (READ-ONLY):** Read-only operational visibility (`VIEWER`) or zero-friction sandbox access (`GUEST`) to an isolated Demo Workspace (`ws_guest_demo`) with strict server- and client-side mutation guards preventing any writes or access to real tenant records.

---

## 2. Six Essential Features Compliance Mapping (CLO 2 & CLO 3)

| # | MAD Essential Feature | Implementation Summary | Primary Code Modules | Verification Status |
|---|---|---|---|---|
| 1 | **Secure Authentication System** | JWT access tokens + rotating refresh tokens (`rft_u_` / `rft_a_` realm prefixes), isolated `aud` claims (`smart-inventory-user` vs `smart-inventory-admin`), scrypt/salted password hashing, `FlutterSecureStorage` on mobile, strictly in-memory token store on Web Admin (zero `localStorage`/`sessionStorage` token writes), `/auth/register`, `/auth/login`, `/auth/refresh`, `/auth/logout`, `/auth/change-password`, rate-limiting, and isolated `/auth/guest`. | `backend/src/routes/authRoutes.js`, `lib/services/auth_service_impl.dart`, `lib/viewmodels/auth_workspace_viewmodel.dart`, `web_admin/src/api/client.ts` | **COMPLETED AND VERIFIED** (Backend, Web Admin, Flutter, Live Emulator) |
| 2 | **MVVM Dashboard (Reactive UI)** | `Provider` + `ChangeNotifier` MVVM architecture binding `DashboardView` reactively to `InventoryViewModel`, `OperationsViewModel`, `SyncViewModel`, and `AuthWorkspaceViewModel`. Supports pull-to-refresh live API sync + incremental server pull, KPI cards (Catalog SKUs, Low Stock, Active Transfers, Sync Queue), FEFO expiration urgency badges (`EXPIRED` vs `Exp in Xd`), CSV export, and Quick Actions. | `lib/features/dashboard/dashboard_view.dart`, `lib/viewmodels/*.dart`, `lib/main.dart` | **COMPLETED AND VERIFIED** (Widget, Live Emulator, Live E2E) |
| 3 | **Location-Aware Feature (GPS Map & Nearest Facility Locator)** | Native Android Kotlin `LocationManager.getCurrentLocation` (API 30+ active GPS/FUSED fix with timeout + `getLastKnownLocation` fallback) exposed via `MethodChannel`, paired with a pure-Dart Haversine distance & forward-azimuth bearing engine (`GeoDistance`) and an interactive `CustomPainter` coordinate map + Haversine-ranked `#1 NEAREST` facility locator sheet. | `android/.../MainActivity.kt`, `lib/core/domain/geo_distance.dart`, `lib/features/inventory/facility_locator_sheet.dart`, `lib/services/device_features_service.dart` | **COMPLETED AND VERIFIED** (Unit, Widget, Live Emulator FUSED GPS) |
| 4 | **Interactive Data Submission (Camera/Gallery + Form Validation)** | Product Creation & Editing forms include strict SKU/Name/Barcode/Low-Stock-Threshold form validation plus integrated **Camera Capture (`ACTION_IMAGE_CAPTURE`)** and **Gallery Picker (`ACTION_PICK_IMAGES` / `ACTION_GET_CONTENT`)** photo attachment with safe native JPEG downscaling (`<=1024px`), live `Image.memory` thumbnail preview, and online `/uploads/images` magic-byte upload with offline fallback. | `android/.../MainActivity.kt`, `android/.../AndroidManifest.xml`, `lib/features/inventory/catalog_form_sheets.dart`, `backend/src/routes/uploadRoutes.js` | **COMPLETED AND VERIFIED** (Widget, Backend Magic-Byte Validation, APK Build) |
| 5 | **Local Offline Caching & Persistence (SQLite + Drift v2)** | Production `DriftInventoryRepository` backed by `SmartInventoryDatabase` (`schemaVersion = 2`, `21` relational tables, `3` DAOs, SQLite WAL + FK enforcement, `v1 -> v2` migration, automatic corrupt-file quarantine & rebuild, legacy JSON auto-migration). Persists FIFO `sync_queue_items` with IETF `Idempotency-Key` + SHA-256 `X-Payload-Hash`, incremental `?since=` cursors in `sync_checkpoints`, 409 conflict Keep-Server/Rebase-Retry resolution, and auto-sync on Android `ConnectivityManager.NetworkCallback` reconnect. | `lib/data/local/app_database.dart`, `lib/data/local/daos/*.dart`, `lib/data/repositories/drift_inventory_repository.dart`, `lib/services/database_service.dart`, `lib/services/offline_sync_engine.dart` | **COMPLETED AND VERIFIED** (Gate 4 Drift Suite, Restart Persistence, Conflict Recovery, Live E2E) |
| 6 | **Asynchronous Notifications** | `SyncViewModel` emits structured `SyncNotificationEvent` updates over a reactive broadcast stream and dispatches native Android `NotificationCompat` alerts (`smart_inventory_alerts` channel + `POST_NOTIFICATIONS`) via `DeviceFeaturesService.showLocalNotification`. `AppShellView` listens asynchronously and displays floating Liquid Glass SnackBar toasts on offline transitions, reconnect auto-sync, sync `ACK`, and conflicts/errors. | `lib/viewmodels/sync_viewmodel.dart`, `lib/features/shell/app_shell_view.dart`, `lib/services/device_features_service.dart`, `android/.../MainActivity.kt` | **COMPLETED AND VERIFIED** (Integration Test, Widget, APK Compilation) |

---

## 3. UI/UX Design & Multi-Device Adaptation

### 3.1 Visual Design Language — Liquid Glass (Balanced Glass)
Smart Inventory implements a cohesive **Liquid Glass** visual language in `lib/core/theme/` (`app_colors.dart`, `app_theme.dart`, `glass_theme.dart`, `app_spacing.dart`, `app_radius.dart`, `app_typography.dart`) mirrored in Web Admin CSS tokens (`web_admin/src/styles/app.css`):
- **Soft Blue Gradient Backdrop:** Calm operational gradient surfaces in both Light Mode and Dark Mode preserving strong visual hierarchy during extended warehouse shifts.
- **Balanced Translucent Cards (`GlassCard`):** Subtle frosted backdrop panels with crisp hairline borders, elevation discipline, and high-contrast foreground typography.
- **Semantic Operational Badges:** Distinct visual cues for `EXPIRED` (critical red), `Exp in Xd` (amber FEFO warning), `Low Stock`, `Quarantined`, `Online / Offline`, `GUEST (READ-ONLY)`, and `#1 NEAREST`.
- **Adaptive Light & Dark Mode:** Instant one-tap theme toggle (`ThemeViewModel`) persisted via secure storage and verified across all 5 navigation tabs and modals.

### 3.2 Multi-Device Responsiveness
- **Compact Phones (`360x640` and standard Android handsets):** Floating 5-tab bottom navigation bar (`Home`, `Inventory`, `Ops`, `Sync`, `Admin`) with unread/pending badge counts and zero overflow across Light & Dark modes.
- **Tablets & Landscape Displays (`>=720dp` / `1024x768`):** Automatically adapts in `AppShellView` to a persistent vertical `NavigationRail` alongside multi-column dashboard KPI grids and breathable bottom sheets.
- **Web Admin Desktop/Tablet Layout:** Responsive multi-panel governance console with sticky navigation, interactive modals, filterable tables, and one-click CSV exports.

---

## 4. Technical Tools and Technologies

| Layer | Technology / Tool | Purpose |
|---|---|---|
| **Mobile App** | Flutter SDK (Dart), `provider`, `drift`, `sqlite3_flutter_libs`, `flutter_secure_storage`, `crypto`, `path_provider` | Cross-platform UI, MVVM state management, relational SQLite + Drift v2 local database, encrypted token storage, SHA-256 payload hashing |
| **Android Native Bridge** | Kotlin (`MainActivity.kt`), `MethodChannel`, `EventChannel`, `LocationManager`, `MediaStore`, `ConnectivityManager`, `NotificationCompat` | Live GPS/FUSED fix acquisition, Camera capture, Gallery image picker with memory-safe JPEG downscaling (`<=1024px`), real-time network callback stream, Android local notifications |
| **Backend Services** | Node.js (v26), Fastify, `pg` (PostgreSQL pool), `@electric-sql/pglite` (real PG 17 test engine), `node:sqlite` (SQLite WAL), `@fastify/cors`, `@fastify/multipart` | Architecture A dual-process REST API (`User Backend :4000` + `Admin Backend :4001`), unified async `DatabaseAdapter`, strict RBAC, idempotent offline sync, immutable triggers, CSV export |
| **Cloud & Local Databases** | **Supabase PostgreSQL 17** (`001`–`003` SQL migrations, RLS policies, PL/pgSQL triggers) + **SQLite/Drift v2** (21 local tables, WAL, FK) | Authoritative multi-tenant cloud database + durable offline-first mobile storage with fixed-point exact integer math (`SCALE = 1,000,000`) |
| **Web Admin Portal** | React 18, TypeScript, Vite, Vitest, Testing Library | Compulsory administrative dashboard, catalog & movement management, workspace governance, notification center, audit log viewer & CSV export |
| **Testing & Quality** | `flutter test`, `dart analyze`, `node --test`, `vitest`, `tsc --noEmit`, `PGlite` (PostgreSQL 17), Android Emulator (`emulator-5554`, API 37) | Full-stack unit, widget, Drift, PostgreSQL 17 HTTP E2E, live dual-backend E2E, and emulator runtime verification |

---

## 5. System Architecture (Architecture A & Hybrid Cloud/Local Database)

Smart Inventory implements **Architecture A (Dual-Backend Realm Isolation over a Shared Business Database)** paired with a **Dual-Driver Async Database Adapter** (`PostgresDatabaseAdapter` for Supabase PostgreSQL 17 / `SqliteDatabaseAdapter` for local WAL dev & test parity):

```
+-----------------------------------------+       +-----------------------------------------+
|     Flutter Android Mobile App          |       |       React + TS Web Admin Portal       |
|  (MVVM Provider + Drift v2 SQLite WAL)  |       |   (In-Memory Auth + Governance Console) |
+--------------------+--------------------+       +--------------------+--------------------+
                     | HTTP / HTTPS                                    | HTTP / HTTPS
                     | aud: smart-inventory-user                       | aud: smart-inventory-admin
                     v                                                 v
+-----------------------------------------+       +-----------------------------------------+
|        User Backend (:4000)             |       |      Independent Admin Backend (:4001)  |
|  - Mobile Auth, Register & Guest Mode   |       |  - OWNER/ADMIN/MANAGER-only Login Gate  |
|  - Catalog, Inventory, Ops, Transfers   |       |  - /admin/overview & /audit-logs        |
|  - Offline /sync/pull & /sync/mutations |       |  - Workspace Status, Members & Roles    |
|  - /uploads/images (Magic-Byte Check)   |       |  - Formula-Safe CSV Exports             |
|  - Excludes /admin/* (404)              |       |  - Excludes /sync/* (404)               |
+--------------------+--------------------+       +--------------------+--------------------+
                     \                                                 /
                      \___ Unified Async DatabaseAdapter Layer _______/
                           (OID-aware PG type mapping + Async Tx Mutex)
                                            |
              +-----------------------------+-----------------------------+
              |                                                           |
              v                                                           v
+-----------------------------------+                       +-----------------------------------+
|  Supabase PostgreSQL 17 (Cloud)   |                       |  SQLite WAL (Local Dev / Test)    |
|  - 26 tables, migrations 001-003  |                       |  - 100% column parity with PG     |
|  - Partial unique indexes A/B/C   |                       |  - busy_timeout=5000ms, FK=ON     |
|  - PL/pgSQL immutability triggers |                       |  - Immutability triggers          |
|  - Multi-tenant RLS policies      |                       |  - Instant zero-config local demo |
+-----------------------------------+                       +-----------------------------------+
```

### Key Architectural Security Controls
1. **Strict JWT Audience & Refresh Realm Isolation:** Tokens issued by User Backend (`rft_u_`, `aud: smart-inventory-user`) are rejected with `401` by Admin Backend (`rft_a_`, `aud: smart-inventory-admin`), and vice versa. Production startup fails fast if `USER_JWT_SECRET === ADMIN_JWT_SECRET`, if wildcard CORS `*` is set, or if PostgreSQL TLS (`SUPABASE_DB_SSL`) is disabled.
2. **Role Enforcement on Admin Login:** `STAFF` accounts authenticate normally on User Backend (`:4000`) but are rejected with `403` at Admin Backend (`:4001`) login.
3. **Immediate Token Revocation:** `POST /auth/logout` and `POST /auth/change-password` immediately revoke active session IDs (`sid`) and refresh tokens across realms.
4. **PostgreSQL Row-Level Security (RLS):** Migration `002_rls_policies.sql` defines tenant-scoped RLS policies enforced under the least-privilege `smart_inventory_app` database role using transaction-local `app.current_workspace_id` and `app.current_user_id` session variables (`withWorkspaceContext`).
5. **Android Cleartext Split (`main` vs `debug`):** Release `network_security_config.xml` enforces HTTPS-only (`cleartextTrafficPermitted="false"`), while local development loopback cleartext (`10.0.2.2`, `127.0.0.1`, `localhost`) is scoped strictly to `android/app/src/debug/res/xml/network_security_config.xml`.
6. **Immutable Audit & Ledger Integrity:** Both PostgreSQL PL/pgSQL triggers and SQLite triggers strictly block `UPDATE` or `DELETE` on `audit_logs` and `POSTED` `stock_transactions`.

---

## 6. Database Engineering & Fixed-Point Domain Math

### 6.1 Relational Schema Parity (Cloud PostgreSQL 17 + Local Drift v2 SQLite)
- **Cloud Schema (`backend/supabase/migrations/001_initial_schema.sql`):** `26` normalized relational tables covering global identity (`users`, `refresh_tokens`, `units_of_measure`, `unit_conversions`), multi-tenant workspaces & RBAC (`workspaces`, `custom_roles`, `workspace_memberships`), facilities & catalog (`warehouses`, `storage_locations`, `categories`, `products`, `product_packaging_configurations`, `physical_batches`), inventory ledger (`inventory_balances`, `inventory_reservations`, `stock_transactions`, `transaction_unit_snapshots`, `transaction_reversals`, `stock_transfers`), and governance/sync (`audit_logs`, `notifications`, `notification_reads`, `sync_idempotency_keys`, `sync_cursors`, `uploaded_files`, `schema_migrations`).
- **Local Mobile Schema (`lib/data/local/app_database.dart`):** `21` Drift tables across `3` typed DAOs (`WorkspaceCatalogDao`, `InventoryLedgerDao`, `SyncQueueDao`), enabling full offline CRUD, restart recovery, and transactional queue durability.
- **Exact Fixed-Point Inventory Math (D12/D16/D21):** All quantities and reorder thresholds are stored as 64-bit integers scaled by `1,000,000` (`BIGINT` in PostgreSQL, `INTEGER` in SQLite), paired with rational unit conversion factors (`factor_numerator / factor_denominator`) to eliminate floating-point rounding drift.
- **Critical Partial Unique Indexes:**
  - **Group A (`inventory_balances`):** Separate partial unique constraints for batched (`physical_batch_id IS NOT NULL`) and non-batched (`physical_batch_id IS NULL`) balances.
  - **Group B (`product_packaging_configurations`):** At most one active packaging version (`WHERE is_active = 1`) per `(workspace_id, product_id, packaging_unit_id)` while preserving historical versions.
  - **Group C (`workspace_memberships`):** At most one `ACTIVE` membership per `(workspace_id, user_id)` while retaining historical `REVOKED` rows.
  - **Non-Empty Barcode Uniqueness (`products`):** `UNIQUE (workspace_id, barcode) WHERE barcode IS NOT NULL AND barcode <> ''`.

---

## 7. State Management, Data Workflow & Offline-First Synchronization (CLO 1 & CLO 2)

### 7.1 MVVM State Architecture (`Provider` + `ChangeNotifier`)
All Flutter UI screens remain declarative and observe domain-focused ViewModels registered in `buildSmartInventoryProviders` (`lib/main.dart`):
- **`AuthWorkspaceViewModel`:** Manages authenticated/guest sessions, encrypted tokens, workspace selection, and member/role administration.
- **`InventoryViewModel`:** Holds workspace-scoped products, categories, warehouses, geolocated storage locations, stock balances, batch lots, FEFO expiration urgency (`EXPIRED` vs `EXPIRING_SOON`), and search/filter state.
- **`OperationsViewModel`:** Coordinates stock IN/OUT/ADJUST/RESERVE/QUARANTINE/DISPOSAL transactions, reversals, and multi-stage inter-warehouse transfers.
- **`SyncViewModel`:** Owns connectivity state, FIFO offline queue monitoring, manual/automatic sync execution, conflict resolution (`Keep Server` / `Rebase & Retry`), and the reactive `notificationEvents` broadcast stream.
- **`ThemeViewModel`:** Controls Light/Dark Mode across the Liquid Glass design system.

### 7.2 Offline-First Synchronization Lifecycle
1. **Cold-Start Hydration:** `DatabaseService.initialize()` opens `smart_inventory_drift_v2.sqlite` (enabling `WAL` and `foreign_keys = ON`, running `v1 -> v2` migrations automatically, and quarantining/rebuilding automatically if file corruption is detected). `DriftInventoryRepository.initializeFromDatabase()` transparently migrates any legacy JSON snapshot and hydrates state.
2. **Deterministic FIFO Queueing:** Offline mutations persist atomically into `sync_queue_items` with a unique `Idempotency-Key`, SHA-256 `X-Payload-Hash`, and optimistic-locking `expectedVersion` (`If-Match`).
3. **Incremental Delta Pull & Conflict Resolution:** Upon reconnect (`ConnectivityManager.NetworkCallback` EventChannel) or manual sync, `OfflineSyncEngine` pushes queued items to `POST /api/v1/sync/mutations`, handles `200 ACK`, `409 VERSION_CONFLICT` (storing `conflict_server_payload_json` for user-driven Keep-Server or Rebase-Retry resolution), and pulls deltas via `GET /api/v1/sync/pull?since=<cursor>&deviceId=<id>` persisted in `sync_checkpoints`.

---

## 8. Backend REST API & Compulsory Web Admin Portal Integration

### 8.1 Core REST API Surface
- **Authentication (Both Backends, Realm-Isolated):** `POST /api/v1/auth/register`, `POST /api/v1/auth/login`, `POST /api/v1/auth/guest`, `POST /api/v1/auth/refresh`, `POST /api/v1/auth/logout`, `POST /api/v1/auth/change-password`, `GET /api/v1/auth/me`
- **Workspace & RBAC:** `GET/POST /api/v1/workspaces`, `PATCH /api/v1/workspaces/:id/status`, `GET/POST/PATCH /api/v1/workspaces/:id/members`, `GET/POST /api/v1/workspaces/:id/custom-roles`
- **Catalog & Facilities:** `GET /api/v1/units`, `POST /api/v1/unit-conversions`, `GET/POST /api/v1/warehouses`, `POST /api/v1/locations`, `GET/POST/PATCH /api/v1/categories`, `GET/POST/PATCH /api/v1/products`, `POST /api/v1/products/:id/packaging`, `GET/POST /api/v1/batches`, `PATCH /api/v1/batches/:id/quarantine`
- **Inventory & Transfers:** `GET /api/v1/inventory/balances`, `GET /api/v1/inventory/transactions`, `POST /api/v1/inventory/movements`, `POST /api/v1/inventory/disposals/:id/decision`, `POST /api/v1/inventory/reversals`, `GET/POST /api/v1/inventory/reservations`, `GET/POST /api/v1/transfers` + `/ship`, `/receive`, `/approve-variance`
- **Offline Sync (User Backend `:4000` only):** `GET /api/v1/sync/pull`, `POST /api/v1/sync/mutations`
- **Media Uploads:** `POST /api/v1/uploads/images`, `GET /api/v1/uploads/:fileId` (magic-byte verified + HMAC signed URL)
- **Admin Governance & Reports (Admin Backend `:4001`):** `GET /api/v1/admin/overview`, `GET /api/v1/reports/dashboard`, `GET /api/v1/reports/export?type=balances|transactions|audit`, `GET /api/v1/audit-logs`, `GET/POST /api/v1/notifications`

### 8.2 Compulsory Web Admin Portal (`web_admin/`)
Built with React 18, TypeScript, and Vite, targeting the Independent Admin Backend (`http://localhost:4001/api/v1`):
- **In-Memory Credential Hardening (SEC-02):** Access and refresh tokens remain strictly in JavaScript memory (zero `localStorage` or `sessionStorage` writes).
- **Executive Dashboard & FEFO Expiration Tracker:** Real-time tenant KPIs, low-stock lists, distinct `EXPIRED` vs `EXPIRING IN Xd` urgency badges, and formula-safe CSV exports.
- **Catalog, Operations & Governance Consoles:** Product edit modals with `If-Match` concurrency checks, batch creation/quarantine, disposal approvals, member invite/revoke, custom RBAC permissions, and immutable audit log filtering.

---

## 9. Testing, Verification, and Quality Assurance Results

All verification checks below were executed directly against the final integrated codebase (**166 / 166 automated tests PASS, 0 failures**):

| Verification Suite | Command / Method | Result | Scope Verified |
|---|---|---|---|
| **Backend Automated Suite (SQLite + PostgreSQL 17)** | `npm.cmd test` (`backend/`) | **33 / 33 PASS** | Auth, RBAC, Architecture A realm isolation, exact fixed-point math, idempotent sync, SQLite triggers, CSV formula neutralization, uploads, security hardening, **Supabase migrations 001–003**, **PG 17 constraints/triggers/RLS**, and **Real PG 17 Full HTTP E2E (`buildUserApp` + `buildAdminApp`)** |
| **Web Admin Automated Suite** | `npm.cmd test` (`web_admin/`) | **21 / 21 PASS** | Auth, Guest read-only guards, SEC-02 in-memory token hardening, expiration urgency badges, catalog/ops workflows, CSV exports |
| **Web Admin Typecheck & Production Build** | `npx.cmd tsc --noEmit && npm.cmd run build` | **PASS (0 errors)** | Clean `dist/` production bundle (`307.52 kB` JS, `8.18 kB` CSS) |
| **Flutter Static Analysis** | `dart analyze lib/ test/` | **PASS (0 errors, 0 warnings)** | Clean analysis across all `lib/` and `test/` modules (only upstream Flutter 3.47+ `material.dart` SDK deprecation infos) |
| **Flutter Unit, Widget, UI/UX & Drift v2 Suite** | `flutter test --no-pub --no-version-check` | **111 / 111 PASS** | All 6 MAD Essential Features, Drift v2 21-table CRUD/FK/WAL/`v1->v2` migration/corruption recovery, incremental `?since=` sync & 409 Keep-Server/Rebase-Retry, Phone (`360x640`) & Tablet (`1024x768`) zero-overflow Light/Dark UI |
| **Live Cross-Platform Architecture A + Flutter E2E** | `backend/src/startAll.js` (`:4199` + `:4200`) + `flutter test test/live_backend_e2e_test.dart` | **PASS (1/1 Flutter Live E2E + Live Admin `:4200` Verified)** | Real TCP HTTP Flutter `HttpRestApiService` -> live User Backend `:4199` -> cold-restart durability -> sync ACK + idempotent replay -> D08 archived 423 + live Admin Backend `:4200` login, governance & dashboard |
| **Android Debug APK Build** | `flutter build apk --debug --no-pub --no-version-check` | **PASS** | `build/app/outputs/flutter-apk/app-debug.apk` (**200,261,767 bytes**, SHA-256 `319069D7385FF78A34C668C59CB634BD591CF78380916A760B60CE3AAF648353`) |
| **Android Emulator Live Runtime Verification** | `emulator-5554` (`sdk_gphone16k_x86_64`, Android API 37, 16KB pages) | **PASS (0 fatal errors)** | Clean Drift v2 SQLite open, live HTTP `POST /api/v1/auth/guest` & `GET /api/v1/sync/pull` to host `:4000`, live Dashboard KPIs, live native **FUSED GPS** fix & Interactive Facility Coordinate Map (`#1 NEAREST` ranking) |
| **Live Remote Supabase Cloud Provisioning** | Remote Supabase project credentials | **BLOCKED BY EXTERNAL REQUIREMENT** | Local PostgreSQL 17 (`PGlite`) migrations, RLS & HTTP E2E verified 100%; requires Owner-supplied Supabase Cloud `DATABASE_URL` to deploy remotely |
| **Physical Android Device Hardware QA** | Real physical Android handset | **NOT VERIFIED** | No physical Android hardware attached to development environment; requires Owner check before field rollout |

---

## 10. User System Manuals (CLO 1)

### 10.1 Local Setup & Demonstration Runbook
1. **Configure Environment:** Copy `backend/.env.example` to `backend/.env`. For local zero-config demonstration, SQLite WAL runs out of the box; for Supabase PostgreSQL, set `DB_DRIVER=postgres`, `DATABASE_URL=<supabase-uri>`, and run `npm run migrate` inside `backend/`.
2. **Start Dual Backends (Architecture A):**
   ```bash
   cd backend
   npm install
   npm run start:all
   ```
   - User Backend starts on `http://localhost:4000` (reachable from Android Emulator via `http://10.0.2.2:4000`).
   - Independent Admin Backend starts on `http://localhost:4001`.
3. **Start Web Admin Portal:**
   ```bash
   cd web_admin
   npm install
   npm run dev
   ```
   - Open `http://localhost:5173` in a modern desktop or tablet browser.
4. **Install & Launch Android Mobile App:**
   - Install `build/app/outputs/flutter-apk/app-debug.apk` onto an Android emulator or Android 10+ device (`adb install -r build/app/outputs/flutter-apk/app-debug.apk`), or run `flutter run`.
   - Tap **Continue as Guest** for instant zero-credential sandbox exploration, **Register** to create a new personal workspace, or sign in with locally seeded accounts defined in `backend/src/db/seed.js`.

### 10.2 Mobile Application User Manual
1. **Sign In / Register / Guest Mode:** Launch Smart Inventory, enter credentials, register a personal workspace, or tap **Continue as Guest** for the isolated read-only Demo Logistics Sandbox.
2. **Home Dashboard:** View live KPI cards (`Catalog SKUs`, `Low Stock`, `Active Transfers`, `Sync Queue`), pull down to refresh (pushes queued offline mutations and pulls fresh deltas), or tap **Quick Actions**.
3. **GPS Facility Map & Nearest Facility Locator:** Tap **Nearest Facility** on the Dashboard (or the GPS icon in Inventory). Grant location permission to acquire a live Android GPS/FUSED fix, inspect the interactive coordinate map, and tap any Haversine-ranked facility (`#1 NEAREST`).
4. **Inventory Catalog & Photo Uploads:** Open **Inventory** to search by SKU/name/barcode or filter by `All`, `Low Stock`, `Expiring / QA`, or `Batch Tracked`. Tap **Add SKU** to validate inputs and attach photos via **Camera** or **Gallery** with live thumbnail preview.
5. **Stock Operations & Transfers:** Open **Ops** to record exact-math `STOCK_IN`, `STOCK_OUT`, `ADJUSTMENT`, `RESERVATION`, `QUARANTINE`, or `DISPOSAL` actions and process multi-stage transfers.
6. **Offline Sync & Conflict Resolution:** Open **Sync** to monitor queued mutations in Drift SQLite, trigger manual sync, or resolve `409` version conflicts using **Keep Server** or **Rebase & Retry**. Floating glass toasts and Android local notifications alert users asynchronously on connectivity and sync state transitions.
7. **Theme & Workspace Admin:** Tap the top-right Sun/Moon icon to toggle **Light / Dark Mode**. Open **Admin** to view notifications, device diagnostics (`GPS`, `Camera`, `Gallery`, `Local Alert`), workspace members, or sign out.

### 10.3 Web Admin Portal User Manual
1. **Sign In (OWNER / ADMIN / MANAGER):** Open `http://localhost:5173`, sign in with an administrative account (`STAFF` is rejected by Admin Backend policy), or click **Explore Guest Demo**.
2. **Dashboard & Expiration Monitoring:** Review KPI cards, low-stock items, and FEFO expiry urgency (`EXPIRED` vs `EXPIRING IN Xd`). Export formula-safe CSV files for Balances, Transactions, or Audit Logs.
3. **Catalog, Operations & Governance:** Edit products with optimistic concurrency (`If-Match`), manage batches/quarantines, approve disposals and transfer variances, invite/revoke members, manage custom roles, and inspect immutable audit logs.

---

## 11. Final Submission Deliverables Checklist

| Deliverable | Required Format | Current Location / Status | Action Needed Before Upload |
|---|---|---|---|
| **Source Code Repository** | Public GitHub Repository | Local Git workspace (`<repo-root>`) | Owner to review, commit final handover, and push to public GitHub repository |
| **Installable Mobile App** | Android `.apk` | `build/app/outputs/flutter-apk/app-debug.apk` (**VERIFIED BUILT & EMULATOR-TESTED**, SHA-256 `319069D7385FF78A34C668C59CB634BD591CF78380916A760B60CE3AAF648353`) | Owner to verify on a physical Android device & upload APK to Google Drive |
| **Technical Report (PDF)** | `.pdf` containing Public GitHub link | `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf` (**GENERATED**) | Owner to fill team names/IDs & final GitHub URL in `MAD_TECHNICAL_REPORT.md` and re-export final PDF |
| **Google Drive Submission Folder** | APK + Technical Report PDF | External upload intentionally blocked by governance | Owner to upload final APK and finalized PDF to course Drive folder |
