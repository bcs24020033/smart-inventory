# Smart Inventory — Emulator QA & Multi-Department UAT Final Summary

**Date:** 2026-12-17  
**Branch:** `feature/streamlit-web-admin-migration`  
**APK Tested:** `build/app/outputs/flutter-apk/app-debug.apk` (`200,261,767` bytes, SHA-256: `9B86753A8BE8C0086041A70D4560A2F683BE036B62084A51252F33813F0721C9`)  
**Physical Device Field Test:** **NOT APPLICABLE (CANCELLED by Owner)**  
**Android Emulator Functional & Read-After-Sync QA:** **PASS**  
**Actual Human Multi-Department UAT:** **PENDING** *(no participants or sign-offs fabricated)*

---

## 1. Android Emulator Functional QA Execution Evidence

### 1.1 Environment Verification
- **Emulator AVD:** `Medium_Phone_API_37.0` (Android 17 / API 37, `x86_64`, `1080x2400`, `420 dpi`, `-gpu host -no-snapshot-load`, `emulator-5554`).
- **Backend Target:** Isolated SQLite User Backend (`:4000`, temp DB `emu_qa.sqlite`, `adb reverse tcp:4000 tcp:4000`, mobile API base URL `http://10.0.2.2:4000/api/v1`) — zero production business records modified.
- **Cloud Database Read-Only Verification:** Separately verified live Supabase PostgreSQL 17.12 (`aws-0-eu-central-1.pooler.supabase.com:5432`, `sslmode=require`, `read_only=True`): `26` public tables, `21` RLS-enabled & forced tables, `21` policies, `3` workspaces, `5` users, `get_dashboard_summary` returned all `16` KPI keys with `0` writes.

### 1.2 Verified Emulator Test Matrix

| Area | Status | Concrete Runtime Evidence |
|---|---|---|
| **Boot, ADB, Install & Startup** | **PASS** | `Medium_Phone_API_37.0` booted cleanly (`26.9s`); `com.smartinventory.smart_inventory` installed and launched with `0` crashes. |
| **Online Login & Workspace Hydration** | **PASS** | `POST /api/v1/auth/login -> 200 (71.5ms)` as `owner@smartinventory.app` (`Elena Vance`, `Verified`); `GET /api/v1/sync/pull?deviceId=flutter_mobile -> 200 (6.0ms)`; hydrated `Apex BioLogistics Hub (WS_APEX, ACTIVE)` and `Legacy 2025 Audit Vault (WS_LEGACY, ARCHIVED)`. |
| **Dashboard KPI Retrieval** | **PASS** | Rendered `Catalog SKUs: 3 (5 balance rows)`, `Low Stock: 1 (2 batch alerts)`, `Active Transfers: 1 (1 pending disposals)`, `Sync Queue: 0 (0 ACK'd)`. |
| **Dark Mode / Light Mode Toggle** | **PASS** | App bar theme toggle cleanly switched Dashboard, Inventory cards, and modal sheets between Light and Dark Liquid Glass themes. |
| **Simulated GPS & Nearest Facility** | **PASS** | `adb emu geo fix 101.6869 3.1390` → Nearest Facility modal acquired `Live GPS (GPS) 3.13900, 101.68690` and Haversine-ranked `#1 NEAREST Dry Racking B2 (15765.5 km NE, 30.26850, -97.74190)`. *(Simulated GPS — NOT outdoor hardware.)* |
| **Emulated Camera & Gallery Integration** | **PASS** | **Gallery** launched `com.google.android.photopicker/.MainActivity`; **Capture Photo** launched `com.android.camera2/com.android.camera.CaptureActivity`, captured virtual frame, uploaded via `POST /api/v1/uploads/images -> 201 (7.2ms)`, and displayed signed preview URL (`/api/v1/uploads/img_68ef5d337dc0?ws=ws_apex&exp=...&sig=...`) + thumbnail. *(Emulated hardware — NOT physical camera.)* |
| **Native Local Notifications** | **PASS** | `dumpsys notification` confirmed native Android channel `NotificationChannel{mId='smart_inventory_alerts', mName=Smart Inventory Alerts, mImportance=3}` registered on `com.smartinventory.smart_inventory`. *(Local `NotificationCompat` + backend notification records + in-app SnackBars exist; Firebase Cloud Messaging / remote push is **NOT IMPLEMENTED**.)* |
| **Offline Mode Detection (`EMU-DEF-001` Fix)** | **PASS** | Caught API 37 `ConnectivityManager.onLost` race (`EMU-DEF-001`), fixed `MainActivity.kt`, rebuilt APK, and verified immediate automatic transition from `Online` to `Offline Mode` upon enabling Airplane Mode. |
| **Offline Write & Cold-Restart Persistence** | **PASS** | In Airplane Mode (`Offline Mode`), posted `Stock In (+1 EA)` on `SKU-VIAL-001` (`prod_vial`, `loc_cold_a`, `batch_vial_01`). Sync tab showed `1 pending` (`Op: STOCK_IN`, `Key: idem_ws_apex_op_11_...`, `SHA-256: 9d02dfb5...`). Force-stopped (`am force-stop`) and cold-restarted app while still offline → reopened in `Offline Mode` with `Sync Queue: 1, 0 ACK'd` intact from Drift SQLite. |
| **Auto-Reconnect Synchronization** | **PASS** | Disabled Airplane Mode → app automatically detected network restoration (`Online`), dispatched `POST /api/v1/sync/mutations -> 200 (11.7ms)` without manual intervention, and transitioned to `Sync Queue: 0, 1 ACK'd`. |
| **Mandatory Online Read-After-Sync** | **PASS** | Independent direct HTTP API query (`GET /api/v1/inventory/balances` on `http://127.0.0.1:4000`, workspace `ws_apex`, timestamp `2026-12-17 ~19:45 +08:00`) verified:<br>• **BEFORE offline write:** `prod_vial \| SKU-VIAL-001 \| loc_cold_a \| batch_vial_01 \| on_hand=120000000`<br>• **AFTER auto-sync ACK:** `prod_vial \| SKU-VIAL-001 \| loc_cold_a \| batch_vial_01 \| on_hand=121000000` (`+1 EA` exact scaled delta confirmed server-side; mobile Inventory tab reflected `163 EA` aggregate = `121 + 24 + 18`). |
| **Runtime Stability (`logcat`)** | **PASS** | `adb -s emulator-5554 logcat -d -s flutter:E AndroidRuntime:E` returned **0 errors** across the entire QA run. |

