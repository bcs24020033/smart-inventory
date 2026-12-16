# Smart Inventory — Final Release Blockers Register

**Audit Date:** 2026-12-16  
**Audited Commit:** `31721a044972840c0325bad4912250c5b5619327` (`master`)

This register strictly separates **Pilot Handover Conditions** from **Production Release Hard Blockers** and **Non-Blocking Low Findings**.

---

## 1. Production Release Hard Blockers (Must Resolve Before Any Production Release)

| Blocker ID | Category | Severity | Status | Evidence & Required Resolution |
|---|---|---|---|---|
| **BLK-GOV-01** | Governance Gate 1 | **CRITICAL** | `UNAPPROVED` | F2.1 Tier-1 Drift Schema Rev 12A.6 has not received Owner approval. `lib/services/database_service.dart` remains a stub. |
| **BLK-GOV-02** | Governance Gate 2 | **CRITICAL** | `UNAPPROVED` | Tier-2 Policy Ratification (43 OPEN policy items) remains provisional (`GET /api/v1/health` returns `PROVISIONAL_UNTIL_F21_GATE_2_APPROVAL`). |
| **BLK-GOV-03** | Governance Gate 3 | **CRITICAL** | `UNAPPROVED` | Backend SQLite Schema Normalization Alignment has not been approved (`backend/src/db/schema.js` frozen). |
| **BLK-GOV-04** | Governance Gate 4 | **CRITICAL** | `UNAPPROVED` | F2.2 Drift Implementation Authorization is unapproved (`DRIFT_GEN_COUNT = 0`; mobile offline persistence relies on atomic JSON snapshots rather than Drift SQLite). |
| **BLK-GOV-05** | Governance Gate 5 | **CRITICAL** | `UNAPPROVED` | Production infrastructure, TLS termination, managed persistent storage, secret management, production CORS allowlists, and Android release signing are all unapproved/unprovisioned. |
| **BLK-ARCH-01** | Architecture A | **HIGH** | `NOT IMPLEMENTED` | Target Architecture A (isolated Admin Backend + separate User Backend excluding admin APIs + shared multi-service database) is not implemented. Current backend is a single monolithic Fastify service (`backend/src/app.js`). Requires explicit Owner decision to either authorize Architecture A split or formally waive it. |
| **BLK-SIGN-01** | Android Release Signing | **HIGH** | `BLOCKED (Gate 5)` | `android/app/build.gradle.kts` line 36 assigns `signingConfig = signingConfigs.getByName("debug")` to the `release` build type. Production keystore provisioning and release build verification are required. |
| **BLK-SEC-01** | Android Network Security | **MEDIUM** | `OPEN (Gate 5)` | `android/app/src/main/res/xml/network_security_config.xml` permits cleartext traffic for `10.0.2.2`, `localhost`, and `127.0.0.1` inside `src/main/`, which would be inherited by release builds unless overridden via a `src/release/` network security config forbidding all cleartext traffic. |
| **BLK-HW-01** | Physical Hardware QA | **HIGH** | `NOT VERIFIED` | Zero physical Android devices have been tested (`adb devices -l` shows emulator only). Real-device testing is required for Android Keystore/SecureStorage, OEM background restrictions, network switching, touch/display scaling, and camera/barcode peripherals. |
| **BLK-INFRA-01** | Single-Node Runtime Limits | **HIGH** | `OPEN (Gate 5)` | Local single-file SQLite (`node:sqlite`), local disk uploads, and in-memory rate limiting cannot safely scale horizontally or survive ephemeral container restarts without managed database, object storage, and distributed rate limiting. |
| **BLK-WEB-01** | Web Admin Session Architecture | **MEDIUM** | `OPEN (Gate 5 / Arch A)` | Web Admin uses memory-only tokens (no HttpOnly cookies / CSRF). Acceptable for local/pilot security posture, but browser refresh forces re-login; production should evaluate HttpOnly cookie + CSRF session architecture. |

---

## 2. Pilot Handover Conditions (Required for Scoped Pilot Acceptance)

The project is **CONDITIONALLY ACCEPTED** for Pilot Handover subject to these operational conditions:

1. **COND-PILOT-01 (Physical Android Verification):** Execute a structured smoke and offline-sync QA checklist on at least one physical Android device before handing APK builds to pilot operators.
2. **COND-PILOT-02 (Scale & Topology Guardrails):** Restrict pilot deployment to a single-instance backend with scheduled SQLite/upload backups and small-to-medium offline catalog sizes compatible with `LocalFileInventoryRepository` atomic JSON snapshots.
3. **COND-PILOT-03 (Operator Expectation on Web Admin Refresh):** Brief pilot admins that refreshing the Web Admin browser tab clears in-memory JWTs and requires re-login (by design for XSS protection in pre-cookie mode).
4. **COND-PILOT-04 (Provisional Policy Acknowledgement):** Pilot stakeholders must acknowledge that Tier-2 business rules remain provisional (`PROVISIONAL_UNTIL_F21_GATE_2_APPROVAL`) pending Gate 2 ratification.

---

## 3. Non-Blocking Low Findings (Audit Discrepancies — Not Fixed in Read-Only Audit)

| Finding ID | Severity | File & Line | Description |
|---|---|---|---|
| **LOW-DOC-01** | Low | `docs/final_handover/DEMONSTRATION_GUIDE.md` (line 24) | Documents health endpoint as `GET http://localhost:4000/health`; actual registered endpoint in `backend/src/app.js` (line 86) is `GET /api/v1/health`. |
| **LOW-DOC-02** | Low | `docs/final_handover/KNOWN_LIMITATIONS.md` (line 10) | Refers to mobile atomic JSON persistence class as `JsonFilePersistenceStore`; actual implemented class in `lib/data/repositories/local_file_inventory_repository.dart` is `LocalFileInventoryRepository`. |

*Note: In strict compliance with read-only audit rules, neither document was modified during this audit.*
