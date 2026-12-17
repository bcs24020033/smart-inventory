# Smart Inventory — Final Whole-Project Audit Report

**Audit Date:** `2026-12-17`  
**Project:** Smart Inventory — Offline-First Inventory & Expiration Tracker  
**Course:** CSS3344 Mobile Application Development  
**Repository:** `https://github.com/bcs24020033/smart-inventory`  
**Local Path:** `C:\Users\Ling\StudioProjects\smart_inventory`  
**Verified Git Branch:** `feature/streamlit-web-admin-migration` (local-only; no upstream tracking branch set)  
**Verified Git HEAD:** `b1bf23630ecec97c9072854cf85f5b2f7f5f3746`  
**Base `main` / `origin/main`:** `7b19f77`

---

## 1. Executive Summary & Overall Project Status

| Domain | Audit Verdict | Summary |
|---|---|---|
| **Flutter Android Mobile App (`lib/`, `android/`)** | **PASS (12/12 criteria implemented)** | All 6 essential MAD features and all 12 audited mobile capabilities are implemented in source code and covered by `116` passing Flutter automated tests (`0` analyze errors/warnings). |
| **Node.js Dual Backend (`backend/`)** | **PASS (10/10 criteria implemented; 1 partial upload branch documented)** | Architecture A dual-backend separation (`:4000` User / `:4001` Admin), JWT audience separation, RBAC, workspace isolation, and full route-level PostgreSQL RLS runtime adoption (`44` workspace-scoped endpoints / `78` registrations) verified with `42/42` passing tests (`0` npm audit vulnerabilities). |
| **Python Streamlit Web Admin (`streamlit_admin/`)** | **PASS (8/8 criteria implemented; 1 minor code note)** | 11-page admin portal with per-session state isolation, scrypt + optional GoTrue auth, live session revocation check, RLS transaction wiring, CSV formula neutralization, and `33/33` passing pytest tests. |
| **Security & RLS Remediation (`SEC-ST-003`)** | **CONDITIONALLY COMPLETE (Production Activation NOT APPROVED)** | Application code and isolated PostgreSQL 17 regression (`16/16` scenarios) pass completely; documentation route-count discrepancy (`30` vs `44`) is reconciled. Production Supabase activation (`proposed_004`, `proposed_005`, `DB_USE_APP_ROLE=true`) remains **NOT APPROVED** pending explicit owner authorization. |
| **Technical Report (`docs/final_handover/MAD_TECHNICAL_REPORT.md` & `.pdf`)** | **NEEDS UPDATE BEFORE SUBMISSION** | Existing report reflects the pre-migration React Web Admin baseline (`172/172` tests), retains intentional team-member placeholders, and lacks embedded UI screenshots, dedicated Security/Limitations/Conclusion/References sections, and Streamlit + SEC-ST-003 documentation. **Missing evidence is distinct from implementation defects.** |
| **Public Cloud Deployment & GitHub Sync** | **NOT YET PUBLISHED / DEPLOYED** | Hosting artifacts are prepared (`backend/Dockerfile`, `streamlit_admin/`, `render.yaml` needs Streamlit update). `feature/streamlit-web-admin-migration` and uncommitted security/audit changes have not been committed or pushed to `origin`, and no public web/backend URLs are live yet. |

**Overall Project Status:** **ENGINEERING IMPLEMENTATION COMPLETE — CONDITIONALLY READY FOR FINAL SUBMISSION** (blocked on owner actions: technical report update + real screenshots/team info, Git commit/push decision, optional public deployment, and optional production RLS SQL approval).

---

## 2. Flutter Mobile Application Audit (12 / 12 Criteria)

Direct source inspection across `lib/` and `android/app/src/main/kotlin/com/smartinventory/smart_inventory/MainActivity.kt`:

