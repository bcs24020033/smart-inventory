# CSS3344 Mobile Application Development — Final Technical Report
## Smart Inventory: Offline-First Multi-Tenant Inventory & Expiration Tracker

- **Course:** CSS3344 Mobile Application Development (SEP 2025/2026)
- **Project Title:** Smart Inventory — Offline-First Inventory & Expiration Tracker
- **Target Scope:** Shared Multi-Tenant Retail & Warehouse Inventory Management (personal inventory scenarios excluded)
- **Mobile Application:** Flutter / Dart Android Application (MVVM / `ChangeNotifier`, SQLite + Drift v2, `FlutterSecureStorage`, Kotlin Native Platform Channels)
- **Backend Architecture:** Architecture A Dual Node.js REST API Backends (**User Backend `:4000`** + **Independent Admin Backend `:4001`**) over Unified Async `DatabaseAdapter`
- **Web Admin Platform:** Python **Streamlit Web Admin** (`streamlit_admin/app.py`, 11 pages, direct PostgreSQL 17 integration; replaces legacy React `web_admin/`)
- **Database Platform:** **Supabase PostgreSQL 17** (26 tables, 21 forced RLS policies) + Local Mobile **SQLite + Drift v2** (21 tables, 3 DAOs)
- **GitHub Repository:** `https://github.com/bcs24020033/smart-inventory`
- **Verified Local Branch / HEAD:** `feature/streamlit-web-admin-migration` @ `b1bf23630ecec97c9072854cf85f5b2f7f5f3746` *(local-only; `origin/main` is at `7b19f77`; uncommitted security/documentation updates pending owner commit/push approval)*
- **Report Date:** December 2026

> **Academic Integrity, Source Brief & Evidence Notice:**
> 1. **Team Metadata:** Team member names, student IDs, individual responsibilities, and peer evaluation details remain explicit placeholders to be filled by the project owner/team—no personal contributions were fabricated from Git history.
> 2. **Original Assignment Brief Location:** The external Word brief (`MAD Group Assignment 2026.docx`) is not stored inside this Git repository. Course requirements and marking areas were cross-referenced from the repository's extracted compliance baseline (`docs/final_handover/MAD_ASSIGNMENT_FINAL_COMPLIANCE_REPORT.md`) and explicit assignment guidelines.
> 3. **Visual Evidence & Deployment Transparency:** All embedded Streamlit Web Admin screenshots are real captures from `streamlit_admin/app.py` running locally against an isolated synthetic SQLite demo database. Flutter Android mobile screenshots (`8` required screens) have not yet been captured in this pass and are tracked honestly in `docs/final_handover/SCREENSHOT_AND_EVIDENCE_CHECKLIST.md`. Public cloud hosting (`Render`/`Railway`, `Streamlit Community Cloud`) is **NOT YET DEPLOYED**, and production Supabase RLS runtime activation (`proposed_004`, `proposed_005`, `DB_USE_APP_ROLE=true`) is **NOT APPROVED**.

---

## 1. Introduction (CLO 1)

### 1.1 Team Composition & Contributions *(Owner Input Required)*

| # | Full Name | Student ID | Assigned Role | Key Contributions |
|---|---|---|---|---|
| 1 | `[Group Member 1 Name]` | `[Student ID]` | `[To be completed by team]` | `[To be completed by team]` |
| 2 | `[Group Member 2 Name]` | `[Student ID]` | `[To be completed by team]` | `[To be completed by team]` |
| 3 | `[Group Member 3 Name]` | `[Student ID]` | `[To be completed by team]` | `[To be completed by team]` |
| 4 | `[Group Member 4 Name]` | `[Student ID]` | `[To be completed by team]` | `[To be completed by team]` |

*Peer Evaluation:* `[To be completed separately via official course submission process]`

### 1.2 Project Background & Problem Statement
Retail outlets, multi-branch depots, and warehouse operations rely on accurate stock counts, lot/batch traceability, First-Expired-First-Out (FEFO) expiration monitoring, inter-location stock transfers, and quality-assurance quarantines. Warehouse aisles, basement stockrooms, and cold-storage rooms frequently suffer from intermittent or absent network connectivity. Manual paper tally sheets and disconnected spreadsheets cause stockouts, missed expiry dates, unrecorded disposals, weak accountability across multi-user teams, and synchronization conflicts when staff work simultaneously offline.

### 1.3 Project Objectives
1. Build an **offline-first Flutter Android application** backed by **SQLite + Drift v2** (`21` tables, `3` DAOs, WAL mode) delivering exact fixed-point inventory arithmetic (`SCALE = 1,000,000`), FEFO batch expiry tracking, native Android GPS nearest-facility mapping, camera/gallery photo submission with validation, FIFO offline mutation queuing, and asynchronous notifications.
2. Implement **Dual-Portal Mobile Authentication** separating standard user operations (**User Backend `:4000`**, audience `smart-inventory-user`) from administrative oversight (**Independent Admin Backend `:4001`**, audience `smart-inventory-admin`) with strict server-side RBAC enforcement.
3. Deliver a full-featured **Python Streamlit Web Admin** (`streamlit_admin/`) providing multi-workspace executive dashboards, catalog/warehouse/inventory/expiration management, user/role governance, formula-safe CSV exports, and immutable audit logs over PostgreSQL 17.
4. Establish strong multi-tenant data isolation and database integrity across **Supabase PostgreSQL 17** (`26` tables, partial unique indexes, immutability triggers, and `21` forced Row-Level Security policies verified in isolated PostgreSQL 17 tests).

