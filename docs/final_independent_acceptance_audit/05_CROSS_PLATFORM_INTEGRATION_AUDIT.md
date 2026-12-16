# 05 — Cross-Platform Integration Acceptance Audit

- **Scope:** End-to-End integration across Node.js/Fastify + SQLite Backend, React Web Admin (`SmartInventoryApiClient`), and Flutter Mobile (`AuthWorkspaceViewModel`, `LocalFileInventoryRepository`, `HttpRestApiService`, `OfflineSyncEngine`).
- **Execution Environment:** Isolated local Fastify server bound to `127.0.0.1:4199` backed by a disposable SQLite file in `%TEMP%\smart_inv_audit_e2e\e2e.db` (cleaned up immediately after testing; zero project/production data touched).
- **Test Harnesses Executed:**
  1. Existing Flutter live test: `LIVE_E2E_URL=http://127.0.0.1:4199/api/v1 flutter test test/live_backend_e2e_test.dart` -> **1/1 PASS**
  2. Independent Web Admin + Backend + SQLite E2E (`audit_cross_platform_e2e.mjs`) -> **15 PASS, 3 FAIL (18 checks)**
  3. Independent Flutter Live ViewModel + Cold Restart + Sync Contract Proof (`audit_flutter_live_verify_test.dart`) -> **3/3 defect-confirmation tests PASS**

---

## Scenario A — Shared Data Across Web Admin, Backend SQLite & Mobile

| Step | Action & Verification | Result | Evidence |
| :---: | :--- | :---: | :--- |
| A.1 | Web Admin `SmartInventoryApiClient` authenticates as `OWNER` | **PASS** | `user=usr_owner`, `workspaces=ws_legacy,ws_apex` |
| A.2 | Web Admin creates test product `AUDIT-XPLAT-*` via `POST /api/v1/products` | **PASS** | SQLite `products` row verified (`id=prod_097450ebf848`, `workspace_id=ws_apex`) |
| A.3 | Mobile `GET /api/v1/sync/pull` retrieves Web-created product | **PASS** | Product present in `/sync/pull` payload (`found=true`) |
| A.4 | **Real Flutter UI Login Path (`AuthWorkspaceViewModel.signIn`)** | **FAIL (`FAUD-CRIT-03`)** | `signIn=true`, `sessionUserId=usr_owner`, `serverWorkspacesCount=2`, **`availableWorkspacesCount=0`** — real Flutter users are locked out before they can ever reach the product list! |
| A.5 | Mobile `STOCK_IN` (+7 units) dispatched via `POST /api/v1/sync/mutations` (with `Idempotency-Key` + SHA-256 `X-Payload-Hash`) | **PASS** | HTTP `200`; SQLite `inventory_balances.on_hand_quantity_scaled = 7000000` at `loc_cold_a` |
| A.6 | Web Admin refreshes `GET /api/v1/inventory/balances` | **PASS** | Exact balance `7000000` returned to Web Admin |

**Scenario A Verdict:** **FAILED ON REAL FLUTTER LOGIN PATH** (`FAUD-CRIT-03`); underlying REST + SQLite data sharing works only when bypassing `AuthWorkspaceViewModel`.

---

## Scenario B — Offline Persistence, Restart Survival & Reconnect Sync

Executed via `audit_flutter_live_verify_test.dart` (`AUDIT-FLUTTER-2`) against live backend:

