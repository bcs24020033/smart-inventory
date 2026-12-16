# Smart Inventory — Technical Research
## 07. Offline-First & Synchronization Engine Architecture (`D22`–`D30`)

- **Date:** `2026-12-12`
- **Primary Standard:** IETF `draft-ietf-httpapi-idempotency-key-header-09` (Nov 2026) + Revision 12A.6 Decisions `D22`–`D30`

---

## 1. End-to-End Synchronization Contract

### Outbound Push (`POST /api/v1/sync/mutations`)
Every local offline mutation enqueues an immutable `SyncQueueItemSnapshot` containing:
- `operationId` (UUID / monotonic unique ID)
- `workspaceId`, `aggregateType`, `aggregateId`, `sequenceOrder`
- `httpMethod`, `endpointPath`, **`payloadJson`** (canonical sorted-key JSON string!)
- `idempotencyKey` (unique per logical operation, reused across retries)
- **`payloadHash`** = real **RFC 6234 SHA-256** hex digest of canonical `payloadJson` (`D24` — replaces broken `String.hashCode`)
- Optional `expectedVersionOrEtag` sent via `If-Match` (strictly **NO `X-Fencing-Token`** per `D24`)

### Server Three-State Idempotency Table (`sync_idempotency_keys`)
1. Look up `(workspace_id, idempotency_key)` inside `BEGIN IMMEDIATE` transaction:
   - **Already `COMPLETED` + matching `payload_hash`:** Replay stored `200` + `EmbeddedSyncAck` (`D26`) without re-applying domain mutation (100% duplicate-proof!).
   - **Already `COMPLETED` + DIFFERENT `payload_hash`:** Reject with **`422 IDEMPOTENCY_PAYLOAD_MISMATCH`** (`D24` / IETF Draft-09).
   - **New key:** Execute domain mutation atomically in the same DB transaction, insert `sync_idempotency_keys(status='COMPLETED', response_json=...)`, and return `200` with embedded `syncAck`.

### Inbound Pull (`GET /api/v1/sync/pull?workspaceId=...`)
Returns authoritative workspace snapshot (warehouses, locations, categories, products, packaging, conversions, batches, balances, reservations, transactions, reversals, transfers, memberships, custom roles, audit logs, notifications, server timestamp) so mobile clients converge cleanly after online sync and reflect changes made by React Web Admin users.

---

## 2. Client Sync Engine Corrections (`AUD-CRIT-04` & `AUD-MED-03`)

| Defect Fixed | Corrected Behavior |
| :--- | :--- |
| **Fabricated Stub Payload** | `SyncQueueItemSnapshot` stores real `payloadJson`, `httpMethod`, and `endpointPath`; `OfflineSyncEngine` sends exact JSON body. |
| **Fake `String.hashCode`** | Pure-Dart RFC 6234 `Sha256.hex(canonicalJson)` verified against NIST test vectors (`""`, `"abc"`). |
| **Unenforced `nextRetryAt` Backoff** | `OfflineSyncEngine.runSyncCycle()` skips any operation whose `diagnostic.nextRetryAt` is in the future (respecting server `Retry-After` + capped exponential backoff with jitter). |
| **HTTP `401` Treated as Terminal Failure** | `SyncHttpClassifier` classifies `401` as **`refreshAuthAndRetry`** (distinct from `400/403/422` terminal failure). Engine calls `IAuthService.refreshSession()` once and retries; if refresh fails, pauses sync and signals re-authentication instead of permanently marking ops `FAILED`. |
| **Connectivity Reconnect** | `OfflineSyncEngine` / `SyncViewModel` subscribes to `IConnectivityService.connectivityChanges` and automatically triggers `runSyncCycle()` on offline → online transition. |
| **URI Double `/v1/v1/` Bug** | `HttpRestApiService._resolveUri` cleanly joins base URL + relative path without duplicating `/v1/`, and fails fast with `401` when bearer token is null/empty. |
| **Crash Persistence (`D25`)** | `LocalFileInventoryRepository` atomically persists queue + operational cache to disk so stale `PROCESSING` recovery (`D25`) survives actual app restarts even prior to Drift F2.2. |
