# 07 — Requirements and Governance Compliance Audit

- **Authoritative Baselines Audited Against:**
  - Approved Decisions **D01–D30**
  - Confirmed RBAC Rules **RBAC-01–RBAC-03**
  - Cross-Module Rules **CM-01–CM-08**
  - Revision 12A.6 Governance Artifacts (`12a6_a`, `12a6_b`, `12a6_f`, `12a6_r7_final_f21_readiness_and_qa_report.md`, `f2_1_database_design_revision_6.artifact.md`)
  - F2.1 / F2.2 Formal Database Approval Gate

---

## 1. F2.1 / F2.2 Database Governance Gate Integrity

| Governance Requirement | Status | Independent Verification |
| :--- | :---: | :--- |
| `lib/services/database_service.dart` untouched | **PRESERVED** | Pre- and post-audit SHA-256 identical (`802D6E8A...66B1F`, 561 bytes stub). |
| `pubspec.yaml` untouched | **PRESERVED** | Pre- and post-audit SHA-256 identical (`2D1A4CD8...E070`, 3,794 bytes). |
| `android/settings.gradle.kts` untouched | **PRESERVED** | Pre- and post-audit SHA-256 identical (`C83DE861...F819`, 796 bytes). |
| Zero Drift tables or `.g.dart` generated | **PRESERVED** | `0` `.g.dart` and `0` `.drift` files in `lib/`. F2.2 has NOT started. |
| Historical Revision 12A–12A.6 docs untouched | **PRESERVED** | Zero modifications to any historical artifact. |

### Mandatory Architectural Distinction (Three Persistence Layers)
1. **Central Backend SQLite (`backend/src/db/schema.js`):** Operational server-side relational database (`node:sqlite`, WAL, FK=1, 20 tables). **Not equivalent** to Flutter's local Drift database and currently diverges from Revision 12A.6 normalized schema (`D12` §3.2 packaging separation, normalized transfer/line/snapshot tables).
2. **Flutter Local JSON Persistence (`LocalFileInventoryRepository`):** Temporary file-backed wrapper over `InMemoryInventoryRepository` writing ONLY `syncQueue` + `lastServerPull` to `Directory.systemTemp`. **Not equivalent** to Drift F2.2 and **does not** persist local domain entities across restarts (`FAUD-HIGH-01`).
3. **Planned Flutter Drift Layer (F2.2):** **BLOCKED** pending formal human sign-off on F2.1 Gate 1, Tier-2 Gate 2 (19 schema-affecting Tier-2 items + `POLICY-GAP-INV-01`), and separate explicit F2.2 implementation authorization.

---

## 2. Decision-by-Decision Compliance Matrix (D01–D30, RBAC-01–03, CM-01–08)

