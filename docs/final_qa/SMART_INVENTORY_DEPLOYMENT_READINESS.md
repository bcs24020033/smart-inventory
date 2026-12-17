# Smart Inventory — Free-First Deployment Readiness Audit

**Audit Date:** `2026-12-17`  
**Target Architecture:** Flutter Android APK + Node.js Backend (`backend/`) + Streamlit Community Cloud Web Admin (`streamlit_admin/`) + Supabase PostgreSQL 17  
**Governance Compliance:** Read-only deployment audit. Zero services deployed, zero credentials exposed, zero production database settings altered.

---

## 1. Deployment Readiness Classification Matrix

Status definitions: `READY` | `READY WITH CONDITIONS` | `BLOCKED` | `NOT TESTED`

| # | Deployment Component / Requirement | Classification | Verified Evidence & Exact Conditions / Blockers |
|---|---|---|---|
| 1 | **Supabase PostgreSQL 17 (Schema `001`–`003`)** | **READY WITH CONDITIONS** | Core migrations `001`–`003` are documented as previously applied on Supabase Frankfurt (`26` tables, `21` forced RLS policies). **Conditions:** (a) Production runtime currently operates with `DB_USE_APP_ROLE=false` (owner `postgres` role has `BYPASSRLS`); (b) Free-tier projects auto-pause after `7` days of inactivity; (c) Live production DB was not queried in this audit pass. |
| 2 | **Supabase Production RLS Runtime Activation (`proposed_004`, `proposed_005`, `DB_USE_APP_ROLE=true`)** | **BLOCKED** | Explicitly blocked pending **owner approval** to apply `docs/final_security/proposed_004_grant_app_role.sql` and `docs/final_security/proposed_005_workspaces_owner_rls_policy.sql` against production Supabase and flip `DB_USE_APP_ROLE=true` on backend & Streamlit hosts. |
| 3 | **Node.js Backend Container & Runtime (`backend/Dockerfile`, `backend/src/config/env.js`)** | **READY WITH CONDITIONS** | `Dockerfile` (`node:24-alpine`, non-root `appuser`, `npm ci --omit=dev`, `/api/v1/health` healthcheck, `0` npm audit vulnerabilities) and production fail-fast guards (`env.js`) are verified. **Conditions:** (a) Owner must inject secrets in host dashboard (`DATABASE_URL`, distinct `>=32`-char `USER_JWT_SECRET` & `ADMIN_JWT_SECRET`, explicit non-wildcard `CORS_ORIGIN`); (b) Update `render.yaml` to remove legacy React service / point `CORS_ORIGIN` accurately and document `DB_USE_APP_ROLE`; (c) Free-tier container filesystem (`/tmp/uploads`) is ephemeral on spin-down/restart (images should move to object storage if persistence across restarts is required). |
| 4 | **Streamlit Community Cloud Web Admin (`streamlit_admin/`)** | **READY WITH CONDITIONS** | App entrypoint (`streamlit_admin/app.py`), `streamlit_admin/requirements.txt`, `streamlit_admin/.streamlit/config.toml` (`enableXsrfProtection=true`, `showErrorDetails="none"`), and `secrets.toml.example` exist and pass `33/33` tests. **Conditions:** (a) Code on `feature/streamlit-web-admin-migration` + uncommitted RLS fixes must be committed and pushed to GitHub first; (b) Owner must configure Streamlit Community Cloud app entrypoint (`streamlit_admin/app.py`), secrets (`DATABASE_URL`, `SUPABASE_DB_SSL="require"`, `DB_USE_APP_ROLE="false"` until RLS approved, optional `SUPABASE_URL`/`SUPABASE_PUBLISHABLE_KEY`), and confirm whether Streamlit Cloud picks up `streamlit_admin/.streamlit/config.toml` or needs a root `.streamlit/config.toml`; (c) `pip-audit` was not run locally. |
| 5 | **Flutter Android APK (`android/`, `lib/`)** | **READY WITH CONDITIONS** | Existing `build/app/outputs/flutter-apk/app-debug.apk` (`200.26 MB`) is built and release `network_security_config.xml` strictly forbids cleartext HTTP (`cleartextTrafficPermitted="false"`). **Conditions:** (a) Default compile-time URLs in `lib/services/http_rest_api_service.dart` point to emulator loopback (`http://10.0.2.2:4000/api/v1` and `:4001/api/v1`); for public cloud deployment, rebuild with `--dart-define=API_BASE_URL=https://...` and `--dart-define=ADMIN_API_BASE_URL=https://...` (or configure at runtime via Login screen server settings); (b) `android/app/build.gradle.kts` `buildTypes.release` currently signs with `debug` keys (`TODO` comment) — acceptable for academic debug APK, requires a release keystore before Play Store/production distribution. |
| 6 | **Secrets Management & `.gitignore` Hygiene** | **READY** | Root `.gitignore` excludes `.env`, `backend/.env`, `.streamlit/secrets.toml`, `streamlit_admin/.streamlit/secrets.toml`, `*.keystore`, `*.jks`, `key.properties`, `*.cer`, `*.pem`, `*.sqlite`, `*.db`, and `backend/uploads/`. Verified `0` tracked secret files via `git ls-files`. |
| 7 | **CORS Configuration (`backend/src/config/env.js`)** | **READY WITH CONDITIONS** | Production mode strictly rejects wildcard `CORS_ORIGIN="*"`. **Condition:** Update `render.yaml` (currently pointing to `https://smart-inventory-web-admin.onrender.com`) to match the actual deployed origin(s). Note: Streamlit Web Admin queries PostgreSQL directly (no browser CORS call to Node.js), while Flutter mobile native HTTP clients do not send browser CORS origins; explicit non-wildcard origin is still required by `env.js` fail-fast validation. |
| 8 | **Authentication & Token Isolation** | **READY** | Architecture A enforces distinct `USER_JWT_SECRET` / `ADMIN_JWT_SECRET`, distinct audiences (`smart-inventory-user` / `smart-inventory-admin`), disabled `ENABLE_GUEST_DEMO` & `SEED_DEMO` in production by default, and Streamlit per-session isolation with live revocation checks. |
| 9 | **GitHub Repository Readiness** | **BLOCKED (PENDING COMMIT & PUSH)** | Active branch `feature/streamlit-web-admin-migration` has no upstream tracking branch, has `13` modified tracked files and `10+` untracked security/audit files, and `origin/main` (`7b19f77`) predates both the Streamlit migration and SEC-ST-003 remediation. Owner approval is required before committing, pushing, or merging. |
| 10 | **Public End-to-End Smoke Verification** | **NOT TESTED** | No public Node.js backend URL or Streamlit Community Cloud URL is deployed yet; live HTTPS connectivity, cold-start latency, and cross-service Supabase sync over public internet have not been tested. |