### 1.4 Project Scope
- **In Scope:** Shared multi-user, multi-workspace retail and warehouse inventory management; Android mobile application (`Flutter`); User & Admin REST APIs (`Node.js` / `Fastify 5`); Web Admin portal (`Python Streamlit`); local offline persistence (`SQLite + Drift v2`) with automatic reconnect sync; shared cloud schema (`Supabase PostgreSQL 17`); Liquid Glass (**Balanced Glass** with Soft Blue Gradient backdrop and Adaptive Light/Dark themes) UI design.
- **Out of Scope:** Personal/household inventory scenarios; iOS/macOS native deployment; Google Play Store release publication; live production RLS SQL activation or public cloud hosting deployment without separate owner approval.

---

## 2. Requirements Specification

### 2.1 Functional Requirements

| ID | Category | Requirement Description | Target Layer |
|---|---|---|---|
| **FR-01** | Authentication | Provide separate **User Login** (`:4000`) and **Admin Login** (`:4001`) flows, self-registration (`User` only), isolated read-only Guest Demo (`User` non-prod), token refresh rotation, immediate logout revocation, and password change. | Mobile, Backend, Streamlit |
| **FR-02** | Authorization | Enforce server-side RBAC (`OWNER`, `ADMIN`, `MANAGER`, `STAFF`, `GUEST`) with isolated JWT audiences; selecting Admin Login never grants privileges automatically, and `STAFF`/`GUEST` are rejected with HTTP `403`. | Backend, Streamlit |
| **FR-03** | Multi-Workspace | Isolate all business records by `workspace_id`; support workspace switching, `OWNER`-only workspace archive/reactivate (`HTTP 423` read-only lock), and custom RBAC roles. | Mobile, Backend, Streamlit |
| **FR-04** | MVVM Dashboard | Display reactive KPI cards (SKUs, stock health, low-stock alerts, FEFO expired/expiring counts), pull-to-refresh sync, and workspace status using `Provider` + `ChangeNotifier`. | Mobile |
| **FR-05** | Location-Aware | Acquire live Android GPS/FUSED coordinates via native `LocationManager`, compute Haversine distance/bearing to storage facilities, and render an interactive coordinate map highlighting `#1 NEAREST`. | Mobile (`MainActivity.kt` + Dart) |
| **FR-06** | Data Submission | Provide validated SKU/product creation & editing forms with native Android **Camera** capture and **Gallery** picker, JPEG downscaling (`<=1024px`), preview, and magic-byte verified upload (`/uploads/images`). | Mobile, Backend |
| **FR-07** | Inventory & FEFO | Support exact fixed-point (`10^6`) Stock IN/OUT/ADJUST, unit & versioned packaging conversions, lot/batch expiry tracking, quarantine holds (`D05`), reservations (`D06`), dual-control disposals (`RBAC-02`), immutable reversals (`D07`), and multi-event transfers with variance (`D20`). | Mobile, Backend, Streamlit |
| **FR-08** | Offline Caching & Sync | Persist workspace state locally in SQLite + Drift v2 (`21` tables), queue offline mutations in FIFO order with `Idempotency-Key` + `X-Payload-Hash`, pull incremental `?since=` deltas, auto-sync on Android connectivity restore, and resolve `409` conflicts (`Keep Server` / `Rebase & Retry`). | Mobile, Backend |
| **FR-09** | Notifications | Deliver reactive in-app Liquid Glass SnackBar notifications and native Android `NotificationCompat` alerts (`smart_inventory_alerts` channel) for offline/reconnect/sync/expiry events. | Mobile |
| **FR-10** | Web Admin Portal | Provide an 11-page Streamlit Web Admin covering Dashboard, Inventory, Products, Categories, Warehouses & Locations, Stock Movements & Transfers, Expiration & Quarantine, Users & Roles, Workspaces & Governance, Reports/CSV, and `OWNER`/`ADMIN`-gated Audit Logs. | Streamlit Web Admin |

### 2.2 Non-Functional Requirements

| ID | Attribute | Specification |
|---|---|---|
| **NFR-01** | Security & Privacy | Scrypt password hashing, `128`-char password cap, `FlutterSecureStorage` on mobile, per-session `st.session_state` isolation on Streamlit, bounded rate limiting, CSV formula neutralization, zero secrets committed to Git. |
| **NFR-02** | Offline Resilience | Core read/write field operations remain usable offline and survive app cold restarts via SQLite WAL mode with startup integrity verification (`PRAGMA quick_check`) and corrupt-DB quarantine/rebuild. |
| **NFR-03** | Data Integrity | Exact integer-scaled (`1,000,000`) quantities prevent floating-point drift; database triggers block updates/deletes on `POSTED` `stock_transactions` and `audit_logs`; optimistic locking (`If-Match`) prevents silent overwrites. |
| **NFR-04** | Usability & Responsiveness | Cohesive Liquid Glass (Balanced Glass, Soft Blue Gradient) UI with instant Light/Dark mode switching and zero overflow across compact phones (`360x640`, bottom navigation) and tablets (`1024x768`, `NavigationRail`). |
| **NFR-05** | Tenant Isolation | Cross-workspace reads/writes blocked at both application authorization (`withAuthorizedWorkspace`) and PostgreSQL RLS (`21` tenant tables under `smart_inventory_app`, verified in isolated PG17). |

### 2.3 User Roles & Permissions Matrix

