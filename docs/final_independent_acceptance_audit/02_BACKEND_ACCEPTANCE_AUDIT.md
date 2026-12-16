# 02 — Backend Independent Acceptance Audit

- **Subsystem:** Node.js + Fastify + `node:sqlite` Backend (`backend/`)
- **Runtime Verified:** Node.js `v26.13.0`, Fastify `5.x`, built-in `node:sqlite` (`DatabaseSync`)
- **Files Inspected:** All 19 source files in `backend/src/` and both test files in `backend/test/` (`api.test.js`, `domain_edge_cases.test.js`)
- **Automated Repo Suite:** `npm.cmd test` -> **7/7 PASS** (`exitCode = 0`, `1.55s`)
- **Independent Live HTTP + SQLite Audit:** Executed `audit_backend_live.mjs` against an isolated temp SQLite database -> **13 PASS, 8 FAIL (21 checks)**

---

## 1. Architecture & Route Registration Inventory

Direct Fastify route inspection via `app.printRoutes()` and source grep across `backend/src/routes/*.js` confirms exactly **49** registered non-HEAD/OPTIONS routes (contrary to the 50 claimed in `docs/project_execution/02_BACKEND_IMPLEMENTATION_REPORT.md`):

| Route Module | Count | Endpoints |
| :--- | :---: | :--- |
| `app.js` | 1 | `GET /api/v1/health` |
| `authRoutes.js` | 4 | `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`, `GET /auth/me` |
| `workspaceRoutes.js` | 11 | `GET/POST /workspaces`, `PATCH /workspaces/:workspaceId/status`, `GET/POST /workspaces/:workspaceId/members`, `PATCH /workspaces/:workspaceId/members/:memberId`, `GET/POST /workspaces/:workspaceId/custom-roles`, `GET /audit-logs`, `GET /notifications`, `POST /notifications/:notificationId/read` |
| `catalogRoutes.js` | 15 | `GET /units`, `POST /unit-conversions`, `GET/POST /warehouses`, `POST /locations`, `GET/POST /categories`, `PATCH /categories/:categoryId`, `GET/POST /products`, `PATCH /products/:productId`, `POST /products/:productId/packaging`, `GET/POST /batches`, `PATCH /batches/:batchId/quarantine` |
| `inventoryRoutes.js` | 13 | `GET /inventory/balances`, `GET /inventory/transactions`, `POST /inventory/movements`, `POST /inventory/disposals/:transactionId/decision`, `POST /inventory/reversals`, `GET/POST /inventory/reservations`, `POST /inventory/reservations/:reservationId/release`, `GET/POST /transfers`, `POST /transfers/:transferId/ship`, `POST /transfers/:transferId/receive`, `POST /transfers/:transferId/approve-variance` |
| `reportRoutes.js` | 1 | `GET /reports/dashboard` |
| `syncRoutes.js` | 2 | `GET /sync/pull`, `POST /sync/mutations` |
| `uploadRoutes.js` | 2 | `POST /uploads/images`, `GET /uploads/:fileId` |
| **Total** | **49** | All prefixed with `/api/v1` |

---

## 2. Database & SQLite Integrity Verification

Verified directly against the live isolated SQLite file using `node:sqlite`:
- `PRAGMA journal_mode` = **`wal`** (PASS).
- `PRAGMA foreign_keys` = **`1`** (PASS).
- **Transaction Atomicity:** `withTransaction(db, fn)` in `backend/src/db/connection.js` wraps multi-step inventory, transfer, disposal, reversal, and sync operations in `BEGIN IMMEDIATE` / `COMMIT` / `ROLLBACK` (PASS).
- **Append-Only Ledger & Audit Triggers:** `trg_stock_tx_immutable_update`, `trg_stock_tx_immutable_delete`, `trg_audit_logs_no_update`, and `trg_audit_logs_no_delete` are installed in `backend/src/db/schema.js` and enforce SQLite-level immutability for `POSTED` transactions and `audit_logs` (PASS).
- **Unified Balance Partial Unique Indexes (Group A / OPEN-INV-05/06 Option A):** `idx_inv_bal_batched` and `idx_inv_bal_non_batched` correctly handle nullable `physical_batch_id` uniqueness in SQLite (PASS).
- **SQL Injection Resistance:** 100% of SQL statements in `backend/src/` use parameterized `?` placeholders; zero interpolated user input (PASS).