---

## 2. Environment Variables & Secrets Checklist (Zero Values Disclosed)

### 2.1 Node.js Backend (`smart-inventory-user-api` & optional `smart-inventory-admin-api`)

| Variable | Required in Prod? | Expected Configuration | Secret? |
|---|---|---|---|
| `NODE_ENV` | **Yes** | `production` | No |
| `PORT` / `ADMIN_PORT` | **Yes** | PaaS-injected `PORT` (or `4000` / `4001`) | No |
| `DB_DRIVER` | **Yes** | `postgres` | No |
| `DATABASE_URL` | **Yes** | Supabase Supavisor Session Pooler URI (port `5432`) | **YES (Secret)** |
| `SUPABASE_DB_SSL` | **Yes** | `require` (or `verify-full` + `SUPABASE_CA_CERT_PATH`) | No |
| `PG_POOL_MAX` | Recommended | `5` (safe for Supabase Nano `<=15` pooler ceiling across services) | No |
| `DB_USE_APP_ROLE` | Governance-Gated | **`false` currently**; set `true` ONLY after owner approves & applies `proposed_004` + `proposed_005` | No |
| `USER_JWT_SECRET` | **Yes** | Random `>=32`-char secret, distinct from `ADMIN_JWT_SECRET` | **YES (Secret)** |
| `ADMIN_JWT_SECRET` | **Yes** (if Admin API deployed) | Random `>=32`-char secret, distinct from `USER_JWT_SECRET` | **YES (Secret)** |
| `CORS_ORIGIN` / `ADMIN_CORS_ORIGIN` | **Yes** | Explicit HTTPS origin(s); wildcard `*` aborts startup | No |
| `SEED_DEMO` / `ENABLE_GUEST_DEMO` | Optional | Defaults to `false` in production (recommended) | No |
| `UPLOAD_DIR` | Optional | Writable directory (note: ephemeral on free PaaS restarts) | No |

