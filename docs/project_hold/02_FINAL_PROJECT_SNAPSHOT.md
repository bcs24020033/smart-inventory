# 02 — Final Project Snapshot (At Project Hold)

- **Snapshot Timestamp:** `2026-12-16 11:00 (+08:00)`
- **Project Status:** **ON HOLD — PRESERVED**
- **Last Completed Phase:** Phase 2 — Autonomous Finalization & Release Preparation

---

## 1. Current Architecture Overview

Smart Inventory is a **Multi-Workspace, Multi-User, Offline-First** inventory and expiration tracking platform built around three synchronized tiers and the approved **Modern Liquid Glass** visual system (**Balanced Glass**, **Soft Blue Gradient**, **Adaptive Light & Dark Mode**):

| Tier | Technology Stack | Persistence / Transport | Status at Hold |
| :--- | :--- | :--- | :--- |
| **Central Backend** | Node.js (ESM) + Fastify 5 + `node:sqlite` | Central SQLite (`backend/data/smart_inventory.db`, WAL mode, 20 tables) + multipart image uploads (`backend/uploads/`) | Complete & Live-Verified (49 routes, 18 sync ops) |
| **Web Admin** | React + TypeScript + Vite 6 | REST API (`VITE_API_BASE_URL`, default `http://localhost:4000/api/v1`) | Complete, Type-Checked & Prod-Built (`web_admin/dist/`) |
| **Mobile App** | Flutter (Dart) + Provider MVVM + Android Kotlin `MethodChannel` | Local durable JSON persistence (`LocalFileInventoryRepository`) behind `IInventoryRepository` + Queue-based REST sync (`OfflineSyncEngine`, `HttpRestApiService`, default Android emulator endpoint `http://10.0.2.2:4000/api/v1`) | Complete & Debug APK Built *(Drift F2.2 deferred pending Gate 4; Physical Android hardware QA NOT VERIFIED)* |

---

## 2. Completed Modules & Implemented Workflows

### Backend (`backend/src/`)
- **Authentication & Sessions:** `scrypt` password hashing, HMAC-SHA256 JWT access tokens, refresh token rotation & revocation (`POST /auth/login`, `/auth/refresh`, `/auth/logout`), fail-fast `NODE_ENV=production` validation on `JWT_SECRET` and `CORS_ORIGIN`.
- **Multi-Workspace Isolation & RBAC:** Strict `X-Workspace-Id` tenant scoping (D01), 4 built-in roles (`OWNER`, `ADMIN`, `MANAGER`, `STAFF`), custom roles (`D04`/`D18`), member invitations/role updates/suspension, and `ARCHIVED` read-only workspace enforcement (`D08`).
- **Inventory & Hybrid Catalog:** Products, Categories, Warehouses, Locations (with GPS coordinates), Batches & Expiry Tracking (`D05`), Packaging / Rational Unit Conversions (`D11`–`D12`, `QUANTITY_SCALE = 1,000,000`), and product photo uploads.
- **Operations & Governance:** Atomic Stock Movements (`STOCK_IN`, `STOCK_OUT`, `ADJUSTMENT`, `DISPOSAL`), Maker-Checker Disposal Approval (`RBAC-02`, `SELF_APPROVAL_FORBIDDEN` enforcement), Stock Reservations (`D06`, 300s provisional lease), Inter-Warehouse Transfers, Movement Reversals, Audit Logs, Notifications, CSV/JSON Reports, and Idempotent Sync Push/Pull (`D22`–`D26`).

### React Web Admin (`web_admin/src/`)
- **Auth & Tenant Shell:** Login, Workspace Switcher, Adaptive Light/Dark Liquid Glass shell with responsive mobile sidebar (`<= 960px`).
- **20 Completed Admin Workflows:** Dashboard KPIs, Catalog (Products, Categories, Warehouses, Locations, Batches, Packaging, Image Upload), Operations (Balances, Stock Movements, Maker-Checker Approvals, Transfers, Reservations, Ledger & Reversals), Governance (Workspace Settings/Archive, Members, Custom Roles, Notifications, Audit Logs, Export Reports), and polished `.empty-state` views.

### Flutter Mobile (`lib/`, `android/`)
- **24 Completed Mobile Workflows:** Login (strict fail-closed live transport without synthetic offline auth fallback), Workspace Picker, 5-tab Adaptive Shell (`GlassBottomNavBar` on compact screens + `NavigationRail` with live badges at `>= 720dp`), Home Dashboard (KPIs, quick actions, maker-checker disposal approvals), Inventory (SKU search/filters, Add SKU, Warehouse sheet, Location GPS sheet, Category sheet, Batch/Expiry detail & photo upload), Operations (Movements, Transfers, Reservations, Reversals, History), Sync Monitor (FIFO queue, single-worker mutex, idempotent push/pull, stale recovery, ACK purge, editable API endpoint), and Workspace & Governance Admin (Three-axis lifecycle display, Light/Dark/System theme toggle, Team/Roles, Audit/Alerts, Native Android capabilities panel).
- **Native Android Bridge (`MainActivity.kt`):** `com.smartinventory/device_features` implementing `isNetworkConnected`, `getCurrentLocation`, `showLocalNotification`, and `capturePhotoBase64`.

---

## 3. Latest Verified Test & Build Evidence

### Automated Suites & Production Builds (Phase 2 — `2026-12-15`)

