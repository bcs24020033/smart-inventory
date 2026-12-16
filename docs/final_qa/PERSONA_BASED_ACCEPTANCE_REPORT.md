# Smart Inventory — Persona-Based Acceptance Report

**Audit Date:** 2026-12-16  
**Environments Executed:**
- Isolated **PostgreSQL 17 (`PGlite`)** Dual-Backend QA Harness (`qa_comprehensive_suite.mjs` on TCP `:4100` & `:4101`, migrations 001–003) — **21/21 PASS**
- Live **Android 17 Emulator (`emulator-5554`)** against isolated Dual Backends (`:4000` & `:4001`)
- Flutter Widget & Unit Suites (`117/117 PASS`) + Web Admin Vitest Suite (`21/21 PASS`)

---

## 1. Nine-Persona Acceptance Matrix

| Persona ID | Role / Actor | Key Scenarios Executed | Verification Environment | Result |
| :--- | :--- | :--- | :--- | :---: |
| **Persona 1** | **New / First-Time Normal User** | Registration on `:4000`, workspace creation, initial catalog/warehouse setup, invalid-input form validation (`400`), rejected self-registration on Admin `:4001` (`403 ADMIN_REGISTER_FORBIDDEN`) | PG17 Dual-Backend (`QA-P1-01..03`) + Flutter Widget Tests | **PASS** |
| **Persona 2** | **Normal Daily Mobile User (`STAFF`)** | Login on `:4000`, workspace isolation (sees only assigned workspace), stock-in & stock-out (`STOCK_IN`/`STOCK_OUT`), disposal request (pending approval), GPS Nearest Facility Locator, Native Android Notification, blocked from Admin Login `:4001` (`403`) & blocked from expired-batch dispatch (`422`) | PG17 Dual-Backend (`QA-P2-01..02`) + **Live Android 17 Emulator** | **PASS** |
| **Persona 3** | **Offline Field Worker** | Local Drift SQLite writes while offline, force-stop cold restart persistence, reconnect sync push (`POST /sync/push`), ACK confirmation (`200`), duplicate mutation replay idempotency (`replayed=true`, exact scaled balance), server-side tamper rejection (`422`) | `test/live_backend_e2e_test.dart` + PG17 Dual-Backend (`QA-P3-01..02`, `QA-E2E-01`) + **Live Emulator Cold Restart** | **PASS** |
| **Persona 4** | **Manager (`MANAGER`)** | Authorized login on Independent Admin Backend `:4001`, FEFO expiration dashboard visibility, inventory balance inspection, pending disposal approval workflow, restricted from OWNER-only custom role / workspace archive actions (`403`) | PG17 Dual-Backend (`QA-P4-01`) + Backend RBAC Suite (`35/35`) | **PASS** |
| **Persona 5** | **Workspace Admin (`ADMIN`)** | Authorized login on `:4001`, member invitation (`POST /members` without leaking temporary password), role assignment (`STAFF` <-> `MANAGER`), access revocation immediately invalidating User Backend `:4000` access (`403`), audit log inspection | PG17 Dual-Backend (`QA-P5-01`, `QA-E2E-02`) + Web Admin Suite (`21/21`) | **PASS** |
| **Persona 6** | **Workspace Owner (`OWNER`)** | Full governance on Mobile Admin Console (`:4001`) & Web Admin: live KPIs, stock balances (`QA-DEF-001/002`), FEFO batches, custom role creation (`Quality Auditor`), workspace archive lifecycle (`423` read-only enforcement) | PG17 Dual-Backend (`QA-P6-01`) + **Live Android 17 Emulator (`owner@smartinventory.app`)** | **PASS** |
| **Persona 7** | **Read-Only Guest Evaluator** | `Continue as Guest` on User Backend `:4000` loads isolated Demo Workspace (`GUEST (READ-ONLY)` badge, no `Switch` workspace button, `markNotificationRead` no-op, write mutations blocked `403`); Guest endpoint on Admin `:4001` strictly blocked (`403 ADMIN_GUEST_FORBIDDEN`) | Flutter `remediation_auth_ui_parity_test.dart` + Backend Suite + PG17 QA | **PASS** |
| **Persona 8** | **Cross-Tenant / Malicious Attacker** | Cross-workspace BOLA probes on `:4000` & `:4001` (`403`), cross-realm JWT replay (`user` token -> `:4001` & `admin` token -> `:4000` -> `401`), forged JWT (`401`), `/sync/pull` probed on Admin `:4001` (`404`), `>128`-char login password DoS probe (`401` without length oracle), CSV formula injection sanitization | PG17 Dual-Backend (`QA-NEG-01..06`, Security Suite) + Flutter CSV sanitization test | **PASS** |
| **Persona 9** | **Academic Lecturer / Evaluator** | Fresh Debug APK installation via `adb`, Light/Dark theme switching, Portrait <-> Landscape `NavigationRail` adaptation, read-only Supabase Cloud verification (`PG 17.12`, 26 tables, 21 forced RLS policies), clean Git repository & ignored `.env` | **Live Android 17 Emulator** + Read-Only Supabase Cloud Audit | **PASS** |

---

## 2. Transparency Note

All 9 personas were exercised through deterministic automated suites and direct live emulator interactions executed by the QA engineer. **No external human UAT volunteers** participated in this run; external human UAT remains transparently marked `NOT TESTED` in `USER_ACCEPTANCE_TEST_REPORT.md`.
