# Smart Inventory — Recovery Plan, Development Roadmap, Risk Register & Blocker Matrix (Phase D)

**Date:** 2026-12-11  
**Project Root:** `C:\Users\Ling\StudioProjects\smart_inventory`  
**Status Policy:** No fabricated completion percentages, dates, or test outcomes. Every status reflects direct filesystem and execution evidence.

---

## 1. Reconstructed Project Status

| Workstream / Phase | Reconstructed State | Preserved Completed Work | Remaining / Blocked Work |
| :--- | :--- | :--- | :--- |
| **Phase F1 — Flutter Foundation** | **COMPLETED** | Liquid Glass design tokens, Light/Dark/System `ThemeViewModel`, `SecureStorageService`, `GlassCard`/`GlassButton`/`StatusChip`, `FoundationHomeView`, 7 passing foundation tests | Minor defect fixes (`ThemeViewModel` dispose guard, `GlassCard` customSurfaceColor) — executing in Phase E |
| **Phase F2.1 — Logical Database Design (Rev 12A.3)** | **IN PROGRESS (`DRAFT`)** | `12a3_b_relationship_catalogue.md` complete & verified (Phase C: `65` REL, `70` OPEN, `D01`–`D30`, `RBAC-01`–`03`, Axes 1–3, `CM-01`–`CM-08`, §7.1/§8.1/§8.2 aligned) | Human resolution of 24 Tier-1 structural `OPEN` blockers (+ 46 Tier-2/3 items), unified 12A.3 ERD & logical data model, formal human approval |
| **Phase E (Unblocked) — Confirmed Domain Core & Service Contracts** | **EXECUTING AUTONOMOUSLY NOW** | Reuses `lib/core/` and `lib/services/` foundation contracts without modifying Drift shell | Pure-Dart confirmed domain engines (`QuantityMath` `D12`–`D16`/`D21`, `RbacPolicy` `D18`/`RBAC-01`–`03`, `LifecycleModels` `D05`/`D08`/`D25`/`D27`/`D29`/`D30`/Axes 1–3, `SyncQueueScheduler` `D06`/`D22`–`D26`/`D29`–`D30`, `LedgerConservation` `D07`/`D19`/`D20`), service interfaces (`IAuthService`, `IRestApiService`, `IConnectivityService`, `ISyncService`, `ApiException`), comprehensive unit/widget tests |
| **Phase F2.2 — Drift Physical Schema & Migrations** | **BLOCKED** | `pubspec.yaml` declares `drift`, `sqlite3_flutter_libs`, `drift_dev`, `build_runner`; `IDatabaseService` shell preserved | Blocked until F2.1 `12a3_b` is approved and all **24 Tier-1 `OPEN` structural blockers** are decided by user |
| **Gradle V3 — Android Build Alignment** | **DEFERRED / HOLD** | Full Phase 2 audit evidence (`phase2_master_final_audit_report.md`, `smart_inventory_deferred_issue_register.artifact.md`) | Upgrade AGP `9.1.0 -> 9.3.1`, KGP `2.4.0 -> 2.4.20`, Gradle `9.3.1 -> 9.5.0`, validate subproject classloader & APK build (`DEF-BUILD-01`..`09`) |
| **Backend REST API (`/api/v1`)** | **BLOCKED (Not Created)** | V1 REST API spec (974 lines, needs 12A.3 alignment) | Requires user confirmation of backend tech stack/runtime, server DB engine, auth infrastructure, and F2.1 Tier-1 schema resolution |
| **React Web Admin (`W-01`..`W-15`)** | **BLOCKED (Not Created)** | V1 UI/UX spec (453 lines, needs 12A.3 alignment) | Requires user confirmation of Web Admin repo location/tooling (e.g., Vite + React + TypeScript inside `web_admin/`), 12A.3-aligned API contract, and F2.1 Tier-1 resolution |
| **Mobile Feature UIs (`M-01`..`M-15`) & End-to-End Integration** | **PARTIALLY BLOCKED** | Foundation shell + confirmed domain core + service contracts | Full persistence, API integration, and workflow screens depend on F2.2 Drift DAOs and Backend API contracts |

---

## 2. Executable Recovery & Development Roadmap (Milestone Sequence)

```text
Milestone 1 [COMPLETED]  : Phase A Discovery, Phase B Full Audit, Phase C Rev 12A.3 Alignment (REL-LED-04 D02)
Milestone 2 [EXECUTING]  : Phase E Unblocked Flutter Domain Core (D01–D30, RBAC-01–03, Axes 1–3), Service Contracts,
                           Foundation Defect Fixes (ThemeViewModel, GlassCard), Full Automated Unit & Widget QA
Milestone 3 [GATE-1]     : Human Sign-Off on 24 Tier-1 Structural OPEN Blockers + Backend/Web Stack Selection
                           -> Unlocks F2.1 Approval & V2 Alignment of Architecture/API/UI Specs to Revision 12A.3
Milestone 4 [POST-GATE-1]: Phase F2.2 Physical Drift Database, DAOs, SQLite Triggers, Migrations & DB Tests
Milestone 5 [POST-GATE-1]: Gradle V3 Upgrade (AGP/KGP/Gradle) + Android APK Compile & Device Verification
Milestone 6 [POST-GATE-1]: Backend REST API Service Implementation (Auth, RBAC, Workspaces, Ledger, Transfers, Sync) + API Tests
Milestone 7 [POST-GATE-1]: Flutter Mobile Feature Views (M-01..M-15) + Repositories + Offline Sync Integration
Milestone 8 [POST-GATE-1]: React Web Admin (W-01..W-15) + Light/Dark Liquid Glass + Reports & Audit UI
Milestone 9 [FINAL]      : Full System Integration Testing (Mobile + Web + Backend + DB) & Final Delivery Pack
```

