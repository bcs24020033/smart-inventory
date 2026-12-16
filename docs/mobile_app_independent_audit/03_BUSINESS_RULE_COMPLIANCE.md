# Smart Inventory — Mobile App Independent Implementation Audit
## 03. Business Rule, RBAC & Revision 12A.6 Compliance Matrix

This audit cross-checks the actual Flutter implementation against every authoritative rule in Revision 12A.6 (`12a6_a`–`12a6_g`) and the Independent Review Suite (`12a6_r1`–`12a6_r7`): **`D01`–`D30`**, **`RBAC-01`–`03`**, **`CM-01`–`08`**, approved structural triad **`A + B + A`**, and unresolved Tier-2 **`OPEN-*`** governance boundaries.

---

## 1. Approved Structural Triad (`A + B + A`) Compliance

| Approved Decision | Required Architecture | Actual Implementation Status | Evidence & Discrepancies |
| :--- | :--- | :---: | :--- |
| **Group A (`OPEN-INV-05`/`06` Option A)** — Unified `InventoryBalance` | Single `InventoryBalance` with `product_id NOT NULL`, nullable `physical_batch_id`; batch-tracked requires batch, non-batched forbids batch | **PARTIAL PASS** | Enforced in `in_memory_inventory_repository.dart:111-150` & `domain_entities.dart`. **Gap:** `_adjustBalance` (`lines 152-203`) ignores `reservedQuantityScaled` (`AUD-HIGH-02`) and skips workspace ownership validation on `locationId` (`AUD-HIGH-05`). |
| **Group B (`OPEN-UOM-06` Option B)** — `ProductPackagingConfiguration` | Dedicated `ProductPackagingConfiguration -> ProductUnitConfiguration`; `D11` versioned append-only; immutable `TransactionUnitSnapshot` | **PARTIAL PASS** | Enforced in `addPackagingConfiguration` (`lines 651-705`) & `TransactionUnitSnapshotItem`. **Gap:** No physical `UnitConversion` creation UI (`AUD-HIGH-08`); no lock preventing base-UOM rotation after stock exists (`REVIEW-FINDING-UOM-01`). |
| **Group C (`OPEN-WS-03` Option A)** — Single-Role `WorkspaceMembership` | Direct single `role` per active membership; soft-revoked history retained (`D02`) | **PASS (In-Memory)** | Enforced in `inviteMember`, `updateMemberRole`, `revokeMember` (`lines 325-497`). **Gap:** Production UI exposes unguarded QA Role Simulator overriding effective role (`AUD-CRIT-03`). |

---

## 2. Decisions `D01`–`D30` Compliance Audit