---

## 2. Multi-Department Human UAT Readiness & Sign-Off Table

All 29 structured test cases across 5 departmental roles are prepared in [`UAT_TEST_CASES.md`](UAT_TEST_CASES.md), governed by [`MULTI_DEPARTMENT_UAT_PLAN.md`](MULTI_DEPARTMENT_UAT_PLAN.md), and tracked in [`UAT_ISSUE_REGISTER.md`](UAT_ISSUE_REGISTER.md).

| Department / Tester Group | Prepared Test Cases | Assigned Human Tester | Execution Date | Result | Sign-Off |
|---|---|---|---|---|---|
| **Warehouse Department** | `UAT-WH-01` .. `UAT-WH-06` (6) | *PENDING OWNER ASSIGNMENT* | *PENDING* | **PENDING** | *PENDING* |
| **Inventory Department** | `UAT-INV-01` .. `UAT-INV-05` (5) | *PENDING OWNER ASSIGNMENT* | *PENDING* | **PENDING** | *PENDING* |
| **Management / Admin** | `UAT-ADM-01` .. `UAT-ADM-05` (5) | *PENDING OWNER ASSIGNMENT* | *PENDING* | **PENDING** | *PENDING* |
| **General Staff** | `UAT-STF-01` .. `UAT-STF-07` (7) | *PENDING OWNER ASSIGNMENT* | *PENDING* | **PENDING** | *PENDING* |
| **Independent Testers** | `UAT-IND-01` .. `UAT-IND-06` (6) | *PENDING OWNER ASSIGNMENT* | *PENDING* | **PENDING** | *PENDING* |
| **Total** | **29 Test Cases** | **0 Executed by Humans** | — | **PENDING** | **NOT YET SIGNED OFF** |

---

## 3. Summary Conclusion

- **Engineering / Emulator Readiness:** **PASS** — Zero unresolved Critical or High functional defects; real API 37 connectivity defect (`EMU-DEF-001`) discovered, fixed, rebuilt, and verified end-to-end with mandatory server-side read-after-sync confirmation.
- **Physical Device Field Testing:** **NOT APPLICABLE** (explicitly cancelled by Owner).
- **Human Multi-Department UAT Acceptance:** **PENDING** — Ready for Owner to invite human testers, provision dedicated role-separated accounts, and record live sign-offs.
