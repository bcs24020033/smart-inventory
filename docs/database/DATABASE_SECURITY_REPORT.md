# Smart Inventory — Database Security Report

**Audit Date:** 2026-12-16  
**Scope:** Cloud PostgreSQL 17 (Supabase), Backend Database Access Layer, Local Mobile SQLite + Drift, Secret Management & Architecture A Realm Isolation

---

## 1. Security Controls Summary

| Control Domain | Requirement | Implementation & Evidence | Status |
|---|---|---|---|
| **Tenant Isolation (PG RLS)** | Cross-workspace reads and writes blocked at database layer | `002_rls_and_workspace_isolation.sql`: `smart_inventory_app` non-superuser role, `REVOKE ALL FROM PUBLIC`, `ENABLE` + `FORCE ROW LEVEL SECURITY` on 19 tenant tables + `workspaces` + `notification_reads` | **VERIFIED** (PostgreSQL 17 PGlite test) |
| **Least-Privilege Execution** | Application queries must not bypass RLS as superuser/owner | `PostgresDatabaseAdapter.withWorkspaceContext(...)` executes `SET LOCAL ROLE smart_inventory_app` + `set_config('app.current_workspace_id', ..., true)` inside a transaction | **VERIFIED** (PostgreSQL 17 PGlite test) |
| **SQL Injection Prevention** | Zero string-concatenated SQL with untrusted input | 100% parameterized queries (`$1, $2, ...` in PostgreSQL via `postgresConnection.js`; `?` in SQLite; Drift typed Companions & expressions in Flutter) | **VERIFIED** |
| **Immutable Ledger & Audit** | Prevent retroactive tampering of posted movements or audit trails | PL/pgSQL triggers (`001_initial_schema.sql`) and SQLite triggers (`schema.js`) reject `UPDATE`/`DELETE` on `audit_logs` and `POSTED` `stock_transactions` | **VERIFIED** (PG17 + SQLite tests) |
| **Transport Encryption (TLS)** | Production DB connections must enforce TLS | `env.js` + `postgresConnection.js` default `SUPABASE_DB_SSL=require` and **fail fast** in `NODE_ENV=production` if `SUPABASE_DB_SSL=disable` | **VERIFIED** (Unit test) |
| **Mobile Secret Hygiene** | Zero Service Role keys, DB URLs, or passwords in mobile app | Grep audit across `lib/` and `android/` confirmed **0 matches** for `service_role`, `postgresql://`, `SUPABASE_DB_PASSWORD`, or JWT tokens | **VERIFIED** |
| **Git Secret Exclusions** | Prevent committing `.env`, local `.sqlite`, backups, keystores | Root `.gitignore` hardened to exclude `.env`, `backend/.env`, `*.sqlite*`, `*.db*`, `backend/data/`, `backend/backups/`, `*.dump`, `*.sql.gz`, `*.keystore`, `*.jks`, `key.properties` | **VERIFIED** |
| **Architecture A Realm Separation** | Separate User (`:4000`) and Admin (`:4001`) auth realms sharing business DB | Isolated `USER_JWT_SECRET` / `ADMIN_JWT_SECRET`, distinct token audiences, Staff blocked from Admin login, live Admin revocations enforced on User Backend | **VERIFIED** (6 Architecture A tests) |
| **Credential & Session Security** | Immediate revocation on logout / password change, bounded password length | `users.token_version` + refresh family revocation (`SEC-01`), max 128-char password check, rate limiting (`SEC-04`), guest disabled in production (`SEC-03`) | **VERIFIED** (Backend security tests) |

---

## 2. Row-Level Security (RLS) Design & Verification

### 2.1 How Workspace Context Works
Inside `PostgresDatabaseAdapter.withWorkspaceContext({ workspaceId, userId }, fn)`:
1. Opens an explicit `BEGIN` transaction on a dedicated `pg` pool client.
2. Drops privileges for the transaction via `SET LOCAL ROLE smart_inventory_app;`.
3. Binds session context strictly to the current transaction:
   - `SELECT set_config('app.current_workspace_id', $1, true);`
   - `SELECT set_config('app.current_user_id', $2, true);`
4. Every RLS policy evaluates:
   - `workspace_id = app_current_workspace_id()`
   - `AND app_is_active_workspace_member(workspace_id)` (checking `workspace_memberships` for an `ACTIVE` membership of `app_current_user_id()`).
5. On `COMMIT` or `ROLLBACK`, `SET LOCAL` and `is_local=true` automatically clear — preventing session bleed across pooled connections!

### 2.2 Verified RLS Penetration Test Cases (`backend/test/postgres_supabase_db.test.js`)
- **Cross-Workspace Read Blocked:** When User A's transaction is scoped to Workspace Alpha, `SELECT * FROM products` returns **only** Workspace Alpha rows (0 Workspace Beta rows).
- **Cross-Workspace Write Blocked:** When User A attempts `INSERT INTO products (workspace_id = 'ws_beta', ...)` under Workspace Alpha context, PostgreSQL rejects the statement with SQLSTATE `42501` (`insufficient_privilege` / RLS policy violation), mapped by `postgresConnection.js` to HTTP `403`.
- **Revoked Member Blocked:** Once a user's `workspace_memberships.status` changes to `REVOKED`, `app_is_active_workspace_member` returns `FALSE`, immediately blocking database reads and writes.

---

## 3. Local Mobile SQLite Security Notes

- Mobile SQLite (`smart_inventory_drift_v2.sqlite`) resides inside Android's private application documents directory (`getApplicationDocumentsDirectory()`), protected by Android's per-app Linux sandbox.
- Sensitive authentication tokens (`accessToken`, `refreshToken`) are **NOT** stored inside Drift SQLite tables; they remain in `SecureTokenStore` / secure storage.
- Local SQLite enforces `PRAGMA foreign_keys = ON` on every open, preventing orphaned relational records.
- **Post-V1 Hardening Note:** At-rest SQLCipher database encryption for rooted-device threat models is tracked as a future post-V1 enhancement (Tier-3 / security roadmap) rather than bundled in V1.

---

## 4. Secret & Credential Hygiene Audit Results

Executed static scan on `2026-12-16`:
- `lib/`: **0 matches** for `SERVICE_ROLE`, `service_role`, `postgresql://`, `postgres://`, `SUPABASE_DB_PASSWORD`, or raw JWTs.
- `android/`: **0 matches**.
- `backend/src/`: **0 matches** for raw Supabase tokens or live connection URLs.
- `backend/supabase/migrations/`: **0 hardcoded passwords or secrets** (`003_seed_reference_data.sql` seeds only global UOMs and conversions).
