# Smart Inventory — Mobile App Independent Implementation Audit
## 02. Module-by-Module Implementation Audit

Every module in `lib/` (`45` Dart files) was inspected independently and classified as **Real Production-Capable**, **Partial / Needs Correction**, **Demo / Mocked**, or **Untouched Shell (§7 Gate)**.

---

## Module Summary Matrix

| # | Module | Key Files (`lib/`) | Implementation Status | Blocking / Key Findings |
| :-: | :--- | :--- | :---: | :--- |
| 1 | **App Bootstrap & Responsive Shell** | `main.dart`, `features/shell/app_shell_view.dart` | **Partial / Needs Correction** | Defaults to `InMemoryInventoryRepository` + `SimulatedOfflineRestApiService`; `HttpRestApiService` unwired (`AUD-CRIT-04`, `AUD-HIGH-01`) |
| 2 | **Theme & Liquid Glass UI Kit** | `core/theme/*` (6), `views/components/*` (4), `views/home/foundation_home_view.dart`, `viewmodels/theme_viewmodel.dart` | **Real (Minor Gaps)** | Solid dual Light/Dark tokens & components; zero custom `Semantics` (`AUD-MED-07`), silent storage catch (`AUD-MED-06`) |
| 3 | **Pure Domain Core** | `core/domain/quantity_math.dart`, `rbac_policy.dart`, `lifecycle_models.dart`, `sync_queue_scheduler.dart` | **Real (1 Minor Gap)** | High-quality core; `SyncHttpClassifier` classifies HTTP `401` as terminal failure (`AUD-CRIT-04`) |
| 4 | **Auth & Session Persistence** | `services/auth_service_impl.dart`, `services/secure_storage_service.dart`, `features/auth/login_view.dart`, `viewmodels/auth_workspace_viewmodel.dart` | **Demo / Mocked** | Local fake tokens + hardcoded `usr_owner_01` + pre-filled credentials in `LoginView` (`AUD-CRIT-03`); `FlutterSecureStorage` wiring is real but silently catches errors (`AUD-MED-06`) |
| 5 | **Workspace, RBAC, Audit & Notifications** | `features/workspace/workspace_selector_view.dart`, `workspace_admin_view.dart`, `viewmodels/auth_workspace_viewmodel.dart` | **Partial / Security Risk** | Unguarded QA Role Simulator in production UI (`AUD-CRIT-03`); `DELETED -> ACTIVE` allowed & unsynced (`AUD-HIGH-06`); no Custom Roles/Matrix (`AUD-HIGH-08`); no destructive confirmations (`AUD-MED-05`); 2 leaked controllers (`AUD-HIGH-07`) |
| 6 | **Dashboard** | `features/dashboard/dashboard_view.dart` | **Partial / Demo-Backed** | Clean KPI grid, low-stock & expiring/quarantined alerts, inline disposal approvals; backed only by synchronous in-memory data (`AUD-CRIT-02`, `AUD-HIGH-01`) |
| 7 | **Product, Category, Unit, Packaging & Batch** | `features/inventory/inventory_view.dart`, `product_detail_sheet.dart`, `catalog_form_sheets.dart`, `viewmodels/inventory_viewmodel.dart` | **Partial / Missing Workflows** | Search/filter/create/packaging/batch quarantine work in-memory; missing Edit/Archive Product/Category, Warehouse/Location CRUD, Physical `UnitConversion` UI (`AUD-HIGH-08`); zero RBAC/AuditLog on creates (`AUD-HIGH-05`, `AUD-MED-02`); 10 leaked controllers (`AUD-HIGH-07`) |
| 8 | **Operations (Movements, Disposals, Reversals, Transfers)** | `features/operations/operations_view.dart`, `movement_form_sheet.dart`, `transfer_sheets.dart`, `viewmodels/operations_viewmodel.dart` | **Partial / Invariant Bugs** | Reserved stock spent (`AUD-HIGH-02`), unguarded/transfer-corrupting `postReversal` (`AUD-HIGH-03`), premature `COMPLETED` on partial transfers (`AUD-HIGH-04`), bypassed `D12` dimension check (`AUD-MED-01`), 9 leaked controllers (`AUD-HIGH-07`) |
| 9 | **Data, Repository, REST API & Sync Engine** | `data/repositories/*` (3), `services/http_rest_api_service.dart`, `offline_sync_engine.dart`, `database_service.dart`, `viewmodels/sync_viewmodel.dart`, `features/sync/sync_monitor_view.dart` | **Broken for Backend / Sync Contract Mismatch** | Sync `IInventoryRepository` (`AUD-CRIT-02`), fake sync payloads & `hashCode` hash (`AUD-CRIT-04`), unenforced backoff, `/v1/v1/` URI bug, cosmetic base URL (`AUD-HIGH-09`), `database_service.dart` intentionally untouched shell (`AUD-INFO-01`) |

