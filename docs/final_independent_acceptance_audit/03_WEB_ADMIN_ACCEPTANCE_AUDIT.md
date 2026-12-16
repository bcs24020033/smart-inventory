# 03 — React Web Admin Independent Acceptance Audit

- **Subsystem:** React 19 + TypeScript + Vite Web Admin (`web_admin/`)
- **Files Inspected:** All 13 source and test files under `web_admin/src/` (`main.tsx`, `App.tsx`, `api/client.ts`, `api/types.ts`, `components/GlassUI.tsx`, `pages/LoginPage.tsx`, `pages/DashboardPage.tsx`, `pages/CatalogPage.tsx`, `pages/InventoryOperationsPage.tsx`, `pages/AdminGovernancePage.tsx`, `styles/tokens.css`, `__tests__/app.test.tsx`, `vite-env.d.ts`) plus `package.json`, `tsconfig.json`, `vite.config.ts`.

---

## 1. Build, Type-Check & Test Execution Evidence

| Check | Command | Exit Code | Duration | Result & Observations |
| :--- | :--- | :---: | :---: | :--- |
| TypeScript Check | `.\node_modules\.bin\tsc.cmd --noEmit` | `0` | ~1.5s | **PASS** — 0 TypeScript errors. |
| Production Build | `npm.cmd run build` (`tsc --noEmit && vite build`) | `0` | 1.26s | **PASS** — 37 modules transformed; `dist/assets/index-*.js` (279.86 kB / 82.89 kB gzip), `dist/assets/index-*.css` (9.65 kB). |
| Vitest Suite | `npm.cmd test` (`vitest run`) | `0` | 2.19s | **4/4 PASS** (1 file: `src/__tests__/app.test.tsx`). Emits React `act(...)` environment warnings to stderr. |

### Actual Vitest Coverage Audit (Critical Finding: `FAUD-HIGH-06`)
The 4 passing tests in `web_admin/src/__tests__/app.test.tsx` cover ONLY:
1. `formatScaled` pure formatting helper (`12_500_000` -> `12.5`).
2. `SmartInventoryApiClient.configure()` does not throw.
3. Static render + theme toggle callback on `LoginPage`.
4. Static render of KPI numbers on `DashboardPage` using hardcoded mock props.

**Untested (0% automated coverage):** `App.tsx` (login flow, session expiry, workspace switching, refresh-token retry), `SmartInventoryApiClient.request()` HTTP error/401-refresh behavior, `CatalogPage`, `InventoryOperationsPage`, `AdminGovernancePage`, RBAC button gating, archived-workspace gating, and form error states. Describing 4 utility/static-render tests as full Web Admin verification is inaccurate.

---

## 2. Live Backend Integration Verification

Verified independently by importing the unmodified `SmartInventoryApiClient` (`web_admin/src/api/client.ts`) in `audit_cross_platform_e2e.mjs` against the real isolated local Fastify + SQLite server:
- **Real Backend Communication (PASS):** Web Admin communicates directly with the real backend API (`/auth/login`, `/auth/refresh`, `/products`, `/inventory/balances`, `/inventory/movements`, `/inventory/disposals/:id/decision`, `/inventory/reversals`, `/transfers`, `/workspaces/*`, `/reports/dashboard`, `/audit-logs`, `/notifications`) with ZERO mock fallback data.
- **Session & Token Storage (`App.tsx` + `client.ts`):** Access and refresh tokens are held strictly in React memory (`useState`) and never written to `localStorage` (only `smart_inventory_theme` is stored in `localStorage`). Automatic 401 refresh retry via `POST /auth/refresh` is implemented in `client.ts:71-116`. Note: page reload intentionally clears the in-memory session and returns to `LoginPage`.

---

## 3. Module-by-Module Verification & Gaps

