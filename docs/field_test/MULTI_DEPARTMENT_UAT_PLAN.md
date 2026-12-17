# Smart Inventory — Multi-Department User Acceptance Testing (UAT) Plan

**Document Status:** READY FOR HUMAN UAT EXECUTION (Actual Human UAT: **PENDING**)  
**Prepared:** 2026-12-17  
**Project:** Smart Inventory — Offline-First Inventory & Expiration Tracker  
**Branch:** `feature/streamlit-web-admin-migration`  
**Primary Mobile Test Platform:** Android Emulator (`Medium_Phone_API_37.0`, API 37, `1080x2400`, `com.smartinventory.smart_inventory`)  
**Primary Web Admin Test Platform:** Python Streamlit Web Admin (`streamlit_admin/app.py`, local or Streamlit Community Cloud once published by Owner)  
**Physical Device Field Test Status:** **CANCELLED / NOT APPLICABLE** per Owner decision (real Android phone testing is not required).

---

## 1. Objectives & Scope

This plan governs structured User Acceptance Testing (UAT) across five operational perspectives using the **Android Emulator** for the Flutter mobile application and a desktop/mobile browser for the **Python Streamlit Web Admin**:

1. **Warehouse Department** — Stock receiving, Stock IN/OUT, warehouse/location handling, inter-warehouse transfers, batch tracking, and expiration management.
2. **Inventory Department** — Product catalog management, inventory balances, adjustments, low-stock & expiration monitoring, FEFO ordering, and inventory reports.
3. **Management / Admin** — Web Admin login, executive KPI dashboard, workspace overview, user & membership management, RBAC enforcement, audit logs, notifications, operational reports, and CSV exports.
4. **General Staff** — Standard user login, product viewing, inventory lookup, authorized daily operations, offline mode operation, automatic online synchronization, and local notification handling.
5. **Independent Testers** — End-to-end navigation, usability, Liquid Glass UI consistency, Light/Dark Mode switching, responsive phone/tablet layouts, error message clarity, unexpected input handling, permission boundary verification, and workflow reliability.

---

## 2. Environment Architecture & Isolation Rules

### 2.1 Approved UAT Environments

| Component | Test Environment | Safety / Isolation Control |
|---|---|---|
| **Flutter Android App** | Android Emulator (`Medium_Phone_API_37.0`, API 37) running `app-debug.apk` | Connect via `http://10.0.2.2:4000` (with `adb reverse tcp:4000 tcp:4000` if needed) |
| **Node.js User Backend** | Dedicated UAT/Isolated instance (`:4000`) backed by dedicated test workspace or isolated SQLite DB | **NEVER** run destructive write tests against real production business records |
| **Streamlit Web Admin** | Deployed Streamlit Community Cloud URL (once published by Owner) or local `streamlit run streamlit_admin/app.py` | Connects to dedicated UAT Workspace or read-only checks against Supabase PostgreSQL 17.12 |
| **Supabase PostgreSQL 17.12** | Production cloud instance (read-only verification only unless Owner designates a dedicated UAT Workspace) | RLS enabled & forced on `21` tenant tables; zero unapproved DDL/schema changes |

### 2.2 Mandatory Online & Data Safety Rules
- **Dedicated Test Workspace Only:** All write, adjustment, transfer, disposal, and conflict tests MUST target a dedicated UAT workspace (e.g., `WS_APEX` in an isolated test DB or an Owner-approved dedicated test workspace).
- **No Production Pollution:** Do NOT modify real business inventory, delete production records, or execute destructive SQL.
- **No Exposed Credentials:** Never paste `DATABASE_URL`, JWT secrets, service-role keys, or real admin passwords into chat logs, screenshots, or Git commits.
- **Mandatory Read-After-Sync Rule:** Offline-to-online sync tests are ONLY considered passed after verifying the updated server-side state via an independent online API/database read (never from local Flutter cache alone).

---

## 3. Participant Groups & Role-Based Test Accounts

> **Account Governance Rules:**
> 1. Every tester receives a **dedicated test account** mapped strictly to their assigned UAT role.
> 2. **Never** share real production administrator credentials with UAT participants.
> 3. **Never** temporarily elevate a `STAFF` or `Independent Tester` account to `OWNER`/`ADMIN` to bypass a test failure.
> 4. Keep tester identity (`user_id` / email) and workspace role (`OWNER`, `ADMIN`, `MANAGER`, `STAFF`, `GUEST`) separated so audit logs remain attributable and reproducible.
> 5. **No Fabricated Participants:** The "Assigned Human Tester" column MUST remain `PENDING OWNER ASSIGNMENT` until real individuals are invited and sign off.