| Rule | Authoritative Requirement | Verdict | Forensic Code Evidence |
| :-: | :--- | :---: | :--- |
| **`D01`** | Multi-Workspace isolation & active workspace selection | **PARTIAL** | Workspace selector & `activeWorkspaceId` in `AuthSession` work. **Gap:** `createProduct` (`categoryId`), `postStockMovement` (`locationId`), and `createTransfer` (`source/destLocationId`) never validate that referenced IDs belong to `workspaceId` (`AUD-HIGH-05`). |
| **`D02`** | Independent `AuditLog` retained across Workspace archive/delete; `OWNER`/`ADMIN` read | **PARTIAL** | Retained in-memory across archive & soft-revoke; `AuthWorkspaceViewModel.auditLogs` checks `auditLogRead`. **Gaps:** `getAuditLogs` in repo has no RBAC check; catalog & transfer creates/ships/receives write **zero** `AuditLogEntry` records (`AUD-MED-02`); wiped on restart (`AUD-HIGH-01`). |
| **`D03`** | Independent `Notification` with per-user read state | **FAIL / PARTIAL** | `NotificationRecord` stores a single boolean `isReadByCurrentUser` rather than per-user read receipts (`AUD-MED-04`). |
| **`D04`** | Flexible custom roles alongside built-ins | **NOT IMPLEMENTED** | Only 4 built-in roles exist (`WorkspaceRole`); zero Custom Role / Permissions Matrix UI or repository methods (`AUD-HIGH-08`). |
| **`D05`** | Quarantine as `PhysicalBatch.status` (not separate entity); blocks standard fulfillment/transfer | **PASS (In-Memory)** | `PhysicalBatchStatus` (`lifecycle_models.dart:54-65`); `_validateBatchPolicy` blocks quarantined batches for `stockOut` & transfers (`lines 136-143`). Note: allows `stockIn`/`adjustment`/`disposal` on quarantined batches; expiry blocking remains Tier-2 `OPEN-INV-11`. |
| **`D06`** | Short-lived inventory reservation lease (`5` minutes default) | **FAIL** | `InventoryReservationConstants` (`lifecycle_models.dart:68-82`) and `reservedQuantityScaled` exist, **but** zero reservation create/expire/release workflow exists AND `_adjustBalance` (`line 168`) ignores `reservedQuantityScaled`, letting outbound stock spend reserved units (`AUD-HIGH-02`, `AUD-HIGH-08`). |
| **`D07`** | Append-only partial/full linked reversals; cumulative `<=` original | **FAIL / PARTIAL** | `LedgerConservationValidator.validateReversal` enforces cumulative cap cleanly. **Critical Gaps:** `postReversal` (`lines 978-1070`) checks **zero RBAC**, allows **chained reversal-of-reversal**, and reversing a `transferOut`/`transferIn` corrupts `StockTransferRecord` (`AUD-HIGH-03`). |
| **`D08`** | Three Independent Lifecycle Axes (`ACTIVE`/`ARCHIVED`/`DELETED`, Audit, Local); `ARCHIVED` read-only; `DELETED` terminal | **PARTIAL / BUG** | `WorkspaceOperationalState` & `AuditRetentionState` & `LocalDeviceLifecycleState` cleanly modeled. **Bug:** `updateWorkspaceOperationalState` (`lines 500-539`) permits transitioning `DELETED -> ACTIVE` and fails to enqueue a sync operation (`AUD-HIGH-06`). |
| **`D09`** | Two-step / multi-event transfers with in-transit tracking | **PASS (With Bug)** | `transferOut` → `inTransitQuantityScaled` → `transferIn` modeled cleanly, except partial-shipment completion bug (`AUD-HIGH-04`). |
| **`D10`** | Global physical `UnitOfMeasure` reference catalogue | **PASS** | `getGlobalUnits()` (`EA`, `KG`, `G`, `L`, `ML`) decoupled from Workspaces (`CM-02`). |
| **`D11`** | Versioned packaging/conversions + immutable `TransactionUnitSnapshot` | **PASS (In-Memory)** | `addPackagingConfiguration` increments `version` & deactivates prior active row; every `StockTransactionRecord` embeds `TransactionUnitSnapshotItem`. |
| **`D12`** | Strict physical dimension compatibility (`COUNT`/`MASS`/`VOLUME`) | **PARTIAL / BUG** | `QuantityMath.convertExact` enforces dimension equality, **but** `postStockMovement` (`line 836`) and `OperationsViewModel.previewCanonicalScaled` (`line 67`) pass `product.unitConfig.dimension` as BOTH `sourceDimension` and `targetDimension`, bypassing the runtime guard (`AUD-MED-01`). |
| **`D13`** | Exact rational ratios (`numerator`/`denominator`), zero binary floats | **PASS** | `RationalRatio` in `quantity_math.dart` uses integer `numerator`/`denominator` (`> 0`) with GCD normalization. |
| **`D14`–`D16`** | Scaled-integer canonical storage (`1,000,000`), exact arithmetic, reject rounding/truncation | **PASS** | `QuantityMath` (`quantity_math.dart:1-240`) strictly validates exact divisibility (`remainder != 0` throws `InexactConversionException`) and integer overflow. |
| **`D17`** | Canonical base-unit storage for inventory & ledger | **PASS** | `InventoryBalanceItem.quantityScaled` & `StockTransactionRecord.canonicalQuantityDeltaScaled` store canonical base quantities. |
| **`D18`** | Four protected built-in roles (`OWNER`, `ADMIN`, `MANAGER`, `STAFF`) | **PARTIAL** | Built-in roles encoded in `WorkspaceRole`; custom roles unimplemented (`AUD-HIGH-08`); QA role simulator undermines role integrity (`AUD-CRIT-03`). |
| **`D19`** | Multi-event transfer conservation (`shipped >= received + resolvedVariance`) | **FAIL / PARTIAL** | `LedgerConservationValidator.computeTransferInTransitScaled` works, **but** `receiveTransfer` (`line 1282`) prematurely marks partially-shipped transfers `COMPLETED` (`AUD-HIGH-04`) and `postReversal` on `transferOut` breaks conservation (`AUD-HIGH-03`). |
| **`D20`** | Transfer variance recording & `MANAGER`+ approval adjustment | **PARTIAL** | `receiveTransfer` + `approveTransferVariance` enforce `MANAGER`+ via `RbacPolicy`, but hardcode `isMembershipActive: true` (`line 1319`, `AUD-HIGH-05`). |
| **`D21`** | Product-level fractional precision (`allow_fractional`, `max_decimal_places <= 6`) | **PARTIAL** | Enforced in `postStockMovement` & `createTransfer`, **but omitted** in `shipTransfer` and `receiveTransfer` (`AUD-HIGH-04`). |
| **`D22`** | Aggregate-scoped FIFO + Skip `SyncQueueScheduler` | **PASS (Core)** | `SyncQueueScheduler.selectNextDispatchable` strictly enforces per-aggregate FIFO while skipping blocked aggregates. |
| **`D23`** | Process-local `SingleWorkerSyncMutex` (no `WorkerLease` table) | **PASS** | `SingleWorkerSyncMutex` (`sync_queue_scheduler.dart:192-219`) serializes `OfflineSyncEngine` operations cleanly. |
| **`D24`** | REST headers (`Authorization`, `X-Workspace-Id`, `Idempotency-Key`, `X-Payload-Hash`, optional `If-Match`, **NO `X-Fencing-Token`**) | **FAIL** | Header structure in `RestMutationRequest.buildHeaders` is compliant (zero `X-Fencing-Token`), **but** `payloadHash` uses fake non-cryptographic `String.hashCode` on a summary string (`in_memory_inventory_repository.dart:1435`), and `sendMutation` sends fabricated metadata (`AUD-CRIT-04`). |
| **`D25`** | Startup stale `PROCESSING` recovery never resets `FAILED` | **PARTIAL (Core Only)** | `SyncQueueScheduler.recoverStaleProcessing` is accurate, **but** queue is purely in-memory so crashes wipe the queue before startup recovery can ever act on real data (`AUD-HIGH-01`). |
| **`D26`** | Embedded server ACK cleanup (no `ClientAcknowledgementRecord`) | **PASS (Core)** | `EmbeddedSyncAck` & `SyncCleanupPolicy.canDeleteSyncQueueItem` implemented accurately. |
| **`D27`** | HTTP status disposition (`429/5xx` retry backoff, `400/403/422` fail, `423` pause, `410` stop, `409` conflict) | **FAIL** | `OfflineSyncEngine` records `nextRetryAt` but **never enforces backoff delay**; HTTP `401` is mapped to `terminalFailure` instead of token refresh (`AUD-CRIT-04`). |
| **`D28`** | Append-only ledger + derived reconciled balances | **PARTIAL** | Ledger is append-only once `POSTED` (`PENDING_APPROVAL -> POSTED` mutates in-place). Single-line `StockTransactionRecord` only (no multi-line header + lines, `AUD-HIGH-08`); no replay reconciliation routine. |
| **`D29`–`D30`** | Local device purge strictly blocked while unsynced items exist | **PARTIAL (Core Only)** | `SyncCleanupPolicy.canPurgeLocalWorkspace` is accurate, **but** no local SQLite database or purge orchestrator exists yet (`AUD-HIGH-01`, §7 Gate). |

