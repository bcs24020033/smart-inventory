# CSS3344 Mobile Application Development — Technical Report
## Smart Inventory: Offline-First Multi-Tenant Inventory & Expiration Management Platform

- **Course:** CSS3344 Mobile Application Development (SEP 2025/2026)
- **Project Name:** Smart Inventory
- **Target Mobile Platform:** Android (Flutter / Dart + Android Kotlin Native Platform Channels)
- **Compulsory Web Admin Platform:** React 18 + TypeScript + Vite Admin Portal
- **Backend Architecture:** Architecture A Dual-Backend Topology (User Backend `:4000` + Independent Admin Backend `:4001` over Shared SQLite WAL Database)
- **Public GitHub Repository Link:** `[INSERT PUBLIC GITHUB REPOSITORY URL BEFORE FINAL SUBMISSION]`
- **Deliverable Package Date:** December 2026

> **Owner Submission Notice:** Team member names, student IDs, contribution percentages, and the public GitHub repository URL below are intentionally left as explicit placeholders so that group members can fill in verified academic details prior to final submission without fabricated data.

---

## 1. Team and Project Overview (CLO 1)

### 1.1 Team Composition & Contributions

| # | Full Name | Student ID | Assigned Role | Key Contributions |
|---|---|---|---|---|
| 1 | `[Group Member 1 Name]` | `[Student ID]` | `[Project Lead / Mobile Architecture]` | `[To be completed by team]` |
| 2 | `[Group Member 2 Name]` | `[Student ID]` | `[Backend & Security Engineering]` | `[To be completed by team]` |
| 3 | `[Group Member 3 Name]` | `[Student ID]` | `[Web Admin & Reporting]` | `[To be completed by team]` |
| 4 | `[Group Member 4 Name]` | `[Student ID]` | `[UI/UX, Testing & Documentation]` | `[To be completed by team]` |

### 1.2 Problem Statement
Small-to-medium laboratories, clinics, and warehouse teams frequently struggle to track stock quantities, batch expiration dates, inter-warehouse transfers, and quality-assurance quarantines accurately—especially in storage vaults, basements, and remote staging areas where mobile network connectivity is intermittent or unavailable. Paper logs and disconnected spreadsheets lead to stockouts, unrecorded disposals, expired consumables remaining in active circulation, and poor auditability.

### 1.3 Project Objectives
1. Deliver an **offline-first Flutter Android mobile application** (`Smart Inventory`) allowing warehouse staff and managers to inspect stock balances, record movements, manage batches/expirations, locate the nearest storage facility via GPS, and submit photo-verified catalog records even without live network connectivity.
2. Provide a **compulsory Web Admin Portal** backed by an **isolated Administrative REST API (`:4001`)** enabling owners and managers to oversee multi-tenant workspaces, enforce Role-Based Access Control (RBAC), inspect immutable audit logs, approve disposals/transfers, and export formula-safe CSV reports.
3. Implement all **six essential MAD capabilities** (Secure Authentication, MVVM Reactive Dashboard, Location-Aware GPS Facility Locator, Interactive Camera/Gallery Data Submission with Validation, Local Offline Persistence & Auto-Sync, and Asynchronous Notifications) under strict security and clean architecture practices.

### 1.4 Target Users & Role Model
- **OWNER:** Full workspace governance, user invitation/revocation, custom role management, workspace archive/reactivation, audit log oversight, and disposal approvals.
- **MANAGER:** Operational supervision across catalog, warehouses, transfers, quarantine releases, reports, and Web Admin operational oversight.
- **STAFF:** Mobile-first operational execution (stock IN/OUT/TRANSFER/ADJUST, batch tracking, photo capture, GPS facility lookup) on the User Backend (`:4000`); explicitly blocked from signing into the Admin Backend (`:4001`).
- **GUEST (READ-ONLY):** Zero-friction sandbox access to an isolated Demo Workspace (`ws_guest_demo`) with strict server- and client-side mutation guards preventing any writes or access to real tenant records.

---

## 2. Six Essential Features Compliance Mapping (CLO 2 & CLO 3)