| Step | Action & Verification | Result | Evidence |
| :---: | :--- | :---: | :--- |
| B.1 | Authenticate, pull snapshot (`beforeBal=0` for `prod_2228d4d8895f` at `loc_cold_a`), disconnect (`conn.setOnline(false)`) | **PASS** | Offline state active |
| B.2 | Perform permitted offline `STOCK_IN` (+3 units) on Flutter | **PASS** | Local memory balance = `3000000`; `queueBeforeRestart = 1`; JSON file written (`19,058 bytes`) |
| B.3 | Simulate cold app restart (instantiate fresh `LocalFileInventoryRepository` reading same JSON file while still offline) | **PARTIAL FAIL (`FAUD-HIGH-01`)** | **Pending sync queue survived** (`queueAfterRestart = 1`, `status = pending`), **BUT local offline balance reverted to `0`** (`balAfterRestartOffline = 0` vs expected `3000000`) because `_flushToDisk()` does not persist domain entities! Furthermore, production `main.dart` writes this file into evictable `Directory.systemTemp`. |
| B.4 | Restore connectivity, run `engine2.runSyncCycle()` & `pullWorkspaceFromServer('ws_apex')` | **PASS** | `ack=1`, `failed=0`; server SQLite updated; post-pull balance recovered to `3000000` |
| B.5 | Default fresh install first sync (without manually clearing `DemoSeedData`'s `op_seed_01`) | **FAIL (`FAUD-CRIT-04`)** | `AUDIT-FLUTTER-3A`: `op_seed_01` immediately enters terminal `FAILED` (`422 PAYLOAD_HASH_MISMATCH`) |
| B.6 | Non-movement offline mutation sync (`MEMBER_INVITE`, `WORKSPACE_STATUS`, `PACKAGING_CREATE`, `BATCH_CREATE`, etc.) | **FAIL (`FAUD-CRIT-04`)** | `AUDIT-FLUTTER-3B`: `MEMBER_INVITE` enters terminal `FAILED` (`400 UNSUPPORTED_OPERATION`) |

**Scenario B Verdict:** **FAILED** due to offline entity state loss on restart (`FAUD-HIGH-01`), volatile `systemTemp` storage, corrupted `op_seed_01`, and 12 broken/missing sync mutations (`FAUD-CRIT-04`).

---

## Scenario C — RBAC & Separation of Duties

| Check | Expected | Actual | Status |
| :--- | :--- | :--- | :---: |
| `STAFF` attempts workspace archive (`PATCH /workspaces/ws_apex/status`) | `403` | `403` | **PASS** |
| `STAFF` attempts custom role creation (`POST /workspaces/ws_apex/custom-roles`) | `403` | `403` | **PASS** |
| `STAFF` attempts self-approval of own disposal request | `403` | `403` (via missing `disposal:approve` perm; note no explicit `creator != approver` guard if custom role grants it) | **PASS (with gap `FAUD-MED-01`)** |
| **`ADMIN` attempts custom role creation (CONFIRMED `OPEN-WS-07`: OWNER-only)** | **`403`** | **`201 Created` (Backend), button visible in Web Admin & Flutter** | **FAIL (`FAUD-HIGH-02`)** |
| **`ADMIN` attempts workspace archive (CONFIRMED `RBAC-01`: OWNER-only)** | **`403`** | **`200 OK` (Backend), button visible in Web Admin** (Flutter blocks correctly) | **FAIL (`FAUD-HIGH-02`)** |
| **Web Admin UI matches `RBAC-03` (Staff read-only Web Admin subset)** | Write controls hidden/disabled for `STAFF` | `InventoryOperationsPage` exposes Reserve, Transfer, Movement, Ship, Receive, Release to `STAFF` | **FAIL (`FAUD-HIGH-05`)** |

**Scenario C Verdict:** **FAILED** (`FAUD-HIGH-02`, `FAUD-HIGH-05`, `FAUD-MED-01`).

---

## Scenario D — Disposal & Reversal

| Step | Verification | Result | Evidence |
| :---: | :--- | :---: | :--- |
| D.1 | `STAFF` submits disposal (`-2` units) -> enters `PENDING_APPROVAL` | **PASS** | SQLite `status='PENDING_APPROVAL'`, `quantity_delta_scaled=-2000000` |
| D.2 | Stock balance NOT deducted before approval | **PASS** | `balBefore=7000000`, `balAfterReq=7000000` |
| D.3 | `STAFF` cannot approve own disposal | **PASS** | HTTP `403` |
| D.4 | `OWNER` approves disposal -> balance deducted + audit recorded | **PASS** | `balAfterApprove=5000000`; `audit_logs` has `DISPOSAL_APPROVED` |
| D.5 | `OWNER` executes `D07` reversal (`POST /api/v1/inventory/reversals`) | **PASS** | Compensating `REVERSAL` row (`tx_4be7a9dabd1d`, `+2000000`) created; original `DISPOSAL` row untouched (`POSTED`, `-2000000`); balance restored to `7000000` |

**Scenario D Verdict:** **PASS on Backend + Web Admin** (note: Flutter lacks a disposal rejection flow, and Web Admin lacks a partial-reversal quantity input UI).

---

## Scenario E — Transfer Lifecycle

| Step | Verification | Result | Evidence |
| :---: | :--- | :---: | :--- |
| E.1 | Create transfer (`4` units, `loc_cold_a` -> `loc_ambient_b`) + ship `4` | **PASS** | Source deducted `7000000 -> 3000000` |
| E.2 | Partial receipt (`2` units) tracks remaining in-transit quantity | **PASS** | `status='PARTIALLY_RECEIVED'`, `shipped=4000000`, `received=2000000`, `inTransit=2000000` |
| E.3 | Second receipt (`1` received + `1` variance) + `approve-variance` | **PASS** | `status='COMPLETED'`, `src=3000000`, `dst=3000000` (`4 - 3 = 1` variance conserved) |
| E.4 | **`D20`/`OPEN-TR-07` writes compensating `TRANSFER_VARIANCE` row in `stock_transactions`** | **FAIL (`FAUD-HIGH-03`)** | SQLite query returned **`TRANSFER_VARIANCE ledger rows = 0`**! `transferService.js:234-277` updates `stock_transfers` and `audit_logs` but never inserts a `TRANSFER_VARIANCE` ledger row. |

**Scenario E Verdict:** **FAILED** on `D20`/`OPEN-TR-07` ledger auditability (`FAUD-HIGH-03`).

---

## Scenario F — Workspace Isolation & Archive (`D08`)

| Step | Verification | Result | Evidence |
| :---: | :--- | :---: | :--- |
| F.1 | Non-member (`STAFF`) accesses `ws_legacy` via `GET /api/v1/products` | **PASS** | HTTP `403 Forbidden` |
| F.2 | Archived workspace (`ws_legacy`) rejects write (`POST /api/v1/categories`) | **PASS** | HTTP `423 Locked` |
| F.3 | **Mismatched `:workspaceId` path param (`ws_legacy`) vs `X-Workspace-Id` header (`ws_apex`)** | **FAIL (`FAUD-CRIT-02`)** | `STAFF` called `GET /api/v1/workspaces/ws_legacy/members` with `X-Workspace-Id: ws_apex` -> returned **HTTP `200`** with `ws_apex` members instead of `400`/`403`! |
| F.4 | **Cross-workspace foreign-key references (`CM-01` / `OPEN-WS-04`)** | **FAIL (`FAUD-CRIT-02`)** | `POST /sync/mutations` (`PRODUCT_CREATE`) accepted `ws_legacy`'s `cat_leg` in `ws_apex` (`200`); `PATCH .../members/:id` accepted `ws_apex`'s `crole_qa_auditor` in another workspace (`200`). |
| F.5 | **Consistent `D08` UI enforcement across Mobile, Web & API** | **FAIL (`FAUD-HIGH-05`)** | Backend (`423`) and Flutter (`readOnly`) lock archived workspaces, but Web Admin `InventoryOperationsPage` and `AdminGovernancePage` leave write buttons active! |

**Scenario F Verdict:** **FAILED** (`FAUD-CRIT-02`, `FAUD-HIGH-05`).
