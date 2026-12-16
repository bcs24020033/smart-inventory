# Smart Inventory — Security Remediation Report

- **Date:** 2026-12-16
- **Security Findings Covered:** `SEC-01` (Medium), `SEC-02` (Medium), `SEC-03` (Low), `SEC-04` (Low), `SEC-05` (Low), plus Auth Security Hygiene in `DEF-01`
- **Protected Schema Integrity (`backend/src/db/schema.js`):** **100% UNCHANGED** (`SHA-256: 41CA14E49BE46A097BD03A9231B40BAAF288647DA43B2F8728557A8A3A923B91`)

---

## 1. `SEC-01` — Immediate Session-Bound JWT Access Token Revocation (**FIXED**)

### Architecture Achieved Without Schema Changes
Instead of altering `backend/src/db/schema.js` (prohibited by Owner Gate 3), `SEC-01` leverages the **existing** `refresh_tokens` table (`id`, `user_id`, `revoked_at`, `expires_at`):

1. **Token Issuance (`backend/src/routes/authRoutes.js`):**
   - `issueTokenPair(...)` generates a `refresh_tokens.id` (`rt_<uuid>`) first and embeds `sid: refreshId` in the signed HMAC-SHA256 JWT access token payload.
2. **Live Verification (`backend/src/security/rbac.js`):**
   - `authenticateRequest(...)` verifies the JWT signature and expiry, confirms the user exists and is `ACTIVE`, and—when `payload.sid` is present—queries SQLite:
     `SELECT id, revoked_at, expires_at FROM refresh_tokens WHERE id = ? AND user_id = ?`
   - If the session row is missing, revoked (`revoked_at IS NOT NULL`), or expired, the request is rejected immediately with `401 TOKEN_REVOKED`.
3. **Revocation Triggers:**
   - **`POST /api/v1/auth/logout`:** Revokes the session by `refreshToken` hash AND/OR by the caller's `Authorization: Bearer` token `sid`. Even a logout call with an empty body and only a Bearer header immediately invalidates that session.
   - **`POST /api/v1/auth/change-password`:** Revokes **all** prior `refresh_tokens` rows for the user (`UPDATE refresh_tokens SET revoked_at = ? WHERE user_id = ? AND revoked_at IS NULL`), immediately invalidating all existing access tokens across all devices/sessions, then issues a fresh bound token pair.
   - **`POST /api/v1/auth/refresh`:** Revokes the rotated `refresh_tokens` row immediately, invalidating the old access token on rotation.
4. **Durability:** Because session revocation state lives in SQLite `refresh_tokens`, revocations persist across backend restarts.

---

## 2. `SEC-02` — Web Admin Token Storage Hardening (**PARTIALLY FIXED**)

### Safe Hardening Implemented Now
- Eliminated `window.sessionStorage` persistence of `accessToken` and `refreshToken` in `web_admin/src/App.tsx`.
- Tokens now remain strictly in React/JavaScript heap memory for the active tab lifecycle and are cleared from React state and `apiClient` immediately on logout.
- On app mount and logout, any legacy `smart_inventory_session_v1` key in `sessionStorage` or `localStorage` is actively purged (`removeItem`).

### Why Full `HttpOnly` Cookie Redesign Was Stopped & Documented
Fully preventing JavaScript access to refresh credentials requires:
1. Setting `Set-Cookie: refresh_token=...; HttpOnly; Secure; SameSite=Strict; Path=/api/v1/auth` from the backend,
2. Enabling explicit origin-locked `Access-Control-Allow-Credentials: true` CORS configuration (`Gate 5`),
3. Adding CSRF protection (double-submit token or Origin/Sec-Fetch-Site verification) on cookie-authenticated endpoints,
4. Aligning Admin authentication strictly with the owner's selected **Future Architecture A** (*Independent Admin Frontend + Independent Admin Backend + Shared Database*), where Admin auth is completely decoupled from the mobile User Backend.

| Option | Security Profile | Governance / Architecture Prerequisite |
| --- | --- | --- |
| **Current State (In-Memory Only)** | Eliminates Web Storage (`localStorage`/`sessionStorage`) token persistence; tokens still reachable in JS memory if XSS occurs; reload requires re-login. | Permitted now (zero backend auth redesign). |
| **Target State (HttpOnly Refresh Cookie + In-Memory Short-TTL Access Token + Strict CSP + CSRF)** | Refresh credentials completely inaccessible to JS/XSS; seamless reload via silent cookie refresh. | Requires **Owner Gate 5** (TLS/HTTPS + explicit production CORS origins) and **Future Architecture A** (Independent Admin Backend). |

**Recommended Next Action:** Implement `HttpOnly; Secure; SameSite=Strict` refresh cookies + CSRF validation + strict CSP headers inside the dedicated **Independent Admin Backend** once Architecture A planning and Gate 5 are approved.

---

## 3. `SEC-03` — Production Guest Demo Hardening (**FIXED**)

- `backend/src/config/env.js`: Added `enableGuestDemo` boolean parsed from `process.env.ENABLE_GUEST_DEMO`.
  - Default in `NODE_ENV=production`: **`false`**.
  - Default in development / test: **`true`** (preserving approved local Guest Demo workflow).
- `backend/src/routes/authRoutes.js`: `POST /api/v1/auth/guest` checks `if (!env.enableGuestDemo)` **before** calling `ensureGuestDemoSeeded(db)`, returning `403 { error: { code: 'GUEST_DISABLED' } }` and writing zero rows to SQLite.

---

## 4. `SEC-04` — Bounded In-Memory Rate Limiter & Auth Endpoint Throttling (**FIXED**)

- `backend/src/security/rbac.js`:
  - `checkLoginRateLimit(key, maxAttempts, windowMs)` stores each bucket's `windowMs` alongside `count` and `firstAt`.
  - Automatic `pruneLoginRateLimits(now)` sweeps expired entries and enforces a hard `10,000`-key ceiling with oldest-entry eviction so distinct-IP brute-force traffic cannot exhaust server RAM.
- `backend/src/routes/authRoutes.js`:
  - `/auth/login`: `20` attempts / `15 min` (preserved).
  - `/auth/register`: `15` attempts / `15 min` (preserved).
  - `/auth/refresh`: **`30` attempts / `1 min`** (newly added).
  - `/auth/change-password`: **`10` attempts / `1 min`** per user+IP (newly added).

---

## 5. `SEC-05` — Android Network Security Policy Documentation (**FIXED**)

- Inspected `android/app/src/main/res/xml/network_security_config.xml` — kept **strictly unchanged**:
  - `<base-config cleartextTrafficPermitted="false" />`
  - Cleartext exceptions limited solely to `10.0.2.2`, `localhost`, and `127.0.0.1` (`includeSubdomains="false"`).
- Documented exact supported URL formats, physical-device USB `adb reverse tcp:4000 tcp:4000`, LAN HTTP blocking behavior, and HTTPS requirements in `docs/final_project_completion/DEMONSTRATION_GUIDE.md` and `MOBILE_COMPLETION_REPORT.md`.

---

## 6. Secret Hygiene Check

- Zero raw secrets, passwords, JWT strings, or API keys were committed to Git or logged in test output or documentation.
- Production fail-fast guards (`FAUD-HIGH-04`) rejecting default/weak `JWT_SECRET` and wildcard `CORS_ORIGIN` remain verified by `backend/test/audit_remediation.test.js` and `phase2_scenarios_e2e.mjs`.