| Role | Mobile User Portal (`:4000`) | Mobile Admin Console (`:4001`) | Streamlit Web Admin | Key Capabilities |
|---|---|---|---|---|
| **OWNER** | Allowed | Allowed | Allowed | Full workspace governance, invite/update/revoke members, custom RBAC roles, archive/reactivate workspace, audit logs, disposal approvals, full catalog & inventory operations. |
| **ADMIN** | Allowed | Allowed | Allowed | Operational administration, member invites (non-OWNER escalation guarded), audit logs, reports/CSV, catalog, warehouses, transfers, quarantine & disposal approval (peer-only). |
| **MANAGER** | Allowed | Allowed | Allowed | Catalog, warehouses, batches, stock movements, transfers, reservations, reports/CSV; denied Audit Logs (`audit:read`) and OWNER-only governance. |
| **STAFF** | Allowed | **Blocked (`403`)** | **Blocked** | Offline-first field operations (stock IN/OUT/TRANSFER/ADJUST, GPS facility locator, camera/gallery submission, local sync queue). |
| **GUEST** | Demo Workspace Only *(disabled in prod)* | **Blocked (`403`)** | **Blocked** | Strictly read-only exploration of isolated `ws_guest_demo` in non-production environments; zero access to real tenant workspaces. |

---

## 3. System Architecture

### 3.1 Overall Architecture Topology
Smart Inventory uses **Architecture A** (realm-isolated dual Node.js REST backends for mobile traffic) paired with a **Python Streamlit Web Admin** connecting directly to the shared **Supabase PostgreSQL 17** database via `psycopg` connection pooling and transaction-local RLS context:

```
+-------------------------------------------------------------------+      +--------------------------------------------------------+
|              Flutter Android Mobile App (lib/, android/)          |      |         Python Streamlit Web Admin (streamlit_admin/)  |
|  - MVVM (Provider + 6 ChangeNotifier ViewModels)                  |      |  - 11 Admin & Governance Pages (st.session_state)      |
|  - Liquid Glass UI (Balanced Glass, Soft Blue, Light/Dark)        |      |  - OWNER / ADMIN / MANAGER login gate (scrypt/GoTrue)  |
|  - Local SQLite + Drift v2 (21 tables, 3 DAOs, WAL, FIFO Queue)   |      |  - Live session revocation check on every render       |
|  - Native Kotlin MethodChannel/EventChannel (GPS, Camera, Notif)  |      |  - Formula-safe CSV exports & Plotly visualizations    |
|  - User Login (:4000)  |  Admin Login (:4001, 4-tab Admin UI)     |      +---------------------------+----------------------------+
+---------------+----------------------------------+----------------+                                  |
                | JWT aud: smart-inventory-user    | JWT aud: smart-inventory-admin                    | Direct TLS SQL Pool
                | (rft_u_*, FlutterSecureStorage)  | (rft_a_*, FlutterSecureStorage)                   | (psycopg, RLS ctx)
                v                                  v                                                   |
+-------------------------------+  +----------------------------------+                                |
|   Node.js User Backend :4000  |  | Node.js Admin Backend :4001      |                                |
|   (Fastify 5, 46 routes)      |  | (Fastify 5, 52 routes)           |                                |
|   - Auth, Register, Guest     |  | - OWNER/ADMIN/MANAGER gate ONLY  |                                |
|   - Catalog, Inventory, Ops   |  | - Blocks STAFF/GUEST/Register 403|                                |
|   - Uploads, Reports (no aud) |  | - /admin/*, /audit-logs, CSV     |                                |
|   - /sync/pull & /mutations   |  | - Excludes /sync/* (404)         |                                |
|   - Excludes /admin/* (404)   |  | - withAuthorizedWorkspace() RLS  |                                |
+---------------+---------------+  +----------------+-----------------+                                |
                \                                   /                                                  |
                 +---- Unified Async DatabaseAdapter +-------------------------------------------------+
                                   | (PostgreSQL 17 prod / SQLite dev-test)
                                   v
+-------------------------------------------------------------------------------------------------------------------+
|                        Shared Cloud Database: Supabase PostgreSQL 17 (26 Tables)                                  |
|  - Applied Migrations: 001_initial_schema, 002_rls_and_workspace_isolation, 003_seed_reference_data               |
|  - Partial Unique Indexes (Groups A/B/C, Barcode), PL/pgSQL Immutability Triggers, 21 Forced RLS Policies         |
|  - Runtime Role Note: proposed_004 & proposed_005 verified in isolated PG17; NOT YET APPROVED for production DB   |
+-------------------------------------------------------------------------------------------------------------------+
```

### 3.2 Component Responsibilities & API Communication
- **Flutter Android Mobile App (`lib/`):** Entrypoint `lib/main.dart` opens `smart_inventory_drift_v2.sqlite` via `DatabaseService`, wraps it in `DriftInventoryRepository`, and injects `HttpRestApiService` instances for User (`API_BASE_URL`, default `http://10.0.2.2:4000/api/v1`) and Admin (`ADMIN_API_BASE_URL`, default `http://10.0.2.2:4001/api/v1`) with `allowLocalFallback: false` in live HTTP mode. Release Android `network_security_config.xml` strictly forbids cleartext HTTP (`cleartextTrafficPermitted="false"`).
- **Node.js Dual Backends (`backend/src/`):** Share one codebase (`app.js`, `databaseAdapter.js`, `rbac.js`, and 7 route modules) instantiated with `serviceRole: 'user'` (`server.js`, `46` routes) or `serviceRole: 'admin'` (`adminServer.js`, `52` routes). Across both apps there are **`54` unique `(METHOD, path)` endpoints** (`45` path templates, `98` total registrations), of which **`44` unique endpoints (`78` registrations)** are workspace-scoped.
- **Python Streamlit Web Admin (`streamlit_admin/`):** Stateless `@st.cache_resource` caches only the DB service container (`_cached_pg_services`); every authenticated user's `AdminSession` and workspace selection lives strictly inside per-browser `st.session_state`. Legacy `web_admin/` (React 19 + Vite) remains in the repository as superseded historical code.

