# Smart Inventory — Mobile App Independent Implementation Audit
## 05. UI/UX, Accessibility, Lifecycle & Automated Test Coverage Audit

---

## 1. Visual & Runtime Verification Transparency (`AUD-INFO-03`)

- Executed `flutter devices --no-version-check`: **Zero Android devices or booted Android emulators were available** (`Windows`, `Chrome`, `Edge` only).
- Consistent with read-only audit rules (no emulator installation or project mutation), **no live Android runtime screenshots were captured**.
- All UI/UX findings below are backed by direct source inspection of all `16` UI widget files plus executed Flutter widget test assertions (`47/47` passing across phone `412×915` and tablet `900×1024` viewports in Light & Dark Mode).

---

## 2. UI/UX, Memory-Leak & Accessibility Audit

### 2.1 Verified UI Strengths
- **Dual Light & Dark Liquid Glass Theme (`core/theme/app_theme.dart`, `app_colors.dart`, `glass_theme.dart`):** Complete `ColorScheme.light`/`dark`, modal `bottomSheetTheme`, `dialogTheme`, `inputDecorationTheme`, `snackBarTheme`, and brightness-adaptive `StatusChip` contrast colors.
- **Adaptive Phone vs. Tablet Shell (`app_shell_view.dart:118-190`):** Cleanly switches between `GlassBottomNavBar` (`< 720dp`) and `NavigationRail` (`>= 720dp`) using `IndexedStack` to preserve tab scroll state.
- **Overflow Guards:** `isExpanded: true` on modal `DropdownButtonFormField`s and `Flexible(..., overflow: TextOverflow.ellipsis)` in `GlassButton` and `StatusChip` prevent narrow-phone overflows.

### 2.2 Confirmed UI/UX & Resource-Management Defects

1. **`21` Undisposed `TextEditingController` Leaks Across Modal Bottom Sheets (`AUD-HIGH-07` — HIGH):**
   Every modal form helper allocates `TextEditingController`s inside a `Future<void> show...Sheet(...)` function and never disposes them when the sheet closes:
   - `lib/features/inventory/catalog_form_sheets.dart`: **`10` controllers** (`lines 22-25, 185-186, 246-248, 337`)
   - `lib/features/operations/movement_form_sheet.dart`: **`4` controllers** (`lines 50-51, 294, 297`)
   - `lib/features/operations/transfer_sheets.dart`: **`5` controllers** (`lines 41, 197, 265, 268-269`)
   - `lib/features/workspace/workspace_admin_view.dart`: **`2` controllers** (`lines 424-425`)
   *Remediation:* Convert each modal body into a `StatefulWidget` that owns and disposes its controllers in `dispose()`.

2. **Unguarded QA/Debug Controls Exposed in Production UI (`AUD-CRIT-03` — CRITICAL):**
   - `workspace_admin_view.dart:256-281`: "Live RBAC Role Preview (QA Verification)" allows self-elevation to `OWNER`.
   - `sync_monitor_view.dart:118-152`: "Transport Response Mode (D27 Verification)" fault-injection dropdown is exposed in the primary Sync tab.
   - `workspace_admin_view.dart:238-249`: "Inspect Liquid Glass Design System" (`FoundationHomeView`) is exposed in production settings.
   - `login_view.dart:25-28`: Pre-filled demo email and password in production login screen.

3. **Missing Confirmation Dialogs on Destructive Actions (`AUD-MED-05` — MEDIUM):**
   - Archiving/Reactivating a Workspace (`workspace_admin_view.dart:152-171`) executes on a single tap with zero confirmation dialog.
   - Soft-Revoking a member (`workspace_admin_view.dart:334-340`) executes immediately from popup menu without confirmation.
   - Cancelling a queued sync operation (`sync_monitor_view.dart:317-321`) permanently cancels an offline mutation on a single tap without warning about potential local/server divergence.
   - Approving Disposal Requests executes stock deduction immediately without confirmation.

4. **Accessibility (`Semantics`) Gaps (`AUD-MED-07` — MEDIUM):**
   - Project-wide grep for `Semantics(` under `lib/` returned **`0` matches**.
   - Custom `GlassCard` (`onTap`), `GlassButton`, `GlassBottomNavBar`, `GlassMetricTile`, and `StatusChip` rely solely on incidental child text rather than explicit button/selected/badge `Semantics` labels for TalkBack/VoiceOver screen readers.

