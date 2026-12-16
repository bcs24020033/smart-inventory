# Smart Inventory — Independent Test & Runtime Evidence Matrix

**Audit Date:** 2026-12-16  
**Audited Commit:** `31721a044972840c0325bad4912250c5b5619327` (`master`)  
**Execution Principle:** All suites below were freshly executed during this independent audit using isolated temporary storage where applicable, leaving the Git working tree completely unmodified.

---

## 1. Automated Test & Static Analysis Matrix

| Layer / Check | Exact Command Executed | Result | Counts / Metrics | Notes & Scope |
|---|---|---|---|---|
| **Backend Unit & API Integration** | `npm.cmd test` (cwd: `backend/`) | **PASS** | `22 passed`, `0 failed`, `0 skipped` (`2.32s`) | Uses Node built-in test runner against isolated DB instances. Covers auth, password bounds, RBAC, Guest `403`, Bearer logout, `sid` revocation, inventory ledger, sync, and reports. |
| **Web Admin Unit & Component Tests** | `npm.cmd test` (cwd: `web_admin/`) | **PASS** | `19 passed`, `0 failed` across 5 test files (`2.39s`) | Vitest suite covering `SmartInventoryApiClient`, memory-only tokens, single-flight refresh, Guest read-only UI parity, and admin views. |
| **Web Admin TypeScript Check** | `npx.cmd tsc --noEmit` (cwd: `web_admin/`) | **PASS** | `0 errors`, `0 warnings` | Strict TypeScript compilation verification with zero disk output. |
| **Web Admin Isolated Production Build** | `npx.cmd vite build --outDir $env:TEMP\si_audit_vite_dist --emptyOutDir` (cwd: `web_admin/`) | **PASS** | `37 modules transformed`, `645ms`; `index.html` `0.46 kB`, `index-DboBvZ_N.css` `8.18 kB`, `index-yBD-Le6f.js` `307.07 kB` (gzip `88.59 kB`) | Built strictly to `%TEMP%` and deleted immediately after verification to preserve read-only audit hygiene. |
| **Flutter / Dart Static Analysis** | `dart analyze lib/ test/` (cwd: repo root) | **PASS** | `0 errors`, `0 warnings`, `33 info` | Info notices are SDK-wide Flutter 3.47+ `material.dart` deprecation/style notices; zero compile errors or warnings. |
| **Flutter Unit & Widget Tests** | `flutter test --no-pub --no-version-check --reporter compact` (cwd: repo root) | **PASS** | `93 passed`, `0 failed`, `1 skipped` | The single skipped test (`test/live_backend_e2e_test.dart`) is explicitly gated by `RUN_LIVE_BACKEND_E2E=true` and is executed live inside E2E Suite #1 below. |

---

## 2. Cross-Platform Live E2E Verification Matrix

| E2E Suite | Exact Script Executed | Result | Scenario Count | Isolation & Coverage |
|---|---|---|---|---|
| **Live E2E #1 — Core Cross-Platform & Offline Sync** | `node .../scratch/phase2_scenarios_e2e.mjs` | **PASS** | **9 / 9 PASS** | Spawns isolated backend on port `4199` with `os.tmpdir()` SQLite DB & uploads. Includes live Flutter `test/live_backend_e2e_test.dart` (Scenario 5), offline queue push/pull, conflict diagnostics, transfers, disposals, and cross-client sync. |
| **Live E2E #2 — Auth, Hardening & Guest Parity** | `node .../scratch/final_completion_auth_guest_e2e.mjs` | **PASS** | **4 / 4 PASS** | Spawns isolated backend on ephemeral port `0` with `os.tmpdir()` DB & uploads. Verifies password bounds, Guest read-only `403` isolation, Bearer-only logout, immediate `sid` revocation, and cross-platform auth flow. |
| **Combined Live E2E Total** | Both E2E harnesses | **PASS** | **13 / 13 PASS** | Matches and independently confirms previous `13/13 PASS` completion claim. |

---

## 3. Android Build, Emulator & Physical Hardware Verification Matrix

| Verification Target | Method / Artifact | Result | Independent Evidence |
|---|---|---|---|
| **Android Debug APK Artifact** | Disk inspection of `build/app/outputs/flutter-apk/app-debug.apk` | **PASS (VERIFIED)** | Present on disk (`200,261,767` bytes, timestamp `2026-12-16 14:46:47`, built from code commit `a277613`; only docs commit `31721a0` followed). |
| **Android Emulator Live Smoke Test** | Cold launch `com.smartinventory.smart_inventory/.MainActivity` on `emulator-5554` (`sdk_gphone16k_x86_64`) against temporary isolated backend on `0.0.0.0:4000` (`%TEMP%\si_audit_emu_backend`, stopped & deleted after test) | **PASS** | 1. `GET /api/v1/health` -> HTTP `200` (`2.77ms`), reporting `PROVISIONAL_UNTIL_F21_GATE_2_APPROVAL`.<br>2. Login screen rendered cleanly (`Welcome Back`, `Sign In`, `Register`, `Continue as Guest`, `Endpoint: http://10.0.2.2:4000/api/v1`).<br>3. Tapped **Continue as Guest** (`(672, 2005)`): backend logged `POST /api/v1/auth/guest` (`200`, `5.23ms`) and `GET /api/v1/sync/pull` (`200`, `2.33ms`).<br>4. Rendered live Guest Dashboard: `Demo Logistics Sandbox`, `WS_GUEST_DEMO • GUEST (READ-ONLY)`, `Online`, `Catalog SKUs: 3 (4 balance rows)`, `Low Stock: 1 (1 batch alerts)`, `Active Transfers: 1 (0 pending disposals)`, `Sync Queue: 0 (0 ACK'd)`.<br>5. Logcat (`com.smartinventory.smart_inventory`, 80 newest entries): **0 crashes, 0 unhandled Dart exceptions, 0 RenderFlex overflow errors**. |
| **Android Release APK / AAB** | Static inspection of `android/app/build.gradle.kts` | **BLOCKED (NOT VERIFIED)** | Release build uses `signingConfig = signingConfigs.getByName("debug")` (line 36). Blocked by Gate 5 (`UNAPPROVED`). |
| **Physical Android Hardware QA** | `adb devices -l` | **NOT VERIFIED** | Only `emulator-5554` attached; zero physical Android devices available for verification (camera/barcode hardware, real keystore, OEM battery/background behavior, physical network switching untested). |

---

## 4. Test Evidence Summary

- **Total Independently Executed & Passed Automated Checks:** `22` (Backend) + `19` (Web Admin) + `93` (Flutter) + `13` (Live E2E) = **147 passed assertions/test cases, 0 failures**.
- **Static & Build Checks:** `tsc --noEmit` PASS, isolated `vite build` PASS, `dart analyze` 0 errors / 0 warnings, Debug APK verified on disk, Android Emulator live smoke test PASS.
- **Unverified Scope:** Physical Android hardware QA (`NOT VERIFIED`), production release-signed APK/AAB (`BLOCKED — Gate 5`), production TLS/cloud load & concurrency testing (`BLOCKED — Gate 5`).