| # | Audit Criterion | Status | Verified Implementation Evidence |
|---|---|---|---|
| 1 | **Secure Authentication System** | **PASS** | `lib/services/auth_service_impl.dart`, `lib/services/secure_storage_service.dart` (`FlutterSecureStorage`), `lib/features/auth/login_view.dart`. Dual login portals (`AuthRealm.user` -> `:4000`, `AuthRealm.admin` -> `:4001`) with realm-isolated storage keys, login/register/guest/refresh/logout/change-password, and `allowLocalFallback: false` when `useLiveHttpTransport: true` (`lib/main.dart`). |
| 2 | **MVVM / `ChangeNotifier` Architecture** | **PASS** | `lib/main.dart` wires `MultiProvider` over 6 `ChangeNotifier` ViewModels (`ThemeViewModel`, `AuthWorkspaceViewModel`, `AdminPortalViewModel`, `InventoryViewModel`, `OperationsViewModel`, `SyncViewModel`) cleanly decoupled from views and repository/service contracts. |
| 3 | **Dashboard** | **PASS** | `lib/features/dashboard/dashboard_view.dart` and `lib/features/admin/mobile_admin_console_view.dart` render reactive KPI cards, FEFO expiry alerts (`EXPIRED` vs `Exp in Xd`), pull-to-refresh sync, quick actions, and adaptive bottom-nav / `NavigationRail` (`lib/features/shell/app_shell_view.dart`). |
| 4 | **Location-Aware Functionality** | **PASS** | Native Android Kotlin `LocationManager` (`MainActivity.kt#deliverCurrentOrLastLocation`, API 30+ `getCurrentLocation` with 4s timeout + `getLastKnownLocation` fallback) exposed over `MethodChannel('com.smartinventory/device_features')` via `lib/services/device_features_service.dart`, paired with pure-Dart Haversine distance/bearing (`lib/core/domain/geo_distance.dart`) and interactive facility map (`lib/features/inventory/facility_locator_sheet.dart`). |
| 5 | **Camera / Gallery Data Submission** | **PASS** | Native Android `MediaStore.ACTION_IMAGE_CAPTURE` and `ACTION_PICK_IMAGES` / `ACTION_GET_CONTENT` in `MainActivity.kt` with `<=1024px` JPEG downscaling (`decodeScaledJpegBase64`), wired through `DeviceFeaturesService.capturePhotoBase64()` / `pickPhotoFromGalleryBase64()` into `lib/features/inventory/catalog_form_sheets.dart` and `/uploads/images`. |
| 6 | **Input Validation** | **PASS** | Form validators across `login_view.dart` (email/password/confirm-password), `catalog_form_sheets.dart` (SKU, name, barcode, numeric thresholds), `movement_form_sheet.dart` / `transfer_sheets.dart`, plus exact fixed-point validation in `lib/core/domain/quantity_math.dart`. |
| 7 | **SQLite + Drift Local Storage** | **PASS** | `lib/data/local/app_database.dart` (`SmartInventoryDatabase`, `schemaVersion = 2`, `21` tables, `3` DAOs: `CatalogAndWorkspaceDao`, `InventoryLedgerDao`, `SyncQueueDao`, WAL mode, `PRAGMA foreign_keys = ON`, `v1 -> v2` migration, partial unique indexes, `verifyIntegrity()` + corrupt DB quarantine in `lib/services/database_service.dart`). |
| 8 | **Offline Caching** | **PASS** | `lib/data/repositories/drift_inventory_repository.dart` persists full workspace catalog, batches, balances, reservations, transactions, transfers, audit logs, and notifications locally in `smart_inventory_drift_v2.sqlite` (`lib/main.dart`). |
| 9 | **Offline Synchronization Queue** | **PASS** | `lib/core/domain/sync_queue_scheduler.dart` + `lib/services/offline_sync_engine.dart` implement FIFO `sync_queue_items`, idempotency keys, SHA-256 payload hashes (`lib/core/domain/sha256.dart`), incremental `?since=` pulls, `409` conflict resolution, and auto-sync driven by Android `ConnectivityManager.NetworkCallback` (`EventChannel('com.smartinventory/connectivity_events')`). |
| 10 | **Asynchronous Notifications** | **PASS** | `lib/viewmodels/sync_viewmodel.dart` emits asynchronous `SyncNotificationEvent` updates, triggers native Android `NotificationCompat` alerts (`MainActivity.kt`, channel `smart_inventory_alerts`, `POST_NOTIFICATIONS` runtime check), and displays floating SnackBars in `app_shell_view.dart`. |
| 11 | **Light and Dark Themes** | **PASS** | `lib/core/theme/app_theme.dart` (`AppTheme.lightTheme` and `AppTheme.darkTheme`), `lib/viewmodels/theme_viewmodel.dart` (persisted via `ISecureStorageService`), verified across phone (`360x640`) and tablet (`1024x768`) widget tests. |
| 12 | **Error Handling & Loading States** | **PASS** | `lib/viewmodels/error_formatter.dart` sanitizes domain/API/format exceptions into user-readable messages; `lib/services/api_exceptions.dart` provides typed HTTP exceptions; ViewModels expose loading/error state flags consumed across all views. |