---

## 3. Updated Risk Register

| Risk ID | Risk Description | Likelihood | Impact | Mitigation / Action | Status |
| :--- | :--- | :---: | :---: | :--- | :---: |
| **RSK-01** | Implementing F2.2 Drift tables or Backend DB before resolving the 24 Tier-1 `OPEN` blockers causes destructive schema rework and violates `D01`–`D30` governance. | High | Critical | Enforce strict F2.2 gate; deliver pure-Dart domain core + service interfaces first; present consolidated decision packet to stakeholder. | **ACTIVE (MITIGATED)** |
| **RSK-02** | Implementing Mobile/Web/Backend from stale 2026-12-08 V1 specs introduces 1,000x quantity bugs (`D15`), dead sync tables (`D22`–`D26`), and wrong Workspace states (`D08`). | High | Critical | Treat Revision 12A.3 (`D01`–`D30`, `RBAC-01`–`03`, Axes 1–3) as single authoritative truth; encode invariants in `lib/core/domain/` with unit tests; reconcile V1 specs before Milestone 6. | **ACTIVE (MITIGATED)** |
| **RSK-03** | Flutter 3.50.1 AGP/KGP hard minimum failures (`DEF-BUILD-01`/`02`) and JDK 27 vs JDK 21 mismatch (`DEF-BUILD-07`) block Android APK builds. | Confirmed | High | Keep Gradle changes isolated to Milestone 5 (Gradle V3) after backing up `android/`; standardize JDK 21 in build invocation. | **DEFERRED** |
| **RSK-04** | Absence of `.git` inside `smart_inventory` risks accidental loss of work during multi-phase edits. | Medium | High | Avoid destructive operations; recommend user initialize Git repository before Milestone 4. | **OPEN** |
| **RSK-05** | Unspecified Backend stack & React Web Admin directory structure prevent autonomous server/web scaffolding without guessing architecture. | Confirmed | High | Request explicit user decision in consolidated Gate-1 decision packet. | **BLOCKED ON USER** |

---

## 4. Genuine Decision Packet Blocking Milestones 4–9 (Require User Approval)

To unlock **F2.2 Physical Database / Drift**, **Backend API**, **React Web Admin**, and **Mobile Feature Integration** without violating the no-assumption rule, the following decisions are recorded as **BLOCKED**:

1. **F2.1 Tier-1 Structural Blockers (24 `OPEN` items in `12a3_b_relationship_catalogue.md` §15.4 & §16.2):**
   - Identity & RBAC: `OPEN-WS-01` (global vs. workspace-scoped users), `OPEN-WS-03` (single vs. multi-role membership), `OPEN-WS-06` (global vs. workspace-scoped permissions).
   - Product & UOM: `OPEN-PC-01` (product–category multiplicity), `OPEN-PC-02` (category hierarchy depth), `OPEN-UOM-01` (base `ProductUnitConfiguration` multiplicity), `OPEN-UOM-03` (global vs. workspace-scoped `UnitDimension`/`UnitOfMeasure`), `OPEN-UOM-06` (`UnitConversion → TransactionUnitSnapshot` participation `0..1` vs. `1..1`), `OPEN-UOM-09` (direct `Product` FK on `TransactionUnitSnapshot` vs. via `StockTransactionLine`).
   - Inventory & Ledger: `OPEN-INV-01` (batch-tracked vs. non-batched products), `OPEN-INV-02` (`Location → PhysicalBatch` direct vs. M:N via balance), `OPEN-INV-05` (`BatchStockBalance` natural key), `OPEN-INV-06` (direct `Product` FK on `BatchStockBalance`), `OPEN-LED-02` (`Location` participation for non-location ledger lines), `OPEN-LED-03` (non-batched ledger lines), `OPEN-LED-05` (`StockTransactionLine ↔ TransactionUnitSnapshot` cardinality/FK ownership), `OPEN-REV-01` (header vs. line reversal structural pairing).
   - Transfers, Notifications & Sync: `OPEN-TR-03`..`07` (shipment/receipt/in-transit/variance exact FK & granularity), `OPEN-NOTIF-01` (separate `NotificationReadState` vs. per-recipient `Notification`), `OPEN-SYNC-03` (canonical `(aggregate_type, aggregate_id)` boundaries for cross-entity offline creation).
2. **Backend & Web Admin Implementation Stack:**
   - Preferred Backend framework & language (e.g., Node.js + Express/NestJS + PostgreSQL/SQLite, or Python FastAPI, etc.) and target directory path.
   - Preferred React Web Admin directory path & stack (e.g., `C:\Users\Ling\StudioProjects\smart_inventory\web_admin\` using Vite + React + TypeScript).
3. **Android Gradle V3 Upgrade Approval (`DEF-BUILD-01`–`03`):**
   - Confirm authorization to upgrade `android/settings.gradle.kts` (AGP `9.1.0 -> 9.3.1`, KGP `2.4.0 -> 2.4.20`) and `gradle-wrapper.properties` (`9.3.1 -> 9.5.0`) and execute an Android APK build verification.
