# Smart Inventory — Phase 0 Existing Project Audit & Full Mobile Development Roadmap

**Generated:** `2026-12-12`
**Project Root:** `C:\Users\Ling\StudioProjects\smart_inventory`
**Flutter / Dart Toolchain:** Flutter `3.50.1` (stable) • Dart `3.14.0`
**Authoritative Design Baseline:** Revision 12A.6 (`A + B + A` consolidated) + Independent Review Suite (`12a6_r1`–`12a6_r7`) — **Preserved Read-Only**
**Database Approval Gate Status:** **ACTIVE (§7)** — Production Drift tables, `.g.dart`, SQL DDL, and migrations remain deferred until F2.1 formal approval & Pre-DDL Tier-2 confirmation; all independent application layers (UI, navigation, Provider state management, domain engines, repository abstractions, offline sync engine, HTTP client, and tests) proceed immediately.

---

## 1. Current Implementation Inventory

| Layer | Existing Files | Lines | Status |
| :--- | :--- | ---: | :--- |
| **Entry Point** | `lib/main.dart` | 44 | Minimal shell mounting only `ThemeViewModel` + `FoundationHomeView` |
| **Theme & Design Tokens** | `lib/core/theme/app_colors.dart`, `app_radius.dart`, `app_spacing.dart`, `app_theme.dart`, `app_typography.dart`, `glass_theme.dart` | 344 | Core tokens present; missing M3 input/dialog/sheet/nav themes & Light-mode chip contrast tuning |
| **Core Domain Logic** | `lib/core/domain/quantity_math.dart`, `lifecycle_models.dart`, `rbac_policy.dart`, `sync_queue_scheduler.dart` | 872 | Production-grade pure Dart engines aligned to `D01`–`D30`, `RBAC-01`–`03` |
| **Models** | `lib/models/app_status.dart` | 15 | Placeholder foundation status model only |
| **Services & Contracts** | `lib/services/secure_storage_service.dart`, `database_service.dart`, `api_exceptions.dart`, `service_contracts.dart` | 290 | SecureStorage implemented; REST/Auth/Sync contracts defined; `DatabaseService` is an intentional shell pending F2.2 |
| **ViewModels** | `lib/viewmodels/theme_viewmodel.dart` | 77 | Implemented with dispose guard (`AUD-MED-01` fixed) |
| **Views & Components** | `lib/views/components/glass_card.dart`, `glass_button.dart`, `status_chip.dart`; `lib/views/home/foundation_home_view.dart` | 538 | 3 base glass widgets + 1 demo sandbox screen; `lib/features/` empty (`README.md` only) |
| **Tests** | `test/widget_test.dart`, `theme_viewmodel_test.dart`, `glass_components_test.dart`, `foundation_fixes_test.dart`, `quantity_and_lifecycle_test.dart`, `rbac_and_sync_test.dart` | 775 | **31 / 31 passing** |
| **Build & Dependencies** | `pubspec.yaml` (`provider`, `drift`, `sqlite3_flutter_libs`, `path_provider`, `path`, `flutter_secure_storage`, `drift_dev`, `build_runner`, `flutter_lints`), `android/app/build.gradle.kts` | — | Configured for Java 17 / Android / Web / Windows test runner |

---

## 2. Completed Features Report

1. **Liquid Glass Theme Tokens & Adaptive Theme Switch:** Soft Blue Gradient backgrounds (Light & Dark), Balanced Glass blur/border tokens (`GlassThemeData`), `ThemeViewModel` persisted via `FlutterSecureStorage`.
2. **Base Glass Components:** `GlassCard` (with `customSurfaceColor` gradient fix `AUD-MED-02`), `GlassButton`, `StatusChip`.
3. **Pure-Dart Authoritative Domain Engines:**
   - Exact scaled-integer unit math (`QuantityMath`, `1,000,000` scale, `BigInt` overflow protection, GCD `RationalRatio`, zero silent rounding, `ProductFractionalPolicy`).
   - Three Independent Lifecycle Axes (`WorkspaceOperationalState`, `AuditRetentionState`, `LocalDeviceLifecycleState`), `PhysicalBatchStatus` quarantine (`D05`), 5-minute reservation lease (`D06`), `SyncHttpClassifier` (`D27`), `SyncCleanupPolicy` (`D26`/`D29`/`D30`).
   - `RbacPolicy` (`D08`, `D18`, `D20`, `RBAC-01`–`03`).
   - `SyncQueueScheduler` (FIFO+Skip `D22`, stale-`PROCESSING` recovery `D25`, `SingleWorkerSyncMutex` `D23`, `EmbeddedSyncAck` `D26`, `LedgerConservationValidator` `D07`/`D19`/`D20`).