### 2.2 Streamlit Community Cloud (`streamlit_admin/app.py`)

| Secret / Setting | Required? | Expected Configuration | Secret? |
|---|---|---|---|
| `DATABASE_URL` | **Yes** | Supabase PostgreSQL Session/Transaction Pooler URI (`sslmode=require`) | **YES (Secret)** |
| `SUPABASE_DB_SSL` | **Yes** | `"require"` (or `"verify-full"`) | No |
| `DB_USE_APP_ROLE` | Governance-Gated | **`"false"` currently**; set `"true"` ONLY after owner approves & applies `proposed_004` + `proposed_005` | No |
| `APP_ENV` | Optional | `"production"` | No |
| `SESSION_IDLE_TIMEOUT_MINUTES` | Optional | `60` | No |
| `SUPABASE_URL` / `SUPABASE_PUBLISHABLE_KEY` | Optional | Public URL & publishable key ONLY (NEVER `SUPABASE_SERVICE_ROLE_KEY`) | Publishable only |

### 2.3 Flutter Mobile Build Flags
- Debug/Emulator default: `http://10.0.2.2:4000/api/v1` (`API_BASE_URL`) and `http://10.0.2.2:4001/api/v1` (`ADMIN_API_BASE_URL`).
- Public cloud build command (once backend HTTPS URLs exist):
  - `flutter build apk --release --dart-define=API_BASE_URL=https://<user-api>/api/v1 --dart-define=ADMIN_API_BASE_URL=https://<admin-api>/api/v1` (requires configuring release signing keystore in `android/app/build.gradle.kts` first, or `--debug` for academic debug APK).

---

## 3. Hosting Notes & Free-First Architectural Caveats

1. **Free-Tier Backend Hosting (No Credit Card):** Per `docs/hosting_audit/FREE_HOSTING_COMPATIBILITY_REPORT.md`, **Render Free** (no card, `750` free hrs/month, `512 MB RAM`, `15 min` idle spin-down, `5 GB/month` egress) and **Railway Free** (`$5/month` recurring credits, no card, subject to GitHub account check) support `backend/Dockerfile` without code rewrites.
2. **Streamlit Community Cloud:** Free for public GitHub repositories (`streamlit_admin/app.py`), requires no credit card, and eliminates the need to host a separate static React site or Admin Backend for browser administration (though the Node.js Admin Backend `:4001` is still required if Mobile Admin Login inside Flutter is used over public internet).
3. **`render.yaml` Alignment Note:** Before using `render.yaml` as a Render Blueprint, remove or update the legacy `smart-inventory-web-admin` static service entry and align `CORS_ORIGIN` and `DB_USE_APP_ROLE` with the chosen Streamlit Community Cloud topology.
4. **Production Restrictions (Enforced):**
   - Do **NOT** execute `proposed_004_grant_app_role.sql` or `proposed_005_workspaces_owner_rls_policy.sql` against production Supabase without explicit owner sign-off.
   - Do **NOT** set `DB_USE_APP_ROLE=true` in production until both proposed SQL scripts are approved, applied, and verified on production Supabase.
   - Do **NOT** deploy or push to GitHub without explicit owner approval.