### Schema Drift vs. Revision 12A.6 & Prior Reports
- `backend/src/db/schema.js` defines `PACKAGING` as a `dimension` inside `units_of_measure` (contradicting Revision 12A.6 `D12` §3.2, which mandates separating global physical units from product-specific packaging configurations).
- `backend/src/db/schema.js` omits `transfer_items`, `transfer_shipments`, `transfer_receipts`, `stock_transaction_lines`, and `transaction_unit_snapshots` tables despite `02_BACKEND_IMPLEMENTATION_REPORT.md` and `03_DATABASE_IMPLEMENTATION_REPORT.md` asserting normalized alignment.

---

## 3. Controlled Integration Test Matrix (Actual HTTP + SQLite DB Verification)

| # | Test Scenario | HTTP Result | Direct SQLite Verification | Status |
| :---: | :--- | :---: | :--- | :---: |
| 1 | Health check & SQLite pragmas | `200 OK` | `journal_mode=wal`, `foreign_keys=1` | **PASS** |
| 2 | Auth login, JWT verify, refresh rotation, logout | `200 OK` | `refresh_tokens.revoked_at` set on rotate/logout | **PASS** |
| 3 | Product creation & retrieval + `If-Match` version check | `201` / `409` | `products` row created; stale `If-Match` rejected `409` | **PASS** |
| 4 | Stock movement + inventory balance + audit log | `201 Created` | `inventory_balances.on_hand_quantity_scaled` updated atomically + `audit_logs` inserted | **PASS** |
| 5 | Disposal request (`STAFF`) -> pending -> `OWNER` approval | `201` -> `200` | Balance unchanged while `PENDING_APPROVAL`; deducted on approval + `DISPOSAL_APPROVED` audit | **PASS** |
| 6 | D07 Reversal (partial/full) + immutability | `201 Created` | Original `stock_transactions` unchanged; compensating `REVERSAL` + `transaction_reversals` inserted | **PASS** |
| 7 | Transfer create -> ship -> partial receive -> variance approve | `201`/`200` | Balance conserved (`src -4`, `dst +3`, `variance 1`), status `COMPLETED` | **PASS (Partial)** |
| 8 | **D20 Transfer variance ledger entry** | `200 OK` | **`stock_transactions` count for `TRANSFER_VARIANCE` = `0`** | **FAIL (`FAUD-HIGH-03`)** |
| 9 | Archived workspace write rejection (`ws_legacy`) | `423 Locked` | Zero rows modified | **PASS** |
| 10 | Non-member cross-workspace access (`STAFF` -> `ws_legacy`) | `403 Forbidden` | Rejected cleanly | **PASS** |
| 11 | Sync idempotency replay (same key + same payload) | `200 OK` | Balance NOT double-incremented; cached response replayed | **PASS** |
| 12 | Sync idempotency payload hash mismatch | `422` | Rejected (note: docs claim `409`, actual is `422`) | **WARN (`FAUD-MED-04`)** |
| 13 | **Sync mutation with omitted `X-Payload-Hash` header** | **`200 OK`** | Accepted without required `D24` integrity header | **FAIL (`FAUD-MED-04`)** |
| 14 | **Cross-workspace `categoryId` in `/sync/mutations` `PRODUCT_CREATE`** | **`200 OK`** | `ws_apex` product persisted with `category_id = 'cat_leg'` (`ws_legacy`) | **FAIL (`FAUD-CRIT-02`)** |
| 15 | **Cross-workspace `customRoleId` in `PATCH .../members/:memberId`** | **`200 OK`** | Member in another workspace assigned `ws_apex`'s `crole_qa_auditor` (`OPEN-WS-04` breach) | **FAIL (`FAUD-CRIT-02`)** |
| 16 | **Header/path mismatch (`GET /workspaces/ws_legacy/members` + `X-Workspace-Id: ws_apex`)** | **`200 OK`** | Returned `ws_apex` members to `STAFF` instead of rejecting mismatch | **FAIL (`FAUD-CRIT-02`)** |
| 17 | **`ADMIN` creates Custom Role (`POST .../custom-roles`)** | **`201 Created`** | Row persisted in `custom_roles` (violates CONFIRMED `OPEN-WS-07`: `OWNER`-only) | **FAIL (`FAUD-HIGH-02`)** |
| 18 | **`ADMIN` archives Workspace (`PATCH .../status`)** | **`200 OK`** | Workspace switched to `ARCHIVED` (violates CONFIRMED `RBAC-01`: `OWNER`-only) | **FAIL (`FAUD-HIGH-02`)** |
| 19 | **Upward `ADJUSTMENT` on quarantined batch** | **`201 Created`** | Quarantined batch balance modified (`inventoryService.js:231` only blocks `STOCK_OUT`) | **FAIL (`FAUD-MED-02`)** |
| 20 | **Disable `batchTrackingEnabled` when `physical_batches` exist with 0 balance** | **`200 OK`** | `products.batch_tracking_enabled` flipped to `0` despite existing batches (`POLICY-GAP-INV-01`) | **FAIL (`FAUD-MED-03`)** |
| 21 | **Reservation create/release & sync `CATEGORY_CREATE`/`BATCH_QUARANTINE` audit logs** | `201`/`200` | `0` rows written to `audit_logs` for those actions | **FAIL (`FAUD-MED-05`)** |

