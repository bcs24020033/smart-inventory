# Smart Inventory — Mobile Feature Parity & UI Remediation Report (`DEF-03`, `DEF-04`, `DEF-01`)

- **Date:** 2026-12-16
- **Findings Covered:** `DEF-01` (Cold-Start Session Refresh), `DEF-03` (Guest Dashboard Badge), `DEF-04` (Mobile CSV Export & Product Soft-Archiving)
- **Protected Files Modified:** **0** (`pubspec.yaml`, `lib/services/database_service.dart`, `android/settings.gradle.kts`, `backend/src/db/schema.js` untouched)

---

## 1. Cross-Platform Feature Parity Matrix (Post-Remediation)

| Capability | Backend API | React Web Admin | Flutter Mobile | Governance / RBAC Compliance |
| --- | --- | --- | --- | --- |
| **Product Soft-Archive & Restore** | `PATCH /api/v1/products/:id` (`status: 'ARCHIVED'|'ACTIVE'`) & `/sync/mutations` `PRODUCT_UPDATE` | **Implemented** | **Implemented (`DEF-04`)** — `ProductDetailSheet` Archive/Restore button + confirmation dialog + `InventoryView` **Archived** filter & chip | Soft-archive ONLY (preserves ledger per `OPEN-PC-06`); `OWNER`/`ADMIN`/`MANAGER` only; blocked for `STAFF` & `GUEST`; workspace-isolated. |
| **CSV Report Export (Balances, Transactions, Audit)** | `GET /api/v1/reports/export?type=balances|transactions|audit` | **Implemented** | **Implemented (`DEF-04`)** — `CsvExportService` + `HttpRestApiService.downloadCsv` + `DashboardView` **Export CSV** Quick Action + offline fallback + local file save + clipboard copy | Formula-injection neutralization (`=`, `+`, `-`, `@`, `\t`, `\r`); `audit` CSV strictly restricted to `ConfirmedPermission.auditLogRead` (`OWNER`/`ADMIN`); hidden for `STAFF`/`MANAGER`/`GUEST`. |
| **Guest Dashboard Read-Only Identification** | `POST /api/v1/auth/guest` (`403 GUEST_READ_ONLY`, `403 GUEST_WORKSPACE_ISOLATED`) | **Implemented** | **Implemented (`DEF-03`)** — `AppShellView` + `DashboardView` Hero Card both show `GUEST (READ-ONLY)` badge + `Sign In` CTA | Server-side enforcement untouched; authenticated users keep role chip + `Switch`. |
| **Cold-Start 7-Day Session Refresh** | `POST /api/v1/auth/refresh` (rotation + `SEC-01` revocation) | In-memory session (`SEC-02` partial) | **Implemented (`DEF-01`)** — `AuthServiceImpl.getCurrentSession()` refreshes expired 1h access token via 7d refresh token before clearing storage | Single-flight + 5s offline cooldown; clears storage on `401`/`403`; preserves offline session on network error. |

---

## 2. Implementation Details

### Product Soft-Archiving (`DEF-04`)
- **`lib/viewmodels/inventory_viewmodel.dart`:** Added `showArchivedOnly` filter toggle (`toggleArchivedOnly`), `archivedCount`, and updated `filteredProducts` so archived products are excluded from default active browsing unless **Archived** filter is selected (while still accessible via `productById` and archived view).
- **`lib/features/inventory/inventory_view.dart`:** Added **Archived (`N`)** filter chip and `ARCHIVED` warning badge on archived product cards.
- **`lib/features/inventory/product_detail_sheet.dart`:** Added `ARCHIVED` status chip and Manager+ (`!readOnly && authVm.effectiveRole.isManagerOrHigher`) **Archive Product / Restore Product** `GlassButton` with confirmation dialog calling `InventoryViewModel.updateProduct(..., isArchived: nextArchived)`. Mutations queue `PRODUCT_UPDATE` offline and sync seamlessly to `PATCH /api/v1/products/:id` / `POST /api/v1/sync/mutations`. Adjusted `DraggableScrollableSheet.initialChildSize` to `0.85` so both catalog actions and `Unified Inventory Balances (Group A)` remain immediately visible above the fold.

### Mobile CSV Export (`DEF-04`)
- **`lib/services/http_rest_api_service.dart`:** Added `downloadCsv(workspaceId, reportType)` hitting `GET /api/v1/reports/export?type=<reportType>` with workspace scoping headers and `Accept: text/csv`.
- **`lib/services/csv_export_service.dart`:** New read-only export service supporting:
  - Live server CSV download when online, with deterministic fallback to an offline snapshot generated from `IInventoryRepository` (`balances`, `transactions`, `audit`) when offline.
  - Spreadsheet formula-injection neutralization (`sanitizeCsvCell`) matching backend `reportRoutes.js`.
  - Local persistence into app documents `/exports/smart_inventory_<workspaceId>_<type>_<date>.csv`.
  - Strict `auditLogRead` RBAC gate (`canExportAudit`) blocking unauthorized audit log exports.
- **`lib/features/dashboard/dashboard_view.dart`:** Added **Export CSV** Quick Action opening a Liquid Glass bottom sheet listing **Inventory Balances (CSV)**, **Stock Transactions (CSV)**, and conditionally **Audit Log (CSV)** (only when `authVm.checkPermission(ConfirmedPermission.auditLogRead).allowed` is true), displaying an export confirmation dialog with source, row count, saved path, selectable preview, and **Copy CSV** button.

### Guest Dashboard Badge (`DEF-03`)
- **`lib/features/dashboard/dashboard_view.dart`:** Hero card checks `authVm.isGuestSession`:
  - Guest -> `StatusChip(label: 'GUEST (READ-ONLY)', type: StatusChipType.warning)` + `Sign In` button (`authVm.signOut()`).
  - Authenticated -> `StatusChip(label: authVm.effectiveRole.label, type: StatusChipType.info)` + `Switch` button (`WorkspaceSelectorView`).

---

## 3. Verification Evidence
- **Unit & Widget Tests (`test/remediation_auth_ui_parity_test.dart`):** **10/10 PASS** (4 `DEF-01` cold-start refresh tests, 2 `DEF-03` Guest vs Authenticated Dashboard tests, 3 `DEF-04` soft-archive/CSV/RBAC tests, plus existing regression tests **90/90 PASS**).
- **Live Android 17 Emulator (`emulator-5554`):**
  - Guest Mode Dashboard verified displaying `GUEST (READ-ONLY)` + `Online` + `Sign In` (no `STAFF` / `Switch`).
  - Guest **Export CSV** modal verified displaying Balances & Transactions while hiding Audit Log.
  - Tapping **Inventory Balances (CSV)** executed live `GET /api/v1/reports/export?type=balances` (`200 OK`, `1.3ms`), saved `/data/user/0/com.smartinventory.smart_inventory/app_flutter/exports/smart_inventory_ws_guest_demo_balances_2026-12-16.csv` (`4` rows), and rendered preview + **Copy CSV** with **`0`** logcat errors.

---

## 4. Remaining Limitations
- Exporting uses local app documents storage + clipboard copy rather than an OS share-sheet plugin (`share_plus`) because `pubspec.yaml` is frozen under Owner Governance Gate 4.
- Mobile continues to intentionally **not** expose any Admin Service entry, preserving the future Architecture A boundary.
