# Smart Inventory — Security Audit Report

**Audit Date/Time:** `2026-12-16 12:14–12:25 +08:00`  
**Git HEAD:** `74ed22bd697e4a723507c10784daeb5af4b47a3b` (`74ed22b`)  
**Secret Hygiene Note:** Zero raw passwords, JWT secrets, or tokens are reproduced in this report.

---

## 1. Security Posture Overview

Smart Inventory demonstrates a **solid application-layer security baseline** for a local/pre-production multi-workspace system:
- Passwords hashed with Node.js `crypto.scryptSync` + per-user random salt and timing-safe verification (`crypto.timingSafeEqual`).
- Parameterized SQL queries across backend routes (no string-interpolated SQL injection vectors found).
- Strict server-side RBAC (`requireWorkspaceRole`) re-verifying user active status and workspace membership on every request.
- Strong server-side Guest Demo isolation (`403 GUEST_READ_ONLY` on all mutating routes; `403 GUEST_WORKSPACE_ISOLATED` on any non-demo workspace access).
- CSV formula-injection neutralization (`sanitizeCsvCell` prefixes leading `=`, `+`, `-`, `@`, tab, CR with `'`).
- Production environment fail-fast checks in `backend/src/config/env.js` (blocks startup under `NODE_ENV=production` if JWT secret is default/short or CORS is `*`, and disables demo seeding).
- Restricted Android cleartext HTTP policy in `android/app/src/main/res/xml/network_security_config.xml` (only `10.0.2.2`, `localhost`, `127.0.0.1` allowed).
- Mobile session credentials stored via `flutter_secure_storage` rather than plain `SharedPreferences`.

Independent source-level security auditing identified **0 CRITICAL**, **0 HIGH**, **2 MEDIUM**, **3 LOW**, and **1 INFORMATIONAL** findings that must be tracked prior to production deployment.

---

## 2. Security Findings Register

