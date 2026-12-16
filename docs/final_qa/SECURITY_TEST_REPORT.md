# Smart Inventory — Security Test Report

**Audit Date:** 2026-12-16  
**Security Architecture Audited:** Dual-Backend Architecture A (`PORT 4000` User Backend / `ADMIN_PORT 4001` Independent Admin Backend), Separate JWT Audiences & Signing Secrets, Multi-Tenant Workspace RBAC + PostgreSQL Forced RLS, Offline Sync Validation, Secret Hygiene.

---

## 1. Security Controls Verification Matrix

| Control ID | Security Domain | Test Method | Observed Outcome | Status |
| :--- | :--- | :--- | :--- | :---: |
| `SEC-01` | **JWT Realm Isolation** | Replayed `smart-inventory-user` JWT against `:4001` and `smart-inventory-admin` JWT against `:4000` (PG17 QA + Backend Suite) | **HTTP `401`** in both directions; distinct 64-char `USER_JWT_SECRET` & `ADMIN_JWT_SECRET` verified | **PASS** |
| `SEC-02` | **Forged / Tampered JWT Rejection** | Sent forged bearer token with tampered payload signature (`QA-NEG-06`) | **HTTP `401`** rejected at auth hook | **PASS** |
| `SEC-03` | **Privilege Escalation Prevention (STAFF -> Admin `:4001`)** | Attempted `staff@smartinventory.app` login on `:4001` (PG17 QA + **Live Android 17 Emulator**) | **HTTP `403`** (`Admin Backend login requires an active OWNER, ADMIN, or MANAGER workspace membership`) | **PASS** |
| `SEC-04` | **Guest & Self-Register Lockdown on Admin `:4001`** | Probed `POST /auth/register` and `POST /auth/guest` on `:4001` | **HTTP `403`** (`ADMIN_REGISTER_FORBIDDEN` / `ADMIN_GUEST_FORBIDDEN`); `/sync/pull` unmounted on `:4001` (**HTTP `404`**) | **PASS** |
| `SEC-05` | **Cross-Tenant BOLA Protection** | Member of Workspace A queried Workspace B resources via `X-Workspace-Id` on both `:4000` and `:4001` | **HTTP `403`** on both servers | **PASS** |
| `SEC-06` | **PostgreSQL Forced Row-Level Security (RLS)** | Live Read-Only Supabase Cloud inspection (`gate6_readonly_inspect.mjs`) on PostgreSQL 17.12 | All **21 tenant-scoped tables** have `rls_enabled = true` AND `rls_forced = true` with `21` active policies bound to non-superuser role `smart_inventory_app` (`rolbypassrls = false`) | **PASS** |
| `SEC-07` | **Live Revocation Propagation** | Admin revoked user access on `:4001`; user immediately attempted request on `:4000` (`QA-E2E-02`) | **HTTP `403`** immediately enforced on `:4000` via shared DB membership status check | **PASS** |
| `SEC-08` | **Password Length DoS & Oracle Defense** | Sent `>128`-char password to `/auth/login` (PG17 QA) & `/auth/register` + `changePassword` (Flutter Suite) | Login returns generic **HTTP `401`** (prevents length oracle); Register/ChangePassword rejects `>128` chars cleanly | **PASS** |
| `SEC-09` | **Offline Sync Integrity & Tamper Resistance** | Submitted tampered sync mutation (invalid/unauthorized action or negative/fractional quantity) via `POST /sync/push` | **HTTP `422`** server-side rejection; valid sync mutation idempotently deduplicated on replay (`replayed: true`) | **PASS** |
| `SEC-10` | **Expired Batch Enforcement** | `STAFF` attempted `STOCK_OUT` on expired batch (`2020-01-01`) | **HTTP `422`** blocked server-side | **PASS** |
| `SEC-11` | **Temporary Password Non-Disclosure (FAUD-HIGH-04)** | Inspected `POST /workspaces/:id/members` response | Does **not** expose `temporaryPassword` in API payload | **PASS** |
| `SEC-12` | **CSV Formula Injection Defense** | Tested `=CMD(...)`, `+1+1`, `-1`, `@SUM` payloads in Flutter CSV export suite | Sanitized with leading quote/escape (`remediation_auth_ui_parity_test.dart` PASS) | **PASS** |
| `SEC-13` | **Secrets & Git Hygiene** | `git check-ignore -v backend/.env`, `git diff --stat`, local `.env` metadata check | `.gitignore:54:backend/.env` ignores credentials; zero secrets printed in logs or committed to Git | **PASS** |

---

## 2. Known Security & Deployment Limitations (Disclosed Honestly)

- **Local Development HTTP (`10.0.2.2`):** Android emulator tests used cleartext HTTP to loopback alias `10.0.2.2:4000` / `:4001`. Production cloud deployment **must** enforce HTTPS/TLS termination (as configured in `render.yaml` and `vercel.json`).
- **Debug APK Signing:** Current build is an unsigned/debug-key APK (`app-debug.apk`) intended for emulator/academic grading. Public Play Store distribution requires an owner-managed Release Keystore (`.jks`) and `flutter build appbundle --release`.
- **Supabase Session Pooler TLS Metadata Note:** Client connects with `SUPABASE_DB_SSL=require` (`sslmode=require`) to Supavisor Session Pooler; `pg_stat_ssl` reports internal pooler-to-PG hop as `ssl: false` (expected Supavisor behavior behind TLS-terminated pooler edge).