5. **UX Completeness Gaps (`AUD-LOW-02` — LOW):**
   - No pull-to-refresh (`RefreshIndicator`) or skeleton/async loading indicators (currently masked by synchronous in-memory getters; will become mandatory once `IInventoryRepository` becomes `async`).
   - No hardware camera barcode scanner integration (manual text input only).
   - Modal error text displays raw `Exception.toString()` strings (e.g., `'DomainRuleException: INSUFFICIENT_STOCK: ...'`) instead of clean user-facing error formatting (`auth_workspace_viewmodel.dart:130`, `operations_viewmodel.dart:118`).

---

## 3. Automated Test Suite Audit (`47 / 47` Passing — Real Results & Coverage Blind Spots)

Executed command:
```powershell
$env:FLUTTER_SUPPRESS_ANALYTICS='true'; C:\Users\Ling\Downloads\flutter\bin\flutter.bat test --no-pub --no-version-check --reporter expanded
```
Result: **`exitCode = 0` — `47` passed, `0` failed, `0` skipped.**

### 3.1 Inventory of All `9` Test Files

| Test File | Tests | What Is Actually Tested | Key Blind Spots |
| :--- | :---: | :--- | :--- |
| `test/quantity_and_lifecycle_test.dart` | 10 | `QuantityMath` (`D12`–`D16`/`D21`), `LifecycleModels`, `InventoryReservationConstants` | No integration with `postStockMovement` dimension check (`AUD-MED-01`) |
| `test/rbac_and_sync_test.dart` | 10 | `RbacPolicy`, `SyncQueueScheduler` FIFO+Skip/`D25`, `SingleWorkerSyncMutex`, `LedgerConservationValidator` | Pure core only; no `OfflineSyncEngine` end-to-end FIFO+Skip test |
| `test/repository_and_operations_test.dart` | 9 | Unified balance batch policy, `D05` quarantine, `D11` packaging, `RBAC-02` disposal, `D07` reversal cap, `D19`/`D20` transfer+variance, `OPEN-WS-08`, `D08` archive write lock | **Missed:** reserved stock spend (`AUD-HIGH-02`), chained/transfer reversal (`AUD-HIGH-03`), partial-ship completion (`AUD-HIGH-04`), `DELETED -> ACTIVE` (`AUD-HIGH-06`), cross-workspace isolation |
| `test/sync_and_api_test.dart` | 6 | `OfflineSyncEngine` 200/409/423/503, `D25` recovery, loopback `HttpRestApiService` headers + 409/423, `AuthServiceImpl` persistence | **Missed:** `nextRetryAt` backoff enforcement, HTTP `401` refresh handling, HTTP `410` stop, `/v1/` trailing slash URI join, real payload serialization |
| `test/app_flows_and_theme_test.dart` | 2 | Login → Workspace → 5-tab navigation + Light/Dark toggle + Sync Now (`412×915`), Tablet `NavigationRail` (`900×1024`) | **Missed:** Zero modal form submission tests (Product, Category, Packaging, Batch, Stock Movement, Reversal, Transfer, Invite Member), zero Archived Workspace read-only UI test, zero Login validation error test |
| `test/foundation_fixes_test.dart` | 3 | `StatusChip` contrast, `AppTheme` dialog/sheet tokens, `ApiException` mapping | Surface-level token checks only |
| `test/glass_components_test.dart` | 3 | `GlassCard`, `GlassButton`, `StatusChip` rendering | No `Semantics` or keyboard-focus tests |
| `test/theme_viewmodel_test.dart` | 2 | `ThemeViewModel` persistence & toggle | No corrupted-storage fallback test |
| `test/widget_test.dart` | 2 | `FoundationHomeView` & `SmartInventoryApp` boot smoke test | Smoke only |

### 3.2 Critical Test Coverage Gaps (`AUD-MED-08`)
1. **Zero direct unit tests** for `AuthWorkspaceViewModel`, `InventoryViewModel`, `OperationsViewModel`, and `SyncViewModel`.
2. **Zero widget tests** exercising any of the `9` modal form sheets (`catalog_form_sheets.dart`, `movement_form_sheet.dart`, `transfer_sheets.dart`, `workspace_admin_view.dart` invite sheet).
3. **Zero multi-workspace isolation tests** proving `ws_apex` entities/locations/categories cannot be cross-referenced from `ws_legacy`.
4. **Zero regression tests** for the `5` high-severity repository bugs discovered by this audit (`AUD-HIGH-02` through `AUD-HIGH-06`).