| # | MAD Essential Feature | Implementation Summary | Primary Code Modules | Verification Status |
|---|---|---|---|---|
| 1 | **Secure Authentication System** | JWT access tokens + rotating refresh tokens (`rft_u_` / `rft_a_` realm prefixes), isolated `aud` claims (`smart-inventory-user` vs `smart-inventory-admin`), bcrypt password hashing, `FlutterSecureStorage` on mobile, strictly in-memory token store on Web Admin, `/auth/register`, `/auth/login`, `/auth/refresh`, `/auth/logout`, `/auth/change-password`, and isolated `/auth/guest`. | `backend/src/routes/authRoutes.js`, `lib/services/auth_service_impl.dart`, `lib/viewmodels/auth_workspace_viewmodel.dart`, `web_admin/src/api/client.ts` | **VERIFIED** (Unit, Widget, Backend, Live E2E) |
| 2 | **MVVM Dashboard (Reactive UI)** | `Provider` + `ChangeNotifier` MVVM architecture binding `DashboardView` reactively to `InventoryViewModel`, `OperationsViewModel`, `SyncViewModel`, and `AuthWorkspaceViewModel`. Supports pull-to-refresh live API sync + server pull, KPI cards (Catalog SKUs, Low Stock, Active Transfers, Sync Queue), FEFO expiration urgency badges (`EXPIRED` vs `Exp in Xd`), and Quick Actions. | `lib/features/dashboard/dashboard_view.dart`, `lib/viewmodels/*.dart`, `lib/main.dart` | **VERIFIED** (Widget, Emulator, Live E2E) |
| 3 | **Location-Aware Feature (GPS Map & Nearest Facility Locator)** | Native Android Kotlin `LocationManager.getCurrentLocation` (API 30+ active GPS fix with 4-second timeout + `getLastKnownLocation` fallback) exposed over MethodChannel, paired with a pure-Dart Haversine distance & forward-azimuth bearing engine (`GeoDistance`) and an interactive `CustomPainter` coordinate map + Haversine-ranked `#1 NEAREST` facility locator sheet. | `android/.../MainActivity.kt`, `lib/core/domain/geo_distance.dart`, `lib/features/inventory/facility_locator_sheet.dart`, `lib/services/device_features_service.dart` | **VERIFIED** (Unit, Widget, Live Android Emulator GPS) |
| 4 | **Interactive Data Submission (Camera/Gallery + Form Validation)** | Product Creation & Editing forms include strict SKU/Name/Barcode/Low-Stock-Threshold form validation plus an integrated **Camera Capture (`ACTION_IMAGE_CAPTURE`)** and **Gallery Picker (`ACTION_PICK_IMAGES` / `ACTION_GET_CONTENT`)** photo attachment card with safe native JPEG downscaling (`<=1024px`), live `Image.memory` thumbnail preview, and online `/uploads/images` magic-byte upload with offline fallback. | `android/.../MainActivity.kt`, `android/.../AndroidManifest.xml`, `lib/features/inventory/catalog_form_sheets.dart`, `backend/src/routes/uploadRoutes.js` | **VERIFIED** (Widget, Backend Magic-Byte Validation, APK Compilation) |
| 5 | **Local Offline Caching & Persistence** | Offline-first `LocalFileInventoryRepository` storing atomic versioned JSON v2 snapshots (write temp + rename) on app storage plus persistent FIFO Sync Queue with deterministic idempotency keys (`idempotencyKey`) and SHA-256 payload hashes. Automatically detects connectivity transitions via Android `ConnectivityManager.NetworkCallback` EventChannel and drains queued mutations on reconnect. | `lib/data/repositories/local_file_inventory_repository.dart`, `lib/data/repositories/in_memory_inventory_repository.dart`, `lib/viewmodels/sync_viewmodel.dart`, `backend/src/routes/syncRoutes.js` | **VERIFIED** (Disk Restart Persistence Test, Reconnect Auto-Sync Test, Live E2E) |
| 6 | **Asynchronous Notifications** | `SyncViewModel` emits structured `SyncNotificationEvent` notifications over a reactive broadcast stream and dispatches native Android `NotificationCompat` local alerts via `DeviceFeaturesService.showLocalNotification`. `AppShellView` listens asynchronously and renders floating Liquid Glass SnackBar toasts on offline transitions, reconnection auto-sync, sync `ACK`, and conflicts/errors. | `lib/viewmodels/sync_viewmodel.dart`, `lib/features/shell/app_shell_view.dart`, `lib/services/device_features_service.dart`, `android/.../MainActivity.kt` | **VERIFIED** (Integration Test, Widget, APK Compilation) |

