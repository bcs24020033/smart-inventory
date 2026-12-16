# 04 — Cross-Platform Backend Integration & Business Scenario Report

- **Date:** 2026-12-15
- **Phase:** Phase D — Functional & Integration Quality (8 End-to-End Business Scenarios)
- **Live Test Harness:** Isolated local Node.js/Fastify server (`http://127.0.0.1:4199/api/v1`) backed by a fresh temporary SQLite database (WAL + `foreign_keys=ON`), automatically cleaned up on exit so zero production or repository data was modified.

---

## 1. Live Business Scenario Execution Matrix (8/8 PASS)

| Scenario | Workflow Verified Live Against Fastify + SQLite | Verified Result |
| :---: | :--- | :---: |
| **Scenario 1 — Authentication** | `POST /auth/login` -> `POST /auth/refresh` (token rotation) -> `GET /auth/me` -> `GET /workspaces` (`ws_apex` ACTIVE, `ws_legacy` ARCHIVED) -> `GET /reports/dashboard` KPIs. | **LIVE INTEGRATION VERIFIED (PASS)** |
| **Scenario 2 — Inventory** | `POST /products` (6-decimal fractional) -> `POST /inventory/movements` (`STOCK_IN` +25.5) -> verify balance `25,500,000` -> `STOCK_OUT` -10.25 -> verify exact scaled balance `15,250,000` (`15.25 EA`). | **LIVE INTEGRATION VERIFIED (PASS)** |
| **Scenario 3 — Transfers (D19 / D20)** | `POST /transfers` (req 10) -> partial `ship` (6) -> partial `receive` (4) + variance (2) -> `approve-variance` -> direct SQLite query on `stock_transactions` confirmed `TRANSFER_VARIANCE` row exists and `SUM(quantity_delta_scaled) == 0`. | **LIVE INTEGRATION VERIFIED (PASS)** |
| **Scenario 4 — Reservations (D06)** | `POST /inventory/reservations` (qty 5) -> verified `reserved_quantity_scaled == 5,000,000` & `available_quantity_scaled == 4,250,000` -> over-allocation `STOCK_OUT` (6) rejected `409 INSUFFICIENT_AVAILABLE_STOCK` -> `POST /release` restored available balance to `9,250,000`. | **LIVE INTEGRATION VERIFIED (PASS)** |
| **Scenario 5 — Offline Operation (Real Flutter Client)** | Executed `test/live_backend_e2e_test.dart` against `http://127.0.0.1:4199/api/v1`: real `AuthWorkspaceViewModel.signIn()` -> server workspace hydration -> disconnect network -> offline `STOCK_IN` (+5) -> **cold restart brand-new `LocalFileInventoryRepository` from disk while offline** -> reconnect -> `/sync/mutations` ACK -> live SQLite balance check -> duplicate replay idempotency without double-crediting. | **LIVE INTEGRATION VERIFIED (PASS)** |
| **Scenario 6 — Multi-Workspace Isolation** | Verified `ws_apex` product absent from `ws_legacy`; write to ARCHIVED `ws_legacy` rejected `423 WORKSPACE_ARCHIVED`; mismatched `X-Workspace-Id` vs route param rejected `400 WORKSPACE_MISMATCH`; cross-workspace sync `PRODUCT_CREATE` with `cat_leg` rejected `404 CATEGORY_NOT_FOUND`. | **LIVE INTEGRATION VERIFIED (PASS)** |
| **Scenario 7 — RBAC Enforcement** | Tested `OWNER`, `ADMIN`, `MANAGER`, and `STAFF` tokens live: `STAFF` blocked (`403`) from catalog writes, audit logs, and disposal approval; `STAFF` disposal created `PENDING_APPROVAL` and approved by `MANAGER`; `ADMIN` blocked (`403`) from `RBAC-01` workspace archive & `OPEN-WS-07` custom roles; `OWNER` wildcard `*` rejected (`422`) while valid allowlist custom role succeeded (`201`). | **LIVE INTEGRATION VERIFIED (PASS)** |
| **Scenario 8 — Web Admin Flows** | Stale `If-Match: 999` product edit rejected (`409`); valid `If-Match: 1` succeeded (`200`); PNG image upload returned HMAC-signed URL (`200` signed / `401` unsigned); `PATCH /workspaces/ws_apex/members/:id` updated role to `MANAGER` + custom role in SQLite; promoted user still blocked (`403 SELF_APPROVAL_FORBIDDEN`) from self-approving own prior `PENDING_APPROVAL` disposal. | **LIVE INTEGRATION VERIFIED (PASS)** |

---

## 2. Mobile <-> Backend Sync Contract Verification

- **All 18 Mobile Operation Types:** Verified supported in `backend/src/routes/syncRoutes.js` (`STOCK_IN`, `STOCK_OUT`, `ADJUSTMENT`, `DISPOSAL_REQUEST`, `DISPOSAL_APPROVE`, `REVERSAL`, `RESERVATION_CREATE`, `RESERVATION_RELEASE`, `TRANSFER_CREATE`, `TRANSFER_SHIP`, `TRANSFER_RECEIVE`, `TRANSFER_VARIANCE_APPROVE`, `CATEGORY_CREATE`, `CATEGORY_UPDATE`, `PRODUCT_CREATE`, `PRODUCT_UPDATE`, `PACKAGING_CREATE`, `BATCH_CREATE`, `BATCH_QUARANTINE`, `WAREHOUSE_CREATE`, `LOCATION_CREATE`, `MEMBER_INVITE`, `MEMBER_ROLE_UPDATE`, `MEMBER_REVOKE`, `CUSTOM_ROLE_CREATE`, `WORKSPACE_STATUS`, `NOTIFICATION_READ`).
- **Headers Enforced (D24):** `Authorization`, `X-Workspace-Id`, `Idempotency-Key`, mandatory `X-Payload-Hash` (canonical SHA-256), optional `If-Match`. Zero `X-Fencing-Token` headers anywhere.
- **Data Integrity:** Zero orphaned temp databases left in `backend/`; all test transactions executed exclusively in OS temporary storage.