| UAT Group | Workspace Role | Dedicated Test Account Placeholder | Primary App Surface | Assigned Human Tester | Sign-Off Status |
|---|---|---|---|---|---|
| **Warehouse Department** | `MANAGER` / `STAFF` | `uat.warehouse@smartinventory.test` *(or isolated seed `manager@smartinventory.app`)* | Android Emulator (Flutter) | *PENDING OWNER ASSIGNMENT* | **PENDING** |
| **Inventory Department** | `MANAGER` | `uat.inventory@smartinventory.test` | Android Emulator + Streamlit Web Admin | *PENDING OWNER ASSIGNMENT* | **PENDING** |
| **Management / Admin** | `OWNER` / `ADMIN` | `uat.admin@smartinventory.test` *(or isolated seed `owner@smartinventory.app`)* | Streamlit Web Admin + Mobile Admin Console | *PENDING OWNER ASSIGNMENT* | **PENDING** |
| **General Staff** | `STAFF` | `uat.staff@smartinventory.test` *(or isolated seed `staff@smartinventory.app`)* | Android Emulator (Flutter) | *PENDING OWNER ASSIGNMENT* | **PENDING** |
| **Independent Testers** | `STAFF` + `GUEST` + Unauthenticated | `uat.independent@smartinventory.test` + Guest Sandbox | Android Emulator + Streamlit Web Admin | *PENDING OWNER ASSIGNMENT* | **PENDING** |

---

## 4. Emulator Hardware Simulation Disclosure

Because Physical Device Field Testing is **CANCELLED**, testers and reviewers MUST clearly distinguish emulated capabilities from physical hardware:
- **Camera & Gallery:** Tested via Android Emulator virtual camera (`com.android.camera2`) and Android Photo Picker (`com.google.android.photopicker`). Results validate app permission handling, image upload (`POST /api/v1/uploads/images`), signed URL retrieval, and UI preview—NOT physical optical sensor quality.
- **GPS / Nearest Facility:** Tested via `adb emu geo fix <lon> <lat>` injected into Android `LocationManager`. Results validate runtime permission flow, coordinate acquisition, Haversine distance math, and nearest-facility ranking—NOT outdoor satellite GPS accuracy.
- **Notifications:** Tested via native Android `NotificationCompat` local notification channel (`smart_inventory_alerts`) and Android 13+ `POST_NOTIFICATIONS` permission. Remote push notifications (Firebase Cloud Messaging / FCM) are **NOT IMPLEMENTED** in this release and MUST NOT be claimed.

---

## 5. Execution Workflow & Entry / Exit Criteria

### 5.1 Entry Criteria (Verified Complete Before Human UAT)
- [x] Phase 1 Read-Only Security Audit complete (`docs/final_security/FINAL_READ_ONLY_SECURITY_AUDIT.md`).
- [x] Phase 2 Security Remediation complete with 0 unresolved Critical/High code defects (`docs/final_security/SECURITY_REMEDIATION_REPORT.md`).
- [x] Phase 3 Fresh Automated Regression Suites passing (`29/29` Streamlit, `35/35` Backend, `117/117` Flutter including live HTTP E2E).
- [x] Phase 6 Automated/Guided Emulator Functional QA & Read-After-Sync Verification passing with `EMU-DEF-001` fixed and retested (`app-debug.apk` rebuilt).
- [ ] **Owner Action Pending:** Publish `feature/streamlit-web-admin-migration` to GitHub and deploy Streamlit Community Cloud URL for remote Management/Admin UAT testers (local Streamlit execution remains available immediately).

### 5.2 Execution Steps for Each Human Tester
1. Confirm assigned test account, role, and target UAT workspace with the Project Owner.
2. Execute every assigned test case in [`docs/field_test/UAT_TEST_CASES.md`](UAT_TEST_CASES.md) in sequence.
3. Record actual outcome (`PASS`, `FAIL`, `BLOCKED`), timestamp, workspace ID, and screenshot/log evidence.
4. For any unexpected behavior, log an entry immediately in [`docs/field_test/UAT_ISSUE_REGISTER.md`](UAT_ISSUE_REGISTER.md) without altering permissions or bypassing errors.
5. Submit completed results to the Project Owner to update [`docs/field_test/UAT_FINAL_SUMMARY.md`](UAT_FINAL_SUMMARY.md).

### 5.3 Exit Criteria for Human UAT Sign-Off
- 100% of Critical and High priority UAT test cases executed by real human testers across all 5 groups.
- 0 open Critical or High severity defects in `UAT_ISSUE_REGISTER.md`.
- Mandatory Online Read-After-Sync test case (`UAT-STF-06`) verified by human tester with server-side quantity confirmation.
- Signed acceptance recorded by real UAT participants in `UAT_FINAL_SUMMARY.md`.