| Module | Status | Verified Behavior | Defects Found |
| :--- | :---: | :--- | :--- |
| **Login (`LoginPage.tsx`)** | PASS (with note) | Real `/auth/login`, loading state, error banner, Light/Dark toggle. | Hardcodes all 4 demo account emails directly on the login screen (`FAUD-LOW-03`). |
| **Dashboard (`DashboardPage.tsx`)** | PASS | Renders live KPIs from `/reports/dashboard`, low-stock list, expiring batches, recent audit logs, unread alerts. | `formatScaled` in `GlassUI.tsx:5` caps display at 3 decimals (`toFixed(3)`), truncating valid 4–6 decimal `D21` quantities (`FAUD-MED-08`). |
| **Catalog (`CatalogPage.tsx`)** | PARTIAL | Create Product, Create Category, Create Warehouse, Create Location, Add Packaging, Quarantine/Release Batch, Search, `isArchived` gating on create buttons. | Missing Product Edit UI, Physical Batch Creation UI, and Product Image Upload UI (all falsely claimed in `05_WEB_ADMIN_IMPLEMENTATION_REPORT.md` — `FAUD-HIGH-05`). `uploadImageBase64` in `client.ts:132` is dead code. |
| **Inventory & Operations (`InventoryOperationsPage.tsx`)** | **FAIL** | Balances table, Stock Movements, Reservations, Disposals Approve/Reject, Full Reversals, Transfers (Create/Ship/Receive/Variance Approve). | **1.** Does NOT receive `workspace.status` -> ALL write buttons remain active on `ARCHIVED` workspaces (`D08` UI violation, `FAUD-HIGH-05`). **2.** Exposes `+ Reserve`, `+ Transfer`, `+ Stock Movement`, `Ship`, `Receive`, `Release` to `STAFF` (violating `RBAC-03` Staff read-only Web Admin subset, `FAUD-HIGH-05`). **3.** Zero confirmation dialogs before destructive Disposal Approve/Reject, Reversal, or Release actions (`FAUD-MED-07`). **4.** No Partial Reversal quantity input UI (always reverses full remaining balance). **5.** Changing selected product in Movement/Transfer/Reservation modals does NOT reset stale `mvBatchId`/`trBatchId`/`resBatchId` (`FAUD-MED-08`). |
| **Admin & Governance (`AdminGovernancePage.tsx`)** | **FAIL** | Members list, Invite Member, Revoke Member, Custom Roles list/create, Archive/Reactivate Workspace, Audit Logs, Notifications mark-read. | **1.** Exposes Archive/Reactivate and `+ Custom Role` to `ADMIN` (`isAdmin = role === 'OWNER' || role === 'ADMIN'`), violating CONFIRMED `RBAC-01` and `OPEN-WS-07` (`FAUD-HIGH-02`). **2.** Does NOT disable Invite, Revoke, or `+ Custom Role` on `ARCHIVED` workspaces (`D08`, `FAUD-HIGH-05`). **3.** No Member Role Edit UI (only Revoke). **4.** Zero confirmation dialogs on Workspace Archive or Member Revoke (`FAUD-MED-07`). |
| **Themes & Accessibility (`tokens.css`, `GlassUI.tsx`)** | PASS | Light/Dark mode persists in `localStorage`; Liquid Glass visual tokens align with design system; loading & error toast states present. | Minor: no modal `Escape` key handler or focus trap on custom `GlassModal`. |

---

## 4. Documentation Discrepancies (`05_WEB_ADMIN_IMPLEMENTATION_REPORT.md`)

The prior Web Admin completion report contains multiple inaccurate claims (`FAUD-LOW-05`):
- Lists non-existent filenames (`InventoryPage.tsx`, `OperationsPage.tsx`, `WarehousesPage.tsx`, `AdminPage.tsx`, `styles.css`) instead of actual files (`CatalogPage.tsx`, `InventoryOperationsPage.tsx`, `AdminGovernancePage.tsx`, `styles/tokens.css`).
- Claims implemented UI for Product Edit, Batch Creation, Product Image Upload, Partial Reversals, and Member Role Edit—none of which exist in the source code.

---

## 5. Web Admin Verdict

**PARTIALLY FUNCTIONAL — FAILS ACCEPTANCE** due to `FAUD-HIGH-02` (`RBAC-01` / `OPEN-WS-07` UI gating), `FAUD-HIGH-05` (missing `D08` archived locks, `RBAC-03` Staff read-only violations, and missing claimed CRUD flows), `FAUD-HIGH-06` (trivial 4-test coverage), and `FAUD-MED-07`/`08`.
