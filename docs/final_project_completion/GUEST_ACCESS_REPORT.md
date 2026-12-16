# Smart Inventory — Guest Access Report

- **Date:** 2026-12-16
- **Dedicated Guest Workspace:** `ws_guest_demo` (`Demo Logistics Sandbox`)
- **Dedicated Guest Identity:** `usr_guest_demo` (`isGuest: true`, custom read-only role `crole_guest_readonly`)

## 1. Design & Isolation Architecture

Guest Access lets any evaluator explore Smart Inventory immediately without registration while maintaining zero risk to real tenant data:

1. **Zero-Friction Entry:**
   - **Backend:** `POST /api/v1/auth/guest` requires no credentials, idempotently seeds `ws_guest_demo` via `ensureGuestDemoSeeded(db)`, and returns a Guest-scoped access token + refresh token with `isGuest: true`.
   - **React Web Admin:** `LoginPage` exposes **Continue as Guest (Demo Workspace)**.
   - **Flutter Mobile:** `LoginView` exposes **Continue as Guest**.
2. **Populated Sample Inventory Data (`ws_guest_demo`):**
   - 2 demo warehouses, 3 storage locations, 2 categories.
   - 3 sample products (including a low-stock SKU and a fractional-quantity SKU).
   - 3 physical batches (including an expiring batch alert).
   - 4 inventory balance rows, 2 posted ledger transactions, 1 active transfer, 2 unread alerts, and 1 baseline audit entry.
3. **Strict Server-Side Isolation & Read-Only Enforcement (`backend/src/security/rbac.js`):**
   - Any Guest request targeting a workspace ID other than `ws_guest_demo` (including seeded tenants or newly registered personal workspaces) returns **`403 GUEST_WORKSPACE_ISOLATED`**.
   - Any Guest request using a non-`GET`/`HEAD`/`OPTIONS` HTTP method (including `POST /products`, `POST /inventory/movements`, `POST /sync/mutations`, `POST /workspaces`, `POST /auth/change-password`) returns **`403 GUEST_READ_ONLY`**.
   - Sensitive read endpoints outside `GUEST_READ_ONLY_PERMISSIONS` (such as `GET /api/v1/audit-logs`) return **`403 GUEST_READ_ONLY`**.
   - Direct password login into `usr_guest_demo` via `POST /api/v1/auth/login` is explicitly blocked (`401`).
   - Non-guest users attempting to access `ws_guest_demo` are blocked (`403`).
4. **Client-Side Read-Only UX Safeguards:**
   - **Web Admin:** Displays a top Guest Demo Mode (Read-Only) banner with **Create Account / Sign In** CTA, sets `isReadOnlyMode = true` across Catalog/Operations/Governance, and hides Change Password.
   - **Flutter Mobile:** Displays `WS_GUEST_DEMO • GUEST (READ-ONLY)` in AppBar, a persistent **Guest Demo Mode (Read-Only)** banner with **Sign In** action, disables all write controls via `isWorkspaceReadOnly`, restricts RBAC checks to `operationalRead`, and replaces Switch Workspace with **Sign In**.

## 2. Verification Evidence
- Backend unit/integration test (`backend/test/auth_register_guest.test.js`): **PASS**.
- Web Admin Vitest (`web_admin/src/__tests__/auth_and_guest.test.tsx`): **PASS**.
- Flutter widget test (`test/auth_register_guest_test.dart`): **PASS**.
- Live HTTP E2E (`E2E-4` against live Fastify + SQLite): **PASS**.
- Live Android 17 Emulator (`emulator-5554`): Tapped **Continue as Guest** -> `POST /api/v1/auth/guest` (`200`), `GET /api/v1/sync/pull` (`200`), confirmed `Demo Logistics Sandbox`, `Catalog SKUs: 3`, read-only banner, and clean **Sign In** exit -> **PASS** (`0` logcat errors).
