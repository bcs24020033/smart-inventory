# Smart Inventory — Live Demonstration Guide

This runbook walks through a smooth 8-minute live demonstration of **Smart Inventory** covering the Architecture A dual backends, Flutter Android Mobile App (Drift v2 + GPS + Offline Sync), and Compulsory React Web Admin Portal.

---

## 1. Pre-Demo Startup (2 Minutes)

### Option A — Instant Local Zero-Config Demo (SQLite WAL)
```powershell
# Terminal 1: Start Architecture A (User Backend :4000 + Independent Admin Backend :4001)
cd <repo-root>\backend
npm run start:all

# Terminal 2: Start Compulsory Web Admin Portal (:5173 -> talks to Admin Backend :4001)
cd <repo-root>\web_admin
npm run dev
```

### Option B — Live Supabase PostgreSQL 17 Cloud Demo (When Owner `DATABASE_URL` Is Configured)
```powershell
cd <repo-root>\backend
# Ensure backend/.env sets DB_DRIVER=postgres, DATABASE_URL=postgresql://..., SUPABASE_DB_SSL=require
npm run migrate
npm run start:all
```

### Mobile App Installation (Android Emulator or USB Handset)
```powershell
adb install -r <repo-root>\build\app\outputs\flutter-apk\app-debug.apk
# Optional simulated GPS fix on Android Emulator (Austin, TX):
adb emu geo fix -97.7431 30.2672
```

---

## 2. Seeded Local Demo Accounts (`backend/src/db/seed.js`)
- **Workspace:** `Apex BioLogistics Hub` (`ws_apex`) + Archived Workspace `Legacy 2025 Audit Vault` (`ws_legacy`)
- **Accounts (local dev seed only):**
  - Owner: `owner@smartinventory.app` / `SmartInv2026!` *(allowed on both Mobile & Web Admin)*
  - Manager: `manager@smartinventory.app` / `SmartInv2026!` *(allowed on both Mobile & Web Admin)*
  - Staff: `staff@smartinventory.app` / `SmartInv2026!` *(allowed on Mobile `:4000`; explicitly rejected `403` on Admin Backend `:4001`!)*
  - Guest: Click **Continue as Guest** *(isolated read-only `Demo Logistics Sandbox`, zero credentials needed)*

---

## 3. Recommended 8-Minute Demo Flow

1. **Architecture A & Health Verification (30s):**
   - Open `http://localhost:4000/api/v1/health` (`USER_BACKEND`, `smart-inventory-user`) and `http://localhost:4001/api/v1/health` (`ADMIN_BACKEND`, `smart-inventory-admin`).
2. **Mobile Guest Sandbox & Theme Adaptation (1m):**
   - Launch Smart Inventory on Android -> tap **Continue as Guest** -> show instant isolated `Demo Logistics Sandbox` KPIs -> toggle **Light / Dark Mode** in the top bar.
3. **Location-Aware GPS Facility Map (1m):**
   - Tap **Nearest Facility** on the Dashboard -> show live Android GPS coordinates (`Live GPS (FUSED)` / `GPS`), interactive coordinate map, and Haversine-ranked `#1 NEAREST` storage facility.
4. **Authenticated Mobile Operations, Camera/Gallery & Drift v2 Offline Sync (2.5m):**
   - Sign in as `owner@smartinventory.app` -> switch into `Apex BioLogistics Hub`.
   - Open **Inventory** -> tap **Add SKU** -> demonstrate validation + **Camera** / **Gallery** photo attachment.
   - Open **Ops** -> record a fixed-point exact-math `STOCK_IN` movement -> open **Sync** to show Drift v2 SQLite queue & `ACK` sync status + floating async notification toast.
5. **Compulsory Web Admin Portal & Live Cross-Backend Sync (2.5m):**
   - Open `http://localhost:5173` -> try logging in as `staff@smartinventory.app` to prove Admin login gate (`403`), then log in as `owner@smartinventory.app`.
   - Show the newly posted mobile stock movement live in Web Admin Dashboard KPIs, highlight FEFO `EXPIRED` vs `EXPIRING IN Xd` badges, inspect **Governance & Audit Logs**, and export a formula-safe **CSV Report**.
6. **Automated Verification Proof (30s):**
   - Mention **166 / 166 PASS** (`backend` 33/33 incl. PostgreSQL 17 HTTP E2E, `web_admin` 21/21, `flutter` 111/111 + 1/1 live E2E).
