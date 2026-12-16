# Smart Inventory — Targeted Defect Remediation Summary

- **Mission Date:** 2026-12-16
- **Project Root:** `C:\Users\Ling\StudioProjects\smart_inventory`
- **Starting Baseline HEAD:** `74ed22bd697e4a723507c10784daeb5af4b47a3b` (`master`)
- **Pre-Remediation Checkpoint:** Branch `backup/pre-remediation-74ed22b` & Tag `pre-remediation-baseline-20261216` -> `74ed22bd697e4a723507c10784daeb5af4b47a3b`
- **Preserved Hold Baseline Tag:** `hold-baseline-20261216` -> `16a735d756c1c6220b3045bb8227807b686d59b8` (untouched)
- **Prior Independent Audit Result:** `C — CONDITIONAL ACCEPTANCE` (4 Medium, 6 Low findings)

---

## 1. Executive Remediation Outcome

| Final Status | Count | Finding IDs |
| --- | ---: | --- |
| **FIXED** | **9** | `DEF-01` (M), `DEF-02` (M), `SEC-01` (M), `SEC-03` (L), `SEC-04` (L), `SEC-05` (L), `DEF-03` (L), `DEF-04` (L), `DEF-05` (L) |
| **PARTIALLY FIXED** | **1** | `SEC-02` (M — `sessionStorage` persistence eliminated; full `HttpOnly` cookie redesign deferred to Gate 5 & Architecture A) |
| **BLOCKED** | **0** | *(Remaining cookie portion of `SEC-02` and all 5 Owner Governance Gates remain explicitly held)* |
| **NOT REPRODUCED** | **0** | — |
| **Total Findings Addressed** | **10** | **4 Medium + 6 Low** |

---

## 2. Finding-by-Finding At-a-Glance Matrix

| ID | Severity | Domain | Final Status | Summary of Remediation |
| --- | --- | --- | --- | --- |
| `DEF-01` | MEDIUM | Flutter Auth | **FIXED** | Cold-start `getCurrentSession()` attempts single-flight `/auth/refresh` (`requireAuth: false`, 5s offline cooldown) when 1h access token is expired and 7d refresh token exists; clears storage on 401/403; preserves offline session when network is unavailable. |
| `DEF-02` | MEDIUM | Offline Sync | **FIXED** | Added native Android `ConnectivityManager.NetworkCallback` `EventChannel` (`com.smartinventory/connectivity_events`) in `MainActivity.kt` (zero `pubspec.yaml` changes), deduplication & duplicate-sync protection, reconnect transport-backoff release, and persisted retry/backoff diagnostics inside `SyncQueueItemSnapshot` surviving `LocalFileInventoryRepository` cold restarts. |
| `SEC-01` | MEDIUM | Backend Auth | **FIXED** | Bound JWT `sid` claim to existing SQLite `refresh_tokens.id` column (**zero changes to `backend/src/db/schema.js`**). `authenticateRequest` verifies live unrevoked session row in SQLite; logout revokes by `refreshToken` and/or `Bearer` `sid`; password change revokes all prior user sessions immediately; token rotation revokes the prior session immediately. |
| `SEC-02` | MEDIUM | Web Admin Auth | **PARTIALLY FIXED** | Eliminated `window.sessionStorage` token persistence in `web_admin/src/App.tsx`; tokens live strictly in React/JS memory and legacy `smart_inventory_session_v1` is purged on mount & logout. Full elimination of JS token exposure via `HttpOnly; Secure; SameSite=Strict` cookies + CSRF is deferred to Owner Gate 5 & Architecture A (Independent Admin Backend). |
| `SEC-03` | LOW | Backend Security | **FIXED** | Added `enableGuestDemo` env config defaulting to `false` in `NODE_ENV=production` (`true` in dev/test). `/auth/guest` rejects with `403 GUEST_DISABLED` before `ensureGuestDemoSeeded(db)` executes in production. |
| `SEC-04` | LOW | Backend Availability | **FIXED** | Hardened `checkLoginRateLimit` with per-key `windowMs`, automatic expired-entry pruning (`pruneLoginRateLimits`), `10,000`-bucket LRU cap, and endpoint throttling on `/auth/refresh` (`30/min`) and `/auth/change-password` (`10/min`). |
| `SEC-05` | LOW | Mobile Ops / Docs | **FIXED** | Preserved strict `network_security_config.xml` (`cleartextTrafficPermitted="false"`, exceptions strictly `10.0.2.2`, `localhost`, `127.0.0.1`) and documented supported URLs, `adb reverse tcp:4000 tcp:4000`, and HTTPS requirements in `DEMONSTRATION_GUIDE.md` & `MOBILE_COMPLETION_REPORT.md`. |
| `DEF-03` | LOW | Flutter UI | **FIXED** | `DashboardView` hero card now renders `GUEST (READ-ONLY)` warning chip + `Sign In` button in Guest Mode while keeping role badge + `Switch` unchanged for authenticated sessions. |
| `DEF-04` | LOW | Mobile Parity | **FIXED** | Added Manager+ **Archive Product / Restore Product** soft-archive control in `ProductDetailSheet` + **Archived** filter in `InventoryView` (per `OPEN-PC-06`), plus **Export CSV** (`CsvExportService` + `HttpRestApiService.downloadCsv` + `DashboardView` Quick Action) with formula-injection neutralization and `auditLogRead` RBAC enforcement. |
| `DEF-05` | LOW | Docs Accuracy | **FIXED** | Corrected all 3 documented inaccuracies across 7 files in `docs/final_project_completion/` (`live_e2e_offline_restart_test.dart` skip attribution, Flutter `3.50.1 • channel stable`, pre-existing `pubspec.yaml` Drift declarations, and explicit Implemented/Tested/Partially Verified/Blocked/Not Physically Verified classifications). |