---

## Detailed Module Findings

### 1. App Bootstrap & Responsive Shell (`main.dart`, `app_shell_view.dart`)
- **What Is Real:** Clean `MultiProvider` dependency injection (`buildSmartInventoryProviders` supports test overrides), auth/workspace gating, startup `D25` recovery call (`app_shell_view.dart:41`), and responsive `< 720dp` `GlassBottomNavBar` vs `>= 720dp` `NavigationRail` (`app_shell_view.dart:118-190`).
- **Defects & Gaps:**
  - `main.dart:27-39` hardwires `InMemoryInventoryRepository` and `SimulatedOfflineRestApiService`; `HttpRestApiService` is never instantiated by production bootstrap.
  - `_syncWorkspaceBindings` (`app_shell_view.dart:45-54`) triggers `addPostFrameCallback` on build; works safely, though binding should ideally be driven by `ProxyProvider` or explicit callback when async repositories are introduced.
  - Calling `recoverStaleOnStartup()` (`app_shell_view.dart:41`) runs against an empty/seeded in-memory queue on every cold start rather than persisted SQLite state (`AUD-HIGH-01`).

### 2. Theme & Liquid Glass UI Kit (`core/theme/*`, `views/components/*`, `theme_viewmodel.dart`)
- **What Is Real:** Complete Light & Dark `AppColors`, `AppTheme`, `GlassThemeData` (`BackdropFilter` blur + translucent borders), `GlassCard` (with `Material(type: MaterialType.transparency)` fixing ink splashes), `GlassButton`, `StatusChip`, `GlassScaffold`, `GlassMetricTile`, `GlassTextField`, `GlassBottomNavBar`, `showGlassBottomSheet`.
- **Defects & Gaps:**
  - Zero explicit `Semantics` annotations on custom glass buttons, nav items, metric tiles, or status chips (`AUD-MED-07`).
  - `ThemeViewModel` reads/writes `ThemeMode` to `ISecureStorageService` cleanly, though error handling silently swallows exceptions (`AUD-MED-06`).
  - `FoundationHomeView` (`215` lines) is still directly navigable from production Workspace settings (`workspace_admin_view.dart:238-249`) without a debug/dev flag.

### 3. Authentication & Session (`auth_service_impl.dart`, `login_view.dart`, `secure_storage_service.dart`)
- **What Is Real:** `AuthSession` serialization/deserialization to `FlutterSecureStorage` (`secure_storage_service.dart`), token expiry check (`auth_service_impl.dart:54-57`), and `activeWorkspaceId` persistence across sessions.
- **Defects & Gaps:**
  - `AuthServiceImpl.signIn()` (`auth_service_impl.dart:66-92`) does **zero** backend authentication: any email containing `@` and any password `>= 6` chars succeeds, mints `'si_jwt_...'`, and **always authenticates as hardcoded `usr_owner_01` (`Alex Chen`)** regardless of email entered (`AUD-CRIT-03`).
  - `refreshSession()` (`auth_service_impl.dart:95-115`) locally mints `'si_jwt_refreshed_...'` without any HTTP call.
  - `LoginView` (`login_view.dart:25-28`) pre-populates demo credentials (`alex.chen@smartinventory.app` / `SmartInv2026!`) directly in release builds (`AUD-CRIT-03`).

### 4. Workspace Admin, RBAC, Audit & Notifications (`workspace_selector_view.dart`, `workspace_admin_view.dart`, `auth_workspace_viewmodel.dart`)
- **What Is Real:** Multi-workspace selection (`ACTIVE` vs read-only `ARCHIVED`), 3-Axis Lifecycle status chips (`D08`), active + soft-revoked member list (`OPEN-WS-03` Option A), sole-OWNER protection (`OPEN-WS-08`), `OWNER`/`ADMIN`-gated AuditLog UI (`D02`), and Notification list (`D03`).
- **Defects & Gaps:**
  - **CRITICAL:** `workspace_admin_view.dart:256-281` displays **"Live RBAC Role Preview (QA Verification)"** in production UI. Any user (e.g., `STAFF`) can tap `OWNER` to set `_simulatedRoleOverride = WorkspaceRole.owner`, bypassing UI and repository RBAC checks (`AUD-CRIT-03`).
  - No confirmation dialogs before Archiving Workspace or Soft-Revoking a member (`AUD-MED-05`).
  - No Custom Role management or Permissions Matrix UI (`D04`, `D18`, `AUD-HIGH-08`).
  - `_showInviteMemberSheet` (`workspace_admin_view.dart:424-425`) leaks `2` `TextEditingController`s (`AUD-HIGH-07`).

