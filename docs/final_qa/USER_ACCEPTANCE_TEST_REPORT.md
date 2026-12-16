# Smart Inventory — User Acceptance Test (UAT) Report

**Audit Date:** 2026-12-16  
**Course:** CSS3344 Mobile Application Development  
**UAT Status:** **SIMULATED END-TO-END WORKFLOW ACCEPTANCE PASS — EXTERNAL HUMAN UAT NOT TESTED (REQUIRED BY PROJECT OWNERS PRIOR TO FINAL SUBMISSION)**

> **Strict Integrity Statement:** No independent human UAT participants were available in this automated/QA engineering environment. All simulated UAT journeys below were executed by the QA Lead via automated suites and live Android 17 emulator interaction. **External Human UAT is explicitly recorded as `NOT TESTED` and is NOT counted as PASS.**

---

## 1. Simulated Acceptance Scenarios Executed

| UAT ID | Business Workflow | Acceptance Criteria | Simulated Execution Evidence | Verdict |
| :--- | :--- | :--- | :--- | :---: |
| `UAT-SIM-01` | Dual Mobile Portal Separation (`User 4000` vs. `Admin 4001`) | Clear UI distinction between User Login and Admin Login; STAFF rejected on `:4001` (`403`); OWNER enters dedicated Mobile Admin Console | Live Android 17 Emulator (`EMU-01..EMU-05`) | **PASS (Simulated)** |
| `UAT-SIM-02` | Live Mobile Admin Console Oversight | Overview KPIs, Stock Balances (`Avail: ... EA/L`), FEFO Batches, Catalog, Sites, Members, Custom Roles, and Archive Governance load with zero errors | Live Android 17 Emulator (`EMU-05`, 11/11 HTTP `200`, `QA-DEF-001/002` verified) | **PASS (Simulated)** |
| `UAT-SIM-03` | Daily STAFF Mobile Operations & RBAC Guardrails | STAFF views assigned workspace only; can navigate all 5 tabs; cannot approve disposals (`Manager Role Required`) or archive workspace (`RBAC-01` disabled) | Live Android 17 Emulator (`EMU-06`) + PG17 QA (`QA-P2`) | **PASS (Simulated)** |
| `UAT-SIM-04` | Offline-First Persistence & Sync Recovery | Local Drift SQLite writes survive cold restart; sync push returns ACK; duplicate replay is idempotent; Admin Backend sees exact balance | `test/live_backend_e2e_test.dart` + Live Emulator Cold Restart (`EMU-10`) + PG17 QA (`QA-E2E-01`) | **PASS (Simulated)** |
| `UAT-SIM-05` | Location-Aware Nearest Facility Discovery | Live GPS coordinates rank workspace facilities via Haversine distance & bearing on interactive map | Live Android 17 Emulator (`EMU-07`, `3.13900, 101.68690` -> `#1 Dry Racking B2`) | **PASS (Simulated)** |
| `UAT-SIM-06` | Native Android System Alert Delivery | First-run `POST_NOTIFICATIONS` prompt grants permission and immediately delivers system tray alert | Live Android 17 Emulator (`EMU-08`, `dumpsys notification` confirmed `smart_inventory_alerts`) | **PASS (Simulated)** |
| `UAT-SIM-07` | Adaptive Usability (Light/Dark + Landscape) | Seamless Dark Mode switch and Landscape `NavigationRail` with zero layout overflow | Live Android 17 Emulator (`EMU-09`) + Compact `360x640` Widget Test | **PASS (Simulated)** |
| `UAT-HUM-01` | **External Human User Acceptance Testing** | Real non-developer users (teammates / pilot testers) complete onboarding, inventory tasks, camera capture, and usability survey on physical Android phones | **No human testers executed in this session** | **NOT TESTED** |

---

## 2. Owner Action Checklist to Complete Human UAT

Before final academic submission, the team should:
1. Install `build/google_drive_submission_package/Smart_Inventory_app-debug.apk` on at least one physical Android phone.
2. Have 2–3 group members or test users complete: User Sign-In, Camera Photo attachment, GPS Nearest Facility check, Offline toggle + Sync, and Admin Portal Sign-In.
3. Fill in real student names, IDs, and recorded physical-device screenshots in `docs/MAD_TECHNICAL_REPORT.md` / PDF before uploading to Google Drive / LMS.