4. **Service Boundary Contracts & Exception Hierarchy:** `ISecureStorageService`, `IAuthService`, `IConnectivityService`, `IRestApiService`, `ISyncService`, `RestMutationRequest` (`D24` headers omitting `X-Fencing-Token`), `ApiException` hierarchy (`D27`).
5. **Baseline Automated Verification:** `dart analyze` (`0` errors, `0` warnings) and `flutter test` (`31 / 31` passed).

---

## 3. Incomplete Features Report

All end-user mobile application features remain unimplemented (`0%` in `lib/features/`):
- **App Shell & Navigation:** Auth-gated routing, responsive bottom nav / navigation rail, workspace context bar.
- **Authentication & Workspace:** Sign-in UI, session restoration via `FlutterSecureStorage`, Workspace selector/switcher, membership status handling.
- **Dashboard:** KPI summary cards, low-stock & expiry alerts, pending transfer/disposal cues, recent ledger activity, quick action shortcuts.
- **Product & Inventory:** Product catalogue CRUD, Category management, UOM & `ProductUnitConfiguration` / `ProductPackagingConfiguration` viewer/editor, unified `InventoryBalance` (batched & non-batched), `PhysicalBatch` quarantine/expiry management, search & multi-filter.
- **Inventory Operations:** Stock In, Stock Out, Stock Adjustment, Disposal Request & Approval (`RBAC-02`), Multi-Event Stock Transfer (`Create → Ship → Receive → Variance` per `D19`/`D20`), Transaction History, Partial/Full Reversals (`D07`).
- **Workspace Administration:** Workspace settings & lifecycle status (`D08`), Member management (single `role_id` `OPEN-WS-03` Option A, revoked history preservation, sole-`OWNER` safeguard `OPEN-WS-08`), Roles & Permissions view (`D04`/`D18`), Audit Log inspector (`OWNER`/`ADMIN`, `D02`), Notification center with per-user read state (`D03`).
- **Offline Sync & API Integration:** Concrete `ISyncService` queue orchestrator, offline/online connectivity state, conflict/retry UX, concrete `IRestApiService` HTTP transport (`dart:io` `HttpClient`), concrete `IAuthService`.
- **Production Drift SQLite Schema (Gate-Blocked — Phase F2.2):** Deferred per §7 Database Approval Gate.

---

## 4. Existing Defects Report

| ID | Severity | Location | Finding | Planned Resolution |
| :--- | :---: | :--- | :--- | :--- |
| **`DEF-UI-01`** | Medium | `lib/core/theme/app_theme.dart` | `ColorScheme.surface` is `Colors.transparent` and `inputDecorationTheme`, `dialogTheme`, `bottomSheetTheme`, `dropdownMenuTheme`, `snackBarTheme`, `navigationBarTheme`, `dividerTheme` are unconfigured — dialogs, menus, and text fields have poor contrast in Light & Dark modes. | Configure complete adaptive Material 3 surface, input, dialog, sheet, dropdown, and navigation themes for both Light & Dark modes in Phase 2. |
| **`DEF-UI-02`** | Medium | `lib/views/components/status_chip.dart` | Foreground status colors (`#10B981`, `#F59E0B`, `#3B82F6`) are identical across Light and Dark modes, causing low contrast on bright Light-mode Soft Blue glass surfaces. | Introduce brightness-adaptive high-contrast status foreground & background tints in Phase 2. |
| **`DEF-ARCH-01`** | High | `lib/main.dart` | Entry point boots only `FoundationHomeView` with no router, auth gate, workspace context, or feature ViewModels. | Replace with full `MultiProvider` dependency graph + auth/workspace-gated `AppShellView` (retaining `FoundationHomeView` accessible as a Design System preview). |
| **`DEF-LINT-01`** | Info | All UI files | Flutter `3.50.1` emits informational deprecation notice on `package:flutter/material.dart` (`deprecated_member_use`). | Benign upstream Flutter SDK info (`0` errors, `0` warnings); monitor without breaking package stability. |

---

## 5. Architecture Assessment

