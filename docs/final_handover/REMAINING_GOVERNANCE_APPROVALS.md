# Smart Inventory — Remaining Owner Governance Approvals

All **5 Owner Governance Gates** remain **UNAPPROVED** as of 2026-12-16. No protected schema files, unapproved business policies, Drift generated files, Architecture A services, or production release artifacts have been created or altered.

---

## 1. Five Outstanding Owner Governance Gates

| Gate | Title | Current Status | Protected Scope / Blocking Impact |
| :--- | :--- | :--- | :--- |
| **Gate 1** | **F2.1 Database Design Tier-1 Drift Schema Sign-off** | **PENDING OWNER APPROVAL** | Blocks signing off the final normalized local Drift schema design (`lib/services/database_service.dart` protected). |
| **Gate 2** | **Tier-2 Policy Ratification — 43 OPEN Items** | **PENDING OWNER APPROVAL** | Blocks locking unapproved business-rule policies (e.g., retention windows, multi-currency/costing rules, expiry grace windows, approval thresholds, archival/deletion SLAs). |
| **Gate 3** | **Backend SQLite Schema Normalization Alignment** | **PENDING OWNER APPROVAL** | Blocks altering `backend/src/db/schema.js` to align backend tables/columns/migrations with the ratified Tier-1 schema. |
| **Gate 4** | **F2.2 Drift Implementation Authorization** | **PENDING OWNER APPROVAL** | Blocks adding Drift packages to `pubspec.yaml`, updating `android/settings.gradle.kts`, or generating `*.g.dart` / `*.drift` files (currently `DRIFT_GEN_COUNT = 0`). |
| **Gate 5** | **Production Infrastructure, TLS, Persistent Storage, Production Secrets, CORS & Android Release Signing** | **PENDING OWNER APPROVAL** | Blocks deploying to production, provisioning managed DB/object storage, configuring HTTPS/TLS termination, rotating production secrets, locking CORS origins, and generating Android release keystores / signed AABs. |

---

## 2. Future Architectural Decision (Not Implemented)

- **Architecture A — Independent Admin Frontend + Independent Admin Backend + Shared Database**
  - **Current State:** Documented as a **future owner decision only**; **NOT implemented**.
  - **Current Runtime Topology:** React Web Admin currently communicates directly with the shared Node.js backend (`/api/v1`) using strictly in-memory Bearer access/refresh tokens (`SEC-02`).
  - **Future Target (if approved under Gate 5 / Architecture A):** Introduce a dedicated Admin Backend service sharing the database with HttpOnly/Secure/SameSite cookie sessions + CSRF protection, eliminating browser-memory token exposure across full page refreshes.

---

## 3. Protected Files Integrity Verification

All 4 governance-protected files remain strictly unmodified:

| File | Verified SHA-256 |
| :--- | :--- |
| `lib/services/database_service.dart` | `802D6E8A1A6053CE0E9D0EE1422E7A356F0E3A393EFA3BAFC223988FBEE66B1F` |
| `pubspec.yaml` | `2D1A4CD8063036A42AEA7C4F8AA00DB818D9C86FD4EB8309107CFBCA7F6FE070` |
| `android/settings.gradle.kts` | `C83DE861FFA4F0BA8F833426CA3256641B4D3FB54E5DDF91B3306E4C5DB4F819` |
| `backend/src/db/schema.js` | `41CA14E49BE46A097BD03A9231B40BAAF288647DA43B2F8728557A8A3A923B91` |

---

## 4. Recommended Approval Sequence

1. **Ratify Gate 2 (43 OPEN Tier-2 Policies)** -> locks exact domain rules before schema freeze.
2. **Approve Gate 1 (F2.1 Tier-1 Schema) & Gate 3 (Backend Normalization)** -> locks relational parity between Mobile SQLite/Drift and Backend DB.
3. **Approve Gate 4 (F2.2 Drift Implementation)** -> authorizes `pubspec.yaml` updates, Drift DAOs, and generated code migration from the temporary local persistence layer.
4. **Decide Architecture A & Approve Gate 5** -> authorizes production deployment topology, HttpOnly cookie BFF (if Architecture A selected), TLS/secrets/CORS provisioning, and Android release signing.
