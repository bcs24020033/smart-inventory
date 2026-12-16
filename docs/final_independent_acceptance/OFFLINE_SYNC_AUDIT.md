# Smart Inventory — Offline Sync Audit Report

**Audit Date/Time:** `2026-12-16 12:14–12:25 +08:00`  
**Git HEAD:** `74ed22bd697e4a723507c10784daeb5af4b47a3b` (`74ed22b`)  

---

## 1. Architecture Audited

Inspected across Mobile and Backend:
- **Mobile Offline Persistence:** `lib/data/local_file_inventory_repository.dart`
- **Mobile Sync Engine:** `lib/services/offline_sync_engine.dart`
- **Mobile Sync ViewModel & UI:** `lib/features/sync/sync_viewmodel.dart`, `lib/features/sync/sync_view.dart`
- **Mobile Connectivity Service:** `lib/services/connectivity_service_impl.dart`, `lib/main.dart`
- **Backend Sync Endpoints:** `backend/src/routes/inventoryRoutes.js` (`GET /api/v1/sync/pull`, `POST /api/v1/sync/push`)

---

## 2. Independently Verified Offline & Sync Capabilities

| Capability | Status | Evidence |
| --- | --- | --- |
| **Offline Queueing of Stock Operations** | **PASS** | Transactions created while offline are persisted to local outbox with unique `client_tx_id` and applied optimistically to local stock balances. Verified in Flutter tests and E2E Scenario 5. |
| **Cold Restart Persistence of Outbox & Balances** | **PASS** | E2E Scenario 5 (`phase2_scenarios_e2e.mjs` + `live_e2e_offline_restart_test.dart`) independently passed: queued offline mutations survive full process termination/restart and push cleanly once connectivity is restored. |
| **Idempotent Push (`client_tx_id`)** | **PASS** | Re-submitting an already-committed `client_tx_id` to `POST /api/v1/sync/push` returns idempotent confirmation without double-applying balance deltas. Verified in Backend tests and E2E Scenario 6. |
| **Conflict Detection & Handling (`INSUFFICIENT_STOCK`)** | **PASS** | Out-of-date offline `STOCK_OUT` exceeding live server balance is rejected with structured `CONFLICT` / `INSUFFICIENT_STOCK` response, surfaced in Mobile Sync Queue with Retry / Discard actions. Verified in Flutter tests and E2E Scenario 7. |
| **Guest Mode Sync Behavior** | **PASS** | Guest sessions pull read-only `Demo Logistics Sandbox` snapshot (`GET /api/v1/sync/pull` returned `200` in `2.32ms` on Android 17 emulator) and block local write/push actions on both client and server (`403 GUEST_READ_ONLY`). |
| **Exponential Backoff & Sync Diagnostics** | **PARTIAL (`DEF-02`)** | `OfflineSyncEngine` implements exponential retry backoff (`_diagnostics` tracking `attemptCount`, `lastErrorMessage`, `lastStatusCode`, `nextRetryAt`) in-session, **but** diagnostics are kept only in RAM and reset on app restart. |
| **Automatic Reconnect Sync Trigger** | **PARTIAL (`DEF-02`)** | `OfflineSyncEngine` subscribes to `ConnectivityService.onConnectivityChanged` and triggers sync when state flips to online, **but** `ConnectivityServiceImpl` has no continuous Android `ConnectivityManager.NetworkCallback` bridge — transitions only occur when `setOnline()` is called manually (e.g., offline toggle or `Check Network` probe). |

---

## 3. Detailed Technical Finding (`DEF-02` — MEDIUM)

### Finding A: No Continuous OS Network State Listener
- **Locations:** `lib/main.dart`, `lib/services/connectivity_service_impl.dart`, `lib/services/offline_sync_engine.dart:71`
- **Observation:** While `OfflineSyncEngine` listens to `connectivityService.onConnectivityChanged`, the active `ConnectivityServiceImpl` does not register a platform `NetworkCallback` / `connectivity_plus` stream to detect real Android Wi-Fi/cellular drops and recoveries automatically in the background.
- **Impact:** In real-world warehouse usage, walking back into Wi-Fi coverage will **not** automatically flush the outbox until the user taps **Sync Now** or **Check Network** (or toggles connectivity state).

### Finding B: Volatile Retry & Backoff Diagnostics
- **Location:** `lib/services/offline_sync_engine.dart:237-246`
- **Observation:** `_diagnostics` (`attemptCount`, `lastErrorMessage`, `lastStatusCode`, `nextRetryAt`) is stored in an in-memory map rather than persisted inside `LocalFileInventoryRepository`.
- **Impact:** Restarting the mobile app clears error history and backoff timers for failed/conflicted outbox items (note: the queued outbox payloads themselves ARE preserved safely on disk).

### Recommended Post-Audit Remediation
1. Wire a real platform connectivity observer (e.g., `connectivity_plus` or Android `MethodChannel`/`EventChannel` wrapping `ConnectivityManager.NetworkCallback`) combined with a lightweight `/health` reachability check into `ConnectivityServiceImpl`.
2. Persist retry metadata (`attemptCount`, `lastError`, `lastStatusCode`, `nextRetryAt`) alongside outbox records in local storage (and include those columns in the future Gate 4 Drift schema).

---

## 4. Physical Network Transition Note

Real-device airplane-mode, Wi-Fi-to-LTE handoff, and process-kill recovery on physical Android hardware remain **`NOT VERIFIED`** due to the absence of a connected physical Android device during this audit.
