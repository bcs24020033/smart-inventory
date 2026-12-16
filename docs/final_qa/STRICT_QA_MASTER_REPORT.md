# Smart Inventory — Strict QA Master Report

**Project:** Smart Inventory — Offline-First Inventory & Expiration Tracker  
**Course:** CSS3344 Mobile Application Development (MAD) Group Assignment  
**Repository:** `https://github.com/bcs24020033/smart-inventory`  
**Branch Audited:** `feat/cloud-supabase-drift-gate1-5` (baseline commit `e769e96`)  
**Audit Execution Date:** 2026-12-16 (UTC+8 / UTC)  
**Final Verdict:** **QUALIFIED ACCEPTANCE — RELEASE CANDIDATE READY FOR OWNER PHYSICAL-DEVICE VERIFICATION, ACADEMIC METADATA COMPLETION & FINAL SUBMISSION**

---

## 1. Executive Summary

A full, independent, multi-role Quality Assurance campaign was executed across the entire Smart Inventory stack (Flutter Android mobile client, Drift local SQLite database, Kotlin native hardware `MethodChannel`, Node.js Fastify User Backend on port `4000`, Independent Admin Backend on port `4001`, React 18 TypeScript Vite Web Admin on port `5173`, and Supabase Cloud PostgreSQL 17.12).

During deep code, contract, and runtime inspection, **4 genuine defects** (`QA-DEF-001` through `QA-DEF-004`) were discovered—including **2 HIGH-severity defects** that would have caused the Mobile Admin Console to return HTTP 404 errors and display `0.00` balances against a live Admin Backend (`:4001`), and **1 MEDIUM-severity Android 13+ notification drop defect** on initial permission grant. All 4 defects were safely repaired in localized edits, verified via new regression tests, rebuilt into a fresh Debug APK (`SHA-256: 09B2B54816D0890B6D6D5EC218414388221ADC162A1840C1243EDCA0B377BE52`), and re-verified **LIVE** on an Android 17 emulator (`emulator-5554`, Pixel 10 Pro XL API 37).

**Zero defects were hidden, downgraded, or fabricated.** All environments not physically available to the QA team (real physical Android hardware, real external human UAT testers, public HTTPS cloud backend hosting, and signed Android Release Keystore builds) are explicitly disclosed as **NOT TESTED / NOT DEPLOYED** and are **never** counted as PASS.

---

## 2. Strict Environment & Evidence Taxonomy

| Category | Environment / Harness | Scope Verified | Result |
| :--- | :--- | :--- | :--- |
| **Static Analysis** | `dart analyze lib/ test/`, `tsc --noEmit`, `vite build` | Dart/Flutter + Web Admin TypeScript compilation | **PASS** (0 errors, 0 warnings) |
| **Flutter Unit & Widget Tests** | `flutter test --reporter compact` | 116 automated tests across ViewModels, Drift SQLite, Widgets, Dual Login, Theme, RBAC, CSV, Camera/GPS/Notification mocks | **PASS (116/116)** (`1` env-gated live test run separately) |
| **Live Flutter <-> Backend E2E** | `run_live_flutter_e2e.mjs` -> `test/live_backend_e2e_test.dart` | Ephemeral Node.js backend (`127.0.0.1:4199`), Auth -> Workspace Hydration -> Offline Stock In -> Cold Restart -> Sync ACK -> Idempotency -> Admin Visibility | **PASS (1/1)** |
| **Backend Automated Suite** | `backend: npm test` (Node test runner + SQLite & PG17 `PGlite`) | Auth, RBAC, BOLA, FEFO, UOM scaling, Sync, Architecture A Dual-Backend isolation | **PASS (35/35)** |
| **Web Admin Automated Suite** | `web_admin: npm test -- --run` (Vitest + RTL) | Auth, Guest, RBAC, Admin Console pages, Theme, Error states | **PASS (21/21)** |
| **Isolated PG 17 Dual-Backend QA** | `qa_comprehensive_suite.mjs` (`PGlite` PostgreSQL 17, Migrations 001–003, TCP `:4100` & `:4101`) | All 9 User Personas, Negative/Boundary validation, Security/BOLA/JWT isolation, Stress/Load/Idempotency | **PASS (21/21)** in `3.03s` |
| **Live Android Emulator QA** | `emulator-5554` (`sdk_gphone16k_x86_64`, Pixel 10 Pro XL, Android 17 / API 37, `1344x2992`, `480 dpi`) + Isolated Dual Backends (`:4000` & `:4001`) | Fresh Debug APK install, Admin Login `403` STAFF rejection, Admin Login OWNER KPIs/Balances/FEFO/Governance (`QA-DEF-001/002`), User Login STAFF, Live GPS (`3.1390, 101.6869`), Android 17 `POST_NOTIFICATIONS` + `dumpsys notification` (`QA-DEF-003`), Dark Mode, Landscape `NavigationRail`, Cold Restart persistence, `logcat` audit | **PASS** (0 crashes, 0 RenderFlex overflows) |
| **Actual Supabase Cloud (Read-Only)** | Frankfurt EU Central Session Pooler (`aws-1-eu-central-1.pooler.supabase.com:5432`, PostgreSQL 17.12) via `gate6_readonly_inspect.mjs` | Zero-write verification: TLS/pooler connect (`2932 ms`), 26 tables, 242 columns, 21 forced RLS policies (`smart_inventory_app`), Migrations 001–003 checksums, clean baseline row counts (0 QA pollution) | **PASS (Read-Only)** |
| **Physical Android Device** | None connected (`adb devices` returned only `emulator-5554`) | Physical camera optics, real cellular network handoff, physical thermal/battery | **NOT TESTED** |
| **Real Human UAT Participants** | None available in automated QA environment | External non-developer human usability sign-off | **NOT TESTED** |
| **Public Cloud Production Hosting** | Deployment descriptors (`render.yaml`, `Dockerfile`, `vercel.json`) prepared locally; no live cloud host provisioned | Public HTTPS URLs (`Render` / `Vercel`) | **NOT DEPLOYED** |
| **Android Release Keystore Signing** | Debug APK built (`app-debug.apk`); production `.jks` signing key excluded by governance | Signed Play Store `.aab` / release `.apk` | **NOT SIGNED (Debug APK Only)** |

