# 06 — Offline-First & Synchronization Engine Verification Report

**Key Components:**
- Flutter: `lib/core/domain/sync_queue_scheduler.dart`, `lib/core/security/sha256.dart`, `lib/services/offline_sync_engine.dart`, `lib/services/http_rest_api_service.dart`, `lib/services/server_snapshot_mapper.dart`, `lib/data/repositories/local_file_inventory_repository.dart`
- Backend: `backend/src/routes/syncRoutes.js`, `sync_idempotency_keys` table

**Status:** **VERIFIED END-TO-END (Unit + Integration + Live TCP/HTTP SQLite E2E PASS)**

---

## 1. Protocol Guarantees Verified (D22–D27)

| Rule | Specification | Verification Evidence |
|---|---|---|
| **D22 — Per-Aggregate FIFO Ordering** | Operations targeting the same `(workspaceId, aggregateType, aggregateId)` execute strictly in FIFO order; independent aggregates dispatch without blocking each other | `sync_and_api_test.dart` PASS |
| **D24 — Idempotency & Payload Hash** | Every mutation carries unique `Idempotency-Key` + lowercase hex FIPS 180-4 SHA-256 `X-Payload-Hash` of canonical sorted JSON; optional `If-Match`; no `X-Fencing-Token` in v1 | `remediation_and_integration_test.dart` (NIST SHA-256 vectors) + `live_backend_e2e_test.dart` PASS |
| **D25 — Crash-Safe Disk Queue & Recovery** | Mutations written atomically (`tmp -> rename`) to disk before returning; stuck `PROCESSING` operations reset cleanly on restart | `remediation_and_integration_test.dart` + `sync_and_api_test.dart` PASS |
| **D26 — Embedded Server ACK** | Server returns ACK embedded in mutation response (`EmbeddedSyncAck`) — no standalone `ClientAcknowledgementRecord` table | `live_backend_e2e_test.dart` PASS |
| **D27 — HTTP Error Disposition Matrix** | `401` triggers one refresh + retry; `409` marks `CONFLICT`; `422/403/400` marks `FAILED`; `423` pauses archived workspace; `429/503/5xx` retries with exponential backoff honoring `Retry-After`; manual retry clears backoff immediately | `sync_and_api_test.dart` + `live_backend_e2e_test.dart` PASS |

---

## 2. Live Cross-Platform E2E Scenario Executed (`test/live_backend_e2e_test.dart`)

Executed against a real Node.js + Fastify 5 + `node:sqlite` server listening on `http://127.0.0.1:4199/api/v1`:

1. Real JWT login (`owner@smartinventory.app` / `SmartInv2026!`) -> `200 OK` with access + refresh tokens.
2. Live inbound `/api/v1/sync/pull` -> hydrated local `LocalFileInventoryRepository` from central SQLite.
3. Simulated offline disconnect (`connectivity.setOnline(false)`) -> posted Stock In (+5 base units) -> verified queued as `PENDING` and persisted on disk.
4. Reconnected (`connectivity.setOnline(true)`) -> executed `OfflineSyncEngine.runSyncCycle()` -> `POST /api/v1/sync/mutations` -> `200 OK` with embedded ACK (`acknowledgedCount == 1`, `failedCount == 0`, `conflictCount == 0`).
5. Queried `GET /api/v1/inventory/balances` (Web Admin's endpoint) -> confirmed central SQLite `on_hand_quantity_scaled` increased by exact `+5,000,000` (`5 * 10^6`).
6. Replayed exact duplicate `POST /api/v1/sync/mutations` with identical `Idempotency-Key` + `X-Payload-Hash` -> received idempotent ACK and confirmed balance was **NOT** double-credited.
7. Queried `GET /api/v1/reports/dashboard` -> verified KPIs reflected updated stock.
8. Executed `POST /api/v1/auth/refresh` -> verified refresh token rotation.
9. Executed second `/api/v1/sync/pull` -> verified clean server-confirmed re-hydration.
10. Attempted write to archived workspace `ws_legacy` -> confirmed `423 Locked` (D08).

**Result:** `00:02 +1: All tests passed!` (`exitCode = 0`).