- **Strengths:** Clean MVVM (`Provider` + `ChangeNotifier`) foundation, strict separation of pure-Dart domain invariants (`lib/core/domain/`), interface-first service contracts (`ISecureStorageService`, `IAuthService`, `IRestApiService`, `ISyncService`, `IDatabaseService`), and exact alignment with Revision 12A.6 decisions.
- **Target Clean Layered Architecture:**
  1. `lib/core/` — Theme, navigation routes, domain math/RBAC/lifecycle/sync engines.
  2. `lib/models/` — Immutable Revision 12A.6 domain models (`InventoryBalance`, `ProductPackagingConfiguration`, `WorkspaceMembership`, `StockTransaction`, `StockTransfer`, `Reversal`, `AuditLog`, `Notification`).
  3. `lib/data/` — Repository interfaces (`IInventoryRepository`) + offline-capable in-memory store (`InMemoryInventoryRepository`) cleanly isolated from future F2.2 Drift DAOs.
  4. `lib/services/` — `SecureStorageService`, `HttpRestApiService` (`dart:io`), `AuthServiceImpl`, `ConnectivityServiceImpl`, `OfflineSyncEngine`, `DatabaseService` (preserved shell pending F2.2).
  5. `lib/viewmodels/` — `ThemeViewModel`, `AuthWorkspaceViewModel`, `InventoryViewModel`, `OperationsViewModel`, `SyncViewModel`.
  6. `lib/views/components/` & `lib/features/` — Reusable Liquid Glass UI kit + full modular feature screens.

---

## 6. Database Design Dependency Report (§7 Gate Compliance)

| Feature / Capability | Depends on Unresolved F2.1/Tier-2 DB Items? | Safe Autonomous Action Now | Blocked Until F2.1 + Pre-DDL Approval |
| :--- | :---: | :--- | :--- |
| **UI, Liquid Glass Kit, Navigation, Light/Dark Themes** | No | Implement completely | None |
| **Auth Flow & Secure Token Persistence (`FlutterSecureStorage`)** | No | Implement completely | None |
| **Workspace Switching, RBAC Policy Gating, Member View** | `OPEN-WS-02`, `OPEN-WS-05` *(Tier 2)* | Implement over repository interface using approved `OPEN-WS-03` Option A (single `role_id`, soft-revoked history, sole-`OWNER` lock) | Production Drift `roles` / `workspace_memberships` tables & SQL triggers |
| **Products, Categories, UOM, Packaging & Unified `InventoryBalance`** | `OPEN-PC-03/04/06`, `OPEN-UOM-02/07`, `OPEN-INV-03/04/10/11`, `POLICY-GAP-INV-01` | Implement complete UI, `QuantityMath`, and in-memory repository honoring `A + B + A` & flagging OPEN policy boundaries | Production Drift `products`, `inventory_balances`, `product_packaging_configurations` tables & partial unique indexes |
| **Stock In/Out/Adjust/Disposal, Transfers, History & Reversals** | `OPEN-LED-01/06`, `OPEN-REV-02/04`, `OPEN-TR-01/02` | Implement full workflows, `LedgerConservationValidator`, `RBAC-02` disposal flow, `D19`/`D20` multi-event transfer flow | Production Drift ledger/transfer/reversal tables & immutable triggers |
| **Offline Sync Queue Engine & HTTP Transport (`D22`–`D30`)** | `OPEN-SYNC-01/02/04/05/06` *(Tier 2/3)* | Implement full `OfflineSyncEngine` (`SyncQueueScheduler`, `SingleWorkerSyncMutex`, `HttpRestApiService`, retry/conflict/recovery UI) over repository interface | Production Drift `sync_queue_operations` & `local_workspace_sync_state` tables |
| **AuditLog & Notifications** | `OPEN-AUD-01/02`, `OPEN-NOTIF-02` | Implement `AuditLog` viewer (`OWNER`/`ADMIN`) & `Notification` read-state (`D03`) over repository interface | Production Drift `audit_logs` & `notifications` tables |

---

## 7. Full Mobile Development Roadmap (Phases 0–10)

