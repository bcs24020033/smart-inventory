# Smart Inventory — Architecture A & Engineering Decisions

**Date:** 2026-12-16  
**Scope:** Autonomous Project Completion within Governance Boundaries (Gates 1–5 remain `UNAPPROVED`)

---

## 1. Target Topology Achieved (Architecture A)

```text
Flutter Mobile App (Offline-First) ──► User Backend (:4000, audience: smart-inventory-user)
                                               │
                                               ├──► Shared SQLite Business DB (WAL + busy_timeout=5000)
                                               │
React Web Admin (Governance UI)    ──► Independent Admin Backend (:4001, audience: smart-inventory-admin)
```

### Core Engineering Constraint
`backend/src/db/schema.js` is governance-protected under **Gate 3 (`UNAPPROVED`)**. Architecture A was therefore engineered with **zero schema modifications**, leveraging realm-scoped cryptographic separation, prefixed session/token identifiers, and role-partitioned Fastify service builders.

---

## 2. Key Technical Decisions

### Decision 1 — Strict Realm-Isolated Authentication Without Schema Changes
- **Files:** `backend/src/config/env.js`, `backend/src/security/rbac.js`, `backend/src/routes/authRoutes.js`
- **Mechanism:**
  - User Backend signs JWTs with `USER_JWT_SECRET` (fallback `JWT_SECRET`), `aud: "smart-inventory-user"`, session IDs prefixed `rt_u_`, and refresh tokens prefixed `rft_u_`.
  - Independent Admin Backend signs JWTs with distinct `ADMIN_JWT_SECRET`, `aud: "smart-inventory-admin"`, session IDs prefixed `rt_a_`, and refresh tokens prefixed `rft_a_`.
  - `authenticateRequest` validates both signature/audience and `sid` prefix, rejecting cross-realm JWTs with `401`.
  - `POST /api/v1/auth/refresh` validates refresh token prefix against the active service realm (`401 INVALID_REFRESH_TOKEN_REALM`), and `POST /api/v1/auth/logout` revokes only the active realm's sessions.
  - Production fail-fast (`NODE_ENV=production`) explicitly rejects identical `USER_JWT_SECRET` and `ADMIN_JWT_SECRET` values.

### Decision 2 — Admin Login Gate & Separated Route Surfaces
- **Files:** `backend/src/app.js`, `backend/src/routes/workspaceRoutes.js`, `backend/src/routes/reportRoutes.js`
- **Mechanism:**
  - `buildUserApp()` registers mobile/operational & offline-sync routes (`/sync/pull`, `/sync/mutations`, `/workspaces`, `/notifications`, inventory/transfers/uploads/reports) and **omits** Admin-only governance routes (`/admin/overview`, `/workspaces/:id/status`, `/workspaces/:id/members*`, `/workspaces/:id/custom-roles*`, `/audit-logs`). Audit CSV export (`GET /api/v1/reports/export?type=audit`) returns `403 ADMIN_BACKEND_REQUIRED` on User Backend.
  - `buildAdminApp()` registers governance routes + shared inventory/report read/operations routes and **omits** mobile sync routes (`/sync/pull`, `/sync/mutations` return `404`).
  - Admin Backend login (`POST /api/v1/auth/login`) enforces an **Admin/Management Access Gate**: users whose active memberships are strictly `STAFF` (without `audit:read` or `member:manage` custom permissions) receive `403 ADMIN_ACCESS_REQUIRED`, while `OWNER`, `ADMIN`, and `MANAGER` accounts enter cleanly.
  - `buildApp()` remains exported as a combined compatibility wrapper for legacy single-app unit tests.

### Decision 3 — Safe Concurrent Shared SQLite Access
- **Files:** `backend/src/db/connection.js`, `backend/src/server.js`, `backend/src/adminServer.js`, `backend/src/startAll.js`
- **Mechanism:**
  - Added `PRAGMA busy_timeout = 5000;` alongside `PRAGMA journal_mode = WAL;` and `PRAGMA foreign_keys = ON;` so User Backend (`:4000`) and Independent Admin Backend (`:4001`) can operate concurrently against the same SQLite business database without `SQLITE_BUSY` failures during concurrent sync writes and governance reads.
  - Provided three npm scripts in `backend/package.json`: `start:user`, `start:admin`, and `start:all`.

### Decision 4 — Android Network Security Config Split (`LOW-SEC-01`)
- **Files:** `android/app/src/main/res/xml/network_security_config.xml`, `android/app/src/debug/res/xml/network_security_config.xml`
- **Mechanism:**
  - Hardened the main/release config to pure HTTPS-only (`<base-config cleartextTrafficPermitted="false" />`) with zero cleartext domain exceptions.
  - Isolated loopback development domains (`10.0.2.2`, `localhost`, `127.0.0.1`) to Android's `src/debug/` source set so release builds automatically exclude cleartext rules.

### Decision 5 — Expiration Tracker & FEFO Urgency UX
- **Files:** `lib/viewmodels/inventory_viewmodel.dart`, `lib/features/inventory/inventory_view.dart`, `lib/features/dashboard/dashboard_view.dart`, `web_admin/src/pages/DashboardPage.tsx`, `web_admin/src/api/client.ts`
- **Mechanism:**
  - Added `InventoryFilterMode.expiringSoon` (`Expiring / QA (<count>)` filter pill) and `mostUrgentAlertBatch(productId)` prioritizing `Expired > Quarantined > Soonest Expiry`.
  - Fixed Dashboard & Web Admin expiry cards so already-expired lots display clear danger-red `Expired (Xd overdue)` / `EXPIRED (Xd overdue)` status rather than ambiguous warning copy.
  - Clicking any Dashboard batch alert on Flutter automatically activates `InventoryFilterMode.expiringSoon` and switches to the Inventory tab.
  - Updated Web Admin default API base URL to `http://localhost:4001/api/v1` (Independent Admin Backend).
