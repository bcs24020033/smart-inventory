# Smart Inventory — Offline-First & Synchronization Report

- **Date:** 2026-12-16
- **Mobile Local Persistence:** `LocalFileInventoryRepository` (atomic file-backed JSON state + outbox persistence)
- **Planned Persistence (Governance-Gated):** Drift SQLite (`F2.2` — **NOT IMPLEMENTED**, gated on Owner Gate 1 & Gate 4)

## 1. Offline-First Architecture & Verified Behavior

1. **Workspace-Scoped Outbox Queue:**
   - Offline inventory mutations (Stock In, Stock Out, Adjustments, Catalog writes, Transfers, Disposals, Reservations) enqueue deterministic idempotent mutation records (`mutationId` + `payloadHash`) scoped to the active workspace.
   - Cold-restart persistence across app restarts is verified in `LocalFileInventoryRepository` and live cross-platform E2E Scenario 5.
2. **Idempotent Sync Push (`POST /api/v1/sync/mutations`):**
   - Server deduplicates replayed mutations by `(workspace_id, mutation_id)`: identical `payloadHash` returns idempotent `ACK`; conflicting `payloadHash` for the same `mutationId` is rejected with conflict status (`D24/D26` verified in Backend tests & Phase E security regression).
   - Archived workspaces return `423 LOCKED` on outbound mutations without losing queued local records.
   - Guest sessions are hard-blocked (`403 GUEST_READ_ONLY`) from pushing any sync mutations.
3. **Incremental / Snapshot Sync Pull (`GET /api/v1/sync/pull`):**
   - Pulls workspace-scoped catalog, warehouses, storage locations, categories, packaging configurations, physical batches, balances, ledger transactions, transfers, reservations, notifications, and members.
   - Verified live on Android 17 emulator for both Guest Demo (`ws_guest_demo`, `200`, `3.37ms`) and newly registered personal workspaces (`200`, `1.88ms`).
4. **Network Monitoring & Endpoint Flexibility:**
   - Mobile exposes Android native `ConnectivityManager` check via Kotlin `MethodChannel`, manual Sync Now / Pull controls in `SyncMonitorView`, and runtime API Base URL configuration on both `LoginView` and `WorkspaceAdminView` (Account & Security Settings).

## 2. Governance Boundary Note
- `lib/services/database_service.dart` remains unchanged at its baseline stub (`SHA-256` verified). Migration from `LocalFileInventoryRepository` to Drift (`F2.2`) is ready to proceed only after Owner approval of Gates 1, 3, and 4.