---

## 3. UI/UX Design & Multi-Device Adaptation

### 3.1 Visual Design Language — Liquid Glass (Balanced Glass)
Smart Inventory uses a custom, cohesive **Liquid Glass** design system implemented in `lib/core/theme/` (`app_colors.dart`, `app_theme.dart`, `glass_theme.dart`, `app_spacing.dart`, `app_radius.dart`, `app_typography.dart`) and mirrored in the Web Admin CSS tokens (`web_admin/src/styles/app.css`):
- **Soft Blue Gradient Backdrop:** Calm operational gradient surfaces in both Light Mode and Dark Mode that preserve visual hierarchy without fatiguing warehouse operators.
- **Balanced Translucent Cards (`GlassCard`):** Subtle frosted backdrop panels with crisp hairline borders, elevation discipline, and WCAG AA foreground text contrast.
- **Semantic Operational Badges:** Clear visual distinction between `EXPIRED` (critical red), `Exp in Xd` (amber FEFO warning), `Low Stock`, `Quarantined`, `Online / Offline`, `GUEST (READ-ONLY)`, and `#1 NEAREST`.
- **Adaptive Light & Dark Mode:** Instant one-tap theme toggle in the top application bar (`ThemeViewModel`), verified across all 5 navigation tabs and modals.

### 3.2 Multi-Device Responsiveness
- **Compact Phones (`360x640` and standard handsets):** Floating 5-tab bottom navigation bar (`Home`, `Inventory`, `Ops`, `Sync`, `Admin`) with unread/pending notification badge indicators and zero layout overflow.
- **Tablets & Landscape Displays (`>=720dp` / `1024x768`):** Automatically adapts in `AppShellView` to a persistent vertical `NavigationRail` alongside expanded multi-column dashboard KPI grids and breathable detail sheets.
- **Accessibility & Touch Targets:** Minimum `48dp` interactive targets on primary buttons, explicit semantic tooltips/labels (`GPS Facility Map`, `Toggle Light / Dark Mode`, `Close`), and screen-reader-friendly KPI semantics.

---

## 4. Technical Tools and Technologies

| Layer | Technology / Tool | Purpose |
|---|---|---|
| **Mobile App** | Flutter SDK (Dart), `provider`, `flutter_secure_storage`, `http`, `crypto`, `path_provider` | Cross-platform UI, MVVM state management, encrypted token storage, REST client, SHA-256 hashing, atomic local file persistence |
| **Android Native Bridge** | Kotlin (`MainActivity.kt`), `MethodChannel`, `EventChannel`, `LocationManager`, `MediaStore`, `ConnectivityManager`, `NotificationCompat` | Live GPS fix acquisition, Camera capture, Gallery image picker with memory-safe JPEG downscaling, real-time network monitoring, Android local notifications |
| **Backend Services** | Node.js, Fastify, `better-sqlite3` (SQLite WAL), `bcryptjs`, `jsonwebtoken`, `@fastify/cors` | Dual-process REST API (`User Backend :4000` + `Admin Backend :4001`), strict RBAC, idempotent offline sync, immutable audit triggers, CSV export |
| **Web Admin Portal** | React 18, TypeScript, Vite, Vitest, Testing Library | Compulsory administrative dashboard, catalog & movement management, workspace governance, notification center, audit log viewer & CSV export |
| **Testing & Quality** | `flutter test`, `dart analyze`, `node --test`, `vitest`, `tsc --noEmit`, Android Emulator (`emulator-5554`), custom Live Architecture A E2E harness | Full-stack unit, widget, integration, security, live dual-backend E2E, and emulator verification |