### 3.3 Offline-First Synchronization Architecture
1. Local writes update Drift SQLite immediately and append a serialized command to `sync_queue_items` (FIFO) tagged with an IETF `Idempotency-Key` and SHA-256 `X-Payload-Hash` (`lib/core/domain/sha256.dart`).
2. `MainActivity.kt` streams Android `ConnectivityManager.NetworkCallback` transitions over `EventChannel('com.smartinventory/connectivity_events')` to `ConnectivityServiceImpl` and `OfflineSyncEngine`.
3. On reconnect (or manual pull-to-refresh), `OfflineSyncEngine` pushes queued mutations to `POST /api/v1/sync/mutations` (server deduplicates via `sync_idempotency_keys` and wraps each operation in a savepoint under `withAuthorizedWorkspace`), then pulls incremental changes via `GET /api/v1/sync/pull?since=<cursor>&deviceId=<id>` into `sync_checkpoints`.
4. HTTP `409 VERSION_CONFLICT` payloads are stored in `sync_queue_items.conflict_server_payload_json` so users explicitly choose **Keep Server** or **Rebase & Retry** without silent data loss.

---

## 4. Database Design

### 4.1 Entity-Relationship Overview (`26` PostgreSQL Tables / `21` Drift Tables)

```
users (global) ──┬──< refresh_tokens (session rotation & revocation)
                 ├──< workspace_memberships >── workspaces (ACTIVE | ARCHIVED | DELETED)
                 │          │                        │
                 │          └──> custom_roles        ├──< warehouses ──< storage_locations (GPS lat/lng)
                 ├──< notification_reads             ├──< categories ──< products ──< product_packaging_configurations
                 └──< sync_cursors                   │                      │
                                                     │                      ├──< physical_batches (expiry, quarantine)
units_of_measure ──< unit_conversions                │                      ├──< inventory_balances (on_hand, reserved)
       │                                             │                      ├──< inventory_reservations (expires_at)
       └──> products / packaging_configs             │                      ├──< stock_transactions (IMMUTABLE POSTED)
                                                     │                      │        ├── transaction_unit_snapshots
                                                     │                      │        └── transaction_reversals
                                                     │                      └──< stock_transfers (ship/recv/variance)
                                                     ├──< audit_logs (IMMUTABLE APPEND-ONLY)
                                                     ├──< notifications ──< notification_reads
                                                     ├──< sync_idempotency_keys
                                                     └──< uploaded_files
```

*(Full Mermaid ERD and column dictionary are maintained in `docs/database/FINAL_ERD.md` and `docs/database/POSTGRESQL_SCHEMA.md`.)*

### 4.2 Cloud PostgreSQL 17 vs. Local SQLite + Drift v2 Parity

| Layer | Engine & Schema Version | Tables | Key Structural & Integrity Controls |
|---|---|---|---|
| **Cloud / Server Primary** | Supabase PostgreSQL 17 (`migrations 001`–`003`) | `26` | Partial unique indexes (Group A batched/non-batched balances, Group B active packaging config, Group C active membership, non-empty barcode per workspace); PL/pgSQL immutability triggers on `stock_transactions` (`POSTED`) & `audit_logs`; `21` `ENABLE` + `FORCE ROW LEVEL SECURITY` policies for role `smart_inventory_app`; `7` seeded UOMs + `4` rational conversions. |
| **Local Mobile Store** | SQLite + Drift v2 (`SmartInventoryDatabase`, `schemaVersion = 2`) | `21` | `3` typed DAOs (`CatalogAndWorkspaceDao`, `InventoryLedgerDao`, `SyncQueueDao`); `PRAGMA foreign_keys = ON`, `PRAGMA journal_mode = WAL`, `v1 -> v2` migration preserving rows, matching Group A/B/C & barcode partial unique indexes, `verifyIntegrity()` (`PRAGMA quick_check`) + automatic corrupt-file quarantine/rebuild in `DatabaseService`, plus local-only `sync_queue_items`, `sync_checkpoints`, and `local_app_metadata`. |

---

## 5. System Implementation

### 5.1 Six Essential MAD Features (Mobile Application)

