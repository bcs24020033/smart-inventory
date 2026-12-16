# Smart Inventory — Test & Validation Report (Fresh Evidence)

**Validation Date:** 2026-12-16  
**Workspace Root:** `C:\Users\Ling\StudioProjects\smart_inventory`  
**Evidence Standard:** Every result in Section 1 and Section 2 was freshly executed AFTER all Autonomous Continuation edits. Historical baseline numbers are explicitly separated in Section 3. Physical Android hardware verification is explicitly reported as **NOT VERIFIED** in Section 4.

---

## 1. Fresh Automated Test & Build Results (Post-Continuation)

| Component | Command | Result | Details |
| :--- | :--- | :--- | :--- |
| **Backend Integration Suite** | `npm.cmd test` (`backend/`) | **15 / 15 PASS** | `0` failed, `0` skipped (`1.21s`). Includes 3 new tests (`B-01` CSV export + formula injection + RBAC, `B-02` change-password + refresh revocation, `B-03` ledger & audit query filters). |
| **Web Admin TypeScript Check** | `.\node_modules\.bin\tsc.cmd --noEmit` (`web_admin/`) | **PASS (`0` errors)** | Strict TypeScript compilation passed with zero errors. |
| **Web Admin Vitest Suite** | `npm.cmd test` (`web_admin/`) | **12 / 12 PASS** | `3/3` test files (`app.test.tsx` 5, `workflows.test.tsx` 4, `continuation.test.tsx` 3). Covers concurrent 401 refresh mutex, CSV download, and Balances/Ledger/Audit live filters. |
| **Web Admin Production Build** | `npm.cmd run build` (`web_admin/`) | **PASS** | Vite `6.4.6` built `dist/index.html` (`0.46 kB`), `dist/assets/index-DboBvZ_N.css` (`8.18 kB`), `dist/assets/index-BFn7ffmt.js` (`301.59 kB`) in `814ms`. |
| **Flutter Static Analysis** | `dart analyze lib/ test/` | **PASS (`0` errors, `0` warnings)** | `prefer_initializing_formals` reduced from `18` to **`0`**. Remaining `31` `info` notices are Flutter 3.50 beta SDK `package:flutter/material.dart` migration infos (intentionally left unchanged because `pubspec.yaml` is protected). |
| **Flutter Unit & Widget Suite** | `flutter test --no-pub --no-version-check` | **71 / 71 PASS** (`1` skipped) | `0` failures (`10s`). The `1` skipped test is the intentionally gated F2.2 Drift placeholder test. Includes 4 new tests in `test/continuation_enhancements_test.dart`. |
| **Cross-Platform Live E2E** | `node .../scratch/phase2_scenarios_e2e.mjs` | **9 / 9 PASS** | Full 8 business scenarios + Security Regression against live Fastify + SQLite server and Flutter offline cold-restart sync. |
| **Android Debug APK Build** | `flutter build apk --debug --no-pub --no-version-check` | **PASS** | Built `build\app\outputs\flutter-apk\app-debug.apk` cleanly (`42.8s`). |

---

## 2. Live Android Emulator Validation (`emulator-5554`, Android 17 / API 37)

> [!IMPORTANT]
> Emulator validation proves functional app behavior on virtualized `sdk_gphone16k_x86_64` (Android 17 / API 37) against a live local backend. It is **NOT** a substitute for physical Android hardware testing (see Section 4).

