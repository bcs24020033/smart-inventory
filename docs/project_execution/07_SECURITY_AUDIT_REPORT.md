# 07 — Security Audit & Hardening Report

**Scope:** Backend REST API, Central SQLite Database, React Web Admin, Flutter Android Client  
**Status:** **HARDENED & VERIFIED**

---

## 1. Security Controls Implemented & Verified

| Security Domain | Control Implemented | Verification |
|---|---|---|
| **Password Hashing** | Per-user 16-byte random salt + Node.js `crypto.scryptSync` (`keylen=64`) verified with `crypto.timingSafeEqual` (`backend/src/security/crypto.js`) | Backend auth suite + live E2E PASS |
| **Session & Token Security** | Short-lived HMAC-SHA256 JWT access tokens (`3600s`) + rotating refresh tokens stored only as SHA-256 hashes in `refresh_tokens`; old refresh token revoked on rotation and logout | Backend auth tests + live E2E PASS |
| **No Hardcoded Client Credentials** | Removed prefilled email/password defaults from Flutter `login_view.dart` (`AUD-HIGH-01`) | Widget tests + code inspection PASS |
| **Production QA Tool Gate** | Role simulator & mock sync transport disabled by default (`kEnableQaTools = bool.fromEnvironment('ENABLE_QA_TOOLS', defaultValue: false)`) (`AUD-CRIT-03`) | `workspace_admin_view.dart`, `sync_monitor_view.dart` verified |
| **Fail-Closed Multi-Tenant RBAC** | Every workspace endpoint calls `resolveWorkspaceContext` verifying active membership + exact permission; Flutter `_isActorMembershipActive` hardened to **fail-closed** (`AUD-HIGH-05`) | Backend RBAC tests + `remediation_and_integration_test.dart` PASS |
| **Separation of Duties (RBAC-02)** | Staff `DISPOSAL` creates `PENDING_APPROVAL`; self-approval returns `403 Forbidden`; only Owner/Admin/Manager can approve | Live cross-platform E2E PASS |
| **Archived Tenant Lock (D08)** | Archived workspaces reject all writes with `423 Locked` | Backend + live E2E PASS |
| **Cryptographic Sync Integrity** | Real FIPS 180-4 SHA-256 (`lib/core/security/sha256.dart`) over canonical sorted JSON (`X-Payload-Hash`); server rejects hash mismatch with `409 IDEMPOTENCY_CONFLICT` | NIST SHA-256 vector tests + backend sync tests PASS |
| **SQL Injection Prevention** | 100% parameterized prepared statements across all SQLite queries (`node:sqlite` `.prepare(...).all/get/run`) | Code review across `backend/src/` PASS |
| **Upload Hardening** | 5 MB multipart cap, magic-byte MIME verification (PNG/JPEG/WebP), UUID filenames, path traversal blocked (`uploadRoutes.js`) | Backend upload tests PASS |
| **HTTP Security Headers & Android TLS** | Backend sends `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: strict-origin-when-cross-origin`; Android `network_security_config.xml` defaults `cleartextTrafficPermitted="false"` with explicit local dev exceptions only | `app.js` + `network_security_config.xml` verified |
| **Container Least Privilege** | `backend/Dockerfile` runs as non-root `appuser` | `backend/Dockerfile` verified |

---

## 2. Real Security Defect Discovered & Fixed During Testing

During Phase 9 test execution, `_isActorMembershipActive` in `lib/data/repositories/in_memory_inventory_repository.dart` was found to default to `true` (fail-open) when an unknown `actorUserId` was not found in `_memberships`. It was immediately fixed to **fail-closed** (`workspaceMemberships.any((m) => m.userId == actorUserId && m.isActive)`), and regression-tested in `test/remediation_and_integration_test.dart`.

---

## 3. Pre-Production Security Checklist (Operator Action Required Before Public Launch)

1. Set a 256-bit random `JWT_SECRET` in production secret management.
2. Restrict `CORS_ORIGIN` to the exact HTTPS Web Admin origin (never `*`).
3. Rotate or remove the 4 seeded demo passwords (`SmartInv2026!`).
4. Remove local dev cleartext exceptions in `network_security_config.xml` for release Play Store builds.
5. Configure edge/reverse-proxy TLS 1.3 and rate limiting on `/api/v1/auth/login`.