| # | Essential Feature | Actual Implementation Modules | Key Technical Details |
|---|---|---|---|
| **1** | **Secure Authentication System** | `lib/features/auth/login_view.dart`, `lib/services/auth_service_impl.dart`, `lib/services/secure_storage_service.dart`, `lib/features/admin/mobile_admin_console_view.dart` | Realm-isolated `AuthRealm.user` (`:4000`) & `AuthRealm.admin` (`:4001`) tokens stored in `FlutterSecureStorage`; separate Login/Register/Guest tabs in User Mode (Register & Guest hidden in Admin Mode); server-side `403` rejection for `STAFF`/`GUEST` on Admin Login; `allowLocalFallback: false` in live HTTP mode. |
| **2** | **Dashboard (MVVM Architecture)** | `lib/features/dashboard/dashboard_view.dart`, `lib/features/shell/app_shell_view.dart`, `lib/viewmodels/*.dart` | `MultiProvider` binds 6 `ChangeNotifier` ViewModels (`ThemeViewModel`, `AuthWorkspaceViewModel`, `AdminPortalViewModel`, `InventoryViewModel`, `OperationsViewModel`, `SyncViewModel`) to reactive KPI cards, FEFO expiry lists (`EXPIRED` vs `Exp in Xd`), pull-to-refresh sync, and responsive bottom nav / `NavigationRail`. |
| **3** | **Location-Aware Functionality** | `android/.../MainActivity.kt`, `lib/services/device_features_service.dart`, `lib/core/domain/geo_distance.dart`, `lib/features/inventory/facility_locator_sheet.dart` | Kotlin `LocationManager` requests runtime fine/coarse location permissions and invokes API 30+ `getCurrentLocation` (4s timeout + recent `getLastKnownLocation` fallback) over `MethodChannel`; pure-Dart Haversine formula ranks storage locations (`#1 NEAREST`) on a `CustomPainter` coordinate map. |
| **4** | **Interactive Data Submission (Camera/Gallery + Validation)** | `android/.../MainActivity.kt`, `lib/features/inventory/catalog_form_sheets.dart`, `backend/src/routes/uploadRoutes.js` | Form validation enforces required SKU, name, barcode, and numeric low-stock thresholds; native Android `ACTION_IMAGE_CAPTURE` and `ACTION_PICK_IMAGES`/`ACTION_GET_CONTENT` downscale JPEGs to `<=1024px` Base64 with live `Image.memory` preview and server-side magic-byte/5 MB validation. |
| **5** | **Local Offline Caching & Synchronization** | `lib/data/local/app_database.dart`, `lib/data/repositories/drift_inventory_repository.dart`, `lib/services/offline_sync_engine.dart`, `lib/core/domain/sync_queue_scheduler.dart` | Full workspace data persisted locally in `smart_inventory_drift_v2.sqlite`; offline movements queue in FIFO `sync_queue_items`, auto-flush on Android `NetworkCallback` restore with `Idempotency-Key` + `X-Payload-Hash`, and surface `409` conflict resolution dialogs. |
| **6** | **Asynchronous Notifications** | `lib/viewmodels/sync_viewmodel.dart`, `lib/features/shell/app_shell_view.dart`, `android/.../MainActivity.kt` | `SyncViewModel` emits `SyncNotificationEvent` notifications on offline/online/sync/conflict state changes, rendering floating Liquid Glass SnackBars and dispatching Android `NotificationCompat` alerts (`smart_inventory_alerts` channel with API 33+ `POST_NOTIFICATIONS` permission check). |

### 5.2 Liquid Glass UI Design System & Adaptive Themes
Implemented in `lib/core/theme/` (`app_theme.dart`, `app_colors.dart`, `glass_theme.dart`) and `lib/views/components/` (`glass_card.dart`, `glass_button.dart`, `status_chip.dart`, `glass_ui_kit.dart`): uses **Balanced Glass** translucent cards with hairline borders over a **Soft Blue Gradient** backdrop, semantic urgency badges, and persistent **Light / Dark Mode** switching (`ThemeViewModel`). Responsive tests verify zero layout overflow on `360x640` phones and `1024x768` tablets.

### 5.3 Node.js REST API & Streamlit Web Admin Implementation
- **Node.js Backend (`backend/src/`):** 7 route modules (`authRoutes.js`, `workspaceRoutes.js`, `catalogRoutes.js`, `inventoryRoutes.js`, `reportRoutes.js`, `uploadRoutes.js`, `syncRoutes.js`), domain services (`inventoryService.js`, `transferService.js`), and `withAuthorizedWorkspace` RLS wrapper.
- **Streamlit Web Admin (`streamlit_admin/`):** Entrypoint `app.py` routes authorized sessions across `11` pages (`dashboard`, `inventory`, `products`, `categories`, `warehouses`, `stock_movements`, `expiration`, `users`, `workspaces`, `reports`, and `audit_logs` gated by `audit:read`), backed by `auth_service.py`, `catalog_service.py`, `inventory_service.py`, `admin_service.py`, `report_service.py`, and `supabase_client.py`.

---

## 6. User Interface & Visual Evidence

### 6.1 Flutter Android Mobile Interfaces *(Real Screenshots Pending Owner Capture)*
The Flutter Android application implements the following screens across Light and Dark themes: **Login (`LoginView` with User/Admin portal selector)**, **Dashboard (`DashboardView`)**, **Inventory (`InventoryView`)**, **Product Details (`ProductDetailSheet`)**, **Camera/Gallery Product Form (`CatalogFormSheets`)**, **Nearest Facility GPS Map (`FacilityLocatorSheet`)**, **Operations & Transfers (`OperationsView`)**, **Offline Sync Monitor (`SyncMonitorView`)**, and **Mobile Admin Console (`MobileAdminConsoleView`)**.

> **Evidence Transparency:** Because no Android Emulator or physical Android handset was connected during this documentation pass (`adb devices` = 0), **0 / 8 mobile screenshots** are embedded here. No synthetic mockups were generated. Exact capture instructions for all 8 screens are recorded in `docs/final_handover/SCREENSHOT_AND_EVIDENCE_CHECKLIST.md`.

### 6.2 Python Streamlit Web Admin Interfaces *(Real Local Captures)*
The screenshots below were captured directly from `streamlit_admin/app.py` (`Streamlit 1.52.2`) running locally against an isolated synthetic SQLite test database (zero production credentials or data).

![Streamlit Web Admin Login Screen](screenshots/streamlit_01_login.png)
*Figure 6.1: Streamlit Web Admin Login (`streamlit_admin/app.py`) — Role-gated portal for `OWNER`, `ADMIN`, and `MANAGER` accounts with per-session isolation diagnostics.*

![Streamlit Web Admin Dashboard Overview](screenshots/streamlit_02_dashboard.png)
*Figure 6.2: Streamlit Web Admin Dashboard Overview — Workspace switcher, active role badge, KPI overview, and executive navigation sidebar.*

