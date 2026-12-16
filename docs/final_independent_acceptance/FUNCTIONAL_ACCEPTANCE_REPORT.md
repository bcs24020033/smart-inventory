# Smart Inventory — Functional Acceptance Report

**Audit Date/Time:** `2026-12-16 12:14–12:25 +08:00`  
**Git HEAD:** `74ed22bd697e4a723507c10784daeb5af4b47a3b` (`74ed22b`)  

---

## 1. Functional Audit Methodology

Every core workflow was independently verified by combining:
1. Direct static inspection of backend route handlers, database services, React Web Admin pages, and Flutter ViewModels/Views.
2. Independent re-execution of Backend unit/integration tests (`17/17`), Web Admin Vitest tests (`15/15`), Flutter unit/widget tests (`74/74`), and Cross-Platform Live E2E scripts (`13/13`).
3. Live end-to-end execution of the compiled Flutter Debug APK on Android 17 emulator (`emulator-5554`) connected to an ephemeral Fastify backend instance.

---

## 2. Authentication & Session Lifecycle Matrix

| Requirement | Backend | Web Admin | Flutter Mobile | Verdict | Evidence / Notes |
| --- | --- | --- | --- | --- | --- |
| **1. Standard Email/Password Login** (`POST /api/v1/auth/login`) | Verified | Verified | Verified | **PASS** | `scrypt` verification, active user check, workspace memberships loaded, access (1h) + refresh (7d) tokens issued. Covered in Backend tests, Web tests, Flutter tests, E2E Scenarios 1–9. |
| **2. Self-Service User Registration** (`POST /api/v1/auth/register`) | Verified | Verified | Verified | **PASS** | Email normalization & validation, password policy (min 8 chars, upper/lower/digit), `409 EMAIL_EXISTS` on duplicate, atomic creation of user + personal `OWNER` workspace + `Main Warehouse` + initial tokens. Verified in Backend tests, Web tests, Flutter tests, E2E Auth/Guest Scenarios 1–2. |
| **3. Continue as Guest (Demo Mode)** (`POST /api/v1/auth/guest`) | Verified | Verified | Verified | **PASS (with Minor UI Defect)** | Isolated read-only `Demo Logistics Sandbox` workspace; all writes rejected with `403 GUEST_READ_ONLY`; cross-workspace reads rejected with `403 GUEST_WORKSPACE_ISOLATED`. Live emulator verified `POST /api/v1/auth/guest` `200` (`7.43ms`) and `GET /api/v1/sync/pull` `200` (`2.32ms`). Minor defect `DEF-03` in Flutter `DashboardView` hero card badge/button. |
| **4. Password Change** (`POST /api/v1/auth/change-password`) | Verified | Verified | Verified | **PASS (with SEC-01)** | Validates current password, enforces password policy, revokes all active refresh tokens, rejects guest users (`403 GUEST_READ_ONLY`). Exposed in Web Admin modal & Flutter Admin Security card (hidden for Guests). See `SEC-01` for stateless access-token window. |
| **5. Token Refresh & Cold-Start Session Restore** (`POST /api/v1/auth/refresh`) | Verified | Verified | **PARTIAL (`DEF-01`)** | **PASS WITH DEFECT** | Backend rotates refresh tokens atomically and blocks reuse. Web Admin calls refresh on `401`. **Defect `DEF-01`:** Flutter `AuthServiceImpl.getCurrentSession()` (`lib/services/auth_service_impl.dart:99-102`) immediately calls `signOut()` when the 1h access token is expired on app launch instead of attempting `refreshSession()` with the stored 7-day refresh token. |
| **6. Logout** (`POST /api/v1/auth/logout`) | Verified | Verified | Verified | **PASS (with SEC-01)** | Revokes refresh token server-side and clears client session storage (`sessionStorage` / `FlutterSecureStorage`). Stateless access token remains valid until 1h TTL (`SEC-01`). |

---

## 3. Multi-Workspace, RBAC & Administration

| Requirement | Backend | Web Admin | Flutter Mobile | Verdict | Evidence / Notes |
| --- | --- | --- | --- | --- | --- |
| **Workspace Creation & Selection** | Verified | Verified | Verified | **PASS** | Users create workspaces (`POST /api/v1/workspaces`) with default `Main Warehouse` and switch between memberships (`GET /api/v1/workspaces`). |
| **Workspace Isolation** | Verified | Verified | Verified | **PASS** | `requireWorkspaceRole` verifies live membership in `workspace_members` on every request; non-members receive `403`. Guest tokens are additionally pinned to the demo workspace (`403 GUEST_WORKSPACE_ISOLATED`). |
| **Role-Based Access Control (OWNER / ADMIN / MANAGER / STAFF / VIEWER / GUEST)** | Verified | Verified | Verified | **PASS** | Role hierarchy enforced server-side on products, locations, transactions, invites, member roles, audit logs, and reports. |
| **Member Invitation & Role Updates** | Verified | Verified | Verified | **PASS** | Verified in Backend tests, Web Admin `AdminGovernancePage`, Flutter `WorkspaceAdminView`, and E2E Scenario 2 (Invite & RBAC). |
| **Audit Logs Visibility** | Verified | Verified | Verified | **PASS** | `GET /api/v1/audit-logs` restricted to `OWNER`/`ADMIN`/`MANAGER`, scoped by workspace, with action/date/limit filters. |

