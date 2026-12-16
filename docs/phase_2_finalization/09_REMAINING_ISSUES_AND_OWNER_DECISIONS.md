# 09 — Remaining Issues, Limitations & Owner Governance Decisions

- **Date:** 2026-12-15
- **Phase:** Phases F, H & J — Honest Open-Item Disclosure

---

## 1. Remaining Engineering / Code Defects

- **CRITICAL Defects Open:** `0`
- **HIGH Defects Open:** `0`
- **MEDIUM Defects Open:** `0`
- **LOW Defects Open:** `0`

All 25 defects from `docs/final_independent_acceptance_audit/09_FINAL_DEFECT_REGISTER.md` plus all 7 additional Phase 2 functional/UI gaps discovered during Phases B–C are resolved and verified.

---

## 2. Formal Owner Governance Decisions Still Required (Never Fabricated)

Engineering strictly preserved all governance gates (`lib/services/database_service.dart`, `pubspec.yaml`, and `android/settings.gradle.kts` remain byte-for-byte unchanged; 0 `.g.dart`/`.drift` files generated). The following **5 Owner Governance Gates** remain explicitly **`OWNER APPROVAL REQUIRED`**:

| Gate | Decision Item | Impact / What Remains Blocked | Engineering Recommendation |
| :---: | :--- | :--- | :--- |
| **Gate 1** | **F2.1 Database Design Gate 1 Sign-Off (Revision 12A.6)** | Locks Tier-1 Drift local schema (D01–D30, RBAC-01–03, CM-01–08, Groups A/B/C). | Approve Tier-1 Revision 12A.6 design. |
| **Gate 2** | **Tier-2 Gate 2 Resolution (43 Revision 12A.6 OPEN Policy Items)** | Ratifies 35 Tier-2 provisional defaults (e.g., 5-min D06 reservation lease TTL, 30-day D05 expiry window, audit retention rules) and 8 Tier-3 post-v1 items. | Confirm current `PROVISIONAL_TIER2_POLICY` defaults as v1.0 baseline or provide written overrides. |
| **Gate 3** | **Backend SQLite Schema Normalization Alignment** | Decides whether `backend/src/db/schema.js` (pragmatic 20-table central schema enforcing all business invariants) is accepted for v1.0 or requires full column-by-column normalization with Drift F2.1 (`D12` packaging table split, normalized transfer/line/snapshot tables). | Accept current verified central SQLite schema for v1.0; schedule full normalization if required in v1.1. |
| **Gate 4** | **F2.2 Drift Implementation Authorization** | Authorizes adding Drift/`build_runner` to `pubspec.yaml`, implementing `lib/services/database_service.dart`, generating `.g.dart` DAOs, and swapping `LocalFileInventoryRepository` -> `DriftInventoryRepository` behind `IInventoryRepository`. | Defer to post-demo milestone or authorize immediately after Gate 1. |
| **Gate 5** | **Production Infrastructure, Release Signing & Persistent Storage** | Requires persistent storage volume for SQLite DB (`DB_PATH`) & uploaded images (`UPLOAD_DIR`), production TLS/reverse proxy, strong `JWT_SECRET` + explicit `CORS_ORIGIN`, and production Android release signing keystore (replacing debug signing in `android/app/build.gradle.kts`). | Provision staging environment with persistent volume before external rollout. |

---

## 3. Environment-Blocked Verification Items (`NOT VERIFIED`)

1. **Physical Android Device / Emulator Runtime Smoke Test:** Zero Android devices or emulators were connected to the host (`flutter devices` / `adb devices -l` empty). On-device validation of Camera capture, GPS coordinates, `ConnectivityManager`, Android 13+ `POST_NOTIFICATIONS`, Android Keystore secure storage, and OS process-kill recovery remains **NOT VERIFIED** pending an attached Android device.
2. **Future Android Gradle/Kotlin Tooling Upgrade Advisory:** Flutter build output flagged future deprecation advisories for Gradle `9.3.1`, AGP `9.1.1`, and KGP `2.4.10`. Upgrading `android/settings.gradle.kts` / `gradle-wrapper.properties` should be approved alongside F2.2 / pre-release Android maintenance.