| Verification Item | Command | Observed Result |
| :--- | :--- | :--- |
| **Backend Automated Tests** | `npm.cmd test` (in `backend/`) | **12/12 PASS** (`2.08s`) |
| **Web Admin TypeScript Check** | `.\node_modules\.bin\tsc.cmd --noEmit` (in `web_admin/`) | **0 errors** |
| **Web Admin Production Build** | `npm.cmd run build` (in `web_admin/`) | **PASS** (`index-CDAUqNFU.js` `295.41 kB`, `index-DboBvZ_N.css` `8.18 kB`) |
| **Web Admin Vitest Suite** | `npm.cmd test` (in `web_admin/`) | **9/9 PASS** (0 `act` warnings) |
| **Flutter Static Analysis** | `dart analyze lib/ test/` | **0 errors, 0 warnings** |
| **Flutter Offline Unit & Widget Suite** | `flutter test --no-pub --no-version-check` | **67/67 PASS** (1 live E2E skipped without `LIVE_E2E_URL`) |
| **Live 8 Business Scenarios + Security Regression + Cold-Restart E2E** | Isolated Fastify + SQLite (`127.0.0.1:4199`) | **9/9 PASS** (`16.5s`) |
| **Android Debug APK Build** | `flutter build apk --debug --no-pub --no-version-check` | **PASS** (`build\app\outputs\flutter-apk\app-debug.apk`) |

### Post-Phase-2 Local Emulator Smoke Check (`2026-12-16`)
- **Environment:** Android 17 (API 37) emulator (`emulator-5554`, `sdk_gphone16k_x86_64`) against local Fastify backend (`http://10.0.2.2:4000/api/v1`).
- **Observed:** Live `POST /api/v1/auth/login` (**200 OK**, `44.5 ms`), workspace entry (`WS_APEX`), `GET /api/v1/sync/pull` (**200 OK**, `5.4 ms`), all 5 navigation tabs rendered cleanly, Light/Dark theme switch verified, native `Check Network` channel call succeeded, **0 Flutter/Android runtime exceptions** in logcat.
- **Explicit Limitation:** An emulator smoke check does **NOT** substitute for physical Android hardware QA. Physical Android verification (real camera sensor, real GPS fix, physical network transitions, Android 13+ notification delivery, Keystore persistence across real OS kills) remains **NOT VERIFIED**.

---

## 4. Preserved Project Structure & Artifacts

```text
C:\Users\Ling\StudioProjects\smart_inventory\
├── android/
│   ├── app/
│   │   ├── build.gradle.kts                     # App ID com.smartinventory.smart_inventory, JVM 17
│   │   └── src/main/
│   │       ├── AndroidManifest.xml              # Hardened manifest (allowBackup=false, NSC, permissions)
│   │       └── kotlin/.../MainActivity.kt       # Native Kotlin MethodChannel bridge
│   └── settings.gradle.kts                      # PROTECTED (SHA-256 locked)
├── backend/
│   ├── .env.example                             # Environment variable template (no secrets)
│   ├── Dockerfile                               # Container build definition
│   ├── data/smart_inventory.db (+ -shm / -wal)  # Preserved local dev SQLite DB
│   ├── node_modules/                            # Preserved dependencies
│   ├── src/                                     # Fastify routes, services, SQLite schema & seed
│   └── test/                                    # 12 automated backend tests
├── build/app/outputs/flutter-apk/
│   └── app-debug.apk                            # Preserved Debug APK (161,367,300 bytes)
├── docs/
│   ├── final_independent_acceptance_audit/      # Preserved historical audit (12 docs)
│   ├── final_remediation_and_release/           # Preserved remediation reports
│   ├── phase_2_finalization/                    # Preserved Phase 2 reports & Demo Guide (12 docs)
│   ├── project_hold/                            # Current Project Hold record (6 docs)
│   └── [other historical audit & guide docs]    # Preserved untouched
├── lib/
│   ├── core/                                    # Liquid Glass theme, tokens, formatting
│   ├── data/repositories/                       # IInventoryRepository, LocalFileInventoryRepository, InMemory
│   ├── features/                                # Dashboard, Inventory, Operations, Sync, Workspace, Auth, Shell
│   ├── main.dart                                # Entry point & Provider DI graph
│   ├── models/                                  # Domain models & rational quantities
│   ├── services/
│   │   ├── database_service.dart                # PROTECTED (SHA-256 locked; pre-F2.2 stub)
│   │   └── [auth, http_rest_api, offline_sync_engine, secure_storage, device_features]
│   ├── viewmodels/                              # AuthWorkspace, Inventory, Operations, Sync, Theme
│   └── views/components/                        # GlassCard, GlassButton, GlassBottomNavBar, banners
├── test/                                        # 13 Flutter test files (67 offline tests + 1 live E2E)
├── web_admin/
│   ├── .env.example                             # Web Admin API base URL template
│   ├── dist/                                    # Preserved Vite production bundle (index.html + JS + CSS)
│   ├── node_modules/                            # Preserved dependencies
│   └── src/                                     # React + TypeScript pages, Liquid Glass CSS, Vitest suite
├── pubspec.yaml                                 # PROTECTED (SHA-256 locked)
├── pubspec.lock                                 # Preserved Dart dependency lockfile
└── render.yaml                                  # Deployment blueprint reference (not deployed)
```