| ID | Rule Summary | Status | Evidence / Deviations |
| :--- | :--- | :---: | :--- |
| **D01** | Global `User` + Workspace-scoped `WorkspaceMembership` | **IMPLEMENTED (with ID bug)** | Backend models it correctly; Flutter `DemoSeedData` uses mismatched user IDs causing live login lockout (`FAUD-CRIT-03`). |
| **D02** | Soft-revoke memberships; independent append-only `AuditLog` | **PARTIAL** | Soft-revoke + SQLite `audit_logs` triggers work; missing audit logs for reservations & 2 sync ops (`FAUD-MED-05`). |
| **D03** | Per-user notification read tracking (`notification_reads`) | **IMPLEMENTED** | Backend `notification_reads` table + Flutter `readByUserIds` match; Flutter `markNotificationRead` does not sync (`FAUD-CRIT-04`). |
| **D04 / D18** | Built-in roles + Workspace-scoped Custom Roles | **NON-COMPLIANT** | Cross-workspace `customRoleId` leak (`FAUD-CRIT-02`); `ADMIN` allowed to create custom roles violating `OPEN-WS-07` (`FAUD-HIGH-02`); Flutter vs Backend permission string mismatch (`FAUD-MED-06`). |
| **D05** | Separate `Product` vs `PhysicalBatch` + quarantine | **PARTIAL** | Implemented, but backend allows upward `ADJUSTMENT` on quarantined batches & fails to re-check quarantine at transfer ship (`FAUD-MED-02`). |
| **D06** | Soft reservations with expiry & over-allocation protection | **IMPLEMENTED (audit gap)** | `reserved <= on_hand` CHECK + auto-expiry work; reservation create/release write 0 audit rows (`FAUD-MED-05`). |
| **D07** | Append-only ledger & compensating `REVERSAL` | **IMPLEMENTED** | SQLite triggers enforce immutability; partial & full reversals verified live. Web Admin lacks partial reversal quantity UI. |
| **D08** | 3-axis workspace lifecycle (`ACTIVE`/`ARCHIVED`/`DELETED`, HTTP `423`/`410`) | **PARTIAL** | Backend `423` + Flutter read-only work; Web Admin misses `ARCHIVED` gating on Operations/Admin (`FAUD-HIGH-05`); `GET /workspaces` leaks `DELETED` (`FAUD-LOW-01`). |
| **D09 / D19** | Multi-event transfer lifecycle (`REQUESTED`..`COMPLETED`) | **PARTIAL** | Backend uses single `stock_transfers` row (lacks normalized `transfer_items`/`shipments`/`receipts` tables per Revision 12A.6). |
| **D10 / D11** | Exact unit conversion & immutable `TransactionUnitSnapshot` | **PARTIAL** | Flutter creates `TransactionUnitSnapshot`; backend stores `unit_id`/`packaging_config_id` on `stock_transactions` without a dedicated snapshot table. |
| **D12 / D13 / D14** | Global physical UOMs (`COUNT`/`MASS`/`VOLUME`) separated from product-specific packaging; rational ratios | **SCHEMA DRIFT** | Backend `units_of_measure` includes `PACKAGING` dimension (violates Revision 12A.6 `D12` §3.2); rational conversion math works properly (`QuantityMath`). |
| **D15 / D16 / D17** | Unified `InventoryBalance` partial unique indexes (Group A); packaging versioning (Group B) | **IMPLEMENTED** | Partial unique indexes verified in `schema.js`; versioned packaging configs implemented in `catalogRoutes.js` (missing sync in Flutter). |
| **D20** | Transfer variance requires approval & writes compensating ledger entry | **NON-COMPLIANT** | `transferService.js:approveTransferVariance` writes **0** `TRANSFER_VARIANCE` ledger rows (`FAUD-HIGH-03`). |
| **D21** | Scaled integer quantities (`1,000,000` scale, up to 6 decimals) | **PARTIAL** | Backend & Dart `QuantityMath` support 6 decimals; Web Admin `formatScaled` truncates >3 decimals (`FAUD-MED-08`); Flutter product form hardcodes max 3 decimals (`catalog_form_sheets.dart:238`). |
| **D22 / D23** | FIFO+Skip per aggregate + single-worker sync mutex | **IMPLEMENTED** | Verified in `sync_queue_scheduler.dart` and `offline_sync_engine.dart` unit tests. |
| **D24** | Idempotency-Key + SHA-256 `X-Payload-Hash` + `If-Match` (no `X-Fencing-Token`) | **PARTIAL** | No `X-Fencing-Token` (PASS); SHA-256 matches (PASS). **Gaps:** `X-Payload-Hash` optional on backend, mismatch returns `422` not `409`, `If-Match` ignored on `/sync/mutations` (`FAUD-MED-04`). |
| **D25 / D26 / D27** | Stale `PROCESSING` recovery; embedded ACK cleanup; HTTP `409`/`423`/`410`/`422`/`503` classification | **IMPLEMENTED (with contract breaks)** | Engine classification works, but 6 Flutter ops hit `400` and `op_seed_01` hits `422` on live backend (`FAUD-CRIT-04`). |
| **D28 / D29 / D30** | Local workspace cache retention & purge gating | **PROVISIONAL / BLOCKED** | Awaiting F2.2 Drift schema & Tier-2 Gate 2 approval. |
| **RBAC-01** | Only `OWNER` archives or deletes a workspace | **NON-COMPLIANT** | Flutter enforces `OWNER`-only, but **Backend & Web Admin allow `ADMIN`** (`FAUD-HIGH-02`). |
| **RBAC-02** | Disposal approval (`MANAGER`+) before stock deduction | **PARTIAL** | Role check works; missing explicit `creator != approver` guard (`FAUD-MED-01`); Flutter lacks Reject UI. |
| **RBAC-03** | `STAFF` read-only subset in Web Admin | **NON-COMPLIANT** | Web Admin `InventoryOperationsPage` exposes write buttons to `STAFF` (`FAUD-HIGH-05`). |
| **CM-01** | Strict workspace tenant isolation across all FK references & routes | **CRITICAL BREACH** | 3 live cross-workspace leaks confirmed (`FAUD-CRIT-02`). |
| **CM-02..CM-08** | Cross-module conservation, auditability, idempotency, offline durability | **PARTIAL FAIL** | Broken by `FAUD-CRIT-04`, `FAUD-HIGH-01`, `FAUD-HIGH-03`, `FAUD-MED-05`. |

---

## 3. Governance Classification (Approved vs. Provisional vs. Blocked)

1. **Implemented According to Approved Decisions:** `QuantityMath` (`1,000,000` scale), Group A partial unique indexes, `D07` append-only reversal mechanics, `D22`/`D23` FIFO+Skip + Mutex, `D25` stale recovery, `D26` embedded ACK, `D03` per-user read tracking, `D08` HTTP `423` on archived API writes.
2. **Implemented Using Provisional Assumptions (`backend/src/config/policy.js` `PROVISIONAL_TIER2_POLICY`):**
   - `POLICY-GAP-INV-01` (`batch_tracking_enabled` immutability — implemented inconsistently checking balances instead of `physical_batches`, `FAUD-MED-03`).
   - 35 Tier-2 operational defaults (reservation TTL, expiry thresholds, transfer cancellation windows, batch number uniqueness, etc.) coded as provisional defaults awaiting human Gate 2 ratification.
3. **Blocked by Unresolved Decisions (43 Open Items in Revision 12A.6):**
   - **35 Tier-2 OPEN items** (including 19 schema-affecting items + `POLICY-GAP-INV-01`) pending **Gate 2** human confirmation.
   - **8 Tier-3 OPEN items** deferred post-v1.
   - **F2.2 Flutter Drift Implementation:** Blocked until **F2.1 Gate 1**, **Tier-2 Gate 2**, and explicit **F2.2 Authorization** are formally signed off by a human decision-maker.
4. **Cannot Yet Be Accepted:** Cross-platform live sync, multi-tenant isolation, RBAC governance (`RBAC-01`/`03`, `OPEN-WS-04`/`07`), offline cold-restart persistence, and Web Admin CRUD completeness.
5. **Requires Formal Human Approval:**
   - Resolving the 43 remaining Revision 12A.6 OPEN items (do NOT auto-resolve).
   - Approving backend SQLite vs. Revision 12A.6 schema reconciliation (`D12` `units_of_measure` separation & normalized transfer/snapshot tables).
   - Signing off F2.1 Gate 1, Tier-2 Gate 2, and F2.2 Drift start.
