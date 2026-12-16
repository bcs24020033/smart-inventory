# 05 — Project Resumption Plan

- **Date:** `2026-12-16`
- **Current Status:** **ON HOLD — PRESERVED**
- **Target Use:** Step-by-step execution sequence when the Project Owner authorizes lifting the HOLD.

---

## 1. Resumption Prerequisites (Mandatory Before Any Code Change)

1. **Formal Resume Authorization:** Project Owner issues written authorization lifting the Project Hold and specifying which Owner Gates (1–5) are approved.
2. **Integrity & Baseline Verification:**
   - Re-verify SHA-256 hashes of `lib/services/database_service.dart`, `pubspec.yaml`, and `android/settings.gradle.kts` against `03_PRESERVATION_AND_RECOVERY_GUIDE.md`.
   - Initialize Git (`git init`) and tag the unmodified Hold state (e.g., `v0.9-phase2-hold-baseline`) before editing any file.
3. **Baseline Green-Check:** Run the existing Backend (`12/12`), Web Admin (`9/9` + `tsc --noEmit`), and Flutter (`67/67` + `dart analyze`) suites to confirm a clean starting point.

---

## 2. Recommended Phased Resumption Sequence

### Stage R1 — Governance Sign-Off & Physical Android Hardware QA
- **Required Approvals:** Written Owner sign-off on **Gate 1** (F2.1 Tier-1 schema), **Gate 2** (43 Tier-2 OPEN policy items), and **Gate 3** (Backend SQLite normalization decision).
- **Activities:**
  - Connect a physical Android 12–15 device and execute the full hardware QA checklist in `04_PENDING_DECISIONS_AND_BLOCKERS.md` (Camera, GPS, Airplane-mode offline sync, Android 13+ notifications, Keystore persistence, OS process-kill recovery).
  - Document physical hardware test results and resolve any device-specific defects discovered.
- **Exit Gate:** Written Owner decisions recorded for Gates 1–3 + physical Android hardware QA report signed off.

### Stage R2 — Backend Alignment & Policy Ratification (Conditional on Gates 2 & 3)
- **Required Approvals:** Gates 2 & 3.
- **Activities:**
  - Apply any owner-overridden Tier-2 policy values (replacing provisional defaults where requested).
  - If Gate 3 requires full SQLite schema normalization (e.g., `D12` packaging table split or normalized transfer/line tables), implement versioned SQLite migrations and update API integration tests.
- **Exit Gate:** Backend automated tests (`npm test`) and cross-platform live 8-scenario E2E suite pass 100%.

### Stage R3 — F2.2 Drift Local Database Migration (Conditional on Gate 4)
- **Required Approvals:** **Gate 4** (F2.2 Drift Implementation Authorization).
- **Activities:**
  - Add `drift`, `drift_flutter`, `sqlite3_flutter_libs`, and `drift_dev` / `build_runner` to `pubspec.yaml`.
  - Implement `lib/services/database_service.dart` conforming to the ratified F2.1 Revision 12A.6 schema and generate `.g.dart` files.
  - Implement `DriftInventoryRepository` implementing the existing `IInventoryRepository` contract (minimizing UI/ViewModel churn) with a safe one-time migration path from `LocalFileInventoryRepository` if existing local state files exist.
- **Exit Gate:** Full Flutter unit/widget/Drift migration tests + cold-restart offline sync E2E pass 100% on both Dart VM and physical Android hardware.

### Stage R4 — Android Tooling Maintenance, Release Signing & Staging Deployment (Conditional on Gate 5)
- **Required Approvals:** **Gate 5** (Production Infrastructure, Release Signing & Persistent Storage) + Android Gradle/AGP/Kotlin upgrade approval.
- **Activities:**
  - Upgrade Gradle/AGP/Kotlin in `android/settings.gradle.kts` / wrapper if required by Flutter SDK policy and verify clean Android builds.
  - Configure production Android release keystore signing (`key.properties` kept strictly outside version control) in `android/app/build.gradle.kts` and build release APK/AAB (`flutter build appbundle --release`).
  - Provision staging/production backend hosting with persistent disk for `DB_PATH` & `UPLOAD_DIR`, TLS termination, strong 256-bit `JWT_SECRET`, explicit `CORS_ORIGIN`, and `NODE_ENV=production` (`SEED_DEMO=false`).
  - Deploy Web Admin static bundle (`web_admin/dist/`) pointing `VITE_API_BASE_URL` to the HTTPS staging/production API.
- **Exit Gate:** End-to-end staging smoke test across physical Android release build + deployed HTTPS Web Admin + production-mode Backend passes with zero errors.

---

## 3. Mandatory Testing Requirements on Resumption

Every resumption stage MUST pass before moving to the next stage:
- **Backend:** `npm test` (100% pass, including security/RBAC/idempotency tests).
- **Web Admin:** `tsc --noEmit` (0 errors), `npm test` (100% pass), `npm run build` (clean bundle).
- **Flutter:** `dart analyze lib/ test/` (0 errors/warnings), `flutter test` (100% pass), plus `test/live_backend_e2e_test.dart` against a live backend.
- **Cross-Platform E2E:** All 8 business scenarios + security regression checks passing against a live server.
- **Physical Android Device:** Full native hardware checklist verified on real hardware (and re-verified on release-signed APK/AAB prior to launch).
