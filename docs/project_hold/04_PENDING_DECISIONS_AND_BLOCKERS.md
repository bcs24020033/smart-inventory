# 04 — Pending Owner Decisions, Unverified Hardware & Release Blockers

- **Date:** `2026-12-16`
- **Project Status:** **ON HOLD — PRESERVED**
- **Open Engineering / Code Defects:** `0` (`0` Critical, `0` High, `0` Medium, `0` Low)
- **Open Governance & Infrastructure Blockers:** **5 Owner Gates + Physical Android Hardware QA**

---

## 1. Five Outstanding Owner Governance Gates (All Pending Written Sign-Off)

Engineering strictly preserved all governance gates and **did not fabricate or assume approval** for any item below:

| Gate | Governance Decision | Current Status | What Remains Blocked Until Approved |
| :---: | :--- | :---: | :--- |
| **Gate 1** | **F2.1 Database Design Sign-Off (Revision 12A.6)** | `PENDING OWNER APPROVAL` | Locking the Tier-1 Drift local database schema (`D01`–`D30`, `RBAC-01`–`03`, `CM-01`–`08`, Groups A/B/C). |
| **Gate 2** | **Tier-2 Policy Ratification (43 Revision 12A.6 OPEN Items)** | `PENDING OWNER APPROVAL` | Replacing provisional defaults (`PROVISIONAL_TIER2_POLICY`: 5-min reservation lease TTL, 30-day expiry window, audit retention, etc.) with ratified v1.0 business policies, and deferring/scoping the 8 Tier-3 post-v1 items. |
| **Gate 3** | **Backend SQLite Normalization Alignment** | `PENDING OWNER APPROVAL` | Confirming whether the current 20-table pragmatic SQLite schema (`backend/src/db/schema.js`) is accepted for v1.0 or must be normalized column-for-column with Drift F2.1 (`D12` packaging split, normalized transfer/line/snapshot tables). |
| **Gate 4** | **F2.2 Drift Implementation Authorization** | `PENDING OWNER APPROVAL` | Authorizing edits to `pubspec.yaml` (Drift + `build_runner`), implementing `lib/services/database_service.dart`, generating `.g.dart` DAOs, and swapping `LocalFileInventoryRepository` to `DriftInventoryRepository` behind `IInventoryRepository`. |
| **Gate 5** | **Production Infrastructure, Release Signing & Persistent Storage** | `PENDING OWNER APPROVAL` | Provisioning production hosting, TLS/HTTPS reverse proxy, persistent volumes (`DB_PATH`, `UPLOAD_DIR`), production `JWT_SECRET` & explicit `CORS_ORIGIN`, and Android release signing keystore (replacing debug signing in `android/app/build.gradle.kts`). |

---

## 2. Decision Dependency Map

```mermaid
flowchart TD
    G1["Gate 1: F2.1 Tier-1 Schema Sign-Off"] --> G4["Gate 4: F2.2 Drift Authorization"]
    G2["Gate 2: Tier-2 43 OPEN Policy Items"] --> G3["Gate 3: Backend SQLite Normalization Decision"]
    G1 --> G3
    G2 --> G4
    G3 --> G5["Gate 5: Prod Hosting, Signing & Storage"]
    G4 --> G5
    HW["Physical Android Device Hardware QA"] --> REL["Production Release Sign-Off"]
    G5 --> REL
```

- **Gate 4 (Drift F2.2)** cannot begin until **Gate 1** (and ideally **Gate 2**) is signed off, because Drift table definitions and generated DAOs depend on the locked F2.1 schema.
- **Gate 3** determines whether backend schema/API migrations are needed before production data is created under **Gate 5**.
- **Physical Android Hardware QA** can be executed independently at any time (even prior to Gate 4) using the preserved `app-debug.apk`, and must be re-executed on a release-signed build once **Gate 5** is complete.

---

## 3. Physical Android Verification Status (`NOT VERIFIED`)

> **Truthful Disclosure:** Although a live smoke check succeeded on an **Android 17 (API 37) emulator (`emulator-5554`)** on `2026-12-16` (confirming live login, `WS_APEX` sync pull, all 5 tabs, Dark Mode, and `Check Network`), **physical Android device verification remains `NOT VERIFIED`**.

| Hardware / OS Verification Area | Emulator Smoke Check (`2026-12-16`) | Physical Android Hardware | Pre-Release Action Required |
| :--- | :---: | :---: | :--- |
| Cold startup & login persistence (`FlutterSecureStorage` / Keystore) | Observed on API 37 emulator | **NOT VERIFIED** | Verify hardware-backed Android Keystore across device reboot & app kill |
| Real Camera photo capture (`capturePhotoBase64`) + multipart upload | Not tested | **NOT VERIFIED** | Grant runtime `CAMERA` permission, capture real photo, verify upload to `/uploads` |
| Real GPS location capture (`getCurrentLocation`) | Not tested | **NOT VERIFIED** | Grant runtime location permission, confirm real GPS fix in Location sheet & Admin panel |
| Physical Airplane Mode / Wi-Fi drop & reconnect sync | Not tested | **NOT VERIFIED** | Queue offline stock mutation in Airplane Mode, reconnect, confirm auto-sync & ACK |
| Android 13+ Local Notifications (`POST_NOTIFICATIONS`) | Not tested | **NOT VERIFIED** | Grant notification permission and verify system shade notification delivery |
| OS low-memory process kill + offline queue recovery | Not tested | **NOT VERIFIED** | Force-stop app with pending offline mutation and confirm persistence on relaunch |
| Release-signed APK / AAB verification | Not tested (Debug APK only) | **NOT VERIFIED** | Build & test release-signed artifact after Gate 5 keystore setup |

---

## 4. Maintenance Advisory (Deferred During Freeze)

- **Android Gradle / AGP / Kotlin Tooling Deprecation Notices:** Flutter debug builds noted upcoming deprecation advisories for Gradle `9.3.1`, AGP `9.1.1`, and KGP `2.4.10`. Because `android/settings.gradle.kts` is a governance-protected file, no toolchain upgrade was performed. Schedule this upgrade under explicit owner approval when resuming pre-release Android hardening.
- **No Git Repository:** Version control (`git init` + remote repository) should be established as the very first administrative action before any code changes occur post-hold.