---

## 3. `RBAC-01`–`03` & `CM-01`–`08` Verification

- **`RBAC-01` (OWNER-Exclusive Workspace Archive/Delete):** Enforced in `RbacPolicy` and `updateWorkspaceOperationalState`, **undermined** by production QA Role Simulator (`AUD-CRIT-03`).
- **`RBAC-02` (STAFF Disposal Request vs. MANAGER+ Approve/Execute):** Enforced in `postStockMovement` & `approveDisposalRequest`, **weakened** by hardcoded `isMembershipActive: true` (`lines 852, 925`) and QA Role Simulator (`AUD-CRIT-03`, `AUD-HIGH-05`).
- **`RBAC-03` (Server-Authoritative & Active Membership Check):** Repository fails to verify `getActiveMembership(workspaceId, actorUserId)` in `postStockMovement`, `approveDisposalRequest`, `approveTransferVariance`, and skips RBAC entirely in catalog/batch/transfer/reversal methods (`AUD-HIGH-03`, `AUD-HIGH-05`).
- **`CM-01`–`CM-08` Conservation:** No unauthorized `CM-09` invented; `CM-02` global `UnitOfMeasure` respected; `CM-01` workspace scoping has cross-workspace ID reference validation gaps on `locationId`/`categoryId` (`AUD-HIGH-05`).

---

## 4. Unresolved Tier-2 `OPEN-*` Items — Provisional Assumptions Audit (`AUD-INFO-02`)

Per `12a6_r5` & `12a6_r7`, `19` pre-DDL Tier-2 items + `POLICY-GAP-INV-01` remain **`OPEN — PENDING USER APPROVAL`**. The demo repository makes **provisional** assumptions for several of these (which MUST NOT be treated as formally approved until Gate 2 sign-off):
- **`OPEN-WS-08` (Sole-OWNER protection):** Hardcoded in `updateMemberRole` & `revokeMember` (`SOLE_OWNER_PROTECTED`).
- **`OPEN-INV-03` / `OPEN-INV-04`:** Enforces `(workspace_id, product_id, batch_number)` uniqueness and allows pre-movement `PhysicalBatch` creation.
- **`OPEN-INV-11`:** Hard-blocks negative stock (`nextQty < 0`), does not block expired batches, and omits `D06` reservation lease tracking.
- **`OPEN-LED-06`:** Mutates `PENDING_APPROVAL` disposal request in-place to `POSTED` (`disposalPosted`).
- **`OPEN-TR-01` / `OPEN-TR-02`:** Enforces `sourceLocationId != destinationLocationId`, skips `DRAFT` state (starts in `approved`), and has no transfer cancellation flow.