| Check | Target / Action | Observed Result | Status |
| :--- | :--- | :--- | :--- |
| APK Installation & Clean Launch | `adb -s emulator-5554 install -r build\app\outputs\flutter-apk\app-debug.apk` + `pm clear` + `am start com.smartinventory.smart_inventory/.MainActivity` | `Performing Streamed Install -> Success`; launched `LoginView` cleanly. | **PASS (Emulator)** |
| Pre-Login Server URL Configuration (`F-01`) | Tapped **Configure Server URL** on `LoginView`; verified sheet rendered `REST API Base URL` (`http://10.0.2.2:4000/api/v1`), **Reset Default**, and **Save Endpoint**; tapped **Save Endpoint**. | Bottom sheet opened and saved endpoint with zero layout overflow. | **PASS (Emulator)** |
| Keyboard Login Submission (`F-02`) | Typed `owner@smartinventory.app`, moved to Password field, typed seeded dev credential dynamically, and sent `KEYCODE_ENTER` (`TextInputAction.done`). | Live backend logged `POST /api/v1/auth/login -> 200` (`68.5ms`); navigated to Workspace Selector showing `Elena Vance`, `Apex BioLogistics Hub (ACTIVE)`, and `Legacy 2025 Audit Vault (ARCHIVED)`. | **PASS (Emulator)** |
| Live Workspace Pull & Dashboard | Tapped **Enter Workspace** on `Apex BioLogistics Hub`. | Live backend logged `GET /api/v1/sync/pull -> 200` (`3.5ms`); Dashboard rendered live SQLite counts (`Catalog SKUs: 3`, `5 balance rows`, `Low Stock: 1`, `Active Transfers: 1`, `Pending Disposal Approvals`). | **PASS (Emulator)** |
| Sync Monitor, Dark Mode & `Last synced` (`F-03`) | Navigated to **Sync** tab, toggled Dark Mode, and tapped **Pull Latest**. | Live backend logged `GET /api/v1/sync/pull -> 200` (`1.4ms`); banner showed `Pulled latest authoritative snapshot from server for ws_apex.` and transport card updated to `Last synced: 11:36:47`. | **PASS (Emulator)** |
| Logcat Runtime Health | Filtered `adb logcat -d` for `EXCEPTION CAUGHT`, `RenderFlex`, `FATAL EXCEPTION`, `AndroidRuntime: FATAL`. | `EMULATOR_ERROR_LINES=0` (zero runtime exceptions or layout overflows). | **PASS (Emulator)** |
| Cleanup & Port Hygiene | Stopped temporary backend process and checked port `4000`. | `PORT_4000_FREE`. | **PASS** |

---

## 3. Historical Baseline Comparison (Hold Baseline `16a735d` vs. Current)

| Metric | Hold Baseline (`16a735d`) | Current Post-Continuation | Delta |
| :--- | :---: | :---: | :---: |
| Backend Tests Passing | `12 / 12` | **`15 / 15`** | `+3` |
| Web Admin Tests Passing | `9 / 9` | **`12 / 12`** | `+3` |
| Flutter Tests Passing | `67 / 67` (`1` skipped) | **`71 / 71`** (`1` skipped) | `+4` |
| Cross-Platform E2E Scenarios | `9 / 9` | **`9 / 9`** | `0` regressions |
| `dart analyze` `prefer_initializing_formals` | `18` | **`0`** | `-18` |
| `dart analyze` Errors / Warnings | `0 / 0` | **`0 / 0`** | Clean |

---

## 4. Physical Android Device Verification — **NOT VERIFIED**

No physical Android hardware device was connected during this execution (`adb devices` reported only `emulator-5554`). Physical Android hardware verification therefore remains **`NOT VERIFIED`**.

### Physical-Device QA Checklist (Execute When Physical Device Is Connected)

1. **USB / LAN Connectivity & Persisted Endpoint (`F-01`)**
   - [ ] Install `build/app/outputs/flutter-apk/app-debug.apk` on a physical Android phone (Android 12–16).
   - [ ] Tap **Configure Server URL** on `LoginView` and point to the host LAN IP (`http://<HOST-LAN-IP>:4000/api/v1`) or run `adb reverse tcp:4000 tcp:4000` with `http://127.0.0.1:4000/api/v1`.
   - [ ] Force-stop and relaunch the app; verify the saved endpoint persists across cold restarts via hardware-backed Keystore (`FlutterSecureStorage`).
2. **Authentication & Keyboard Ergonomics (`F-02`)**
   - [ ] Enter Work Email, press software IME **Next** key, enter Password, press IME **Done** key; confirm live login succeeds without tapping the button.
   - [ ] Verify invalid credentials return an inline error banner and never create a synthetic offline session.
3. **Hardware Sensors & Native MethodChannel (`MainActivity.kt`)**
   - [ ] Verify `ConnectivityManager` online/offline detection under real Airplane Mode toggling.
   - [ ] Verify real-world barcode/QR capture or hardware scanner input on Inventory/Operations screens.
   - [ ] Verify camera/gallery product image capture and signed upload to the backend.
4. **Offline Queue Cold-Restart Durability**
   - [ ] Toggle Airplane Mode ON, record a stock movement, force-close the app from Recents, relaunch, confirm queued mutation persists in `LocalFileInventoryRepository`, toggle Airplane Mode OFF, tap **Sync Now**, and verify SQLite balance updates on Web Admin.
5. **Ergonomics, Display Cutouts & Adaptive Theme**
   - [ ] Verify Light Mode and Dark Mode contrast, Liquid Glass blur performance (60fps scroll without jank), display cutout/notch safe areas, and small-screen (`<= 360dp`) zero overflow across all 5 tabs.
