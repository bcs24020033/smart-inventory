# Smart Inventory — Free Public Web Admin Deployment Report (Phase 5)

**Target Platform:** Streamlit Community Cloud (`https://share.streamlit.io`)  
**Deployment Status:** **`PENDING OWNER ACTION`** (`BLOCKED` — requires owner GitHub push + owner OAuth sign-in on Streamlit Community Cloud + Secrets entry)  
**Live Public URL:** *None yet — intentionally NOT fabricated. Will be issued as `https://<app-name>.streamlit.app` upon owner completion of the 4-step procedure below.*

---

## 1. Free-Tier & No-Bank-Card Verification (2025–2026 Policy)

Verified against current Streamlit Community Cloud documentation:

| Requirement | Streamlit Community Cloud Status |
|---|---|
| Cost | **$0 / Free** |
| Bank / Credit Card Required | **No** (GitHub OAuth only) |
| Public Apps Allowed | Unlimited (`*.streamlit.app` HTTPS URL) |
| Private Apps Allowed | 1 private app per workspace |
| Compute / Memory Bounds | ~0.078–2 CPU cores, 690 MB–2.7 GB RAM, up to 50 GB storage |
| Idle Behavior | Hibernates after 12 hours of zero traffic (manual wake click required) |
| Custom Domain | Not supported (`*.streamlit.app` subdomain only) |
| Separate Node.js Admin Backend Required? | **No** — `streamlit_admin/app.py` connects directly to Supabase PostgreSQL 17 over TLS (`sslmode=require`) |

---

## 2. Deployment Configuration Readiness Check (PASS)

| Artifact | Path | Status | Verification Notes |
|---|---|---|---|
| Entrypoint | `streamlit_admin/app.py` | **READY** | Self-resolves repo root onto `sys.path`; stateless `@st.cache_resource` DB pool; isolated per-browser `st.session_state`; XSS-escaped sidebar; live session revocation check |
| Python Dependencies | `streamlit_admin/requirements.txt` | **READY** | Pinned compatible bounds: `streamlit>=1.50.0,<2.0.0`, `psycopg[binary]>=3.2.0,<4.0.0`, `supabase>=2.10.0,<3.0.0`, `plotly>=5.24.0,<7.0.0`, `pandas>=2.2.0,<3.0.0` |
| Streamlit Server & Security Config | `streamlit_admin/.streamlit/config.toml` | **READY** | `headless = true`, `enableXsrfProtection = true`, `showErrorDetails = "none"`, `gatherUsageStats = false`, `maxUploadSize = 10` |
| Secrets Template | `streamlit_admin/.streamlit/secrets.toml.example` | **READY** | Contains zero real credentials; documents `DATABASE_URL`, `SUPABASE_DB_SSL`, `DB_USE_APP_ROLE`, `SESSION_IDLE_TIMEOUT_MINUTES`, `APP_ENV` |
| Live Supabase PostgreSQL 17.12 Connectivity | `aws-0-eu-central-1.pooler.supabase.com:5432` | **VERIFIED** | Confirmed read-only over TLS (`sslmode=require`) in Phase 3 (`26` tables, `21` forced RLS tables, `get_dashboard_summary` returned all 16 KPI fields) |

---

## 3. Exact Owner Steps to Complete Public Deployment (4 Steps, ~3 Minutes)

1. **Publish the feature branch to GitHub (from Phase 4):**
   ```powershell
   git push -u origin feature/streamlit-web-admin-migration
   ```
2. **Create the app in Streamlit Community Cloud:**
   - Sign in at `https://share.streamlit.io` using your GitHub account (`bcs24020033`).
   - Click **Create app** → **Deploy a public app from GitHub**.
   - **Repository:** `bcs24020033/smart-inventory`
   - **Branch:** `feature/streamlit-web-admin-migration`
   - **Main file path:** `streamlit_admin/app.py`
3. **Configure Secrets (`App Settings` → `Secrets`):**
   Paste the TOML below using your Supabase Supavisor Session Pooler URL (never commit real values to Git):
   ```toml
   DATABASE_URL = "postgresql://postgres.<project-ref>:<db-password>@aws-0-eu-central-1.pooler.supabase.com:5432/postgres?sslmode=require"
   SUPABASE_DB_SSL = "require"
   DB_USE_APP_ROLE = "false" # Set to "true" after executing docs/final_security/proposed_004_grant_app_role.sql in Supabase SQL Editor
   SESSION_IDLE_TIMEOUT_MINUTES = 60
   APP_ENV = "production"
   ```
4. **Post-Deploy Smoke Verification Checklist (Run After Live URL Loads):**
   - [ ] Public HTTPS URL loads the Smart Inventory Web Admin login screen with zero stack traces.
   - [ ] `GUEST` and `STAFF` accounts are rejected (`403`).
   - [ ] `OWNER` / `ADMIN` / `MANAGER` login succeeds and displays live Supabase KPIs.
   - [ ] `MANAGER` does **not** see the **Audit Logs** navigation item.
   - [ ] Sign Out clears session cleanly and returns to the login screen.