---

## 5. System Architecture (Architecture A)

Smart Inventory implements **Architecture A (Dual-Backend Realm Isolation over a Shared Transactional Database)** to separate field mobile operations from administrative governance while preserving single-source-of-truth inventory consistency:

```
+-------------------------------------+       +-------------------------------------+
|   Flutter Android Mobile App        |       |     React + TS Web Admin Portal     |
|  (MVVM Provider + Offline Storage)  |       |  (In-Memory Auth + Governance UI)   |
+------------------+------------------+       +------------------+------------------+
                   | HTTPS / Local HTTP                          | HTTPS / Local HTTP
                   | aud: smart-inventory-user                   | aud: smart-inventory-admin
                   v                                             v
+-------------------------------------+       +-------------------------------------+
|      User Backend (:4000)           |       |      Admin Backend (:4001)          |
|  - Mobile Auth & Guest Sandbox      |       |  - OWNER/MANAGER-only Auth Gate     |
|  - Inventory, Ops, Transfers        |       |  - /admin/overview & Audit Logs     |
|  - Offline /sync/push & /sync/pull  |       |  - Workspace Governance & Roles     |
|  - /uploads/images (Magic-Byte)     |       |  - CSV Exports (Balances/Tx/Audit)  |
|  - Excludes /admin/* (404)          |       |  - Excludes /sync/* (404)           |
+------------------+------------------+       +------------------+------------------+
                   \                                             /
                    \____ Shared SQLite Database (WAL Mode) ____/
                          busy_timeout = 5000ms
                          Immutable SQLite Triggers (audit_logs, POSTED stock_transactions)
```

### Key Architectural Security Controls
1. **Strict JWT Audience & Refresh Realm Isolation:** Tokens issued by User Backend (`rft_u_`, `aud: smart-inventory-user`) are rejected with `401` by Admin Backend (`rft_a_`, `aud: smart-inventory-admin`), and vice versa. Production startup fails fast if `USER_JWT_SECRET === ADMIN_JWT_SECRET`.
2. **Role Enforcement on Admin Login:** `STAFF` accounts authenticate normally on the User Backend (`:4000`) but are rejected with `403` at Admin Backend (`:4001`) login.
3. **Immediate Token Revocation:** `POST /auth/logout` and `POST /auth/change-password` immediately invalidate active access tokens via server-side `token_version` / revocation tracking and rotate refresh tokens.
4. **Android Cleartext Split (`main` vs `debug`):** Release `network_security_config.xml` enforces HTTPS-only (`cleartextTrafficPermitted="false"`), while local development loopback cleartext (`10.0.2.2`, `127.0.0.1`, `localhost`) is strictly scoped to `android/app/src/debug/res/xml/network_security_config.xml`.
5. **Immutable Audit & Ledger Integrity:** SQLite triggers prevent `UPDATE` or `DELETE` on `audit_logs` and `POSTED` `stock_transactions`.

---

## 6. State Management & Application Workflow (CLO 1 & CLO 2)

### 6.1 MVVM State Architecture (`Provider` + `ChangeNotifier`)
All Flutter UI screens remain declarative and thin, observing domain-focused ViewModels registered at app startup (`buildSmartInventoryProviders` in `lib/main.dart`):
- **`AuthWorkspaceViewModel`:** Manages authenticated/guest session state, workspace selection, secure token persistence, workspace switching, and member/role administration.
- **`InventoryViewModel`:** Holds workspace-scoped products, categories, warehouses, geolocated storage locations, stock balances, batch lots, FEFO expiration urgency calculations (`EXPIRED` vs `EXPIRING_SOON`), and search/category/filter queries.
- **`OperationsViewModel`:** Coordinates stock IN/OUT/ADJUST/RESERVE/QUARANTINE/DISPOSAL transactions, inter-warehouse transfers (request -> ship -> receive -> variance approval), and ledger history.
- **`SyncViewModel`:** Owns connectivity state, FIFO offline queue state, manual & automatic sync execution, server snapshot pull, conflict visibility, and the reactive `notificationEvents` broadcast stream.
- **`ThemeViewModel`:** Controls Light/Dark Mode preference across the Liquid Glass theme hierarchy.

