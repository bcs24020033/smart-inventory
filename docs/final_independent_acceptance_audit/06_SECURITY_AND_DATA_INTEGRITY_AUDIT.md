# 06 — Security and Data Integrity Independent Audit

> **SECURITY DETERMINATION: NOT READY FOR PRODUCTION**
> Per §8 acceptance criteria (*"If any critical security issue is found, mark the project NOT READY for production"*), the presence of **2 CRITICAL security vulnerabilities** (`FAUD-CRIT-01` authentication bypass to `OWNER` and `FAUD-CRIT-02` multi-tenant workspace isolation leaks) plus **HIGH** production-hardening flaws makes the system **NOT READY FOR PRODUCTION**.

*(Note: Raw passwords, tokens, and secret strings are intentionally redacted/masked throughout all audit reports.)*

---

## 1. Security Control Assessment Matrix

| Control Area | Verdict | Evidence & Findings |
| :--- | :---: | :--- |
| **Authentication & Offline Fallback** | **CRITICAL FAIL** | Backend uses `crypto.scryptSync` + HMAC-SHA256 JWT with `crypto.timingSafeEqual` + login rate limiter (good). **HOWEVER**, Flutter `lib/main.dart:60,74,83` ships `allowLocalFallback: true`, allowing ANY email containing `@` + ANY 6-char password to bypass auth and mint a local `OWNER` session whenever the backend is unreachable (`FAUD-CRIT-01`). |
| **Multi-Tenant Workspace Isolation (`CM-01` / `OPEN-WS-04`)** | **CRITICAL FAIL** | Three live-reproduced isolation failures (`FAUD-CRIT-02`): (1) `syncRoutes.js:58-78` accepts cross-workspace `categoryId` on `PRODUCT_CREATE`; (2) `workspaceRoutes.js:230-240` assigns cross-workspace `customRoleId` on member PATCH; (3) `security/rbac.js:97-101` silently lets `X-Workspace-Id` override `:workspaceId` path param without validating equality. |
| **Authorization & RBAC Enforcement** | **HIGH FAIL** | Backend + Web Admin allow `ADMIN` to archive/reactivate workspaces (violates CONFIRMED `RBAC-01`); Backend + Web Admin + Flutter allow `ADMIN` to create Custom Roles (violates CONFIRMED `OPEN-WS-07`) (`FAUD-HIGH-02`). `approveOrRejectDisposal` lacks an explicit `creator != approver` self-approval guard (`FAUD-MED-01`). Custom role `permissions` array is unvalidated (`FAUD-MED-06`). |
| **Hardcoded Secrets, Demo Accounts & Default Passwords** | **HIGH FAIL** | (1) `backend/src/config/env.js:21` falls back to a hardcoded development `jwtSecret` without failing fast when `NODE_ENV=production` (`FAUD-HIGH-04`). (2) `backend/src/app.js:23` unconditionally invokes `seedDatabase(db)` even in `NODE_ENV=production`, creating 4 active accounts with a publicly known hardcoded demo password (`<DEMO_PASSWORD>`). (3) `backend/src/routes/workspaceRoutes.js:144` assigns the same hardcoded `<DEFAULT_INVITE_PASSWORD>` to newly invited users if `password` is omitted. (4) `web_admin/src/pages/LoginPage.tsx:89-92` displays all 4 demo account emails directly in the production bundle (`FAUD-LOW-03`). |
| **CORS & HTTP Security Headers** | **HIGH WARN** | `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: strict-origin-when-cross-origin` are set (`app.js:49-53`). **HOWEVER**, `env.js:32` defaults `CORS_ORIGIN` to `'*'` and `app.js:34` converts `'*'` to `origin: true` (reflecting any origin), with no production guard (`FAUD-HIGH-04`). |
| **SQL Injection Exposure** | **PASS** | Audited all 19 files in `backend/src/`: 100% of queries use parameterized `?` bindings via `db.prepare(...)`. Zero dynamic SQL string concatenation of user input found. |
| **Local Storage & Mobile Platform Security** | **HIGH FAIL** | Web Admin keeps tokens strictly in React memory (not `localStorage`; only theme preference is in `localStorage`) — PASS for XSS token protection. Flutter stores session tokens in `FlutterSecureStorage` — PASS. **HOWEVER**, Flutter writes offline state JSON to unencrypted, OS-evictable `Directory.systemTemp` (`lib/main.dart:136`, `FAUD-HIGH-01`). Android `AndroidManifest.xml` omits `android:allowBackup="false"` (`FAUD-LOW-04`). `network_security_config.xml` properly disables global cleartext HTTP while allowing `10.0.2.2`/`localhost`/`127.0.0.1` — PASS. |
| **Error Message Hygiene** | **PASS** | `app.js:56-88` catches unexpected exceptions and returns generic `500 INTERNAL_SERVER_ERROR` without leaking stack traces or SQL table internals. |
| **File Upload Validation** | **PASS (with UX gap)** | `uploadRoutes.js` validates magic bytes (PNG/JPEG/WebP), caps size at 5 MB, generates server-side random filenames, and checks workspace ownership. Minor gap: `GET /uploads/:fileId` requires Bearer + `X-Workspace-Id` headers, preventing plain `<img src>` rendering (`FAUD-LOW-02`). |
| **Audit Log & Ledger Immutability (`D02` / `D07`)** | **PARTIAL FAIL** | SQLite `BEFORE UPDATE`/`BEFORE DELETE` triggers protect `POSTED` `stock_transactions` and `audit_logs` (PASS). **Gaps:** `createReservation`, `releaseReservation`, and sync `CATEGORY_CREATE`/`BATCH_QUARANTINE` emit **zero** `audit_logs` (`FAUD-MED-05`), and `approveTransferVariance` emits **zero** `TRANSFER_VARIANCE` rows in `stock_transactions` (`FAUD-HIGH-03`). |
| **Sync Idempotency & Payload Integrity (`D24`)** | **PARTIAL FAIL** | Replay with identical `Idempotency-Key` + identical payload cleanly replays cached response without double-mutating balances (PASS). **Gaps:** `X-Payload-Hash` is treated as optional when omitted (`syncRoutes.js:187` accepts missing header with `200 OK`); mismatch returns `422` instead of documented `409`; `If-Match` concurrency header is ignored on `/sync/mutations` (`FAUD-MED-04`). |
| **Quarantine & Inventory Integrity** | **MEDIUM FAIL** | `inventoryService.js:231` only blocks `STOCK_OUT` on quarantined batches, allowing upward `ADJUSTMENT` (`201` live); `transferService.js:shipTransfer` fails to re-verify `batch.is_quarantined` at ship time (`FAUD-MED-02`); `catalogRoutes.js:264` allows disabling `batchTrackingEnabled` when `physical_batches` exist with zero balance (`FAUD-MED-03`). |
| **Destructive Action Safeguards** | **MEDIUM FAIL** | Flutter confirms Archive, Revoke, and Disposal Approval via `showGlassConfirmDialog` (PASS). Web Admin has **zero** confirmation dialogs before Workspace Archive, Member Revoke, Disposal Approve/Reject, Reversal, or Reservation Release (`FAUD-MED-07`). |

---

## 2. Deployment Blueprint Security Review (`render.yaml`)

Inspecting `render.yaml` (not deployed, per audit rules):
- Correctly sets `JWT_SECRET: generateValue: true` and explicit `CORS_ORIGIN` for Render.
- **Data Loss Risk Noted:** Sets `DB_PATH: /tmp/smart_inventory.db` and `UPLOAD_DIR: /tmp/uploads` on Render `plan: free`, where `/tmp` is ephemeral and wiped on every container restart/spin-down. (Documented in file comment, but unsuitable for production without a persistent volume or managed database.)
- **Auto-Seeding Risk:** Because `app.js:23` always calls `seedDatabase(db)` regardless of `NODE_ENV`, deploying `render.yaml` as-is would automatically provision all 4 demo accounts with `<DEMO_PASSWORD>` in production!
