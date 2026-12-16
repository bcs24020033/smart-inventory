# Smart Inventory — Whole-Project Discovery Map & Full Audit Report (Phases A & B)

**Audit Date:** 2026-12-11  
**Project Root:** `C:\Users\Ling\StudioProjects\smart_inventory`  
**Artifact Archive:** `C:\Users\Ling\AppData\Local\Google\AndroidStudio2026.2.1\projects\smart_inventory.afc947a1\.artifacts\e9d9bad0-943f-4cce-a46c-2fe64e23542b\`  
**Governance Alignment:** Confirmed Decisions `D01`–`D30`, `RBAC-01`–`03`, Three Independent Lifecycle Axes, `CM-01`–`CM-08` (Revision 12A.3).

---

## 1. Phase A — Complete Project Structure Map

### 1.1 Repository & Component Inventory

| Module / Subsystem | Location | Actual Implementation Status | Existing Functionality | Test Evidence | Missing Functionality / Defects |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Flutter Android Client — Foundation (F1)** | `C:\Users\Ling\StudioProjects\smart_inventory\lib\` | **Completed (Shell Only)** | `main.dart`, Liquid Glass theme (`core/theme/*`), 3 UI components (`GlassCard`, `GlassButton`, `StatusChip`), `FoundationHomeView`, `ThemeViewModel`, `SecureStorageService` | `dart analyze` exit 0 (0 errors, 0 warnings, 14 deprecation infos); `flutter test` 7/7 passed | `ThemeViewModel` lacks disposal guard for async `_loadThemeFromStorage()`; `GlassCard` gradient paints over `customSurfaceColor`. |
| **Flutter Android Client — Features (`M-01`..`M-15`)** | `lib/features/` | **Not Started (Empty)** | Only `lib/features/README.md` (4-line placeholder) | None | All 15 mobile screens, app navigation shell, auth/workspace/inventory/transfer/alerts/sync ViewModels & Repositories. |
| **Database & Drift Layer (F2.2)** | `lib/services/database_service.dart` | **Blocked Shell** | 24-line `IDatabaseService` / `DatabaseService` boolean shell (`initialize`/`close` only); `drift`, `sqlite3_flutter_libs`, `drift_dev`, `build_runner` declared in `pubspec.yaml` | None | Zero `@DriftDatabase`, Drift tables, DAOs, `.g.dart` generated files, migrations, or SQLite triggers (**BLOCKED** by F2.1 approval & 24 Tier-1 `OPEN` blockers). |
| **Android Gradle Build Configuration** | `android/` | **Hold / Threshold Defects** | Standard Flutter Android template (`com.smartinventory.smart_inventory`, JDK 17 target) | Static audit completed (`phase2_master_final_audit_report.md`); APK build not verified | `DEF-BUILD-01` AGP `9.1.0` < `9.1.1`; `DEF-BUILD-02` KGP `2.4.0` < `2.4.10`; `DEF-BUILD-03` Gradle `9.3.1` < `9.5.0`; `JAVA_HOME` JDK 27 vs Flutter JDK 21 mismatch. |
| **React Web Admin (`W-01`..`W-15`)** | *Not present on disk* | **Not Created (0 files)** | Design spec only (`smart_inventory_ui_ux_design_specification.artifact.md`, `REVIEW REQUIRED`) | None | Entire React project scaffold, router, auth, API client, Liquid Glass CSS, 15 admin views, tests. |
| **Backend REST API (`/api/v1`)** | *Not present on disk* | **Not Created (0 files)** | Framework-agnostic spec only (`smart_inventory_rest_api_specification.artifact.md`, `REVIEW REQUIRED`) | None | Backend runtime/framework decision, server project, server DB, auth/JWT, RBAC middleware, ledger/transfer/sync endpoints, API tests. |
| **F2.1 Revision 12A.3 Relationship Catalogue** | `.artifacts/.../revision_12a3/12a3_b_relationship_catalogue.md` | **Draft Complete (Phase C Verified)** | 17 H2 sections, 65 unique `REL-*` IDs, 70 unique `OPEN-*` IDs, `D01`–`D30`, `RBAC-01`–`03`, Axes 1–3, `CM-01`–`CM-08`, Sections 7.1/8.1/8.2 `REL-LED-04` consistent | Independently verified (0 duplicates, 0 dangling refs, 0 DDL leaks) | Remains `DRAFT` pending human approval of 24 Tier-1 structural blockers (+ 46 Tier-2/Tier-3 items) and sibling 12A.3 artifacts (unified ERD, logical data model, invariants). |
| **Historical Revision 12A.2 Artifacts** | `.artifacts/.../12a2_a`..`12a2_g` | **Preserved Read-Only** | 7 historical markdown files (`2026-12-04`) | Metadata intact; 2026-12-11 SHA-256 baseline recorded | Superseded by 12A.3 where `D01`–`D30` / Axes 1–3 differ; permanently read-only. |
| **V1 Design Specifications (2026-12-08)** | `.artifacts/.../smart_inventory_*_specification.artifact.md` | **Review Required (Stale vs. 12A.3)** | System Architecture (259 L), REST API (974 L), UI/UX (453 L), Deferred Issue Register (71 L) | Static cross-audit complete | Multiple critical contradictions with confirmed Revision 12A.3 decisions (`D01`, `D02`, `D03`, `D05`, `D08`, `D15`, `D22`–`D26`, `RBAC-01`–`02`). |
| **Source Control (`.git`)** | `C:\Users\Ling\StudioProjects\smart_inventory` | **Not Initialized** | No `.git` directory present | Verified | No commit history or rollback safety net inside `smart_inventory`. |

---

## 2. Phase B — Consolidated Project Issue Register

### CRITICAL Issues

| ID | Category | Affected Locations | Description & Evidence | Status |
| :--- | :--- | :--- | :--- | :---: |
| **AUD-CRIT-01** | F2.1 / F2.2 Governance Gate | `revision_12a3/12a3_b_relationship_catalogue.md` §15.4 & §16.2; `lib/services/database_service.dart` | **24 Tier-1 structural & key-ownership `OPEN` decisions** (`OPEN-WS-01`, `OPEN-WS-03`, `OPEN-WS-06`, `OPEN-PC-01`, `OPEN-PC-02`, `OPEN-UOM-01`, `OPEN-UOM-03`, `OPEN-UOM-06`, `OPEN-UOM-09`, `OPEN-INV-01`, `OPEN-INV-02`, `OPEN-INV-05`, `OPEN-INV-06`, `OPEN-LED-02`, `OPEN-LED-03`, `OPEN-LED-05`, `OPEN-REV-01`, `OPEN-TR-03`–`07`, `OPEN-NOTIF-01`, `OPEN-SYNC-03`) remain unresolved. Physical SQLite/Drift schema (F2.2) and authoritative server schema cannot be implemented without silently inventing answers. | **BLOCKED (User Decision Required)** |
| **AUD-CRIT-02** | Missing Backend & Web Admin Codebases | Entire project workspace | Neither a Backend REST API project nor a React Web Admin project exists anywhere on disk (0 source files). Backend stack/runtime (e.g., Node/Express/NestJS vs. Python/FastAPI vs. Spring Boot, server DB engine, hosting/auth provider) is unspecified in `smart_inventory_system_architecture_specification.artifact.md` (marked "framework-agnostic"). | **BLOCKED (Stack & Schema Decisions Required)** |
| **AUD-CRIT-03** | Spec Drift — Quantity Scale (`D15`) | `smart_inventory_rest_api_specification.artifact.md` §1.2 (L23); `smart_inventory_ui_ux_design_specification.artifact.md` §4 (L70) vs. Revision 12A.3 `D15` | V1 REST API and UI/UX specs still specify **milli-scaled integer `scale_factor = 1,000`**, contradicting confirmed Revision 12A.3 Decision **`D15`** (`1,000,000`-scaled 64-bit integer with overflow protection). Implementing from V1 API specs would corrupt quantities by 1,000x. | **OPEN (Spec Alignment Required)** |
| **AUD-CRIT-04** | Spec Drift — Offline Sync Architecture (`D22`, `D23`, `D24`, `D26`) | `smart_inventory_system_architecture_specification.artifact.md` §2, §4.4, §6.2; `smart_inventory_rest_api_specification.artifact.md` §1.1, §2.15 vs. Revision 12A.3 `D22`–`D26` | V1 Architecture & REST API specs still reference superseded Revision 12A.2 constructs (`X-Fencing-Token`, `WorkerLease` table, `SyncDependency` DAG, separate `ClientAcknowledgementRecord`) that were explicitly superseded by confirmed `D22` (Aggregate-scoped FIFO + Skip), `D23` (single worker + Mutex), `D24` (Idempotency Key + Payload Hash + Version/ETag, NO Fencing Token in v1), and `D26` (embedded ACK on `SyncQueueOperation`). | **OPEN (Spec Alignment Required)** |
| **AUD-CRIT-05** | Android Gradle Hard Minimum Thresholds (`DEF-BUILD-01`, `DEF-BUILD-02`) | `android/settings.gradle.kts` L22 (`9.1.0`), L23 (`2.4.0`) | Root AGP `9.1.0` < Flutter 3.50.1 hard minimum `9.1.1`; KGP `2.4.0` < hard minimum `2.4.10`. Blocks Android APK builds until upgraded under Gradle V3 investigation. | **DEFERRED (Gradle V3)** |

### HIGH Issues

| ID | Category | Affected Locations | Description & Evidence | Status |
| :--- | :--- | :--- | :--- | :---: |
| **AUD-HIGH-01** | Spec Drift — Workspace Lifecycle (`D08` & Axes 1–3) | `smart_inventory_system_architecture_specification.artifact.md` §5.1, §7.2; `smart_inventory_rest_api_specification.artifact.md` §1.3; `smart_inventory_ui_ux_design_specification.artifact.md` §4 | V1 specs still embed `AUDIT_RETAINED` inside Workspace server state and omit `DELETION_PENDING` / Axis 2 / Axis 3 (`ATTACHED → DETACHED → PURGE_PENDING → LOCALLY_PURGED`), contradicting confirmed `D08` and Three Independent Lifecycle Axes. | **OPEN (Spec Alignment Required)** |
| **AUD-HIGH-02** | Spec Drift — Already-Resolved Entities & RBAC (`D01`, `D02`, `D03`, `D05`, `RBAC-01`, `RBAC-02`) | `smart_inventory_system_architecture_specification.artifact.md` §5.2, §7.2; `smart_inventory_rest_api_specification.artifact.md` §3 | V1 specs still flag `Warehouse`, `AuditLog`, `Notification`, `PhysicalBatch` quarantine status, `ADMIN` workspace delete/archive, and `STAFF` disposal as `DESIGN DECISION REQUIRED`, even though Revision 12A.3 confirmed `D01`, `D02`, `D03`, `D05`, `RBAC-01`, and `RBAC-02`. | **OPEN (Spec Alignment Required)** |
| **AUD-HIGH-03** | Incomplete Revision 12A.3 F2.1 Package | `.artifacts/.../revision_12a3/` | Only `12a3_b_relationship_catalogue.md` exists under `revision_12a3/`. Sibling 12A.3 logical data model (`12a3_a`), unified Mermaid ERD, consolidated invariants, and human acceptance approval are not yet completed. | **IN PROGRESS / GATED** |
| **AUD-HIGH-04** | Zero Mobile Domain/Feature Implementation | `lib/features/` (empty) | None of the confirmed domain logic (`QuantityMath`, `RbacPolicy`, `LifecycleModels`, `SyncQueueScheduler`, `ApiException`, service contracts) or 15 mobile UI screens exist yet. | **UNBLOCKED CORE -> IMPLEMENTING IN PHASE E** |

### MEDIUM Issues

| ID | Category | Affected Locations | Description & Evidence | Status |
| :--- | :--- | :--- | :--- | :---: |
| **AUD-MED-01** | Async Post-Dispose `notifyListeners()` Risk | `lib/viewmodels/theme_viewmodel.dart` L14–16, L44–59 | `_loadThemeFromStorage()` runs asynchronously from the constructor without tracking `_isDisposed`; calling `notifyListeners()` after `dispose()` throws `FlutterError`. | **FIXED IN PHASE E** |
| **AUD-MED-02** | `GlassCard` `customSurfaceColor` Shadowed by `gradient` | `lib/views/components/glass_card.dart` L42–51 | `BoxDecoration` sets both `gradient: LinearGradient(...)` and `color: surfaceColor`; Flutter paints `gradient` over `color`, causing `customSurfaceColor` to be ignored visually when provided. | **FIXED IN PHASE E** |
| **AUD-MED-03** | Gradle Wrapper Warning & JDK Mismatch (`DEF-BUILD-03`, `DEF-BUILD-07`, `DEF-BUILD-08`) | `android/gradle/wrapper/gradle-wrapper.properties` L5 (`9.3.1`), `android/gradle.properties` L4/L6, local `JAVA_HOME` (JDK 27 vs. JDK 21) | Gradle `9.3.1` < warning threshold `9.5.0`; legacy opt-out flags `android.newDsl=false`, `android.builtInKotlin=false`; `$env:JAVA_HOME` mismatch. | **DEFERRED (Gradle V3)** |
| **AUD-MED-04** | No Git Version Control in `smart_inventory` | `C:\Users\Ling\StudioProjects\smart_inventory` | No `.git` repository exists, limiting automated diffing and rollback. (Not initialized unilaterally without user approval.) | **OPEN (Advisory)** |

### LOW & INFORMATIONAL Findings

| ID | Severity | Affected Locations | Description & Evidence | Status |
| :--- | :---: | :--- | :--- | :---: |
| **AUD-LOW-01** | LOW | `12a3_b_relationship_catalogue.md` §7.1 L489 | Non-authoritative cross-reference row for `REL-LED-04` omitted `D02` compared to §8.1 L682 and §8.2 L765. | **FIXED IN PHASE C** |
| **AUD-INFO-01** | INFORMATIONAL | All 14 Dart files in `lib/` & `test/` | Flutter 3.50.1 `dart analyze` reports 14 `info` deprecation notices for `package:flutter/material.dart` (deprecated after `v3.47.0-0.0.pre` in favor of `package:material_ui/material_ui.dart`). Preserved to avoid breaking compatibility unless explicitly upgraded. | **DOCUMENTED** |
| **AUD-INFO-02** | INFORMATIONAL | `.artifacts/.../12a2_a`..`12a2_g` | No historical SHA-256 baseline predating 2026-12-11 exists for Revision 12A.2; 2026-12-11 hashes establish a going-forward baseline only (already qualified in §16.1 #9). | **DOCUMENTED** |
