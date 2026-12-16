# Smart Inventory — Streamlit Community Cloud Deployment Guide ($0 / No Card Required)

This guide covers deploying `streamlit_admin/app.py` publicly on **Streamlit Community Cloud** with zero credit card requirements and full Supabase PostgreSQL 17.12 connectivity.

---

## 1. Prerequisites (Already Completed in This Branch)
- Repository: `https://github.com/bcs24020033/smart-inventory`
- Branch: `feature/streamlit-web-admin-migration` (or `main` once owner reviews and merges)
- Entrypoint: `streamlit_admin/app.py`
- Dependencies file: `streamlit_admin/requirements.txt`
- Theme & security config: `streamlit_admin/.streamlit/config.toml`
- Secrets template: `streamlit_admin/.streamlit/secrets.toml.example` (real secrets are **never** committed to Git)

---

## 2. Step-by-Step Public Deployment (Owner Action Required)

1. **Sign in to Streamlit Community Cloud**
   - Visit https://share.streamlit.io and sign in with the GitHub account that owns `bcs24020033/smart-inventory`.
2. **Create New App**
   - Click **Create app** -> **Yup, I have an app** (Deploy a public app from GitHub).
   - **Repository:** `bcs24020033/smart-inventory`
   - **Branch:** `feature/streamlit-web-admin-migration` (or `main` after merging)
   - **Main file path:** `streamlit_admin/app.py`
   - **App URL (optional):** e.g. `smart-inventory-admin` -> `https://smart-inventory-admin.streamlit.app`
3. **Configure Secrets (Before Clicking Deploy)**
   - Click **Advanced settings...** -> **Python version:** `3.11` (recommended; matches verified local Python `3.11.9`).
   - In the **Secrets** TOML editor, paste the following with your actual Supabase Supavisor connection string (copied from `backend/.env` -> `DATABASE_URL` or Supabase Dashboard -> Connect -> Session Pooler):
     ```toml
     DATABASE_URL = "postgresql://postgres.<project-ref>:<db-password>@aws-0-eu-central-1.pooler.supabase.com:5432/postgres?sslmode=require"
     SUPABASE_DB_SSL = "require"
     DB_USE_APP_ROLE = "false"
     SESSION_IDLE_TIMEOUT_MINUTES = 60
     APP_ENV = "production"
     ```
   - **IMPORTANT:**
     - Never paste `SUPABASE_SERVICE_ROLE_KEY` into Streamlit Secrets.
     - Ensure there is NO trailing `#` comment inside the `DATABASE_URL` string.
4. **Click Deploy**
   - Streamlit Community Cloud installs `streamlit_admin/requirements.txt` automatically and launches the public HTTPS app in ~1–2 minutes.

---

## 3. Optional Production RLS Hardening (Recommended)

By default, Supabase's `postgres` user has `rolbypassrls = true`. To enforce database-level forced RLS under `smart_inventory_app` on every Streamlit transaction:
1. Open Supabase Dashboard -> **SQL Editor** and run:
   ```sql
   GRANT smart_inventory_app TO postgres;
   ```
2. In Streamlit Community Cloud -> **App Settings -> Secrets**, set:
   ```toml
   DB_USE_APP_ROLE = "true"
   ```
3. Reboot the Streamlit app. Every workspace transaction will now execute `SET LOCAL ROLE smart_inventory_app` alongside `set_config('app.current_workspace_id', ..., true)` and `set_config('app.current_user_id', ..., true)`.

---

## 4. Post-Deployment Verification Checklist (Owner)

Once the public URL is live, verify:
1. Public HTTPS URL loads the Liquid Glass login page cleanly.
2. Logging in as a `GUEST` or `STAFF` account is rejected with a clear `403` access-denied error.
3. Logging in with an `OWNER` / `ADMIN` account opens the Executive Dashboard with live Supabase telemetry.
4. Open **Workspaces & Governance -> System Diagnostics -> Run Read-Only Database Health Check** and confirm `PostgreSQL 17.12`, `26` tables, `21` RLS policies.
5. Test **Reports & CSV Exports** download and **Sign Out**.

---

## 5. Local Execution Reference

```bash
pip install -r streamlit_admin/requirements.txt
cp streamlit_admin/.streamlit/secrets.toml.example streamlit_admin/.streamlit/secrets.toml
# Edit streamlit_admin/.streamlit/secrets.toml with your DATABASE_URL
streamlit run streamlit_admin/app.py
```
