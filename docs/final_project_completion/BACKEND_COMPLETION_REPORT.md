# Smart Inventory — Backend Completion Report

- **Date:** 2026-12-16
- **Stack:** Node.js + Fastify + Built-in SQLite (`node:sqlite`)
- **Schema Governance Compliance:** `backend/src/db/schema.js` preserved **byte-for-byte unchanged** (Gate 3 respected).

## 1. Completed Backend Capabilities

### Authentication & Account Lifecycle (`backend/src/routes/authRoutes.js`)
- `POST /api/v1/auth/register`: Validates Full Name (`>= 2` chars), Email format, Password (`>= 8` chars), and Confirm Password match; enforces case-insensitive uniqueness (`409 EMAIL_EXISTS`); hashes passwords via Node `crypto.scryptSync` with per-user salt; atomically provisions the user, a personal `ACTIVE` workspace, `OWNER` membership, starter warehouse (`WH-01`), starter location (`LOC-01`), starter category (`General Inventory`), audit entry, and welcome notification; returns `201` with access/refresh tokens and workspace list.
- `POST /api/v1/auth/guest`: Idempotently ensures isolated `ws_guest_demo` (`Demo Logistics Sandbox`) and `usr_guest_demo` exist via `ensureGuestDemoSeeded(db)` without auto-seeding non-guest accounts in production; issues `isGuest: true` JWT + refresh token restricted solely to `ws_guest_demo`.
- `POST /api/v1/auth/login`: Email/password authentication with scrypt verification, explicit block against direct password sign-in into `usr_guest_demo` (`401`), and token issuance.
- `POST /api/v1/auth/refresh` & `POST /api/v1/auth/logout`: Refresh token rotation with replay protection and `isGuest` claim preservation.
- `POST /api/v1/auth/change-password`: Self-service password rotation verifying current password, enforcing minimum length, revoking prior refresh tokens, and rejecting Guest requests (`403 GUEST_READ_ONLY`).
- `GET /api/v1/auth/me`: Returns authenticated user profile (including `isGuest`) and authorized workspaces.

### Server-Side RBAC & Guest Isolation (`backend/src/security/rbac.js`)
- `resolveWorkspaceContext()` enforces:
  - **Strict Tenant Isolation:** Guest tokens targeting any workspace other than `ws_guest_demo` are immediately rejected with `403 GUEST_WORKSPACE_ISOLATED`.
  - **Strict Read-Only Enforcement:** Guest tokens attempting any non-`GET`/`HEAD`/`OPTIONS` HTTP method or any permission outside `GUEST_READ_ONLY_PERMISSIONS` (including `audit:read`) are rejected with `403 GUEST_READ_ONLY`.
  - **Real Tenant Protection:** Non-guest users cannot access `ws_guest_demo` or any workspace where they lack an active membership (`403`).
- `assertNotGuest(user)` additionally blocks Guest workspace creation (`POST /api/v1/workspaces`) and password changes.

### Demo Sandbox Seeding (`backend/src/db/seed.js`)
- `ensureUnitsOfMeasureSeeded(db)` and `ensureGuestDemoSeeded(db)` idempotently populate `ws_guest_demo` with 2 warehouses, 3 storage locations, 2 categories, 3 sample products (including low-stock and fractional items), 3 batches (including expiring lot), 4 inventory balances, 2 posted ledger transactions, 1 active transfer, 2 notifications, and 1 audit record.
- Preserves the production startup invariant (`NODE_ENV=production` boots with `users = 0` until explicit registration or guest launch).

### Inventory, Sync, Reporting & Uploads
- Full catalog, warehouse/location, packaging version, fixed-point `10^6` exact inventory math, reservations, batch quarantine, dual-control disposals, immutable reversals, partial-ship transfers with `TRANSFER_VARIANCE` conservation (`sum = 0`), offline sync pull/mutations idempotency, filtered transaction/audit queries, CSV report export with formula-injection neutralization, and signed image uploads with magic-byte validation.

## 2. Verification Summary
- `npm test` (`node --test test/*.test.js`): **17/17 PASS** (`1.75s`).
- Live HTTP E2E suites: **13/13 PASS** (`9/9` Phase 2 scenarios + `4/4` Auth/Register/Guest HTTP scenarios).
