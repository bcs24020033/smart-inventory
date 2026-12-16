# Smart Inventory — Technical Presentation & Live Demonstration Guide

---

## 1. Executive Architecture Summary

Smart Inventory is an **offline-first, multi-workspace, dual-client inventory management platform** engineered around strict accounting integrity (immutable ledger, exact `10^6` scaled integer math, rational UoM conversions, unified batched/non-batched `InventoryBalance`, deterministic offline sync idempotency, and RBAC separation of duties):

```
┌──────────────────────────────────┐       ┌──────────────────────────────────┐
│   Flutter Android Application    │       │     React 19 Web Admin Console   │
│  • Adaptive Liquid Glass UI      │       │  • Liquid Glass Light/Dark UI    │
│  • LocalFileInventoryRepository  │       │  • Executive Dashboard & KPIs    │
│  • OfflineSyncEngine (D22–D27)   │       │  • Catalog, Ops, Transfers, RBAC │
│  • Native Kotlin MethodChannel   │       │  • Audit Logs & Approvals        │
│    (GPS, Camera, Net, Notify)    │       │                                  │
└────────────────┬─────────────────┘       └────────────────┬─────────────────┘
                 │ HTTPS/REST + JWT + X-Workspace-Id        │ HTTPS/REST + JWT
                 │ Idempotency-Key + SHA-256 X-Payload-Hash │
                 └────────────────────┬─────────────────────┘
                                      ▼
                ┌───────────────────────────────────────────┐
                │   Node.js 24+ / Fastify 5 REST API (v1)   │
                │  • 50 Workspace-Scoped Endpoints          │
                │  • scrypt Auth + Rotating Refresh Tokens  │
                │  • RBAC-01..03 + D01..D30 Domain Guards   │
                │  • Central SQLite Database (WAL + FKs)    │
                └───────────────────────────────────────────┘
```

---

## 2. Key Engineering Highlights to Present

1. **Zero Floating-Point Errors (D19–D21):** Every quantity uses exact `10^6` scaled integers with rational `numerator/denominator` UoM and packaging conversions (`ProductPackagingConfiguration` — OPEN-UOM-06 Option B).
2. **Unified Batched & Non-Batched Balances (OPEN-INV-05/06 Option A):** Single `inventory_balances` table with nullable `physical_batch_id` enforced by two partial unique indexes (`WHERE physical_batch_id IS NULL` and `WHERE physical_batch_id IS NOT NULL`) plus strict product batch-tracking policy guards.
3. **Immutable Accounting Ledger & Compensating Reversals (D07):** Transactions are never overwritten or deleted; partial or full reversals create linked `REVERSAL` ledger entries with cumulative reversal bounds (`SUM <= original`).
4. **Offline-First Synchronization with True Idempotency (D22–D27):** Canonical JSON SHA-256 `X-Payload-Hash`, unique `Idempotency-Key`, FIFO per-aggregate scheduling, exponential backoff on `429/503`, conflict isolation on `409`, and `423` workspace pause on archived tenants (D08).
5. **Defense-in-Depth Security:** Per-user salted `scrypt` passwords, rotating hashed refresh tokens, fail-closed workspace membership validation, RBAC-02 disposal separation of duties, and zero hardcoded credentials or production QA bypasses.
6. **Governance Honesty (F2.1 Gate Compliance):** `lib/services/database_service.dart` and `pubspec.yaml` remain cryptographically untouched pending formal human F2.1 Gate 1 & Tier-2 Gate 2 sign-off; offline disk durability is provided safely via pre-F2.2 atomic JSON persistence (`LocalFileInventoryRepository`).

---

## 3. 10-Minute Live Demonstration Script

### Preparation (2 minutes before demo)
1. Terminal 1 — Start Backend:
   ```powershell
   cd C:\Users\Ling\StudioProjects\smart_inventory\backend
   npm start
   ```
2. Terminal 2 — Start React Web Admin:
   ```powershell
   cd C:\Users\Ling\StudioProjects\smart_inventory\web_admin
   npm run dev
   ```
3. Launch Flutter Android Emulator or device with the built app (`flutter run`).

### Act 1 — Adaptive Liquid Glass UI & Multi-Workspace Governance (2 min)
1. Open **React Web Admin** (`http://localhost:5173`) and log in as **Owner** (`owner@smartinventory.app` / `SmartInv2026!`).
2. Toggle **Light / Dark Mode** in both Web Admin and Flutter Mobile to showcase visual design parity.
3. Switch to **`Legacy Archive 2024`** (`ws_legacy`) — point out the **D08 Read-Only Archive Lock** (attempting any write returns `423 Locked`). Switch back to **`Apex Distribution`** (`ws_apex`).

### Act 2 — Offline-First Mobile Receipt -> Reconnect -> Web Admin Convergence (3 min)
1. On **Flutter Mobile**, note the current balance of a non-batched product (e.g., `Industrial Barcode Scanner`).
2. Toggle device connectivity **Offline** (airplane mode or disconnect).
3. Post a **Stock In (+5 units)** movement. Show that the balance updates locally immediately and the **Sync Monitor** displays `1 PENDING` operation with its SHA-256 `X-Payload-Hash` and `Idempotency-Key`.
4. (Optional) Restart the Flutter app to prove disk persistence across process termination (`LocalFileInventoryRepository`).
5. Restore connectivity and tap **Run Sync Cycle** (or watch auto-reconnect sync). The operation transitions `PENDING -> PROCESSING -> ACKNOWLEDGED` with a server-embedded ACK timestamp.
6. Refresh **React Web Admin -> Inventory** — the exact `+5` increase is immediately visible in the central SQLite database!

### Act 3 — RBAC-02 Separation of Duties (Disposal Approval) & D07 Reversal (2 min)
1. Log in as **Staff** (`staff@smartinventory.app` / `SmartInv2026!`) and submit a **Disposal** of `1 unit`.
2. Show that the transaction enters **`PENDING_APPROVAL`** and stock is **NOT** deducted yet; Staff cannot approve their own disposal (`403 Forbidden`).
3. Switch to **Owner** on **React Web Admin** (or Mobile Dashboard), open the pending disposal alert, and click **Approve** (confirm modal). Stock decrements atomically and an immutable audit entry is recorded.
4. Click **Reverse (D07)** on the posted disposal for `1 unit` — show the compensating `REVERSAL` ledger entry restoring the balance without modifying the original transaction.

### Act 4 — Native Android Hardware & Automated Verification Proof (1 min)
1. On **Flutter Mobile -> Admin**, tap **Check Native Capabilities** and create a new **Storage Location** with **Tag GPS Coordinates** (demonstrating the Kotlin `MethodChannel` bridge).
2. Show the automated verification suite results:
   - Backend: **7/7 PASS**
   - Web Admin: **Build PASS + 4/4 PASS**
   - Flutter: **56/56 PASS + 1/1 Live E2E PASS + `dart analyze` 0 errors/0 warnings + `app-debug.apk` built**.