![Streamlit Web Admin Inventory Management](screenshots/streamlit_03_inventory.png)
*Figure 6.3: Streamlit Web Admin Inventory Management — Workspace-scoped SKU stock balances, storage locations, and batch quantities.*

![Streamlit Web Admin Users and Roles](screenshots/streamlit_04_users_roles.png)
*Figure 6.4: Streamlit Web Admin Users & Roles — Multi-tenant workspace membership list, RBAC roles, and role governance controls.*

![Streamlit Web Admin Workspaces and Governance](screenshots/streamlit_05_workspaces.png)
*Figure 6.5: Streamlit Web Admin Workspaces & Governance — Multi-workspace administration and `OWNER`-only workspace lifecycle management.*

![Streamlit Web Admin Reports and CSV Exports](screenshots/streamlit_06_reports.png)
*Figure 6.6: Streamlit Web Admin Reports & CSV Exports — Formula-injection-neutralized CSV export controls and operational reporting.*

![Streamlit Web Admin Audit Logs](screenshots/streamlit_07_audit_logs.png)
*Figure 6.7: Streamlit Web Admin Audit Logs — Immutable append-only audit trail restricted to `OWNER` and `ADMIN` roles (`audit:read`).*

---

## 7. Testing and Verification

### 7.1 Testing Methodology & Environment
Verification follows a four-layer automated pyramid executed locally on Windows (`Node.js 24`, `Python 3.11.9 / pytest 8.4.2`, `Flutter SDK` / `Dart`, and embedded PostgreSQL 17 via `@electric-sql/pglite`):
1. **Unit Testing:** Fixed-point quantity math, Haversine GPS distance, SHA-256 hashing, RBAC matrices, CSV formula sanitization, and scrypt cross-compatibility between Node.js and Python.
2. **Widget & UI Integration Testing:** Flutter `testWidgets` across Light/Dark themes, phone (`360x640`) & tablet (`1024x768`) layouts, Drift v2 migrations/corruption quarantine, FIFO offline queue, and Streamlit `AppTest` smoke flows.
3. **API & Cross-Tenant Integration Testing:** Fastify HTTP injection for Architecture A (`:4000` vs `:4001`), JWT audience isolation, BOLA/BFLA, idempotent sync replays, and PostgreSQL 17 migrations `001`–`003`.
4. **Isolated PostgreSQL 17 RLS Security Regression:** Real PostgreSQL 17 policy execution under `SET LOCAL ROLE smart_inventory_app`, testing all `21` tenant tables, connection-pool rollback/eviction, and `OWNER` workspace lifecycle rules.

### 7.2 Reconciled Automated Test Results (`2026-12-17` Fresh Execution)
A prior summary discrepancy (`212` vs `228`) was formally reconciled in `docs/final_handover/TEST_COUNT_RECONCILIATION_REPORT.md`: **`228` double-counted** the `16` PostgreSQL 17 RLS security scenarios, which execute *inside* `7` Backend `node:test` cases and `4` Streamlit `pytest` cases. The canonical non-overlapping counts are:

| # | Component (Test Files) | Runner & Environment | Declared | Passed | Failed | Skipped | Stack Status |
|---|---|---|---:|---:|---:|---:|---|
| 1 | **Flutter Mobile App** (`22` files) | `flutter test --no-pub --no-version-check` (Local VM + temp Drift SQLite) | 117 | **116** | 0 | **1** | Active |
| 2 | **Node.js Dual Backend** (`10` files) | `npm.cmd test` (Local SQLite + isolated embedded PG17 `pglite`) | 42 | **42** | 0 | 0 | Active |
| 3 | **Streamlit Web Admin** (`6` files) | `pytest streamlit_admin/tests -v` (Local Python 3.11 + temp SQLite) | 33 | **33** | 0 | 0 | Active |
| — | **Subtotal — Active Submission Stack** (`38` files) | **Local / Isolated** | **192** | **191** | **0** | **1** | **Active Stack** |
| 4 | **Legacy React Web Admin** (`5` files) | `npm.cmd test` (`vitest run`, jsdom) | 21 | **21** | 0 | 0 | Superseded Legacy |
| — | **Grand Total — All Repo Suites** (`43` files) | **Local / Isolated** | **213** | **212** | **0** | **1** | **All Suites** |

### 7.3 Non-Additive Security Overlays, Static Analysis & Dependency Audits

| Check | Command | Result | Classification |
|---|---|---|---|
| **Isolated PG17 RLS Security Regression** *(subset of Rows 2 & 3)* | `node --test test/rls_runtime_security.test.js test/rls_complete_remediation.test.js` | **7/7 suites (`16/16` mandatory scenarios) PASS** (`19.03s`) | Isolated Test DB |
| **Flutter Static Analysis** | `flutter analyze --no-pub` | **0 errors, 0 warnings** (`42` info notices, `38` from pre-release Flutter `3.47` SDK `material.dart` deprecation) | Local Static |
| **Streamlit Bytecode Check** | `python -m compileall -q streamlit_admin` | **0 errors** | Local Static |
| **Legacy `web_admin` TypeScript** | `npx.cmd tsc --noEmit` | **0 errors** | Local Static |
| **Backend `npm audit`** | `npm.cmd audit --omit=dev` & `npm.cmd audit` | **0 vulnerabilities** (prod & dev) | Local Dependency Audit |
| **Legacy `web_admin` `npm audit`** | `npm.cmd audit --omit=dev` & `npm.cmd audit` | **0 prod vulns**; `3` dev-only vulns (`@vitest/mocker`, `tinypool` via `vitest 3.0.9`) | Local Dependency Audit |
| **Python Dependency Check** | `python -m pip check` & `pip-audit` | Local `pillow 13.0.0` vs `streamlit 1.52.2` (`<13`) mismatch; `pip-audit` **NOT INSTALLED** | Partial / Not Tested |