### 6.2 Core Application Workflow
1. **Launch & Session Resolution:** App restores encrypted session tokens or starts in isolated **Guest Demo Mode** (`Sign In` / `Register` always available).
2. **Workspace Scoping:** Authenticated users with multiple workspaces choose their active tenant in `WorkspaceSelectorView`; every subsequent API request injects `X-Workspace-Id` and validates tenant membership on the server.
3. **Reactive Operational Loop:** User actions (e.g., creating a SKU with Camera/Gallery photo, posting stock IN/OUT, or opening the GPS Nearest Facility Map) update the local repository and notify ViewModels immediately for zero-lag UI feedback, while queueing server synchronization asynchronously.

---

## 7. Data Workflow & Offline-First Synchronization

### 7.1 Local Offline Storage & Persistence Workflow
1. **Cold-Start Hydration:** `LocalFileInventoryRepository.initializeFromDisk()` reads the versioned JSON v2 workspace snapshot from Android internal application storage.
2. **Atomic Writes:** Every local state mutation writes to a temporary file and atomically renames it over the snapshot file so sudden power loss or app termination cannot corrupt inventory data.
3. **Deterministic Queueing:** When a mutation occurs offline (or before server confirmation), a `SyncQueueItem` is persisted with:
   - Unique UUID `idempotencyKey` (preventing duplicate double-counting on network retries)
   - `payloadHash` (SHA-256 integrity digest)
   - `workspaceId` & entity metadata
4. **Automatic Reconnection & Conflict Handling:**
   - Android `ConnectivityManager.NetworkCallback` emits connectivity state changes via `EventChannel` (`com.smartinventory/connectivity`).
   - Upon transitioning from **Offline -> Online**, `SyncViewModel` automatically dispatches an asynchronous notification (`Connection Restored`), pushes queued operations to `POST /sync/push`, handles `ACK` / `CONFLICT` / `RETRY` server responses, and pulls the latest workspace delta via `GET /sync/pull`.
   - Each outcome emits a `SyncNotificationEvent` triggering both an in-app floating toast SnackBar and a native Android local notification.

---

## 8. Backend REST API & Web Admin Portal Integration

### 8.1 Core REST API Surface
- **Authentication (Both Backends, Realm-Isolated):** `POST /auth/register`, `POST /auth/login`, `POST /auth/guest`, `POST /auth/refresh`, `POST /auth/logout`, `POST /auth/change-password`, `GET /auth/me`
- **Workspace & RBAC:** `GET /workspaces`, `POST /workspaces`, `PATCH /workspaces/:id/archive`, `PATCH /workspaces/:id/reactivate`, `GET/POST /workspaces/:id/members`, `PATCH /workspaces/:id/members/:userId/revoke`, `GET/POST /workspaces/:id/roles`
- **Inventory & Operations:** `GET/POST/PATCH /inventory/products`, `GET/POST /inventory/warehouses`, `GET/POST /inventory/locations`, `GET /inventory/balances`, `GET/POST /inventory/transactions`, `POST /inventory/transfers`, `POST /inventory/transfers/:id/ship|receive|approve-variance`, `POST /inventory/disposals/:id/approve`
- **Offline Sync (User Backend `:4000` only):** `POST /sync/push`, `GET /sync/pull`
- **Media Uploads (User Backend `:4000`):** `POST /uploads/images` (validates real PNG/JPEG/WebP magic bytes and serves signed URLs)
- **Admin Governance & Reports (Admin Backend `:4001`):** `GET /admin/overview`, `GET /reports/dashboard`, `GET /reports/export/balances|transactions|audit` (with CSV formula-injection neutralization), `GET /audit-logs`, `GET/PATCH /notifications`

