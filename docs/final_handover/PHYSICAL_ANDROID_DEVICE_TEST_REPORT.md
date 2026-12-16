# Smart Inventory — Physical Android Device Testing Report

**Overall Priority 2 Status:** `NOT TESTED` / `BLOCKED` (No physical Android handset connected to this workstation; Debug APK build & emulator verification are `VERIFIED`)  
**Git Branch / Code Commit:** `feat/cloud-supabase-drift-gate1-5` (`437d4b05cc6dc4853c7567b2d7da72d7a1c869e2`)  
**Strict Honesty Statement:** Only an Android Emulator (`emulator-5554`, `sdk_gphone16k_x86_64`) was attached during inspection. Per engineering standards, emulator execution is **NOT** substituted for physical Android hardware QA.

---

## 1. Device & Environment Detection Evidence

### Commands Executed
1. `adb version`
2. `adb devices -l`
3. `Get-Item build/app/outputs/flutter-apk/app-debug.apk` & `Get-FileHash -Algorithm SHA256`
4. `aapt2 dump badging build/app/outputs/flutter-apk/app-debug.apk`

### Observed Output
- **ADB Version:** `Android Debug Bridge version 1.0.41` (`Version 37.0.3-16887417`)
- **Connected Devices (`adb devices -l`):**
  ```text
  List of devices attached
  emulator-5554          device product:sdk_gphone16k_x86_64 model:sdk_gphone16k_x86_64 device:emu64xa16k transport_id:1
  ```
- **Physical Android Devices Detected:** `0` (`BLOCKED` — requires Owner to connect a physical Android phone via USB Debugging or Android Wireless Debugging).

---

## 2. Verified Debug APK Package Integrity (`VERIFIED`)

| Property | Verified Value |
|---|---|
| **APK Path** | `build/app/outputs/flutter-apk/app-debug.apk` |
| **Application ID** | `com.smartinventory.smart_inventory` |
| **App Label** | `Smart Inventory` |
| **Version** | `1.0.0` (`versionCode: 1`) |
| **Compile / Target SDK** | `compileSdk = 36` / `targetSdk = 36` (Android 16) |
| **Bundled Native ABIs** | `arm64-v8a`, `armeabi-v7a`, `x86_64` (compatible with modern 64-bit & 32-bit physical Android phones) |
| **Declared Permissions** | `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`, `CAMERA`, `POST_NOTIFICATIONS` |
| **File Size** | `200,261,767` bytes (`190.98 MB`) |
| **SHA-256** | `319069D7385FF78A34C668C59CB634BD591CF78380916A760B60CE3AAF648353` |
| **Prior Emulator Smoke Status** | `VERIFIED` on `emulator-5554` (API 37, 16KB page size): Drift v2 boot (0 fatal errors), live Guest sign-in + `/sync/pull`, live native `FUSED` GPS Facility Map |

---

## 3. 14-Point Physical Android Device QA Checklist (Status: `NOT TESTED`)

| # | Test Scenario | Physical Device Status | Emulator Baseline (Non-Equivalent) |
|---|---|---|---|
| 1 | Clean APK install (`adb -s <SERIAL> install -r`) without affecting existing phone data | `NOT TESTED` | `VERIFIED` |
| 2 | Cold launch & Splash/Auth screen rendering (0 crashes in `logcat`) | `NOT TESTED` | `VERIFIED` |
| 3 | User registration / Login + JWT session persistence across app restart | `NOT TESTED` | `VERIFIED` |
| 4 | Isolated Guest Demo Mode entry & read-only enforcement | `NOT TESTED` | `VERIFIED` |
| 5 | Dashboard KPIs, FEFO expiration alerts, and workspace switching | `NOT TESTED` | `VERIFIED` |
| 6 | Product catalog CRUD (create/edit product with barcode + low-stock threshold) | `NOT TESTED` | `VERIFIED` |
| 7 | Stock-In / Stock-Out / Adjustment / Transfer exact-math movements | `NOT TESTED` | `VERIFIED` |
| 8 | Camera barcode scanning (`mobile_scanner`) with real physical barcode | `NOT TESTED` | `NOT TESTED` (hardware camera required) |
| 9 | Camera photo capture & Gallery upload (`<= 1024px` downscaling) | `NOT TESTED` | `NOT TESTED` (hardware camera required) |
| 10 | Live hardware GPS fix & Nearest Facility Locator (Haversine distance) | `NOT TESTED` | `VERIFIED` (mock FUSED fix) |
| 11 | Airplane Mode offline mutation queueing into Drift v2 SQLite | `NOT TESTED` | `VERIFIED` (unit/widget + emulator DB) |
| 12 | Reconnect auto-sync via native Android `ConnectivityManager` + idempotency | `NOT TESTED` | `VERIFIED` (unit/backend E2E) |
| 13 | Android Local Notifications (`POST_NOTIFICATIONS` runtime permission + alert tray) | `NOT TESTED` | `VERIFIED` (unit + channel smoke) |
| 14 | Light/Dark theme toggle, screen rotation, and memory/scroll smoothness | `NOT TESTED` | `VERIFIED` |

