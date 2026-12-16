# 03 — Preservation, Local Demo Startup & Recovery Guide

- **Date:** `2026-12-16`
- **Project Status:** **ON HOLD — PRESERVED**
- **Source Control Warning:** `NO_GIT_REPOSITORY` exists in `C:\Users\Ling\StudioProjects\smart_inventory`. Recovery relies on the timestamped backups documented below until Git is initialized upon resumption.

---

## 1. Preserved Backup Locations

All backups are stored outside the workspace root in the Antigravity conversation scratch store and **none were overwritten**:

| Backup Snapshot | Absolute Path | Scope & Purpose |
| :--- | :--- | :--- |
| **Project Hold Final Backup (Primary — Latest)** | `C:\Users\Ling\.gemini\antigravity-acp\brain\3de020f8-bf2f-45d2-8329-1b4f2018a8f1\scratch\project_hold_backup_20261216_1100` | **146 files** — Exact Phase 2 final state (`lib/`, `test/`, `backend/src/`, `backend/test/`, `web_admin/src/`, `android/app/src/`, `docs/phase_2_finalization/`, manifests & lockfiles). |
| **Phase 2 Pre-Edit Baseline** | `C:\Users\Ling\.gemini\antigravity-acp\brain\3de020f8-bf2f-45d2-8329-1b4f2018a8f1\scratch\phase2_baseline_snapshot` | State immediately prior to Phase 2 finalization edits. |
| **Phase 1 Remediation Baseline** | `C:\Users\Ling\.gemini\antigravity-acp\brain\3de020f8-bf2f-45d2-8329-1b4f2018a8f1\scratch\baseline_snapshot` | State immediately prior to Final Remediation edits. |

### Protected File SHA-256 Reference Checksums

Verify these exact hashes before resuming any future work:

| Protected File | Verified SHA-256 (Workspace & Hold Backup) |
| :--- | :--- |
| `lib/services/database_service.dart` | `802D6E8A1A6053CE0E9D0EE1422E7A356F0E3A393EFA3BAFC223988FBEE66B1F` |
| `pubspec.yaml` | `2D1A4CD8063036A42AEA7C4F8AA00DB818D9C86FD4EB8309107CFBCA7F6FE070` |
| `android/settings.gradle.kts` | `C83DE861FFA4F0BA8F833426CA3256641B4D3FB54E5DDF91B3306E4C5DB4F819` |

---

## 2. Preserved Build Artifacts & Local Database

| Artifact | Location | Details |
| :--- | :--- | :--- |
| **Android Debug APK** | `build\app\outputs\flutter-apk\app-debug.apk` | `161,367,300 bytes` (built `2026-12-16`) |
| **Web Admin Production Bundle** | `web_admin\dist\` | `index.html` (`458 B`), `assets/index-CDAUqNFU.js` (`295,408 B`), `assets/index-DboBvZ_N.css` (`8,183 B`) |
| **Local Dev SQLite Database** | `backend\data\smart_inventory.db` (+ `-shm`, `-wal`) | Seeded local development database preserved intact (re-created automatically if absent in dev mode) |

---

## 3. Required Local Environment Variables

Never store production secrets in documentation or source control. Refer to `backend/.env.example` and `web_admin/.env.example`.

### Backend (`backend/.env` or shell environment)
- `NODE_ENV` — `development` for local demo (enables demo seeding); `production` enforces strict non-default `JWT_SECRET` (min 32 chars) and explicit `CORS_ORIGIN`.
- `HOST` — `0.0.0.0` (required so Android emulator reaches host via `10.0.2.2:4000`).
- `PORT` — `4000` (default).
- `DB_PATH` — `./data/smart_inventory.db` (default).
- `UPLOAD_DIR` — `./uploads` (default).
- `JWT_SECRET` — Local dev fallback exists only when `NODE_ENV!=production`; set a 32+ char random value in any shared/staging/prod environment.
- `CORS_ORIGIN` — `http://localhost:5173` (or `*` in local dev; wildcard is forbidden in production).

### Web Admin (`web_admin/.env`)
- `VITE_API_BASE_URL` — `http://localhost:4000/api/v1`

### Flutter Mobile
- Default Android emulator API endpoint: `http://10.0.2.2:4000/api/v1` (editable at runtime from the **Sync** tab or via `--dart-define=API_BASE_URL=<url>`).

> **Demo Accounts:** Local development demo accounts (`owner@smartinventory.app`, `admin@smartinventory.app`, `manager@smartinventory.app`, `staff@smartinventory.app`) are seeded locally by `backend/src/db/seed.js` when `NODE_ENV=development`. Check `backend/src/db/seed.js` locally for the demo credential value — credentials are intentionally omitted from Hold documentation.

---

## 4. Local Demonstration Startup Instructions

All session-started servers were cleanly stopped before placing the project on HOLD (`PORT 4000` verified free). To restart the full local demonstration stack later:

### Step 1 — Start Central Backend (Terminal 1)
```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\backend
npm run dev
# Verify: Invoke-RestMethod http://127.0.0.1:4000/api/v1/health
```

### Step 2 — Start React Web Admin (Terminal 2)
```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\web_admin
npm run dev
# Opens at http://localhost:5173
```
*(Or serve the preserved production bundle with `npm run preview`.)*

### Step 3 — Run Flutter Mobile App (Terminal 3 or Android Studio)
```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory
flutter run -d <device-id>
# Or install preserved Debug APK directly:
# adb -s <device-id> install -r build\app\outputs\flutter-apk\app-debug.apk
```
*(For complete demonstration script and walkthrough steps, see `docs/phase_2_finalization/08_FINAL_DEMO_GUIDE.md`.)*

---

## 5. Verification Test & Build Commands

| Subsystem | Test Command | Build / Analysis Command |
| :--- | :--- | :--- |
| **Backend** | `cd backend && npm.cmd test` | `cd backend && node src/server.js` |
| **Web Admin** | `cd web_admin && npm.cmd test` | `cd web_admin && .\node_modules\.bin\tsc.cmd --noEmit && npm.cmd run build` |
| **Flutter** | `flutter test --no-pub --no-version-check` | `dart analyze lib/ test/` & `flutter build apk --debug --no-pub --no-version-check` |
| **Flutter Live E2E** | `$env:LIVE_E2E_URL="http://127.0.0.1:4000/api/v1"; flutter test test/live_backend_e2e_test.dart --no-pub --no-version-check` | N/A |

---

## 6. Recovery & Safe Resumption Procedure

1. **Before touching any code when resuming:**
   - Re-verify the SHA-256 hashes of `lib/services/database_service.dart`, `pubspec.yaml`, and `android/settings.gradle.kts` against Section 1. If any hash differs unexpectedly, **stop and investigate** before modifying files.
   - Recommend initializing a Git repository (`git init`) and committing the untouched Hold baseline as commit `1` before starting any post-hold phase.
2. **Restoring from the Hold Backup (if workspace corruption occurs):**
   - Copy required directories/files from `project_hold_backup_20261216_1100` back into `C:\Users\Ling\StudioProjects\smart_inventory\`.
   - Reinstall dependencies if needed (`flutter pub get`, `cd backend && npm ci`, `cd web_admin && npm ci`).
   - Re-run all commands in Section 5 and confirm 12/12 Backend, 9/9 Web Admin, and 67/67 Flutter tests pass before beginning new work.
