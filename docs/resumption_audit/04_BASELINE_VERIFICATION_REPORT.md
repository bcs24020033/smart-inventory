# 04 — Fresh Baseline Verification Report

- **Execution Timestamp:** `2026-12-16 11:18 – 11:19 (+08:00)`
- **Baseline Commit:** `16a735d` (`hold-baseline-20261216`)
- **Result:** **100% GREEN ACROSS ALL 3 TIERS (FRESHLY EXECUTED — NOT HISTORICAL)**

---

## 1. Freshly Executed Baseline Suite Results

| Tier | Command Executed | Exit Code | Fresh Observed Result |
| :--- | :--- | :---: | :--- |
| **Backend (Fastify + SQLite)** | `npm.cmd test` (in `backend/`) | `0` | **12/12 PASS**, `0` fail (`1.21s`) |
| **Web Admin (TypeScript)** | `.\node_modules\.bin\tsc.cmd --noEmit` (in `web_admin/`) | `0` | **0 TypeScript errors** |
| **Web Admin (Vitest)** | `npm.cmd test` (in `web_admin/`) | `0` | **9/9 PASS** across 2 files (`app.test.tsx`: 5, `workflows.test.tsx`: 4; `1.94s`) |
| **Flutter Static Analysis** | `dart analyze lib/ test/` | `0` | **0 errors, 0 warnings** (49 benign `info` lints) |
| **Flutter Unit & Widget Suite** | `flutter test --no-pub --no-version-check` | `0` | **67/67 PASS** (`~1` live E2E intentionally skipped without `LIVE_E2E_URL`) |

---

## 2. Historical vs. Fresh Evidence Distinction

- All numbers in Section 1 were **freshly executed on `2026-12-16`** against the untouched Hold state (`16a735d`) prior to any continuation edits.
- Prior Phase 2 production build (`web_admin/dist/`) and Debug APK (`build/app/outputs/flutter-apk/app-debug.apk`) remain verified on disk and will be freshly rebuilt after Phase 3 continuation changes.