- **Phase 0:** Existing Project Audit & Roadmap (`docs/MOBILE_APP_AUDIT_AND_ROADMAP.md`, `docs/MOBILE_DEV_PROGRESS_REPORT.md`).
- **Phase 1 & 2:** Foundation hardening, adaptive Light/Dark M3 & Liquid Glass UI kit (`GlassScaffold`, `GlassTextField`, `GlassDropdown`, `GlassDialog`, `GlassBottomSheet`, `GlassMetricTile`, `GlassEmptyState`, `GlassErrorBanner`, `GlassNavShell`), navigation architecture.
- **Phase 3:** Authentication, `FlutterSecureStorage` session management, Workspace selection/switching, active membership & RBAC evaluation.
- **Phase 4:** Dashboard (KPIs, low-stock & expiry alerts, recent activities, quick actions), Products, Categories, UOM & `ProductPackagingConfiguration`, unified `InventoryBalance` (batched & non-batched), `PhysicalBatch` quarantine/expiry, search & filters.
- **Phase 5:** Stock In, Stock Out, Stock Adjustment, Disposal Request/Approval (`RBAC-02`), Multi-Event Stock Transfer (Create → Ship → Receive → Variance `D19`/`D20`), Transaction History, Partial/Full Reversal (`D07`).
- **Phase 6:** Workspace Administration (Workspace lifecycle `D08`, Member Management `OPEN-WS-03` Option A, Roles & Permissions `D04`/`D18`, Audit Log `D02`, Notifications `D03`, Theme & Design System settings).
- **Phase 7:** Offline-First Sync Queue Engine (`OfflineSyncEngine` enforcing `D22`–`D30`), Sync Monitor UI, retry/conflict resolution, crash recovery, ACK cleanup.
- **Phase 8:** Backend REST API integration (`HttpRestApiService` with `D24` headers & `D27` error mapping, toggleable local simulation vs. remote endpoint configuration).
- **Phase 9:** Comprehensive Unit, Widget, Integration, Sync & Light/Dark Theme QA tests + defect resolution.
- **Phase 10:** Final `dart analyze`, `flutter test`, Android debug APK build verification, historical 33+7 artifact integrity check, and final progress report.

---

## 8. Implementation Priority List

1. **P0:** Adaptive Light/Dark Theme fixes (`DEF-UI-01`, `DEF-UI-02`) + complete Liquid Glass UI kit + responsive navigation shell.
2. **P0:** Revision 12A.6 domain models + repository abstraction (`IInventoryRepository`) + multi-workspace offline-first store.
3. **P0:** `HttpRestApiService` (`D24`/`D27`), `AuthServiceImpl` (`FlutterSecureStorage`), and `OfflineSyncEngine` (`D22`–`D30`).
4. **P1:** `AuthWorkspaceViewModel`, `InventoryViewModel`, `OperationsViewModel`, `SyncViewModel` wired into `main.dart`.
5. **P1:** Auth & Workspace Selection screens + Dashboard + Product/Inventory/Batch/UOM screens.
6. **P1:** Stock Operations (In/Out/Adjust/Disposal), Multi-Event Transfers, History & Reversals, Sync Monitor, and Workspace Admin screens.
7. **P1:** Full test suite expansion (unit + widget + end-to-end flows in Light & Dark modes) + `flutter analyze` + build verification.
8. **P2 (Gate-Blocked):** Phase F2.2 Production Drift tables, DAOs, `.g.dart`, and SQLite migrations (awaiting formal F2.1 approval).

---

## 9. Risks & Blockers

- **Blocker `BLK-DB-GATE` (Active — Expected):** Production Drift SQLite schema & migrations cannot be generated until F2.1 + the 19 Pre-DDL Tier-2 items + `POLICY-GAP-INV-01` are formally approved. *Mitigation:* Clean repository interfaces allow 100% of UI, state, sync orchestration, HTTP transport, and testing to be built and verified today with zero throwaway work.
- **Blocker `BLK-BACKEND-URL` (External):** No live backend server is running locally yet. *Mitigation:* Ship both a real `HttpRestApiService` (`dart:io` `HttpClient` with configurable base URL) and an offline-capable simulated sync transport so every workflow works out of the box and connects seamlessly once the backend endpoint is live.
- **Risk `RSK-THEME-CONTRAST`:** Translucent Liquid Glass overlays can reduce text contrast if light/dark tints aren't verified across dialogs, dropdowns, and chips. *Mitigation:* Enforce explicit M3 surfaces + dual-theme widget tests.

---

## 10. Recommended Immediate Development Tasks (Proceeding Autonomously Now)

1. Upgrade `AppColors`, `AppTheme`, `GlassThemeData`, `StatusChip`, and build `glass_ui_kit.dart`.
2. Build `domain_entities.dart`, `inventory_repositories.dart`, `http_rest_api_service.dart`, `auth_service_impl.dart`, and `offline_sync_engine.dart`.
3. Build all 4 feature ViewModels + complete 5-tab Liquid Glass mobile application + Auth & Workspace flows.
4. Expand automated test coverage across domain, services, ViewModels, and full Light/Dark UI workflows, then run static analysis, full test suite, and build verification.
