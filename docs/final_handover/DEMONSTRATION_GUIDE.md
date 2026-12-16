# Smart Inventory — Local Technical Demonstration Guide

This guide describes how to launch and demonstrate **Smart Inventory** locally across all three components (**Node.js Backend**, **React Web Admin**, and **Flutter Android Mobile**) with zero external cloud dependencies.

> **Security Policy (`SEC-05`):** This guide intentionally omits raw passwords and secret keys. Local development seed credentials are configured exclusively inside `backend/src/db/seed.js` (or via environment variables) for non-production local runs.

---

## 1. Prerequisites

- **Node.js** (v22+ with built-in `node:sqlite`) & `npm`
- **Flutter SDK** & **Android SDK / Emulator** (e.g., `emulator-5554`)
- Repository root: `C:\Users\Ling\StudioProjects\smart_inventory`

---

## 2. Step 1 — Start the Architecture A Local Backends

Smart Inventory implements **Architecture A** with a **User Backend** (`:4000`, for Flutter Mobile & offline sync) and an **Independent Admin Backend** (`:4001`, for React Web Admin & governance), both sharing the same local SQLite WAL business database with strict JWT audience and refresh-token realm isolation (`smart-inventory-user` vs `smart-inventory-admin`).

### Option A — Launch Both Services Together (Recommended)

```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\backend
npm.cmd run start:all
```

### Option B — Launch Each Backend Independently

```powershell
# Terminal 1 — User Backend (Flutter Mobile + Offline Sync)
cd C:\Users\Ling\StudioProjects\smart_inventory\backend
npm.cmd run start:user

# Terminal 2 — Independent Admin Backend (React Web Admin + Governance)
cd C:\Users\Ling\StudioProjects\smart_inventory\backend
npm.cmd run start:admin
```

- **User Backend** listens on `http://0.0.0.0:4000` (API base: `http://localhost:4000/api/v1`; Android Emulator alias: `http://10.0.2.2:4000/api/v1`).
  - Health check: `GET http://localhost:4000/api/v1/health` returns `200 OK` with `"architecture": "ARCHITECTURE_A"`, `"architectureRole": "USER_BACKEND"`, `"authAudience": "smart-inventory-user"`.
- **Independent Admin Backend** listens on `http://0.0.0.0:4001` (API base: `http://localhost:4001/api/v1`).
  - Health check: `GET http://localhost:4001/api/v1/health` returns `200 OK` with `"architecture": "ARCHITECTURE_A"`, `"architectureRole": "ADMIN_BACKEND"`, `"authAudience": "smart-inventory-admin"`.
- Automatically initializes the shared SQLite WAL database (`PRAGMA busy_timeout = 5000`), immutability triggers, demo workspaces (`ws_apex`, `ws_guest_demo`), sample products, expiring/quarantined batches, warehouses, and notifications in development mode.

---

## 3. Step 2 — Start React Web Admin

```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\web_admin
npm.cmd run dev
```

- Connects by default to the **Independent Admin Backend** at `http://localhost:4001/api/v1` (overridable via `VITE_ADMIN_API_BASE_URL` or `VITE_API_BASE_URL`).
- Open the printed local Vite URL (default `http://localhost:5173`).
- Optionally build and preview the production bundle:
  ```powershell
  npm.cmd run build
  npm.cmd run preview
  ```

---

## 4. Step 3 — Launch Flutter Mobile on Android Emulator

```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory
flutter build apk --debug --no-pub --no-version-check
adb -s emulator-5554 install -r build\app\outputs\flutter-apk\app-debug.apk
adb -s emulator-5554 shell am start -n com.smartinventory.smart_inventory/.MainActivity
```

- Default endpoint is pre-configured to the **User Backend** at `http://10.0.2.2:4000/api/v1` (editable via **Configure Server URL** on Login or **Server URL** under Admin).
- Debug builds use `android/app/src/debug/res/xml/network_security_config.xml` (loopback HTTP allowed for emulator/local dev), while `android/app/src/main/res/xml/network_security_config.xml` enforces HTTPS-only (`cleartextTrafficPermitted="false"`) for non-debug builds.

---

## 5. Recommended 7-Step Live Demo Walkthrough

### Demo 1 — Guest Demo Mode (No Credentials Required)
1. On **Mobile** or **Web Admin**, click **Continue as Guest**.
2. Observe isolated `Demo Logistics Sandbox` (`WS_GUEST_DEMO`) loading live sample SKUs, balances, alerts, and active transfer.
3. Verify `GUEST (READ-ONLY)` badge, disabled mutation controls in Operations, hidden/disabled `Mark Read` on notifications, and `RBAC-03` audit log restriction.

### Demo 2 — Self-Service User Registration & Personal Workspace
1. Switch to **Register** tab on Mobile or Web Admin.
2. Create a brand-new user account (Full Name, Email, Password `8–128` chars + Confirmation).
3. Verify automatic provisioning of a dedicated `OWNER` personal workspace completely isolated from other tenants.

### Demo 3 — Seeded Workspace Login & RBAC Demonstration
- Seeded non-production demo accounts (defined in `backend/src/db/seed.js`, passwords read locally from seed config / env):
  - `owner@smartinventory.app` — **OWNER** (full workspace governance, archive/reactivate, custom roles, audit log, CSV export)
  - `admin@smartinventory.app` — **ADMIN** (team management, audit log, catalog & operations)
  - `manager@smartinventory.app` — **MANAGER** (catalog write, disposal approval, transfer variance resolution, reversals)
  - `staff@smartinventory.app` — **STAFF** (day-to-day stock movements, disposal requests, read-only audit restriction)

### Demo 4 — Exact Inventory Movements, Reservations & Disposals
1. Perform **Stock In** using packaging or base units and verify exact rational conversion (`QuantityMath`, `10,000` scale).
2. Create a **Soft Reservation (D06)** and verify over-allocation protection.
3. Submit a **Disposal Request** as Staff and approve or reject it as Manager/Owner (with self-approval prevention verified).

### Demo 5 — Multi-Event Stock Transfers & Variance Conservation (D20)
1. Create a transfer between two locations, execute **Ship Out**, and **Receive** with a variance.
2. Approve the variance as Manager/Owner and verify the immutable `TRANSFER_VARIANCE` ledger entry preserves conservation (`sum == 0`).

### Demo 6 — Offline-First Sync Queue & Diagnostics
1. Stop the local backend (or toggle offline simulation in the **Sync** tab on Mobile).
2. Record a stock movement locally; observe the queued operation with SHA-256 hash and idempotency key.
3. Trigger sync while offline to observe persisted retry/backoff diagnostics, then restart backend and tap **Sync Now** to confirm `ACK` and server SQLite persistence.

### Demo 7 — Adaptive Liquid Glass Light & Dark Mode + CSV Export
1. Toggle **Light / Dark Mode** in the header on both Web Admin and Mobile.
2. Export **Balances**, **Transactions**, or **Audit** (OWNER/ADMIN) CSV and confirm formula-injection neutralization (`'=` prefixing).
