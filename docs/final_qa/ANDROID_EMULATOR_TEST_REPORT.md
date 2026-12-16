# Smart Inventory — Live Android Emulator Test Report

**Audit Date:** 2026-12-16  
**Emulator Device:** `emulator-5554` (`sdk_gphone16k_x86_64`, Pixel 10 Pro XL AVD)  
**OS / API Level:** Android 17 (API 37)  
**Display Metrics:** `1344 x 2992` px, `480 dpi`  
**Installed Artifact:** `build/app/outputs/flutter-apk/app-debug.apk`  
- **File Size:** `200,261,767` bytes (`190.98 MiB`)  
- **SHA-256:** `09B2B54816D0890B6D6D5EC218414388221ADC162A1840C1243EDCA0B377BE52`  
**Backend Isolation:** Tested against isolated disposable SQLite Dual Backends (`PORT=4000` User Backend, `ADMIN_PORT=4001` Independent Admin Backend, `SEED_DEMO=true`, `ENABLE_GUEST_DEMO=true`) so **zero QA mutations touched live Supabase Cloud**.

> **Honesty Disclaimer:** Only `emulator-5554` was attached (`adb devices` returned 0 physical devices). All results below are **Live Android Emulator** results; **Physical Android Device testing is NOT TESTED**.

---

## 1. Live Emulator Execution Matrix

| Case ID | Scenario Executed on `emulator-5554` | Observed UI & System Evidence | HTTP / OS Evidence | Result |
| :--- | :--- | :--- | :--- | :---: |
| `EMU-01` | Fresh APK Install & Clean Launch (`pm clear`) | App launched cleanly into `Smart Inventory — Welcome Back` with dual `User Login` / `Admin Login` portal toggle & `http://10.0.2.2:4000/api/v1` | `adb install -r`: `Success`; `mFocusedApp`: `.MainActivity` | **PASS** |
| `EMU-02` | Switch to **Admin Login Portal** (`:4001`) | Header updated to `Admin Portal Login • Independent Admin Backend • Port 4001`; `OWNER • ADMIN • MANAGER` & `smart-inventory-admin` chips displayed; Register & Guest controls hidden | Endpoint switched to `http://10.0.2.2:4001/api/v1` | **PASS** |
| `EMU-03` | Negative Admin Login (`staff@smartinventory.app` -> `:4001`) | Liquid Glass error banner displayed: `"Admin Backend login requires an active OWNER, ADMIN, or MANAGER workspace membership. Use the Mobile/User Backend for STAFF operations."` | `POST /api/v1/auth/login` (`:4001`) -> **HTTP `403`** (`45.7ms`) | **PASS** |
| `EMU-04` | Invalid Email Negative Test (`:4001`) | Error banner displayed `"Invalid email or password."` | `POST /api/v1/auth/login` (`:4001`) -> **HTTP `401`** (`1.8ms`) | **PASS** |
| `EMU-05` | Positive Admin Login (`owner@smartinventory.app` -> `:4001`) & Live Mobile Admin Console (**`QA-DEF-001` & `QA-DEF-002` Verification**) | Entered `Apex BioLogistics Hub`; Overview loaded `3 Products (SKUs)`, `2 Warehouses`, `1 Low Stock`, `1 Expiring Soon`, `0 Expired Batches`, `4 Active Members`, `1 Audit Events`; Inventory tab loaded `Stock (5)`, `FEFO (4)`, `Catalog (3)`, `Sites (2)` with `Avail: 110.00 EA`, `Avail: 35.00 EA`, `Avail: 42.50 L`; Governance tab loaded all 4 members, `Quality Auditor` custom role, & `Archive Workspace (Read-Only)` | All **11/11** Admin Console GET routes on `10.0.2.2:4001` returned **HTTP `200 OK`** (`0.6ms – 1.8ms`, **0 HTTP 404s**) | **PASS** |
| `EMU-06` | Admin Sign-Out & **User Login (`staff@smartinventory.app` -> `:4000`)** | `Sign Out Admin` returned to Login screen (`POST /auth/logout` `200`); `STAFF` login showed only `Apex BioLogistics Hub` (tenant isolation verified vs. OWNER's 2 workspaces); Dashboard showed `WS_APEX • STAFF • Online`, `Catalog SKUs: 3 (5 balance rows)`, `Low Stock: 1 (2 batch alerts)`, `Pending Disposal Approvals` locked with `Manager Role Required` (`enabled="false"`), `Archive Workspace (RBAC-01)` disabled | `POST /auth/login` (`:4000`) `200`, `GET /sync/pull` `200` (`1.9ms`) | **PASS** |
| `EMU-07` | **Live GPS Sensor** (`Nearest Facility` Locator) | Injected `adb emu geo fix 101.6869 3.1390`; modal showed `Live GPS (GPS) • 3.13900, 101.68690`, interactive map, Haversine ranking `#1 Dry Racking B2 (15765.5 km NE)`, `#2 Cold Vault A1 (15765.6 km NE)`, `#3 South Dispatch Dock C1 (15931.3 km NE)` | Native Kotlin `LocationManager` MethodChannel returned live fix | **PASS** |
| `EMU-08` | **Native Android 17 System Notification & `QA-DEF-003` First-Grant Dispatch** | Tapped `Test Alert` with `POST_NOTIFICATIONS` initially ungranted -> Android 17 displayed `GrantPermissionsActivity` (`"Allow Smart Inventory to send you notifications?"`) -> tapped **Allow** -> queued notification dispatched automatically without retry | `adb shell dumpsys notification --noredact`: `NotificationRecord(pkg=com.smartinventory.smart_inventory, channel=smart_inventory_alerts, importance=3, title="Smart Inventory Alert", text="Apex BioLogistics Hub: 3 unread operational alert(s).")` | **PASS** |
| `EMU-09` | **Dark Mode & Landscape Adaptive Layout** | Toggled `Dark` theme, rotated to Landscape (`2992 x 1344`, `rotation="1"`): bottom navigation bar adapted cleanly into left **`NavigationRail`** (`Tab 1 of 5` .. `Tab 5 of 5`) with full content pane and zero clipping | UI hierarchy `rotation="1"` verified cleanly; restored Portrait (`rotation="0"`) | **PASS** |
| `EMU-10` | **Hard Kill Cold Restart Persistence** | Executed `adb shell am force-stop com.smartinventory.smart_inventory` followed by `am start`; app auto-restored `Apex BioLogistics Hub • WS_APEX • STAFF • Online` directly to Dashboard with Drift SQLite state intact | Cold-start `GET /api/v1/auth/me` (`:4000`) -> **HTTP `200`** (`0.6ms`) | **PASS** |
| `EMU-11` | **Logcat Crash & Overflow Audit** | Inspected full `adb logcat -d` for `FATAL EXCEPTION`, `RenderFlex overflowed`, `EXCEPTION CAUGHT BY`, and app exceptions | **0 fatal exceptions, 0 Flutter widget exceptions, 0 RenderFlex overflows** | **PASS** |