### 5. Product, Category, Unit, Packaging & Batch (`inventory_view.dart`, `product_detail_sheet.dart`, `catalog_form_sheets.dart`, `inventory_viewmodel.dart`)
- **What Is Real:** Search by SKU/name/barcode, category/tracking filter chips, Product/Category creation, Group B Option B versioned `ProductPackagingConfiguration` creation (`D11`), unified `InventoryBalance` breakdown per location (batched + non-batched), and `PhysicalBatch` creation + `D05` Quarantine/Release toggle.
- **Defects & Gaps:**
  - Cannot edit or archive/deactivate Products or Categories (`OPEN-PC-06`); cannot manage Warehouses or Storage Locations; cannot create/edit physical `UnitConversion` records (`AUD-HIGH-08`).
  - `createCategory`, `createProduct`, `addPackagingConfiguration`, and `createBatch` perform zero RBAC checks, zero `AuditLog` writes, and zero `primaryBarcode` uniqueness or cross-workspace `categoryId` validation (`AUD-HIGH-05`, `AUD-MED-02`).
  - `catalog_form_sheets.dart` leaks `10` `TextEditingController`s (`lines 22-25, 185-186, 246-248, 337`) (`AUD-HIGH-07`).

### 6. Stock Operations & Transfers (`operations_view.dart`, `movement_form_sheet.dart`, `transfer_sheets.dart`, `operations_viewmodel.dart`)
- **What Is Real:** Stock In/Out/Adjustment/Disposal modal with live `QuantityMath` canonical conversion preview, `RBAC-02` Disposal Approval queue, Multi-Event Transfer lifecycle (Create → Ship → Receive/Variance → Manager Variance Approval), and Append-Only Ledger History with Partial/Full Reversal modal.
- **Defects & Gaps:**
  - `_adjustBalance` ignores `reservedQuantityScaled` (`in_memory_inventory_repository.dart:168`), allowing Stock Out/Disposal/Transfer Ship to consume reserved units (`AUD-HIGH-02`).
  - `postReversal` (`in_memory_inventory_repository.dart:978-1070`) lacks RBAC enforcement, permits chained reversal-of-reversal, and corrupts `StockTransferRecord` conservation if reversing a `transferOut`/`transferIn` ledger entry (`AUD-HIGH-03`).
  - `receiveTransfer` (`in_memory_inventory_repository.dart:1280-1285`) marks a partially-shipped transfer (`shipped < requested`) as `COMPLETED` as soon as `received == shipped` (`AUD-HIGH-04`).
  - `movement_form_sheet.dart` (`4`) and `transfer_sheets.dart` (`5`) leak `9` `TextEditingController`s (`AUD-HIGH-07`).

### 7. Data, Repository, REST API & Sync Engine (`data/repositories/*`, `services/*`, `sync_monitor_view.dart`, `sync_viewmodel.dart`)
- **What Is Real:** Clean `SyncQueueScheduler` (FIFO+Skip), `SingleWorkerSyncMutex`, `SimulatedOfflineRestApiService` fault-injection modes (200/409/423/410/503/422), and `HttpRestApiService` `D24` header builder (verified against a real loopback `HttpServer` in unit tests).
- **Defects & Gaps:**
  - `IInventoryRepository` has `35` **synchronous** methods — incompatible with async Drift DAOs (`AUD-CRIT-02`).
  - `OfflineSyncEngine` sends fabricated stub payloads, `enqueueSyncOperation` uses non-cryptographic `String.hashCode`, `nextRetryAt` backoff is never enforced, HTTP `401` is terminal failure, `HttpRestApiService._resolveUri` produces `/v1/v1/` when `baseUri` has a trailing slash, and `configuredApiBaseUrl` in `SyncViewModel` is disconnected cosmetic text (`AUD-CRIT-04`, `AUD-HIGH-09`, `AUD-MED-03`).
