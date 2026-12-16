# SMART INVENTORY — OWNER GOVERNANCE DECISION PACKAGE

**Prepared For:** Project Owner / Final Authority  
**Prepared By:** Autonomous Engineering & QA Lead  
**Date:** 2026-12-15  
**Governance Status:** **OWNER APPROVAL REQUIRED** *(No decisions below have been unilaterally resolved or fabricated by engineering.)*

---

## 1. Purpose

While all **25 technical/security defects** identified in the Final Independent Acceptance Audit are closed and verified, **5 formal governance & infrastructure gates** remain strictly under Project Owner authority. Engineering preserved all database governance boundaries (`lib/services/database_service.dart`, `pubspec.yaml`, `android/settings.gradle.kts` unchanged; 0 Drift `.g.dart`/`.drift` files generated).

This package presents each open decision concisely with recommended options and exact impact so the Owner can record formal sign-off.

---

## 2. Decision Items Requiring Owner Sign-Off

### Decision Gate 1 — F2.1 Database Design Gate 1 Approval (Revision 12A.6)
- **Current State:** `OWNER APPROVAL REQUIRED`
- **What Is Blocked:** Formal lock of the Tier-1 Drift entity schema and transition from `LocalFileInventoryRepository` (JSON atomic persistence) to Drift SQLite DAOs.
- **Recommended Action:** Review and approve `f2_1_database_design_revision_6` (Revision 12A.6) Tier-1 confirmed schema (D01–D30, RBAC-01–RBAC-03, CM-01–CM-08, Groups A/B/C).
- **Decision:** `[ ] APPROVED` / `[ ] REVISIONS REQUESTED`

### Decision Gate 2 — Tier-2 Gate 2 Resolution (43 Revision 12A.6 OPEN Policy Items)
- **Current State:** `OWNER APPROVAL REQUIRED`
- **Context:** 43 Tier-2 policy items currently operate under provisional engineering defaults (documented in `backend/src/config/policy.js` and `lib/core/domain/`). Key policy choices include:
  - Reservation lease TTL (currently provisional 5 minutes under D06).
  - Expiry warning lead window (currently provisional 30 days under D05).
  - Post-revocation audit retention duration & legal purge policy (D02 / D08).
  - Exact custom-role delegation limits beyond `OWNER` (`OPEN-WS-07` currently enforced as OWNER-only).
- **Recommended Action:** Confirm provisional defaults as v1 baseline or specify overrides before locking v1.0 production schema.
- **Decision:** `[ ] CONFIRM PROVISIONAL DEFAULTS AS V1` / `[ ] CUSTOM OVERRIDES ATTACHED`

### Decision Gate 3 — Backend SQLite Schema Normalization Alignment
- **Current State:** `OWNER APPROVAL REQUIRED`
- **Context:** The live Node.js SQLite backend (`backend/src/db/schema.js`) enforces all Revision 12A.6 invariants (scaled-integer exact math, append-only triggers, Groups A/B/C, D20 `TRANSFER_VARIANCE` ledger rows, D24/D27 idempotency), using a pragmatic central schema. Confirm whether the central SQLite schema is accepted as-is for v1 or whether strict column-by-column parity with Drift F2.1 naming is required prior to F2.2.
- **Recommended Action:** Accept current central SQLite schema for v1.0 and map cleanly via `ServerSnapshotMapper` (already verified live end-to-end).
- **Decision:** `[ ] ACCEPT CURRENT CENTRAL SCHEMA FOR V1` / `[ ] REQUIRE FULL NORMALIZATION PASS`

### Decision Gate 4 — F2.2 Drift Implementation Authorization
- **Current State:** `OWNER APPROVAL REQUIRED` (Depends on Gate 1)
- **What Is Blocked:** Updating `pubspec.yaml` (Drift + `build_runner`), implementing `lib/services/database_service.dart`, generating `.g.dart` DAOs, and migrating `LocalFileInventoryRepository` -> `DriftInventoryRepository` behind the existing async `IInventoryRepository` contract.
- **Note:** Because all ViewModels already depend strictly on the async `IInventoryRepository` contract and `LocalFileInventoryRepository` now passes full cold-restart offline persistence tests (`FAUD-HIGH-01`), F2.2 migration can proceed with zero UI/ViewModel rewrites once authorized.
- **Decision:** `[ ] AUTHORIZE F2.2 DRIFT START` / `[ ] DEFER TO POST-DEMO`

### Decision Gate 5 — Production Hosting, Persistent Storage & Physical Android Device QA
- **Current State:** `OWNER APPROVAL REQUIRED` + `ANDROID DEVICE NOT VERIFIED`
- **Context:**
  1. SQLite database (`DB_PATH`) and uploaded product images (`UPLOAD_DIR`) must reside on a persistent volume (e.g., mounted disk/PVC or managed database + object storage) — **not** ephemeral container disk.
  2. Production deployment requires setting `NODE_ENV=production`, a strong random `JWT_SECRET` (>= 32 chars), explicit `CORS_ORIGIN` (no `*`), and leaving `SEED_DEMO` unset/false.
  3. Because no physical Android device or emulator was connected in this workstation environment, schedule a 15-minute physical Android device smoke test covering Camera photo capture, GPS tagging, ConnectivityManager offline toggle, and Local Notifications before external release.
- **Decision:** `[ ] APPROVED FOR STAGING DEPLOYMENT` / `[ ] HOLD PENDING DEVICE QA`

---

## 3. Governance Boundary Compliance Attestation

Verified at end of remediation (`2026-12-15`):
- `lib/services/database_service.dart` — **UNMODIFIED** (SHA-256 `802D6E8A1A6053CE0E9D0EE1422E7A356F0E3A393EFA3BAFC223988FBEE66B1F`)
- `pubspec.yaml` — **UNMODIFIED** (SHA-256 `2D1A4CD8063036A42AEA7C4F8AA00DB818D9C86FD4EB8309107CFBCA7F6FE070`)
- `android/settings.gradle.kts` — **UNMODIFIED** (SHA-256 `C83DE861FFA4F0BA8F833426CA3256641B4D3FB54E5DDF91B3306E4C5DB4F819`)
- Generated `.g.dart` / `.drift` files — **0**
- Historical audit & execution reports — **UNMODIFIED**