### Six Essential MAD Features Summary
All **6 / 6** essential MAD features are implemented and verified by automated unit/widget tests:
1. Secure Authentication (including Dual User/Admin Login) — **IMPLEMENTED & VERIFIED**
2. MVVM Reactive Dashboard & Mobile Admin Console — **IMPLEMENTED & VERIFIED**
3. Location-Aware GPS Nearest Facility Locator — **IMPLEMENTED & VERIFIED**
4. Interactive Data Submission (Camera/Gallery + Input Validation) — **IMPLEMENTED & VERIFIED**
5. SQLite + Drift v2 Offline Persistence & FIFO Sync Queue — **IMPLEMENTED & VERIFIED**
6. Asynchronous Notifications (In-App + Native Android Channel) — **IMPLEMENTED & VERIFIED**

---

## 3. Node.js Dual Backend Audit (10 / 10 Criteria)

Verified directly from `backend/src/` and reconciled in `docs/final_security/SEC_ST_003_DOCUMENTATION_CONSISTENCY_AUDIT.md`:

| # | Audit Criterion | Status | Verified Implementation Evidence |
|---|---|---|---|
| 1 | **Authentication & Authorization** | **PASS** | `backend/src/routes/authRoutes.js` + `backend/src/security/auth.js`: scrypt password hashing, 128-char password max-length guard, refresh rotation, immediate access-token revocation on logout and password change (`SEC-01`), bounded rate limiting (`SEC-04`), production guest disablement (`SEC-03`). |
| 2 | **User / Admin Separation** | **PASS** | `backend/src/server.js` (`serviceRole: 'user'`, `:4000`, `46` routes; excludes `/admin/*` and `audit` CSV) vs `backend/src/adminServer.js` (`serviceRole: 'admin'`, `:4001`, `52` routes; excludes `/sync/*`, rejects `STAFF`/`GUEST`/`register` with `403`). |
| 3 | **JWT Audience Separation** | **PASS** | `backend/src/config/env.js`: distinct `USER_JWT_SECRET` / `ADMIN_JWT_SECRET` (production fail-fast rejects identical or `<32`-char secrets), distinct audiences (`smart-inventory-user` vs `smart-inventory-admin`) and refresh prefixes (`rft_u_` vs `rft_a_`). |
| 4 | **RBAC** | **PASS** | `backend/src/security/rbac.js`: live membership/status/role resolution on every request, OWNER-only workspace status/custom-role/governance controls (`RBAC-01`, `OPEN-WS-07`), dual-control disposal approval (`RBAC-02`), permission allowlist, sole-owner protection. |
| 5 | **Workspace Isolation** | **PASS** | Route param vs header workspace mismatch checks (`FAUD-CRIT-02`), cross-workspace FK reference guards, and PostgreSQL RLS policies across all `21` tenant-scoped tables. |
| 6 | **RLS Runtime Integration** | **PASS** *(isolated PG17; prod unapproved)* | `backend/src/db/databaseAdapter.js` (`runWithRlsContext`) + `backend/src/security/rbac.js` (`withAuthorizedWorkspace`): `43` unconditionally RLS-scoped + `1` dual-branch upload endpoint (`44` workspace-scoped endpoints / `78` registrations) execute `SET LOCAL ROLE smart_inventory_app` + transaction-local `app.current_workspace_id` and `app.current_user_id` when `DB_USE_APP_ROLE=true`. |
| 7 | **REST API Functionality** | **PASS** | `54` unique `(METHOD, path)` endpoints across `45` path templates covering Auth, Workspaces, Catalog, Inventory, Transfers, Reservations, Reversals, Reports/CSV, Uploads, Sync, and Admin Governance. |
| 8 | **Upload Authorization** | **PARTIAL** *(intentional design)* | `POST /api/v1/uploads/images` requires Bearer + `withAuthorizedWorkspace` RLS + magic-byte validation (`5 MB` max). `GET /api/v1/uploads/:fileId` enforces Bearer + RLS on the JWT branch and workspace-bound HMAC signature + expiry (`<=15m`) on the non-user signed-URL branch (does not re-verify live user membership). |
| 9 | **Sync Handling** | **PASS** | `backend/src/routes/syncRoutes.js`: `GET /sync/pull` (`?since=` incremental cursor) and `POST /sync/mutations` (`Idempotency-Key` + `X-Payload-Hash` replay protection, `409` conflict reporting, archived workspace `423` guard), all inside `withAuthorizedWorkspace`. |
| 10 | **Error Responses & Validation** | **PASS** | Structured JSON errors (`code`, `message`) with proper HTTP status codes (`400`, `401`, `403`, `404`, `409`, `410`, `422`, `423`, `429`), optimistic lock `If-Match`, and formula-injection CSV neutralization. |