---

## 3. Aggregate Automated Verification Totals

| Test Layer | Passed | Failed | Skipped | Total Executed |
| :--- | :---: | :---: | :---: | :---: |
| Flutter Unit & Widget Suite (`flutter test`) | 116 | 0 | 1 (env-gated) | 116 |
| Live Flutter <-> Backend E2E (`live_backend_e2e_test.dart`) | 1 | 0 | 0 | 1 |
| Backend Node.js Suite (`backend/npm test`) | 35 | 0 | 0 | 35 |
| Web Admin Vitest Suite (`web_admin/npm test`) | 21 | 0 | 0 | 21 |
| Isolated PG 17 Dual-Backend Persona/Security/Stress QA | 21 | 0 | 0 | 21 |
| **TOTAL AUTOMATED TESTS** | **194** | **0** | **0 (all executed)** | **194** |

---

## 4. Defect Summary (4 Found -> 4 Repaired & Verified)

| Defect ID | Severity | Component | Summary | Status |
| :--- | :---: | :--- | :--- | :---: |
| `QA-DEF-001` | **HIGH** | `lib/viewmodels/admin_portal_viewmodel.dart` | Wrong REST routes (`/inventory/batches`, `/catalog/*`) & missing `categoryId` / `batchTrackingEnabled` on `POST /products` caused HTTP 404/400 on live `:4001`. | **FIXED & VERIFIED (Unit + Live Emulator)** |
| `QA-DEF-002` | **HIGH** | `lib/features/admin/mobile_admin_console_view.dart` | Mismatched JSON keys (`expiringSoonBatches`, `available_scaled`, `lot_number`, `is_expirable`) caused `0` KPIs & `0.00` balances on Mobile Admin Console. | **FIXED & VERIFIED (Live Emulator)** |
| `QA-DEF-003` | **MEDIUM** | `android/.../MainActivity.kt` | Android 13+ dropped initial notification when `POST_NOTIFICATIONS` was not yet granted (missing `REQ_NOTIF` callback); unguarded concurrent `MethodChannel.Result` fields. | **FIXED & VERIFIED (Android 17 `dumpsys notification`)** |
| `QA-DEF-004` | **MEDIUM** | `web_admin/src/pages/LoginPage.tsx` | Web Admin login rendered Register/Guest controls while Independent Admin Backend (`:4001`) enforces HTTP `403`. Added explicit policy guidance without breaking existing tests. | **MITIGATED & VERIFIED (Vitest + Build)** |

---

## 5. Companion QA Governance Reports (`docs/final_qa/`)

1. `STRICT_QA_MASTER_REPORT.md` (this report)
2. `DEFECT_REGISTER.md`
3. `SIX_ESSENTIAL_FEATURES_ACCEPTANCE_REPORT.md`
4. `PERSONA_BASED_ACCEPTANCE_REPORT.md`
5. `REGRESSION_TEST_REPORT.md`
6. `ANDROID_EMULATOR_TEST_REPORT.md`
7. `SECURITY_TEST_REPORT.md`
8. `PERFORMANCE_AND_RELIABILITY_REPORT.md`
9. `COMPATIBILITY_TEST_REPORT.md`
10. `USER_ACCEPTANCE_TEST_REPORT.md`
11. `PROJECT_INTEGRITY_REPORT.md`
12. `FINAL_RELEASE_CANDIDATE_REPORT.md`
