# Smart Inventory — Security Audit & Verification Report

- **Date:** 2026-12-16
- **Scope:** Authentication, Authorization (RBAC), Multi-Tenant Isolation, Guest Sandbox Hardening, Data Integrity, and Secret Hygiene

## 1. Security Controls Verified

| Control Domain | Implementation | Verification Evidence |
| --- | --- | --- |
| Password Hashing | Salted `scrypt` (`crypto.scryptSync`, `N=16384`) + `timingSafeEqual` | Backend tests (`auth_register_guest.test.js`, `api.test.js`) |
| Duplicate Account Protection | Case-insensitive normalized email uniqueness (`409 EMAIL_EXISTS`) | Backend test + Live E2E-1 |
| Session & Token Security | HMAC-SHA256 JWT + hashed refresh tokens with rotation & logout revocation; `FlutterSecureStorage` on mobile | Backend tests + Mobile widget tests |
| Self-Service Password Rotation | Verifies current password, enforces `>= 8` chars, revokes old refresh tokens; blocked for Guest (`403`) | Backend test (`B-02`) + Live E2E-3 + Web/Mobile UI |
| Multi-Tenant Isolation (BOLA) | Workspace header/param mismatch checks, cross-workspace membership & `customRoleId` checks, sync payload workspace checks | Backend `FAUD-CRIT-02` + Scenario 6 |
| Guest Isolation & Read-Only | Server-side `403 GUEST_WORKSPACE_ISOLATED` for non-demo workspaces; `403 GUEST_READ_ONLY` for all write HTTP methods & `audit:read`; direct Guest password login blocked (`401`) | Backend test + Live E2E-4 + Web/Mobile UI |
| RBAC & Dual Control (BFLA) | Role hierarchy (`OWNER`/`ADMIN`/`MANAGER`/`STAFF`), permission allowlist on custom roles (`OPEN-WS-07`), OWNER-only archive/reactivate (`RBAC-01`), dual-control disposal approval (`RBAC-02`, self-approval blocked), AuditLog restricted to OWNER/ADMIN (`RBAC-03`) | Backend tests + Scenario 7 & 8 |
| Ledger & Audit Immutability | SQLite triggers blocking `UPDATE`/`DELETE` on `audit_logs` and `POSTED` `stock_transactions` | Backend SQLite trigger test |
| Input & Upload Hygiene | Magic-byte image upload validation + signed upload URLs; CSV export formula-injection neutralization (`B-01`); optimistic locking (`If-Match` `409`) | Backend tests (`api.test.js`, `continuation_backend.test.js`, `remediation_verification.test.js`) |
| QA Tool Gating | Role simulation & transport debug controls compiled out unless `--dart-define=ENABLE_QA_TOOLS=true` in debug builds (`AUD-CRIT-03`) | Flutter tests (`app_flows_and_theme_test.dart`) |
| Production Fail-Fast | Server refuses to start under `NODE_ENV=production` with weak/default JWT secret or wildcard CORS; zero auto-seeded demo users in production | Backend `FAUD-HIGH-04` test |
| Secret Hygiene | Zero raw passwords, JWT secrets, or production signing keys committed in completion documentation or source | Automated grep scan (`0` hits) |

## 2. Production Security Prerequisites (Owner Gate 5 — PENDING)
- External KMS/secret manager for production `JWT_SECRET` and explicit `CORS_ORIGIN` allowlist.
- TLS termination / reverse proxy (HTTPS) and persistent managed database backup/encryption policy.
- Android release keystore generation & signing configuration (not created per Gate 5).
