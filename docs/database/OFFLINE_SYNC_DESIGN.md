# Smart Inventory — Offline-First & Cloud Synchronization Design

**Architecture:** Queue-Based Single-Worker FIFO Sync + Cursor-Based Incremental Pull  
**Key Implementations:**
- Mobile Engine: [offline_sync_engine.dart](file:///C:/Users/Ling/StudioProjects/smart_inventory/lib/services/offline_sync_engine.dart)
- Mobile Scheduler & Invariants: [sync_queue_scheduler.dart](file:///C:/Users/Ling/StudioProjects/smart_inventory/lib/core/domain/sync_queue_scheduler.dart)
- Mobile Drift Queue & Checkpoints: [smart_inventory_daos.dart](file:///C:/Users/Ling/StudioProjects/smart_inventory/lib/data/local/daos/smart_inventory_daos.dart), [drift_inventory_repository.dart](file:///C:/Users/Ling/StudioProjects/smart_inventory/lib/data/repositories/drift_inventory_repository.dart)
- Backend Sync API: [syncRoutes.js](file:///C:/Users/Ling/StudioProjects/smart_inventory/backend/src/routes/syncRoutes.js)
- Verification Suite: [cloud_offline_sync_database_test.dart](file:///C:/Users/Ling/StudioProjects/smart_inventory/test/cloud_offline_sync_database_test.dart)

---

## 1. End-to-End Synchronization Architecture

```mermaid
sequenceDiagram
    participant Dev1 as Device 1 (Drift SQLite #1)
    participant API as Fastify User Backend (:4000)
    participant DB as Cloud DB (PostgreSQL 17 / SQLite)
    participant Dev2 as Device 2 (Drift SQLite #2)

    Note over Dev1: Offline Period
    Dev1->>Dev1: Local ACID write (Drift tables + sync_queue_items PENDING)
    Note over Dev1: App Cold Restart (Queue survives on disk)
    Dev1->>Dev1: Startup recoverStaleOperationsOnStartup (PROCESSING -> PENDING)

    Note over Dev1: Network Reconnected
    Dev1->>API: POST /api/v1/sync/mutations (Idempotency-Key + If-Match)
    API->>DB: Verify idempotency_key + check version + apply ACID tx
    DB-->>API: Committed + EmbeddedSyncAck
    API-->>Dev1: 200 OK (EmbeddedSyncAck)
    Dev1->>Dev1: Mark ACKNOWLEDGED & prune durably

    Note over Dev2: Multi-Device Incremental Sync
    Dev2->>API: GET /api/v1/sync/pull?deviceId=dev2&since=<last_cursor>
    API->>DB: Query rows WHERE updated_at > since + upsert sync_cursors
    DB-->>API: Incremental Delta + new cursor
    API-->>Dev2: 200 OK (syncMode=INCREMENTAL, cursor=T2)
    Dev2->>Dev2: Non-clobbering upsert by ID into Drift + save sync_checkpoints(T2)
```

---

## 2. Outbound Push Sync Guarantees (D22–D27)

1. **Single-Worker Mutual Exclusion (D22):** `SingleWorkerSyncMutex` guarantees only one sync worker dispatches mutations at a time, eliminating race conditions on shared aggregates.
2. **Per-Aggregate Strict FIFO Ordering (D23):** `SyncQueueScheduler.selectNextDispatchable` dispatches at most one in-flight operation per `(workspaceId, aggregateType, aggregateId)` key, while allowing independent aggregates to progress cleanly.
3. **IETF `Idempotency-Key` + Canonical SHA-256 Hash Deduplication (D24):**
   - Every offline mutation generates a unique `idempotencyKey` and RFC 6234 SHA-256 `payloadHash`.
   - On network retry after an uncertain timeout, the backend returns the cached response (`replayed: true`) with **zero duplicate stock movements or ledger entries**.
   - Reusing an `Idempotency-Key` with a *different* payload hash is rejected with HTTP `409 IDEMPOTENCY_CONFLICT`.
4. **Crash & Mid-Sync Recovery (D25):**
   - Operations entering dispatch are persisted as `PROCESSING` with `processingStartedAt`.
   - On app startup after a crash/force-kill, `recoverStaleOperationsOnStartup()` (and `SyncQueueDao.recoverStaleProcessingItems`) resets stale `PROCESSING` rows older than `staleProcessingTimeout` (default 2 minutes) back to `PENDING`, while **never** auto-retrying `FAILED` or `QUARANTINED` operations.
5. **Backoff & Automatic Reconnection:**
   - HTTP `429` / `5xx` responses transition back to `PENDING` with persisted `nextRetryAt` (honoring `Retry-After` or exponential backoff).
   - Pure transport-loss backoff timers clear immediately upon offline-to-online transition (`_onNetworkReconnected`), triggering automatic push sync.
   - HTTP `401` triggers a single `IAuthService.refreshSession()` + transparent retry.
6. **Workspace Lifecycle Enforcement (D08, D27):**
   - HTTP `423` (`ARCHIVED` workspace) pauses sync for that workspace without dropping queued ops.
   - HTTP `410` (`DELETED` workspace) permanently stops sync for that workspace.

---

## 3. Inbound Pull Sync (Full & Incremental Cursor Sync)

- **Initial Hydration (`incremental: false`):** Calls `GET /api/v1/sync/pull?deviceId=<id>`. Server returns `syncMode: "FULL"`, complete workspace snapshot, and `cursor` (UTC ISO timestamp). Mobile replaces workspace state cleanly and stores `cursor` in Drift `sync_checkpoints`.
- **Incremental Delta Pull (`incremental: true`):** Reads `lastCursor` from Drift `sync_checkpoints`, calls `GET /api/v1/sync/pull?deviceId=<id>&since=<lastCursor>`.
  - Server returns `syncMode: "INCREMENTAL"` containing only records with `updated_at > since` (or `created_at > since` for append-only logs), persists the updated cursor in server-side `sync_cursors`, and returns the new `cursor`.
  - Mobile executes **non-clobbering upsert-by-ID** (`_upsertById`) in `applyServerPullSnapshot`, preserving all untouched local records while applying remote updates from other users/devices, then updates `sync_checkpoints`.

---

## 4. Explicit Conflict Detection & Resolution Strategy

Smart Inventory **prohibits silent last-write-wins overwrites** for versioned mutable entities (products, batches, warehouses, locations, transfers):

1. **Detection:** Every update carries `If-Match: <expectedVersion>`. If another user/device modified the entity first, the server rejects the stale write with **HTTP `409 VERSION_CONFLICT`** (including `serverVersion`).
2. **Quarantine & Persistence:** `OfflineSyncEngine` marks the local sync item `QUARANTINED` (blocking further mutations on that specific aggregate without blocking unrelated items) and persists full conflict telemetry into Drift's `sync_queue_items.conflict_server_payload_json` column.
3. **Explicit Resolution Options:**
   - **Strategy A — Keep Authoritative Server State (`resolveConflictUseServer`):** Pulls the authoritative server state into Drift and cancels the conflicting local mutation. Newer server data is preserved intact.
   - **Strategy B — Rebase & Retry with Latest Version (`resolveConflictRetryWithLatestVersion`):** Updates `expectedVersionOrEtag` to the server's current version, applies an explicit user-approved `mergedPayload`, rotates `idempotencyKey` (to prevent IETF payload-hash conflict), resets status to `PENDING`, and commits cleanly on the next sync cycle.
   - **Stock Movements:** Append-only ledger movements (`STOCK_IN`, `STOCK_OUT`, `ADJUSTMENT`, `DISPOSAL`) are additive delta operations rather than state overwrites, validated atomically server-side against current available balance (`quantity_scaled - reserved_quantity_scaled >= 0`).