---

## 4. Inventory Catalog & Stock Ledger Operations

| Requirement | Backend | Web Admin | Flutter Mobile | Verdict | Evidence / Notes |
| --- | --- | --- | --- | --- | --- |
| **Product Catalog CRUD (Create, List, Search, Update, Soft-Archive)** | Verified | Verified | **PARTIAL (`DEF-04`)** | **PASS WITH DEFECT** | Create, search, category filter, SKU lookup, and edit work across Backend, Web Admin, and Mobile. Soft-archiving (`status: 'ARCHIVED'`) is implemented in Backend + Web Admin, but **not exposed in Mobile UI (`DEF-04`)**. Hard delete is intentionally absent per provisional Tier-2 `OPEN_PC_06_SOFT_ARCHIVE_ONLY`. |
| **Location / Warehouse Management** | Verified | Verified | Verified | **PASS** | Create/list locations per workspace; stock balances tracked per `(workspace_id, product_id, location_id)`. |
| **Append-Only Stock Transactions (`STOCK_IN`, `STOCK_OUT`, `ADJUSTMENT`, `TRANSFER`)** | Verified | Verified | Verified | **PASS** | Atomic SQLite transaction validates sufficient stock (preventing negative stock), inserts immutable `stock_transactions` row, updates `stock_balances`, and enforces `client_tx_id` idempotency. Verified across E2E Scenarios 3, 4, 6, 7, 8. |
| **Stock Reversal / Correction Workflow** | Verified | Verified | Verified | **PASS** | Append-only ledger prevents mutation/deletion via SQLite triggers; corrections occur via compensating `ADJUSTMENT`/`STOCK_IN`/`STOCK_OUT` entries. |
| **Low-Stock Alerts & Dashboard KPIs** | Verified | Verified | Verified | **PASS** | Dashboard computes total products, total units, low-stock count (`qty <= min_stock`), active locations, and recent activity. |
| **Reports & CSV Export** (`GET /api/v1/reports/*`, `GET /api/v1/reports/export`) | Verified | Verified | **PARTIAL (`DEF-04`)** | **PASS WITH DEFECT** | Backend generates summary/valuation/movement reports and formula-injection-neutralized CSV exports. Web Admin renders report tables and CSV download. Flutter Mobile shows dashboard KPIs & analytics summary but **does not expose CSV export (`DEF-04`)**. |

---

## 5. Mobile-Specific & Cross-Platform Capabilities

| Capability | Status | Evidence / Notes |
| --- | --- | --- |
| **Barcode Scanning Workflow** | **PASS (Software/UI) / NOT VERIFIED (Camera Hardware)** | `mobile_scanner` screen (`BarcodeScannerView`) + manual SKU fallback verified in code/tests; physical camera autofocus/barcode read `NOT VERIFIED`. |
| **GPS / Location Tagging** | **PASS (Software/UI) / NOT VERIFIED (GPS Hardware)** | Location metadata fields supported in transactions and Mobile Operations UI; physical GPS lock `NOT VERIFIED`. |
| **Custom Server URL Configuration (Mobile)** | **PASS (with `SEC-05` caveat)** | `ServerConfigService` persists custom API URL on Login screen. Android `network_security_config.xml` restricts cleartext HTTP to `10.0.2.2`, `localhost`, `127.0.0.1` (`SEC-05`). |
| **Cross-Platform Real-Time Sync Consistency** | **PASS** | E2E Scenarios 3–8 confirm Web Admin ↔ Backend ↔ Flutter state consistency, duplicate `client_tx_id` idempotency, and stock conflict rejection (`INSUFFICIENT_STOCK`). |

---

## 6. Functional Acceptance Summary

- **Core functional completeness:** High across all 3 tiers. Every major functional journey—including all three authentication modes (Login, Register, Guest Demo), multi-workspace isolation, RBAC, catalog, append-only stock ledger, sync pull/push, and reporting—executes cleanly without crashes or data corruption.
- **Functional gaps preventing unconditional acceptance:**
  1. `DEF-01` (MEDIUM): Expired 1h access token causes Mobile cold-start logout instead of refreshing via stored 7-day refresh token.
  2. `DEF-02` (MEDIUM): Mobile offline sync lacks continuous OS network state listener and persists retry backoff diagnostics only in RAM.
  3. `DEF-03` (LOW): Mobile Guest Dashboard hero card renders `STAFF` badge + `Switch` button instead of `GUEST (READ-ONLY)` + `Sign In`.
  4. `DEF-04` (LOW): CSV export and product soft-archiving exist in Backend + Web Admin but are not surfaced in Flutter Mobile UI.