---

## 4. Python Streamlit Web Admin Audit (8 / 8 Criteria)

Verified directly from `streamlit_admin/`:

| # | Audit Criterion | Status | Verified Implementation Evidence |
|---|---|---|---|
| 1 | **Streamlit Application Startup** | **PASS** | `streamlit_admin/app.py` configures `sys.path`, `st.set_page_config`, theme injection (`components/styles.py`), and stateless `@st.cache_resource` DB pool initialization (`_cached_pg_services`) with zero user auth state cached globally. Compiles cleanly (`python -m compileall -q streamlit_admin`). |
| 2 | **Admin Authentication** | **PASS** | `streamlit_admin/services/auth_service.py`: Node-compatible scrypt verification (`utils/crypto.py`), 128-char password limit (`SEC-ST-004`), bounded rate limiter with constant-work dummy scrypt (`SEC-ST-005`), optional Supabase GoTrue bridge (`SEC-ST-006`), per-browser-session `st.session_state` isolation + idle timeout (`auth/session.py`). |
| 3 | **Authorized Role Enforcement** | **PASS** | `OWNER`, `ADMIN`, and `MANAGER` permitted; `STAFF`, `GUEST`, and disabled accounts rejected; live session re-verified on every page render (`verify_live_session`) so revoked admins are immediately logged out; sidebar HTML escaped (`SEC-ST-001`). |
| 4 | **Workspace-Scoped Access** | **PASS** | `streamlit_admin/services/supabase_client.py`: workspace transactions execute `SET LOCAL ROLE smart_inventory_app` + `set_config('app.current_workspace_id' / 'app.current_user_id', ..., true)` when `DB_USE_APP_ROLE=true`; pre-workspace bootstrap explicitly uses `force_app_role=False` (`RLS-DEF-001`). Cross-workspace FK checks enforced (`SEC-ST-002`). |
| 5 | **Dashboard & Management Pages** | **PASS** | All `11` pages implemented under `streamlit_admin/pages/`: `dashboard.py`, `inventory.py`, `products.py`, `categories.py`, `warehouses.py`, `stock_movements.py`, `expiration.py`, `users.py`, `workspaces.py`, `reports.py`, `audit_logs.py` (audit nav gated by `audit:read`). |
| 6 | **Data Operations** | **PASS** | Full CRUD, fixed-point math (`utils/quantity_math.py`), quarantine rules (`D05`), dual-control disposals (`RBAC-02`), reversals (`OPEN-REV-04`), reservations, transfers with `D20` variance, optimistic locking, and formula-safe CSV exports (`utils/csv_export.py`). *Minor non-blocking note:* `admin_service.py:176` (`update_workspace_status`) checks `actor.role != "OWNER"` before `UPDATE workspaces` but does not assert `rowcount > 0`. |
| 7 | **Error Handling** | **PASS** | `components/ui.py` (`handle_action_error`), `config.toml` (`showErrorDetails = "none"`), clean domain exceptions (`DomainError`), pool rollback & broken-connection eviction (`supabase_client.py`). |
| 8 | **Deployment Configuration** | **PASS (with conditions)** | `streamlit_admin/requirements.txt`, `streamlit_admin/.streamlit/config.toml`, `streamlit_admin/.streamlit/secrets.toml.example`, `streamlit_admin/README.md`, and `.gitignore` exclusions exist. See `SMART_INVENTORY_DEPLOYMENT_READINESS.md` for Streamlit Community Cloud root-config and `DB_USE_APP_ROLE` conditions. |

---

## 5. Technical Report Audit (14-Point Inspection)

**Inspected Files:**
- `docs/final_handover/MAD_TECHNICAL_REPORT.md` (`177` lines)
- `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf` (`386,722` bytes, last modified `2026-12-16`)

**Crucial Distinction:** Every gap below is **documentation staleness or missing evidence** — **NOT an application implementation defect**. No screenshots, test runs, or team histories were invented.