### 7.4 Skipped & Unexecuted Tests (Transparent Boundaries)
- **Skipped (`1`):** `test/live_backend_e2e_test.dart` intentionally skips when `LIVE_E2E_URL` is unset.
- **Not Executed in This Pass:** Production Supabase live database tests (prohibited without approval); live public HTTPS deployment tests (not deployed); live Android Emulator/physical handset QA (no ADB device connected; physical handset QA cancelled by owner); Python CVE scan (`pip-audit` unavailable locally).

---

## 8. Security Architecture & Verification

| Control Area | Implementation & Verified Behavior | Local / Isolated Status | Production Status |
|---|---|---|---|
| **Authentication & Hashing** | Scrypt password hashing (cross-compatible between Node.js & Python), `128`-char max password guard, bounded rate limiting (`SEC-04`, `SEC-ST-005`), production guest/seed disablement (`SEC-03`). | **PASS** | Ready in code |
| **JWT Audience Separation** | Distinct `USER_JWT_SECRET` (`smart-inventory-user`, `rft_u_*`) and `ADMIN_JWT_SECRET` (`smart-inventory-admin`, `rft_a_*`); production fail-fast rejects identical or `<32`-char secrets. | **PASS** | Ready in code |
| **RBAC & Dual-Control** | Server-side role checks on every request; `STAFF`/`GUEST` rejected `403` on Admin Backend & Streamlit; `OWNER`-only workspace lifecycle & custom roles; peer-only disposal approval (`RBAC-02`); sole-owner protection. | **PASS** | Ready in code |
| **Workspace Isolation & RLS** | `43` unconditionally RLS-scoped + `1` dual-branch upload endpoint = **`44` workspace-scoped endpoints (`78` registrations)** wrap DB queries in `withAuthorizedWorkspace()` -> `SET LOCAL ROLE smart_inventory_app` + transaction-local `app.current_workspace_id` / `app.current_user_id`. Streamlit applies matching transaction-local RLS with `force_app_role=False` for pre-workspace bootstrap (`RLS-DEF-001`). | **PASS** (`16/16` isolated PG17 scenarios) | **NOT APPROVED** (`DB_USE_APP_ROLE=false` in prod) |
| **Upload Authorization** | `POST /api/v1/uploads/images` requires Bearer + RLS + magic-byte validation (`<=5 MB`). `GET /api/v1/uploads/:fileId` enforces Bearer + RLS on the JWT branch and workspace-bound HMAC + expiry (`<=15m`) on the signed-URL branch. | **PARTIAL** *(intentional signed-URL design)* | Ready in code |
| **Session Revocation** | Immediate access-token revocation on logout and password change (`SEC-01`); Streamlit re-verifies live admin membership on every page render (`SEC-ST-006`) and clears revoked sessions immediately. | **PASS** | Ready in code |
| **Secrets Management** | `.gitignore` excludes `.env`, `backend/.env`, `.streamlit/secrets.toml`, keystores, certificates, and DB files; verified **`0` tracked secret files** in Git. | **PASS** | Ready |

> **Governance Boundary — Proposed Production SQL (`UNAPPROVED`):**
> `docs/final_security/proposed_004_grant_app_role.sql` (grants `smart_inventory_app` with `INHERIT FALSE, SET TRUE` to the runtime role) and `docs/final_security/proposed_005_workspaces_owner_rls_policy.sql` (enables promoted second `OWNER` lifecycle updates + `created_by_user_id` immutability trigger) are stored outside `backend/supabase/migrations/` and remain **PROPOSED — UNAPPROVED PRODUCTION CHANGES**. Neither file has been executed on production Supabase, and `DB_USE_APP_ROLE` must remain `false` in production until explicit owner approval.

---

## 9. Deployment Status & Readiness

No public web or backend services have been deployed. Current readiness classifications (audited in `docs/final_qa/SMART_INVENTORY_DEPLOYMENT_READINESS.md`):

| Component | Classification | Current State & Required Conditions / Blockers |
|---|---|---|
| **Flutter Android APK** | **READY WITH CONDITIONS** | `build/app/outputs/flutter-apk/app-debug.apk` (`200.26 MB`) built and previously verified on Android Emulator. **Conditions:** Defaults point to `10.0.2.2:4000/:4001` (cloud rebuild needs `--dart-define=API_BASE_URL` / `ADMIN_API_BASE_URL`); `android/app/build.gradle.kts` `release` build currently uses debug signing (`TODO`). |
| **Node.js Backend (`backend/Dockerfile`)** | **READY WITH CONDITIONS** | Non-root `node:24-alpine` image, production fail-fast guards, `0` npm audit vulns. **Conditions:** Needs host dashboard secrets (`DATABASE_URL`, distinct JWT secrets, explicit non-wildcard `CORS_ORIGIN`), updating `render.yaml` (currently still references legacy React static site `smart-inventory-web-admin` and omits `DB_USE_APP_ROLE`), and noting `/tmp/uploads` is ephemeral on free PaaS restarts. |
| **Streamlit Community Cloud (`streamlit_admin/`)** | **READY WITH CONDITIONS** | `app.py`, `requirements.txt`, `.streamlit/config.toml`, and `secrets.toml.example` ready (`33/33` tests pass). **Conditions:** Requires Git commit/push to GitHub, configuring Cloud Secrets (`DATABASE_URL`, `SUPABASE_DB_SSL="require"`, `DB_USE_APP_ROLE="false"`), and confirming root vs subfolder `.streamlit/config.toml` resolution on Streamlit Cloud. |
| **Supabase PostgreSQL 17** | **READY WITH CONDITIONS** | Schema migrations `001`–`003` previously applied; free tier auto-pauses after `7` days idle. Production live DB was not modified in this pass. |
| **Production RLS Activation (`proposed_004`/`005`)** | **BLOCKED** | Blocked pending explicit owner approval, DB backup, SQL execution, and `DB_USE_APP_ROLE=true` flip. |
| **GitHub Repository Sync** | **BLOCKED** | Active branch `feature/streamlit-web-admin-migration` has no upstream tracking branch and uncommitted changes; `origin/main` (`7b19f77`) predates Streamlit migration & SEC-ST-003 remediation. |
| **Public End-to-End HTTPS Verification** | **NOT TESTED** | No public backend or Streamlit URL exists yet. |