---

## 4. Owner Physical Android Device Testing Runbook (Safe / Non-Destructive)

Follow these steps once a physical Android handset (Android 10+ recommended) is connected via USB cable. **These commands never factory-reset or wipe personal device data.**

### Step 1: Authorize Phone & Verify Connection
1. On the Android phone: enable **Developer Options -> USB Debugging** and tap **Allow** on the RSA fingerprint prompt.
2. On the PC, verify the physical serial appears (NOT `emulator-5554`):
   ```powershell
   adb devices -l
   ```
3. Inspect device compatibility (replace `<SERIAL>` with your phone's serial):
   ```powershell
   adb -s <SERIAL> shell getprop ro.product.model
   adb -s <SERIAL> shell getprop ro.build.version.release
   adb -s <SERIAL> shell getprop ro.product.cpu.abi
   ```

### Step 2: Start Local Backends & Forward USB Port
1. Terminal 1 — Start Architecture A Backends (`:4000` User + `:4001` Admin):
   ```powershell
   cd backend
   npm run start:all
   ```
2. Terminal 2 — Reverse-forward port `4000` over USB so the phone reaches the PC's User Backend via `http://127.0.0.1:4000` without opening LAN firewall ports:
   ```powershell
   adb -s <SERIAL> reverse tcp:4000 tcp:4000
   ```
   *(Note: If launching with a fresh APK pointed at USB reverse forwarding, run `flutter run -d <SERIAL> --dart-define=API_BASE_URL=http://127.0.0.1:4000`, OR point `--dart-define=API_BASE_URL=http://<PC_LAN_IP>:4000` when testing over Wi-Fi.)*

### Step 3: Non-Destructive APK Installation & Log Capture
```powershell
# Verify APK SHA-256 before installing
Get-FileHash build\app\outputs\flutter-apk\app-debug.apk -Algorithm SHA256

# Safe update-install (does NOT touch other apps or personal data)
adb -s <SERIAL> install -r build\app\outputs\flutter-apk\app-debug.apk

# Launch Smart Inventory
adb -s <SERIAL> shell monkey -p com.smartinventory.smart_inventory -c android.intent.category.LAUNCHER 1

# Capture app logcat for diagnostics (Ctrl+C to stop)
adb -s <SERIAL> logcat -v time | Select-String -Pattern "smart_inventory|flutter|FATAL|AndroidRuntime"
```

### Step 4: Execute Checklist & Record Results
- Walk through items `#1`–`#14` in Section 3 above.
- Specifically verify physical-hardware-only features: real rear-camera barcode scan (`#8`), real photo capture (`#9`), outdoor/indoor GPS fix (`#10`), Airplane Mode toggle -> queued offline stock-out -> reconnect auto-sync (`#11`–`#12`), and Android notification shade delivery (`#13`).
- Optional cleanup after QA (removes only Smart Inventory):
  ```powershell
  adb -s <SERIAL> uninstall com.smartinventory.smart_inventory
  ```

---

## 5. Files Modified (Priority 2)

- None in application source code (APK already compiled cleanly with `arm64-v8a`, `armeabi-v7a`, `x86_64`, `0` errors).
- Created: `docs/final_handover/PHYSICAL_ANDROID_DEVICE_TEST_REPORT.md`

---

## 6. External Dependencies & Owner Actions Required

- **External Dependency:** Physical Android handset connected via USB or Wireless Debugging.
- **Owner Action Required:** Connect a physical Android device and run Section 4 (or connect the device and ask the agent to execute the 14-point automated/interactive physical QA pass directly).