---

## 3. Verification Comparison (Prior Independent Audit vs. Post-Remediation)

| Verification Suite | Prior Audit (`74ed22b`) | Post-Remediation | Delta |
| --- | --- | --- | --- |
| Backend (`npm.cmd test`) | `17/17 PASS` | **`21/21 PASS`** (`1.77s`) | **+4 security tests** |
| Web Admin (`npm.cmd test`) | `15/15 PASS` | **`17/17 PASS`** (`1.82s`) | **+2 token-storage tests** |
| Web Admin `tsc --noEmit` & Vite Build | `0 errors`, PASS | **`0 errors`, PASS** (`655ms`, `306.61 kB`) | Maintained |
| Flutter (`flutter test --no-pub --no-version-check`) | `74/74 PASS` (`1` skipped) | **`90/90 PASS`** (`1` env-gated skip, `9s`) | **+16 remediation tests** |
| Dart Static Analysis (`dart analyze lib/ test/`) | `0 errors, 0 warnings` | **`0 errors, 0 warnings`** (33 SDK infos) | Maintained |
| Cross-Platform Live E2E | `13/13 PASS` | **`13/13 PASS`** (`9` Phase 2 + `4` Auth/Guest) | Maintained |
| Android Debug APK (`flutter build apk --debug`) | PASS (`200.3 MB`) | **PASS** (`200,261,767` bytes, `37.8s`) | Kotlin `MainActivity.kt` compiled cleanly |
| Android 17 Emulator (`emulator-5554`) | PASS | **PASS** (Guest badge, live CSV export `200`, NetworkCallback, `0` logcat crashes) | Live verified |
| Physical Android Device | `NOT VERIFIED` | **`NOT VERIFIED`** | Still requires physical hardware |

---

## 4. Governance & Architecture Compliance

- **All 5 Owner Governance Gates:** Remain strictly **UNAPPROVED** and respected.
- **4 Protected Files:** Verified **100% SHA-256 identical** to baseline (`lib/services/database_service.dart`, `pubspec.yaml`, `android/settings.gradle.kts`, `backend/src/db/schema.js`).
- **Generated Drift Files (`.g.dart` / `.drift`):** **`0`**.
- **Future Architecture A (Independent Admin Frontend + Independent Admin Backend + Shared Database):** Preserved in planning documentation only; **not implemented** during this remediation mission.
- **Independent Audit Readiness:** All technically safe and authorized remediations are complete and verified. Ready for a fresh independent acceptance audit (no self-assigned acceptance grade; **not** claiming production release readiness).
