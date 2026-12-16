# Smart Inventory — Compatibility Test Report

**Audit Date:** 2026-12-16  
**Scope:** Android screen sizes, orientations, themes, Android API 37 runtime permissions, Web Admin production bundle, and database dialect parity (SQLite vs. PostgreSQL 17).

---

## 1. Compatibility Matrix

| Dimension | Configuration Tested | Verification Method | Result |
| :--- | :--- | :--- | :---: |
| **Android Emulator (High-Res Phone)** | Pixel 10 Pro XL AVD (`emulator-5554`), Android 17 (API 37), `1344 x 2992`, `480 dpi` — Portrait (`rotation=0`) | Live Emulator QA (`EMU-01..EMU-11`) | **PASS** (0 crashes, 0 RenderFlex overflows) |
| **Android Emulator (Landscape Adaptive)** | Pixel 10 Pro XL AVD (`emulator-5554`), `2992 x 1344` Landscape (`rotation=1`) | Live Emulator QA (`EMU-09`) | **PASS** (Automatically switches Bottom Navigation Bar to left `NavigationRail`) |
| **Compact Phone Layout (`360 x 640`)** | Small Android phone viewport across all 5 tabs in Light & Dark Mode | Flutter Widget Test (`test/phase2_ui_and_warehouse_test.dart`) | **PASS** (0 overflow errors) |
| **Adaptive Theme Support** | Light Mode, Dark Mode, System Mode (`Balanced Glass + Soft Blue Gradient`) | Flutter Widget Tests (`test/app_flows_and_theme_test.dart`) + Live Emulator Dark/Light toggle + Web Admin tests | **PASS** |
| **Android 13+ / 17 Runtime Permissions** | `POST_NOTIFICATIONS`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` | Live Android 17 Emulator (`GrantPermissionsActivity` + `dumpsys notification` + `LocationManager`) | **PASS** (`QA-DEF-003` verified) |
| **Database Dialect Parity** | Local SQLite (`better-sqlite3` / Drift) <-> PostgreSQL 17 (`PGlite` & Actual Supabase Cloud PG 17.12) | Backend `npm test` (35/35), PG17 QA (`21/21`), Read-Only Supabase Cloud PG 17.12 audit | **PASS** |
| **Web Admin Build & TypeScript** | React 18 + TypeScript + Vite 6 (`tsc --noEmit` + `vite build`) | Automated build (`307.66 kB` JS, `8.18 kB` CSS) + Vitest (`21/21`) | **PASS** |
| **Physical Android Devices (Samsung / Xiaomi / Pixel Hardware)** | None attached (`adb devices`: 0 physical devices) | — | **NOT TESTED** |
| **Older Android Versions (API 24–32) & Tablet Hardware** | No additional AVD images installed per governance rules ("do not install new emulators") | Code-level compatibility guards (`Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU` / `O`) audited in `MainActivity.kt` | **NOT TESTED ON RUNTIME AVD (Code-Audited Only)** |
| **Live Browser Cross-Browser Check (Chrome / Edge / Firefox / Safari)** | Vitest `jsdom` + Vite production bundle only; no live Playwright browser run against `:5173` | — | **PARTIAL (Vitest/Build PASS; Real Browser UI NOT TESTED)** |

---

## 2. Build Toolchain Compatibility Notes (Informational Warnings)

During `flutter build apk --debug`, Flutter emitted non-blocking deprecation advisories for upcoming Flutter releases:
- Gradle `9.3.1` (future Flutter versions will require `>= 9.5.0`)
- Android Gradle Plugin `9.1.1` (future Flutter versions will require `>= 9.3.1`)
- Kotlin Gradle Plugin `2.4.10` (future Flutter versions will require `>= 2.4.20`)

Current compilation succeeds cleanly in `13.6s` with **0 build errors**; these toolchain versions are logged transparently for future maintenance and were intentionally **not** upgraded during QA stabilization to preserve build stability.