| # | Required Report Section | Present in `MAD_TECHNICAL_REPORT.md`? | Status | Exact Finding (Missing Evidence vs. Stale Content) |
|---|---|---|---|---|
| 1 | **Project objectives** | Yes (§1.3) | **STALE (needs refresh)** | Lists React Web Admin (`:5173`) instead of current Streamlit Web Admin (`streamlit_admin/`). |
| 2 | **Scope** | Implicit (§1.2–§1.4) | **PARTIAL** | No explicit In-Scope / Out-of-Scope boundary subsection. |
| 3 | **Architecture** | Yes (§4) | **STALE (needs refresh)** | ASCII diagram shows React Web Admin (`:5173 -> :4001`) only; does not reflect Streamlit Web Admin direct PostgreSQL architecture or SEC-ST-003 runtime RLS role governance. |
| 4 | **Requirements** | Implicit (§1.3, §2) | **PARTIAL** | Summarized via 6 MAD features; lacks formal enumerated Functional (FR) & Non-Functional (NFR) requirements table. |
| 5 | **Database design** | Summary only (§4) | **MISSING EVIDENCE (in report)** | High-level stats (`26 tables`, `21 Drift tables`) are included, but ERD & table specifications reside in `docs/database/FINAL_ERD.md` and `POSTGRESQL_SCHEMA.md` rather than inside the technical report itself. |
| 6 | **Implementation** | Yes (§2, §3, §6) | **STALE (Web Admin)** | Mobile & Dual Backend sections are thorough; Web Admin section describes legacy React portal instead of the 11-page Streamlit Web Admin. |
| 7 | **Screenshots and evidence** | **No** | **MISSING EVIDENCE** | Zero embedded screenshots of Flutter Android screens (User/Admin Login, Dashboard, GPS Map, Camera/Gallery, Offline Sync, Light/Dark) or Streamlit Web Admin pages. Also team member table (§1.1) intentionally contains `[Group Member 1..4 Name]` / `[Student ID]` placeholders awaiting real student input. |
| 8 | **Testing methodology** | Minimal (§5) | **PARTIAL** | Presents execution summary table, but lacks formal test strategy description (unit/widget/integration/RLS security/UAT methodology). |
| 9 | **Test results** | Yes (§5) | **STALE (needs refresh)** | Reports prior `172/172` numbers (`35` backend, `21` web_admin, `115` Flutter, `1` E2E); must be updated to freshly verified results (`42/42` backend, `33/33` Streamlit, `16/16` isolated PG17 RLS, `116` pass / `1` skip Flutter, `21/21` legacy web_admin). |
| 10 | **Security design** | Scattered (§2, §4) | **PARTIAL / STALE** | Covers JWT realms, scrypt, and RLS policies briefly; lacks dedicated Security Design section and SEC-ST-003 runtime role remediation + production activation gate status. |
| 11 | **Limitations** | Brief rows (§5) | **PARTIAL** | Mentions unactivated cloud hosting & pending physical handset QA in table rows; lacks dedicated Limitations section (including `DB_USE_APP_ROLE=false` production governance status, debug APK release signing TODO, and signed-URL upload semantics). |
| 12 | **Conclusion** | **No** | **MISSING SECTION** | Report ends abruptly at §7 Deliverables Checklist with no Conclusion section. |
| 13 | **References** | **No** | **MISSING SECTION** | No academic/technical References section (Flutter, Drift, Fastify, PostgreSQL RLS, Supabase, Streamlit). |
| 14 | **GitHub repository information** | Yes (Header & §7) | **PARTIAL** | Correct URL (`https://github.com/bcs24020033/smart-inventory`), but does not state current branch (`feature/streamlit-web-admin-migration`) vs `origin/main` (`7b19f77`) sync state. |

*Note on PDF:* `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf` was generated before the Streamlit Web Admin + SEC-ST-003 remediation updates and must be regenerated after the owner fills team details, captures screenshots, and updates `MAD_TECHNICAL_REPORT.md`.

---

## 6. Known Defects, Limitations & Non-Blocking Findings