### 8.2 Compulsory Web Admin Portal (`web_admin/`)
Built with React 18, TypeScript, and Vite, connecting by default to the Admin Backend (`http://localhost:4001`):
- **Authentication & Guest Mode:** Secure in-memory access/refresh token handling (zero writes to `localStorage` or `sessionStorage`) plus read-only Guest Sandbox exploration.
- **Executive Dashboard:** Workspace KPI metrics, Low Stock list, Expiration Tracker distinguishing `EXPIRED` vs `EXPIRING IN Xd` urgency badges, and one-click CSV report exports.
- **Inventory Operations Console:** Product catalog CRUD, stock movements, batch quarantine/disposal review, and inter-warehouse transfer supervision.
- **Governance & Audit Center:** Member invitations/revocations, custom RBAC permissions, immutable audit trail search/filtering, and per-user notification management.

---

## 9. Testing, Verification, and Quality Assurance Results

All automated and emulator verification checks below were executed on the final compliance branch (`feat/mad-assignment-compliance`):

| Verification Suite | Command / Method | Result | Notes |
|---|---|---|---|
| **Backend Automated Suite** | `npm.cmd test` (`backend/`) | **28 / 28 PASS** | Auth, RBAC, Architecture A realm isolation, idempotent sync, SQLite triggers, CSV formula neutralization, uploads, security hardening |
| **Web Admin Unit & Component Suite** | `npm.cmd test` (`web_admin/`) | **21 / 21 PASS** | Auth, Guest read-only guards, SEC-02 in-memory token hardening, expiration urgency badges, workflows, CSV exports |
| **Web Admin Typecheck & Production Build** | `npx.cmd tsc --noEmit && npm.cmd run build` | **PASS** | Clean `dist/` bundle (`307.52 kB` JS, `8.18 kB` CSS) |
| **Flutter Static Analysis** | `dart analyze lib/ test/` | **PASS (0 errors, 0 warnings)** | Only upstream Flutter 3.47+ SDK `material.dart` deprecation info notices |
| **Flutter Unit, Widget & Integration Suite** | `flutter test --no-pub --no-version-check` | **99 / 99 PASS** | Includes `test/mad_essential_features_test.dart` (GeoDistance, GPS Map widget, Camera+Gallery+Validation, Disk Restart Persistence + Reconnect Auto-Sync + Async Notifications); 1 env-gated live E2E runs in live harness |
| **Live Dual-Backend Cross-Platform E2E** | `architecture_a_live_e2e.mjs` (incl. `test/live_backend_e2e_test.dart`) | **7 / 7 PASS** | Live User Backend + Admin Backend WAL propagation, realm isolation, guest guards, live Flutter REST client |
| **Android Debug APK Build** | `flutter build apk --debug --no-pub` | **PASS** | Built `build/app/outputs/flutter-apk/app-debug.apk` (`200,261,767` bytes, Kotlin `MainActivity.kt` compiled cleanly) |
| **Android Emulator Live Verification** | `emulator-5554` (`sdk_gphone16k_x86_64`) | **PASS (0 logcat errors)** | Verified launch, Guest Mode, live Android GPS fix (`Live GPS (GPS)`), Interactive Facility Map & `#1 NEAREST` ranking, Inventory Expiring/QA filter, Light/Dark Mode toggle |
| **Physical Android Device Hardware QA** | Real physical Android handset | **NOT VERIFIED** | No physical Android hardware attached to build environment; requires manual owner check before field deployment |

---

## 10. User System Manuals (CLO 1)

### 10.1 Local Setup & Demonstration Runbook
1. **Configure Environment:** Copy `backend/.env.example` to `backend/.env` and configure development secrets (distinct `USER_JWT_SECRET` and `ADMIN_JWT_SECRET` values; never reuse development placeholders in production).
2. **Start Dual Backends (Architecture A):**
   ```bash
   cd backend
   npm install
   npm run start:all
   ```
   - User Backend starts on `http://localhost:4000` (reachable from Android Emulator at `http://10.0.2.2:4000`).
   - Admin Backend starts on `http://localhost:4001`.
3. **Start Web Admin Portal:**
   ```bash
   cd web_admin
   npm install
   npm run dev
   ```
   - Open `http://localhost:5173` in a modern browser.
