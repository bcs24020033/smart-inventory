# Smart Inventory — Installation & User Guide

---

## 1. Prerequisites

| Tool | Minimum Version | Verified Version on Dev Machine |
|---|---|---|
| **Node.js** | 22.13+ (built-in `node:sqlite`) | `v26.x` |
| **npm** | 10+ | `11.x` |
| **Flutter SDK** | 3.27+ (Dart 3.7+) | `3.47.x` |
| **Java JDK** | JDK 17 or 21 (for Android Gradle) | JDK 21 |
| **Android SDK** | Compile SDK 36 / AGP 9.1.1 | Verified (`app-debug.apk` built cleanly) |

---

## 2. Seeded Test Accounts & Workspaces

All 4 accounts are automatically seeded on first backend startup with per-user salted `scrypt` password hashes:

| Role | Email | Password | Workspace Access |
|---|---|---|---|
| **Owner** | `owner@smartinventory.app` | `SmartInv2026!` | `ws_apex` (ACTIVE), `ws_legacy` (ARCHIVED) |
| **Admin** | `admin@smartinventory.app` | `SmartInv2026!` | `ws_apex` (ACTIVE) |
| **Manager** | `manager@smartinventory.app` | `SmartInv2026!` | `ws_apex` (ACTIVE) |
| **Staff** | `staff@smartinventory.app` | `SmartInv2026!` | `ws_apex` (ACTIVE) |

---

## 3. Running the Complete 3-Tier System Locally

### Step 1: Start Backend REST API & Central SQLite Database
```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\backend
npm ci
npm start
```
The server listens on `http://0.0.0.0:4000` (API base: `http://localhost:4000/api/v1`).

### Step 2: Start React Web Admin Console
```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\web_admin
npm ci
npm run dev
```
Open **`http://localhost:5173`**. Log in with `owner@smartinventory.app` / `SmartInv2026!`.

### Step 3: Run or Build the Flutter Android App
- **Run on Android Emulator:**
  ```powershell
  cd C:\Users\Ling\StudioProjects\smart_inventory
  flutter run
  ```
  The app defaults to `http://10.0.2.2:4000/api/v1` (Android emulator host loopback to your PC's port 4000).
- **Run on Physical Android Phone (same Wi-Fi):**
  ```powershell
  flutter run --dart-define=API_BASE_URL=http://<YOUR_PC_LAN_IP>:4000/api/v1
  ```
  You can also update the live API Base URL at runtime inside the app's **Sync Monitor** screen.
- **Build Installable Debug APK:**
  ```powershell
  flutter build apk --debug
  ```
  Output: `build\app\outputs\flutter-apk\app-debug.apk`.

---

## 4. User Walkthrough by Role & Module

### 4.1 Mobile App (Flutter Android — Adaptive Liquid Glass UI)
1. **Authentication & Workspace Switcher:**
   - Sign in with real credentials (no prefilled password).
   - Switch between **Apex Distribution** (`ACTIVE`) and **Legacy Archive 2024** (`ARCHIVED` — read-only lock banner shown; write controls disabled per D08).
   - Toggle **Light / Dark Liquid Glass Theme** in the top app bar.
2. **Dashboard:**
   - View live KPIs (Total On-Hand, Reserved, Low Stock, Expiring/Quarantined Batches, Pending Approvals).
   - Pull-to-refresh triggers live `/sync/pull` from the backend.
   - Approve or reject pending Staff disposals (with confirmation modal).
3. **Catalog & Inventory (`Inventory` Tab):**
   - Browse categories, products, packaging configurations (`Case -> Box -> Unit`), warehouses, storage bins, and physical batches.
   - Create/Edit products, attach product photos via native Android Camera/Gallery bridge, create storage bins tagged with native Android GPS coordinates, and quarantine batches (D05).
4. **Operations (`Operations` Tab):**
   - Post **Stock In**, **Stock Out**, **Adjustment**, and **Disposal** movements with exact scaled integer math (`10^6`) and UoM/packaging conversion.
   - Create and release **Stock Reservations** (D06) to protect allocated stock.
   - Create, Ship, Receive, and Approve Variances on **Multi-Stage Transfers** (D12–D13).
   - Post **Partial or Full Compensating Reversals** (D07) on any posted transaction.
5. **Sync Monitor (`Sync` Tab):**
   - Inspect queued offline operations (`PENDING`, `PROCESSING`, `ACKNOWLEDGED`, `CONFLICT`, `FAILED`) with SHA-256 `X-Payload-Hash` and `Idempotency-Key`.
   - Trigger **Run Sync Cycle** or **Pull Latest From Server**, edit the live Backend URL, retry backed-off operations, or cancel failed operations (with confirmation).
6. **Workspace Administration (`Admin` Tab):**
   - Manage members (Invite, Change Role, Revoke with confirmation), create Custom Roles, inspect immutable Audit Logs, manage per-user Notifications, and test Native Android Device Capabilities (GPS, Camera, Connectivity, Notification Channel).

### 4.2 React Web Admin Console
- **Dashboard:** Executive KPI cards, category stock charts, movement breakdown, and alert feed.
- **Inventory & Products:** Full catalog table, product creation/editing, packaging rules, batch quarantine controls, and image upload.
- **Operations & Transfers:** Post movements, approve/reject pending Staff disposals, issue D07 reversals, manage D06 reservations, and orchestrate multi-stage transfers.
- **Warehouses & Locations:** Manage warehouses and bins with GPS coordinates.
- **Workspaces & RBAC:** Switch workspaces, archive/reactivate workspaces (D08), invite/revoke members, and create custom roles.
- **Audit Logs & Notifications:** Filter immutable audit history and mark notifications read.
- **Theme Switcher:** Instant Light / Dark Liquid Glass mode persisted in `localStorage`.

---

## 5. Offline-First Behavior & Durability

- When offline, all Flutter mutations are atomically persisted to local disk via `LocalFileInventoryRepository` (write-to-temp + rename) and enqueued in the deterministic FIFO per-aggregate Sync Queue.
- Restarting the app restores all offline balances, transactions, and pending sync items cleanly.
- When connectivity returns, `OfflineSyncEngine` automatically drains queued mutations to `POST /api/v1/sync/mutations` with `Idempotency-Key` + `X-Payload-Hash`.
- Duplicate network retries are guaranteed idempotent — stock balances are never double-counted.

---

## 6. Running Automated Test Suites

| Layer | Command | Expected Result |
|---|---|---|
| **Backend API + SQLite** | `cd backend && npm test` | 7/7 test suites PASS |
| **React Web Admin** | `cd web_admin && npm run build && npm test` | Build PASS + 4/4 tests PASS |
| **Flutter Static Analysis** | `dart analyze lib/ test/` | 0 errors, 0 warnings |
| **Flutter Unit & Widget Tests** | `flutter test` | 56/56 PASS (live E2E auto-skips when `LIVE_E2E_URL` is unset) |
| **Live Cross-Platform E2E** | Start backend on `PORT=4199`, then run `$env:LIVE_E2E_URL='http://127.0.0.1:4199/api/v1'; flutter test test/live_backend_e2e_test.dart` | 1/1 PASS against live SQLite |
