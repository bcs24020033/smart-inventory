# 02 — Backend Implementation Report

**Directory:** `C:\Users\Ling\StudioProjects\smart_inventory\backend`  
**Stack:** Node.js 24+/26 (built-in `node:sqlite`), Fastify 5.2, `@fastify/cors`, `@fastify/multipart`  
**Status:** **VERIFIED (7/7 Automated Test Suites PASS + Live Cross-Platform E2E PASS)**

---

## 1. Architecture & Module Inventory

| Module | Path | Responsibilities |
|---|---|---|
| App Bootstrap & Security Headers | `backend/src/app.js`, `src/server.js` | Fastify instance, CORS allowlist, multipart 5MB limit, `X-Content-Type-Options`/`X-Frame-Options`/`Referrer-Policy`, structured `DomainError` & SQLite constraint handler |
| Config & Policy Constants | `backend/src/config/env.js`, `src/config/policy.js` | Env loading, confirmed D01–D30 policy constants, explicit provisional Tier-2 governance marker |
| Database Layer | `backend/src/db/{connection,schema,seed}.js` | SQLite WAL + FK pragmas, transactional helper, full relational DDL, idempotent 4-user / 2-workspace seeding |
| Cryptography & Auth | `backend/src/security/{crypto,jwt,rbac}.js` | Per-user salted `scrypt` password hashing (`timingSafeEqual`), HMAC-SHA256 JWT access tokens, SHA-256 hashed rotating refresh tokens, fail-closed `resolveWorkspaceContext` RBAC guard |
| Domain Math & Guards | `backend/src/domain/quantityMath.js` | Exact `10^6` scaled integer arithmetic, rational UoM conversion, D21 fractional policy validation, D07 cumulative reversal guard |
| Core Business Services | `backend/src/services/{inventoryService,transferService,auditService}.js` | Unified batched/non-batched balances, D05 quarantine, D06 reservations + expiry sweep, RBAC-02 disposal approval, D07 reversals, D12–D13 transfers, immutable audit logs & per-user notifications |
| REST Route Modules (50 routes) | `backend/src/routes/{auth,workspace,catalog,inventory,sync,report,upload}Routes.js` | Full REST API v1 including `/sync/pull`, `/sync/mutations` (D24/D26/D27), `/reports/dashboard`, and magic-byte verified image uploads |

---

## 2. Domain Rule Enforcement Summary

- **D04 / D05:** Product `batch_tracking_enabled` locked once history exists; quarantined batches block `STOCK_OUT` (`422`) while allowing `DISPOSAL`.
- **D06:** Reservations deduct from `available_quantity_scaled = on_hand - reserved`; expired reservations auto-sweep before balance checks.
- **D07:** Reversals create immutable compensating `REVERSAL` rows; cumulative reversed quantity cannot exceed original quantity; chained reversal of a reversal is blocked (`409`).
- **D08:** Archived workspaces (`ws_legacy`) allow read access (`GET`) and reject all mutations with `423 Locked`.
- **D12–D13:** Transfers follow `DRAFT -> IN_TRANSIT -> COMPLETED / VARIANCE_REVIEW` with separate `transfer_shipments` and `transfer_receipts` records and variance approval.
- **D19–D21:** Exact `10^6` scaled integer quantities; rational conversions; product-level fractional & decimal place validation.
- **D24 / D26 / D27:** `POST /api/v1/sync/mutations` enforces `Idempotency-Key` + canonical SHA-256 `X-Payload-Hash` (`200` cached replay on match, `409 IDEMPOTENCY_CONFLICT` on hash mismatch) and returns embedded ACKs.
- **RBAC-01..03:** Workspace-scoped active membership required; Staff disposals enter `PENDING_APPROVAL` and cannot be self-approved (`403`); last active `OWNER` cannot be demoted/revoked.

---

## 3. Verification Results

- `cd backend && npm test` -> **7/7 test suites PASS (`exitCode = 0`)**:
  - Auth login, refresh rotation, logout, revoked token rejection
  - Workspace isolation, D08 archive `423` lock, RBAC-02 disposal approval & `403` self-approve block
  - Unified batched & non-batched balance policy + partial unique indexes
  - D06 reservations & expiry sweep, D07 partial/full reversals & over-reversal block
  - D12–D13 multi-stage transfers & variance approval
  - D24/D26/D27 offline sync mutation ACK, duplicate replay idempotency, hash mismatch `409`, `/sync/pull` hydration
  - Image upload magic-byte validation & safe serving
