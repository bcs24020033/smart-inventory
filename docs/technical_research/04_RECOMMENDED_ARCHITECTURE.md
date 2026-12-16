# Smart Inventory — Technical Research
## 04. Recommended End-to-End System Architecture

- **Date:** `2026-12-12`

---

## 1. High-Level Multi-Platform Architecture

```mermaid
flowchart LR
  subgraph Mobile["Flutter Android App (MVVM + Provider + Liquid Glass)"]
    UI["Feature Views & Modals"] --> VM["Async ChangeNotifier ViewModels"]
    VM --> REPO["Async IInventoryRepository"]
    REPO --> LOCAL["Local Persistent Store (Interim JSON File Cache; Drift F2.2 Ready)"]
    VM --> SYNC["OfflineSyncEngine (D22-D30, SHA-256, Backoff, 401 Refresh)"]
    SYNC --> HTTP["HttpRestApiService (D24/D27)"]
    VM --> DEV["Android MethodChannel (GPS, Camera, Notifications, Connectivity)"]
  end

  subgraph Web["React 19 + Vite + TypeScript Web Admin (Liquid Glass)"]
    WUI["Pages, Tables, Charts, Forms"] --> WCTX["Auth, Workspace & Theme Contexts"]
    WCTX --> WAPI["Typed REST API Client (JWT + Workspace Header)"]
  end

  subgraph Backend["Node.js 26 + Fastify 5 REST API (/api/v1)"]
    API["Route Validators + Auth Middleware + RBAC + Workspace Guard"]
    SVC["Domain Services (QuantityMath, Ledger, Transfers, Reversals, Sync Idempotency)"]
    DB[("Central SQLite DB (node:sqlite WAL + FK + CHECK)\nCloud Target: Neon PostgreSQL")]
    UPL["Validated Local File Uploads / Cloud Object Storage"]
    API --> SVC --> DB
    API --> UPL
  end

  HTTP -->|"HTTPS / JSON + D24 Headers"| API
  WAPI -->|"HTTPS / JSON + Bearer JWT"| API
```

---

## 2. Core Architectural Principles

1. **Single Source of Truth on Backend:** All business rules (`D01`–`D30`, `RBAC-01`–`03`, `CM-01`–`08`, approved `A + B + A`, exact `1,000,000`-scale integer math) are authoritatively enforced server-side inside ACID database transactions. Mobile UI validation is purely advisory/offline UX.
2. **Async Repository Boundary (`AUD-CRIT-02` Resolution):** `IInventoryRepository` in Flutter exposes strictly `Future<...>` methods. This allows:
   - Immediate real local persistence across restarts via a file-backed pre-F2.2 adapter (`LocalFileInventoryRepository`) WITHOUT violating the §8.2/§21 F2.1 Drift Gate (`lib/services/database_service.dart` stays untouched until formal F2.1 approval),
   - Live server-pull hydration (`applyServerSnapshot`) into local cache so Flutter & React Web Admin share real backend data, and
   - Zero-rewrite drop-in of `DriftInventoryRepository` when Phase F2.2 is formally unlocked.
3. **Shared Visual Identity (Liquid Glass):** Both Flutter (`lib/core/theme/`) and React Web Admin (`web_admin/src/styles/tokens.css`) derive from identical design tokens: Soft Blue Gradients, Balanced Translucent Glass (`backdrop-filter: blur(18px)`), refined 1px glass borders, and independently tuned Light Mode & Dark Mode palettes.
4. **Strict Separation of Production vs. QA Controls (`AUD-CRIT-03`):** Zero fake auth tokens, zero pre-filled credentials, and zero client-side role elevation in production mode. Demo accounts exist exclusively as properly `scrypt`-hashed real user records seeded in the backend database with distinct roles (`OWNER`, `ADMIN`, `MANAGER`, `STAFF`).

---

## 3. Repository & Directory Structure

| Directory | Role |
| :--- | :--- |
| `lib/`, `test/`, `android/` | Flutter Android Application (MVVM + Liquid Glass + Native Android `MethodChannel`) |
| `backend/` | Node.js 26 + Fastify 5 REST API + Central `node:sqlite` Database + Automated API/Security Tests |
| `web_admin/` | React 19 + Vite + TypeScript Liquid Glass Web Admin Console + Unit/Build Verification |
| `docs/technical_research/` | 12 Research & ADR Reports |
| `docs/full_project_audit/` | Baseline Project State Audit |
| `docs/mobile_app_independent_audit/` | Preserved Independent Mobile Audit (`01`–`09`) |
| `docs/project_execution/` | Continuous Master Status, Logs, Tests, Deployment, Demo Guide & Final Completion Report |