---

## 4. Additional Verified Backend Defects

- **No Explicit Self-Approval Check in `approveOrRejectDisposal` (`backend/src/services/inventoryService.js:318-360`):** Relies solely on `disposal:approve` permission; if a custom role grants `disposal:approve` to a requester, self-approval is not blocked by `tx.created_by_user_id !== ctx.user.id` (`FAUD-MED-01`).
- **Unvalidated Custom Role Permission Strings (`backend/src/routes/workspaceRoutes.js:276-303`):** `POST /custom-roles` stores arbitrary strings in `permissions_json` with no allowlist validation (`FAUD-MED-06`).
- **`GET /api/v1/workspaces` Includes `DELETED` Workspaces (`backend/src/routes/workspaceRoutes.js:12-26`):** Unlike `GET /api/v1/auth/me` (which filters `w.status != 'DELETED'`), `/workspaces` returns deleted workspaces (`FAUD-LOW-01`).
- **`transferService.js:shipTransfer` Does Not Re-Check `batch.is_quarantined`:** If a batch is quarantined after transfer creation (`REQUESTED`) but before shipment, `shipTransfer` still ships quarantined stock (`FAUD-MED-02`).
- **`GET /api/v1/uploads/:fileId` Requires Auth + `X-Workspace-Id` Headers (`backend/src/routes/uploadRoutes.js:100-116`):** Standard browser `<img src="/api/v1/uploads/...">` tags cannot load uploaded product images without a signed URL or fetch-to-Blob wrapper (`FAUD-LOW-02`).
- **Sync Concurrency (`If-Match`) Unused in `syncRoutes.js`:** `/api/v1/sync/mutations` ignores the `If-Match` header completely (`FAUD-MED-04`).
- **Production Hardening Gaps (`FAUD-HIGH-04`):** Hardcoded fallback `jwtSecret` without `NODE_ENV=production` fail-fast (`env.js:21`), wildcard default `CORS_ORIGIN='*'` (`env.js:32`), unconditional demo user seeding even in production (`app.js:23`), and hardcoded default password for newly invited users (`workspaceRoutes.js:144`).

---

## 5. Backend Verdict

**FAILS ACCEPTANCE** until `FAUD-CRIT-02` (3 tenant isolation leaks), `FAUD-HIGH-02` (`RBAC-01` & `OPEN-WS-07`), `FAUD-HIGH-03` (`D20` variance ledger row), `FAUD-HIGH-04` (production security defaults), and `FAUD-MED-01`..`06` are remediated and re-verified.
