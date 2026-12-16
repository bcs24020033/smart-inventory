# Smart Inventory — Project Handover Guide

This guide provides incoming engineers, QA leads, and project owners with everything required to understand, operate, verify, and safely evolve the Smart Inventory codebase.

---

## 1. Repository Layout

```text
C:\Users\Ling\StudioProjects\smart_inventory
├── lib/                          # Flutter Mobile Application (Dart)
│   ├── core/                     # Domain RBAC policy, QuantityMath, Liquid Glass theme tokens
│   ├── data/                     # Offline-first repository, atomic JSON persistence, sync queue
│   ├── features/                 # Auth, Dashboard, Inventory, Operations, Sync, Workspace Admin, Shell
│   ├── models/                   # Domain entities, AuthSession, SyncQueueItemSnapshot
│   ├── services/                 # AuthServiceImpl, HttpRestApiService, SyncEngine, CsvExportService,
│   │                             # DeviceFeaturesService, database_service.dart [PROTECTED]
│   ├── viewmodels/               # Provider ViewModels (AuthWorkspace, Inventory, Operations, Sync, Theme)
│   └── views/components/         # Reusable Liquid Glass UI Kit
├── test/                         # 17 Flutter unit, widget, and live-E2E test files (93 passing + 1 env-gated)
├── android/                      # Android wrapper, Kotlin MethodChannel, settings.gradle.kts [PROTECTED]
├── backend/                      # Node.js + Fastify + node:sqlite Backend
│   ├── src/
│   │   ├── db/                   # schema.js [PROTECTED], database.js, seed.js
│   │   ├── routes/               # authRoutes, workspaceRoutes, catalogRoutes, inventoryRoutes,
│   │   │                         # syncRoutes, reportRoutes, uploadRoutes
│   │   ├── security/             # JWT/session revocation, scrypt hashing, RBAC, rate limiting
│   │   └── services/             # Domain services (inventory, transfer, sync, audit)
│   └── test/                     # Node.js test runner suite (22 tests)
├── web_admin/                    # React 19 + TypeScript + Vite 6 Web Admin
│   ├── src/
│   │   ├── api/                  # SmartInventoryApiClient (in-memory token auth, single-flight refresh)
│   │   ├── components/           # Liquid Glass UI components
│   │   ├── pages/                # LoginPage, DashboardPage, CatalogPage, InventoryOperationsPage, AdminGovernancePage
│   │   └── __tests__/            # Vitest suites (19 tests across 5 files)
│   └── dist/                     # Built static production bundle
└── docs/
    ├── final_handover/           # Current canonical handover package (7 files)
    ├── project_hold/             # Preserved hold documentation
    └── resumption_audit/         # Preserved resumption audit reports
```

---

## 2. Git Safety Baselines & Recovery Points

Never rewrite Git history on `master`. The following verified rollback anchors are preserved:

| Reference | Commit SHA | Purpose |
| :--- | :--- | :--- |
| Tag `hold-baseline-20261216` | `16a735d756c1c6220b3045bb8227807b686d59b8` | Safe project-hold snapshot prior to resumption |
| Tag `pre-remediation-baseline-20261216` | `74ed22bd697e4a723507c10784daeb5af4b47a3b` | Baseline prior to targeted defect remediation |
| Branch `backup/pre-remediation-74ed22b` | `74ed22bd697e4a723507c10784daeb5af4b47a3b` | Branch backup matching pre-remediation tag |
| Commit `d5f2268` | `d5f22682ac682af8d744e0f775ea9720a309aaef` | Completed targeted remediation (`DEF-01..05`, `SEC-01..05`) |

---

## 3. Standard Verification Commands

Run all commands from `C:\Users\Ling\StudioProjects\smart_inventory` (or the specified subdirectory):

```powershell
# 1. Backend tests (22 tests)
cd backend; npm.cmd test

# 2. Web Admin tests (19 tests) & production build
cd ..\web_admin; npm.cmd test; npm.cmd run build

# 3. Flutter static analysis & unit/widget tests (93 passing + 1 env-gated skip)
cd ..
dart analyze lib/ test/
flutter test --no-pub --no-version-check --reporter compact

# 4. Android Debug APK build
flutter build apk --debug --no-pub --no-version-check
```

---

## 4. Protected-File Integrity Verification Command

Before any pull request or release milestone (until Gates 1, 3, and 4 are formally approved), confirm the 4 protected files remain unmodified and zero Drift files have been generated:

```powershell
Get-FileHash lib\services\database_service.dart, pubspec.yaml, android\settings.gradle.kts, backend\src\db\schema.js -Algorithm SHA256 | Format-Table -AutoSize
(Get-ChildItem -Recurse -Include *.g.dart,*.drift -ErrorAction SilentlyContinue).Count
```

Expected hashes:
- `lib/services/database_service.dart`: `802D6E8A1A6053CE0E9D0EE1422E7A356F0E3A393EFA3BAFC223988FBEE66B1F`
- `pubspec.yaml`: `2D1A4CD8063036A42AEA7C4F8AA00DB818D9C86FD4EB8309107CFBCA7F6FE070`
- `android/settings.gradle.kts`: `C83DE861FFA4F0BA8F833426CA3256641B4D3FB54E5DDF91B3306E4C5DB4F819`
- `backend/src/db/schema.js`: `41CA14E49BE46A097BD03A9231B40BAAF288647DA43B2F8728557A8A3A923B91`
- Drift generated file count: `0`

---

## 5. Next-Phase Handoff Checklist for Project Owner

- [ ] Review and sign off **Gate 2** (43 OPEN Tier-2 policies).
- [ ] Review and sign off **Gate 1** (F2.1 Tier-1 Drift Schema) & **Gate 3** (Backend schema normalization).
- [ ] Authorize **Gate 4** (F2.2 Drift implementation).
- [ ] Decide on **Architecture A** (Independent Admin Backend + HttpOnly cookie/CSRF auth) and approve **Gate 5** (Production hosting, TLS, secrets, CORS, Android release signing).
- [ ] Execute **Physical Android Device QA** on a real smartphone before production release.