---

## 10. Limitations & Future Improvements

### 10.1 Known Limitations
1. **Production RLS Governance:** Runtime role switching (`DB_USE_APP_ROLE=true`) and `proposed_004`/`005` are verified in isolated PostgreSQL 17 only—not yet activated on production Supabase.
2. **Unpublished Cloud Hosting & Unpushed Git Branch:** Public HTTPS deployment and GitHub `main` synchronization await explicit owner approval.
3. **Missing Visual & Academic Evidence:** `8` Flutter Android mobile screenshots and real team names/IDs/contributions must be supplied by the project owner before final academic submission.
4. **Release Signing & Ephemeral Uploads:** `build.gradle.kts` uses debug signing for `release` builds; free-tier PaaS container storage (`/tmp/uploads`) is non-persistent across restarts.
5. **Minor Non-Blocking Observations:** `streamlit_admin/services/admin_service.py:176` (`update_workspace_status`) checks `actor.role != "OWNER"` without asserting `rowcount > 0`; signed upload URLs (`GET /uploads/:fileId`) validate workspace-bound HMAC + expiry (`<=15m`) without re-checking live user membership; local `pip-audit` was not installed; legacy `web_admin` devDependencies report `3` `vitest` advisories (`0` runtime impact).

### 10.2 Recommended Future Improvements
- Move uploaded product images from local disk to Supabase Storage / S3-compatible object storage with signed URLs.
- Configure a real Android release signing keystore and CI/CD pipeline (`GitHub Actions`) running `flutter analyze`, `flutter test`, `npm test`, `pytest`, and `pip-audit`.
- Approve and apply `proposed_004` + `proposed_005` on production Supabase to enforce database-level least-privilege RLS at runtime.
- Add barcode camera scanning (ML Kit / ZXing) directly inside the Flutter inventory lookup and stock-movement sheets.

---

## 11. Conclusion

Smart Inventory fulfills the engineering requirements of **CSS3344 Mobile Application Development** for a shared, multi-tenant, offline-first retail and warehouse inventory platform. All **six essential MAD features** (Secure Dual Authentication, MVVM Dashboard, Location-Aware GPS Facility Locator, Camera/Gallery Validated Data Submission, SQLite + Drift v2 Offline Persistence & FIFO Sync, and Asynchronous Notifications), the **Dual Node.js REST API Backends**, the **11-page Python Streamlit Web Admin**, and **PostgreSQL 17 Row-Level Security remediation** are implemented and verified locally (`191` active-stack automated tests passed / `1` env-gated skip; `212` total unique passed tests including legacy `web_admin`; `16/16` isolated PostgreSQL 17 RLS security scenarios passed; `0` failures).

**Submission Readiness Distinction:**
- **Engineering Implementation:** **COMPLETE & LOCALLY VERIFIED.**
- **Final Academic Submission Package:** **READY WITH CONDITIONS** — requires the project owner to supply real team member names/IDs/contributions, capture the `8` Flutter mobile screenshots, re-export the final PDF, and approve GitHub commit/push (plus optional public deployment and production RLS activation).

---

## 12. References

1. Google LLC. *Flutter Documentation — Architecture, Platform Channels & Material 3*. https://docs.flutter.dev/
2. Dart Team. *Dart Language & Testing Documentation*. https://dart.dev/guides
3. Simon Binder. *Drift — Reactive Persistence Library for Flutter & Dart (SQLite)*. https://drift.simonbinder.eu/
4. Remi Rousselet. *Provider Package — State Management for Flutter*. https://pub.dev/packages/provider
5. Fastify Team. *Fastify v5 Web Framework Documentation*. https://fastify.dev/docs/latest/
6. PostgreSQL Global Development Group. *PostgreSQL 17 Documentation — Row Security Policies (`ROW LEVEL SECURITY`)*. https://www.postgresql.org/docs/17/ddl-rowsecurity.html
7. Supabase Inc. *Supabase Documentation — PostgreSQL, Connection Pooling (Supavisor) & Row Level Security*. https://supabase.com/docs
8. Snowflake Inc. / Streamlit. *Streamlit Documentation — Session State, Caching, Secrets Management & Community Cloud*. https://docs.streamlit.io/
9. Psycopg Team. *Psycopg 3 — PostgreSQL Adapter for Python*. https://www.psycopg.org/psycopg3/docs/
10. OWASP Foundation. *OWASP API Security Top 10 (BOLA / BFLA) & CSV Injection Prevention*. https://owasp.org/
11. IETF HTTP Working Group. *The `Idempotency-Key` HTTP Header Field Draft Specification*. https://datatracker.ietf.org/doc/draft-ietf-httpapi-idempotency-key-header/