4. **Install & Launch Android Mobile App:**
   - Install `build/app/outputs/flutter-apk/app-debug.apk` onto an Android emulator or Android 10+ device (`adb install -r build/app/outputs/flutter-apk/app-debug.apk`), or run `flutter run`.
   - Use **Continue as Guest (Read-Only)** for instant zero-credential exploration, **Register** to create a new account + personal workspace, or sign in with locally provisioned test accounts defined in `backend/src/db/seed.js` (credentials intentionally omitted from documentation).

### 10.2 Mobile Application User Manual
1. **Sign In / Register / Guest Mode:** Launch Smart Inventory, choose **Guest Mode** for read-only sandbox preview, tap **Register** to create a personal workspace, or sign in with workspace credentials.
2. **Home Dashboard:** View real-time KPI cards (`Catalog SKUs`, `Low Stock`, `Active Transfers`, `Sync Queue`), swipe down to **Pull-to-Refresh** (pushes pending offline mutations and pulls fresh server data), or tap **Quick Actions**.
3. **GPS Facility Map & Nearest Facility Locator:** Tap **Nearest Facility** on the Dashboard (or the GPS map icon in the Inventory header). Grant location permission to acquire a live GPS fix, view your position relative to geolocated warehouse bins on the interactive coordinate map, and inspect the Haversine-ranked `#1 NEAREST` storage facility.
4. **Inventory Catalog & Photo Attachments:** Open the **Inventory** tab to search by SKU/name/barcode or filter by `All`, `Low Stock`, `Expiring / QA`, or `Batch Tracked`. Tap **Add SKU** (authenticated roles) to create a product with strict field validation and attach a product photo via **Capture Photo (Camera)** or **Gallery** with instant thumbnail preview.
5. **Stock Operations & Transfers:** Open the **Ops** tab to record `IN`, `OUT`, `ADJUST`, `RESERVE`, `QUARANTINE`, or `DISPOSAL` transactions and manage inter-warehouse transfers.
6. **Offline Sync & Async Notifications:** Open the **Sync** tab to inspect queued operations, toggle connectivity diagnostics, or tap **Sync Now**. Asynchronous floating toast notifications and Android local alerts automatically notify you when going offline, reconnecting, completing sync acknowledgements, or detecting conflicts.
7. **Theme & Workspace Administration:** Use the top-right Sun/Moon button to switch between **Light Mode** and **Dark Mode**. Open **Admin** to inspect notifications, device diagnostics (`GPS`, `Camera`, `Gallery`, `Local Alert`), workspace members, or sign out.

### 10.3 Web Admin Portal User Manual
1. **Sign In (OWNER / MANAGER):** Navigate to the Web Admin portal, enter Owner or Manager credentials (Staff accounts are blocked by Admin Backend policy), or click **Explore Guest Demo**.
2. **Dashboard & Expiration Monitoring:** Review tenant-wide stock value, low-stock items, and FEFO expiry urgency (`EXPIRED` in red vs `EXPIRING IN Xd` in amber). Click **Export Balances CSV**, **Export Transactions CSV**, or **Export Audit CSV** to download spreadsheet-safe reports.
3. **Inventory & Operations Governance:** Create/edit catalog SKUs, approve pending disposals, and review transfer variances.
4. **Workspace & Security Administration:** Invite or revoke workspace members, configure custom role permissions, mark notifications as read, and inspect immutable audit trails.

---

## 11. Final Submission Deliverables Checklist

| Deliverable | Required Format | Current Location / Status | Action Needed Before Upload |
|---|---|---|---|
| **Source Code Repository** | Public GitHub Repository | Local Git branch `feat/mad-assignment-compliance` | Owner to review, merge, and push to public GitHub repository |
| **Installable Mobile App** | Android `.apk` | `build/app/outputs/flutter-apk/app-debug.apk` (**VERIFIED BUILT**) | Owner to test on physical Android device & upload APK to Google Drive |
| **Technical Report (PDF)** | `.pdf` containing Public GitHub link | `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf` (**GENERATED**) | Owner to fill team names/IDs & final GitHub URL, then regenerate/export final PDF |
| **Google Drive Submission Folder** | APK + Technical Report PDF | External upload intentionally blocked by governance | Owner to upload final APK and finalized PDF to course Drive folder |
