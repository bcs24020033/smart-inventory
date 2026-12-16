# Smart Inventory — Remaining Blockers & Non-Engineering Prerequisites

- **Date:** 2026-12-16
- **Independent Engineering Blockers Remaining:** **0** (all technically independent and permitted work is complete and verified).
- **Governance & Hardware Release Blockers Remaining:** **6** (5 Owner Governance Gates + Physical Android Hardware verification).

## 1. Release Blockers Register

| Blocker ID | Blocker | Category | Current Status | Required Owner / External Action |
| --- | --- | --- | --- | --- |
| **BLK-GOV-01** | F2.1 Database Design Gate 1 | Governance | **PENDING** | Owner sign-off on `f2_1_database_design_revision_6.artifact.md` |
| **BLK-GOV-02** | Tier-2 Policy Ratification (43 OPEN items) | Governance | **PENDING** | Owner ratification of remaining Tier-2 operational/policy decisions |
| **BLK-GOV-03** | Backend SQLite Schema Normalization Alignment | Governance | **PENDING** | Owner approval before modifying `backend/src/db/schema.js` |
| **BLK-GOV-04** | F2.2 Drift Implementation Authorization | Governance | **BLOCKED BY GOVERNANCE** | Owner approval before implementing Drift SQLite in `lib/services/database_service.dart`, running `build_runner`, and migrating away from `LocalFileInventoryRepository` (note: Drift dependency declarations in `pubspec.yaml` pre-existed in untouched `hold-baseline-20261216`, with `0` `.g.dart`/`.drift` files generated) |
| **BLK-GOV-05** | Production Infrastructure, Release Signing & Persistent Storage | Governance / Ops | **BLOCKED BY GOVERNANCE** | Provision production host, TLS/reverse proxy, managed DB/backups, production `JWT_SECRET`/`CORS_ORIGIN`, HttpOnly cookie transport (`SEC-02`), and Android release signing keystore |
| **BLK-HW-01** | Physical Android Device Verification | Hardware QA | **NOT PHYSICALLY VERIFIED** | Connect a physical Android device over USB/wireless ADB to verify real camera hardware, GPS fix, biometric/keystore behavior, and thermal/touch ergonomics |

## 2. Explicit Scope Clarifications
- Local & Emulator technical demonstrations are **UNBLOCKED** (partially verified on Android 17 emulator only).
- Production deployment and Play Store / APK release distribution remain **BLOCKED** until `BLK-GOV-01` through `BLK-GOV-05` and `BLK-HW-01` are formally resolved.
- **Future Architecture Decision (Not Yet Authorized for Implementation):** Architecture A — Independent Admin Frontend + Independent Admin Backend + Shared Database.