| ID | Severity | Component | Description | Status |
|---|---|---|---|---|
| **GOV-RLS-01** | **High (Governance Blocker)** | Supabase Production DB | `proposed_004_grant_app_role.sql` and `proposed_005_workspaces_owner_rls_policy.sql` have NOT been applied to production Supabase, and `DB_USE_APP_ROLE` remains `false` in production until explicit owner approval. | **BLOCKED ON OWNER APPROVAL** |
| **DOC-RPT-01** | **Medium (Submission Gap)** | Technical Report | `MAD_TECHNICAL_REPORT.md` & `.pdf` are stale (pre-Streamlit / pre-SEC-ST-003), missing Conclusion, References, embedded ERD, UI screenshots, and real student names/IDs. | **OPEN (OWNER INPUT REQUIRED)** |
| **DEPLOY-CFG-01** | **Medium (Config Hygiene)** | `render.yaml` | `render.yaml` still defines the legacy React static site (`smart-inventory-web-admin`), points `CORS_ORIGIN` to it, uses ephemeral `/tmp/uploads`, and omits `DB_USE_APP_ROLE`. | **OPEN (BEFORE PUBLIC DEPLOY)** |
| **APK-SIGN-01** | **Medium (Release Hygiene)** | `android/app/build.gradle.kts` | `buildTypes.release` currently uses `signingConfig = signingConfigs.getByName("debug")` (`TODO` comment). Acceptable for academic debug APK (`app-debug.apk`), must be replaced with a real keystore for Play Store / signed release distribution. | **OPEN (IF RELEASE APK NEEDED)** |
| **WEB-AUDIT-01** | **Low (Legacy Dev-Only)** | `web_admin/` (superseded) | `npm audit` reports `3` devDependency vulnerabilities (`1 moderate` `@vitest/mocker`, `2 critical` `tinypool` via `vitest 3.0.9`). Production dependencies (`--omit=dev`) have **`0` vulnerabilities**, and `web_admin/` is superseded by `streamlit_admin/`. | **DOCUMENTED (LEGACY DEV-ONLY)** |
| **PY-ENV-01** | **Low (Local Env Notice)** | Local Python 3.11 | `pip check` reports local `pillow 13.0.0` vs `streamlit 1.52.2` constraint `pillow<13,>=7.1.0` (does not affect `streamlit_admin/requirements.txt` on clean cloud installs); `pip-audit` is not installed locally. | **DOCUMENTED** |
| **ST-OBS-01** | **Low (Code Hygiene)** | `streamlit_admin/services/admin_service.py:176` | `update_workspace_status` verifies `actor.role != "OWNER"` before `UPDATE workspaces` but does not assert `cur.rowcount > 0` (unlike Node.js `workspaceRoutes.js:183`). | **DOCUMENTED (NON-BLOCKING)** |
| **UPL-SEC-01** | **Info (Design Tradeoff)** | `backend/src/routes/uploadRoutes.js` | `GET /api/v1/uploads/:fileId` signed-URL branch validates workspace-bound HMAC + expiry (`<=15m`) without re-checking live user membership (Bearer branch enforces full RLS). | **DOCUMENTED (BY DESIGN)** |

---

## 7. Exact File Locations & Verified Git State

- **Security Audit & Remediation Docs:**
  - `docs/final_security/SEC_ST_003_DOCUMENTATION_CONSISTENCY_AUDIT.md`
  - `docs/final_security/SEC_ST_003_COMPLETE_REMEDIATION_REPORT.md`
  - `docs/final_security/SEC_ST_003_RLS_RUNTIME_FINAL_VERIFICATION.md`
  - `docs/final_security/proposed_004_grant_app_role.sql` *(PROPOSED — UNAPPROVED)*
  - `docs/final_security/proposed_005_workspaces_owner_rls_policy.sql` *(PROPOSED — UNAPPROVED)*
- **Final QA & Handover Docs:**
  - `docs/final_qa/SMART_INVENTORY_FINAL_PROJECT_AUDIT.md` *(this document)*
  - `docs/final_qa/SMART_INVENTORY_FINAL_TEST_RESULTS.md`
  - `docs/final_qa/SMART_INVENTORY_DEPLOYMENT_READINESS.md`
  - `docs/final_qa/SMART_INVENTORY_HANDOVER_CHECKLIST.md`
- **Existing Technical Report & Build Artifacts:**
  - `docs/final_handover/MAD_TECHNICAL_REPORT.md`
  - `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf` (`386,722` bytes)
  - `build/app/outputs/flutter-apk/app-debug.apk` (`200,261,767` bytes)
- **Git Branch:** `feature/streamlit-web-admin-migration` (no upstream configured)
- **Git HEAD:** `b1bf23630ecec97c9072854cf85f5b2f7f5f3746`
- **Secret Hygiene:** `0` secret/key/env files tracked in Git (`git ls-files` verified).