| ID | Severity | Component / File | Finding | Recommended Remediation (Post-Audit) |
| --- | --- | --- | --- | --- |
| **`SEC-01`** | **MEDIUM** | Backend (`backend/src/routes/authRoutes.js`, `backend/src/security/rbac.js`) | **Stateless Access Tokens Remain Valid After Logout or Password Change.** `POST /api/v1/auth/logout` and `POST /api/v1/auth/change-password` revoke stored refresh tokens, but issued HMAC-SHA256 JWT access tokens (`3600s` TTL) carry no `token_version` or `jti` revocation check. A stolen access token continues to work for up to 1 hour after logout or password rotation (note: disabled users and revoked workspace memberships ARE blocked immediately via live DB checks). | Add a `token_version` integer column to `users` (incremented on password change and global logout) or maintain a short-lived `jti` denylist verified in `authenticateRequest`; optionally shorten access token TTL to 15 minutes. |
| **`SEC-02`** | **MEDIUM** | Web Admin (`web_admin/src/App.tsx:33-46,115`) | **JWT Access & Refresh Tokens Stored in Browser `sessionStorage`.** Persisting `smart_inventory_session_v1` in `sessionStorage` exposes both access and refresh tokens to JavaScript execution if an XSS vulnerability is ever introduced (though React's default escaping mitigates basic XSS). | For production, issue refresh tokens via `HttpOnly; Secure; SameSite=Strict` cookies from the backend (or BFF) and keep short-lived access tokens strictly in memory. Add Content-Security-Policy (CSP) headers. |
| **`SEC-03`** | **LOW** | Backend (`backend/src/routes/authRoutes.js:183`) | **Guest Demo Endpoint Unconditionally Active & Seeds in Production.** `POST /api/v1/auth/guest` calls `ensureGuestDemoSeeded(db)` without checking `NODE_ENV` or an explicit `ENABLE_GUEST_DEMO` feature flag. Even though `seedDemo` is disabled in production startup, calling `/auth/guest` will create and expose the guest demo workspace in a production database. | Gate `POST /api/v1/auth/guest` behind an explicit environment flag (`ENABLE_GUEST_DEMO=true`, defaulting to `false` when `NODE_ENV=production`) and return `403`/`404` when disabled. |
| **`SEC-04`** | **LOW** | Backend (`backend/src/security/rbac.js:76-86`, `backend/src/routes/authRoutes.js`) | **Unbounded In-Memory Rate-Limiter Map & Missing Rate Limits on Refresh/Password-Change.** `loginAttempts` (`Map`) never sweeps expired entries (minor unbounded memory growth under sustained credential-stuffing traffic), and `/auth/change-password` and `/auth/refresh` lack rate limiting. | Add periodic/lazy pruning of expired entries in `loginAttempts` (or migrate to `@fastify/rate-limit` / Redis store for multi-instance production) and apply rate limiting to `/auth/change-password` and `/auth/refresh`. |
| **`SEC-05`** | **LOW** | Mobile / Android Ops (`android/app/src/main/res/xml/network_security_config.xml`) | **Undocumented Cleartext HTTP Restriction vs. Custom Server URL Feature.** Android correctly blocks cleartext HTTP except `10.0.2.2`, `localhost`, and `127.0.0.1`. However, `DEMONSTRATION_GUIDE.md` does not warn that pointing Mobile's **Configure Server URL** at a LAN HTTP address (e.g., `http://192.168.x.x:4000`) on a physical phone will be blocked by Android unless HTTPS or `adb reverse` is used. | Keep the strict `network_security_config.xml` (do not allow global cleartext); document HTTPS or `adb reverse tcp:4000 tcp:4000` clearly in demo/deployment runbooks. |
| **`INFO-01`** | **INFO** | Backend (`backend/src/config/env.js`, `backend/src/db/seed.js`) | **Local Development Default Secret & Demo Password Constants.** `DEFAULT_DEV_JWT_SECRET` and `DEMO_PASSWORD` exist in source for zero-config local demos. Safe for local dev because `NODE_ENV=production` enforces fail-fast rejection of default/weak secrets and disables startup demo seeding. | Maintain CI checks verifying production deployment injects strong `JWT_SECRET` (>=32 random bytes) via secret manager and never runs with default dev values. |

---

## 3. Verified Security Controls Checklist

| Security Control | Status | Verification Method |
| --- | --- | --- |
| Password hashing (`scrypt` + random salt + `timingSafeEqual`) | **PASS** | Source inspection (`backend/src/security/password.js`) + auth tests |
| Registration duplicate email handling (`409 EMAIL_EXISTS`) & policy validation | **PASS** | Source inspection + Backend tests + E2E Auth/Guest Scenarios 1–2 |
| Guest write isolation (`403 GUEST_READ_ONLY` on all mutating endpoints) | **PASS** | Source inspection (`rbac.js`, `authRoutes.js`, `inventoryRoutes.js`, `workspaceRoutes.js`) + Backend tests + E2E Auth/Guest Scenario 3 |
| Guest workspace isolation (`403 GUEST_WORKSPACE_ISOLATED`) | **PASS** | Source inspection + Backend tests + E2E Auth/Guest Scenario 3 |
| Cross-workspace RBAC boundary enforcement (`403` for non-members/insufficient role) | **PASS** | Source inspection + Backend tests + E2E Scenario 2 |
| SQL Injection protection (parameterized `better-sqlite3` statements) | **PASS** | Full route & repository review across `backend/src/` |
| CSV Formula Injection neutralization (`=`, `+`, `-`, `@`, `\t`, `\r`) | **PASS** | Source inspection (`backend/src/routes/reportRoutes.js`) + Backend tests |
| SQLite ledger immutability triggers (`BEFORE UPDATE` / `BEFORE DELETE` abort) | **PASS** | Schema inspection (`backend/src/db/schema.js`) + Backend tests |
| Production startup guardrails (JWT secret strength, non-wildcard CORS, no demo seed) | **PASS** | Source inspection (`backend/src/config/env.js`) |
| Android release signing & HTTPS/TLS production deployment | **BLOCKED (Gate 5)** | `android/app/build.gradle.kts` binds release to `debug` signing; TLS termination external to local dev |
| Hardware-backed Android Keystore persistence on physical device | **NOT VERIFIED** | No physical Android device connected during audit |

---

## 4. Security Audit Conclusion

No exploitable CRITICAL or HIGH vulnerabilities were discovered in the local architecture. For **local technical demonstration**, security controls are well above typical prototype standards. For **production release**, resolving `SEC-01`, `SEC-02`, `SEC-03`, `SEC-04`, and completing **Owner Governance Gate 5** (TLS, secret management, production CORS, release signing) are mandatory prerequisites.
