# Smart Inventory — Independent Architecture Compliance Report

**Audit Date:** 2026-12-16  
**Audited Commit:** `31721a044972840c0325bad4912250c5b5619327` (`master`)

---

## 1. Current Implemented Architecture (Observed in Source)

```text
Flutter Mobile App (lib/)     ──┐
                                ├──► Single Monolithic Node.js / Fastify Backend (backend/src/app.js, /api/v1/*)
React Web Admin (web_admin/)  ──┘            │
                                             ▼
                               Local SQLite DB (node:sqlite, WAL + Immutability Triggers)
```

- **Backend:** Single Fastify process (`backend/src/app.js`) mounting all route modules (`authRoutes`, `workspaceRoutes`, `inventoryRoutes`, `syncRoutes`, `reportRoutes`) under `/api/v1/*` against one local SQLite file (`backend/src/db/schema.js`).
- **Web Admin Authentication:** `SmartInventoryApiClient` (`web_admin/src/api/client.ts`) stores short-lived access and refresh tokens exclusively in JavaScript memory with single-flight refresh locking and zero `localStorage`/`sessionStorage` token writes (no HttpOnly cookies or CSRF double-submit protection).
- **Mobile Persistence:** Atomic JSON snapshots via `LocalFileInventoryRepository` (`lib/data/repositories/local_file_inventory_repository.dart`, wired in `lib/main.dart`) + `SecureStorageService` (`lib/services/secure_storage_service.dart`).

---

## 2. Target Architecture A Compliance Assessment

Target **Architecture A** specifies:
- `Flutter Mobile -> User Backend`
- `React Web Admin -> Independent Admin Backend`
- `Both -> Shared Business Database`

### Requirement-by-Requirement Verification

| Architecture A Requirement | Independent Status | Source Evidence |
|---|---|---|
| **Admin authentication is isolated** | **NOT IMPLEMENTED** | Both Flutter Mobile and React Web Admin authenticate through the exact same `/api/v1/auth/*` endpoints (`backend/src/routes/authRoutes.js`) and share the same `users` and `refresh_tokens` tables. |
| **Admin APIs are independent** | **NOT IMPLEMENTED** | Governance & admin endpoints (workspace archive/status, membership management, custom role definitions, audit logs) are registered in `backend/src/routes/workspaceRoutes.js` inside the same Fastify app instance (`backend/src/app.js`). |
| **User Backend excludes Admin-only APIs** | **NOT IMPLEMENTED** | There is only one monolithic backend service exposing both mobile user APIs and admin governance APIs on the same host/port. Separation relies solely on application-level RBAC middleware, not separate service deployment boundaries. |
| **Both services share the intended database** | **NOT IMPLEMENTED** | No second Admin Backend service exists to share a database with a User Backend. Furthermore, local single-file SQLite (`node:sqlite`) is unsuitable for multi-service / multi-node concurrent production writes without an approved database architecture migration. |
| **Security boundaries are enforced** | **PARTIALLY IMPLEMENTED** | **Implemented at Application/RBAC layer:** Tenant (`workspace_id`) isolation, live DB membership/role authorization, immediate `sid` session revocation, Bearer-only logout, production secret/CORS fail-fast, password bounds (`8..128`), append-only SQLite triggers, and isolated Guest read-only workspace (`WS_GUEST_DEMO`, `403 GUEST_READ_ONLY`).<br>**Not Implemented at Service/Session layer:** Separate User/Admin network & process isolation, dedicated admin auth realm, and HttpOnly cookie + CSRF Web Admin session isolation. |

**Overall Architecture A Verdict:** **NOT IMPLEMENTED** (Current system is a single monolithic backend with application-layer RBAC).

---

## 3. Mobile Persistence: Declared Dependencies vs. Actual Implementation

To avoid any ambiguity between declared packages and runtime code, each persistence mechanism was directly verified in `pubspec.yaml` and `lib/`:

| Persistence Layer | Declared in `pubspec.yaml`? | Implemented in `lib/`? | Verified Source Evidence |
|---|---|---|---|
| **Atomic JSON File Snapshots** | N/A (`dart:io` + `path_provider`) | **YES — IMPLEMENTED** | `LocalFileInventoryRepository` in `lib/data/repositories/local_file_inventory_repository.dart`, wired in `lib/main.dart` to `smart_inventory_offline_state_v2.json` (`schemaVersion: 2`, writes `.tmp` with `flush: true`, then `tmp.rename(_stateFile.path)`). *(Note: `KNOWN_LIMITATIONS.md` line 10 misnames this class as `JsonFilePersistenceStore` — logged as `LOW-DOC-02`.)* |
| **FlutterSecureStorage** | **YES** (`flutter_secure_storage`) | **YES — IMPLEMENTED** | `SecureStorageService` in `lib/services/secure_storage_service.dart` wraps `package:flutter_secure_storage/flutter_secure_storage.dart` for auth tokens and session persistence. |
| **Drift (Local SQLite ORM)** | **YES** (`drift: ^2.24.0`, `sqlite3_flutter_libs: ^0.5.28`, `drift_dev: ^2.24.0`, `build_runner: ^2.4.15`) | **NO — NOT IMPLEMENTED** | `lib/services/database_service.dart` is a 23-line untouched stub; zero `package:drift` imports exist anywhere in `lib/`; `DRIFT_GEN_COUNT = 0` (`0` `*.g.dart` or `*.drift` files). Intentionally deferred pending Owner Governance Gates 1 & 4 (`UNAPPROVED`). |

---

## 4. Architectural Risks & Migration Implications

1. **Architecture A Decision Pending:** If the owner requires strict Architecture A separation before production, the monolithic backend must be split into a User Backend (Flutter-facing, excluding admin governance routes) and an independent Admin Backend (Web Admin-facing, with isolated admin auth/session controls) backed by a shared multi-connection production database (e.g., PostgreSQL).
2. **Pre-Drift JSON Snapshot Scaling:** `LocalFileInventoryRepository` is safe and atomic for demos and small-to-medium offline catalogs, but full-snapshot JSON serialization does not scale to large enterprise datasets or relational local queries until Gates 1 & 4 authorize Drift implementation.
3. **Web Admin Session Persistence:** Memory-only JWTs eliminate Web Storage XSS token theft, but refreshing the page logs out the operator. Production Web Admin deployments should adopt HttpOnly/Secure/SameSite cookies with CSRF protection once Gate 5 and Architecture A are ratified.
