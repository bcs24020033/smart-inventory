# Smart Inventory — Streamlit Web Admin Migration Plan

**Branch:** `feature/streamlit-web-admin-migration` (branched from `main` @ `7b19f77`)  
**Scope:** Migrate the Smart Inventory Web Admin portal from React 19 + Fastify Admin Backend (`:4001`) to a self-contained **Python Streamlit Web Admin** (`streamlit_admin/`) deployable on **Streamlit Community Cloud ($0/month, no bank card required)** while keeping the existing **Supabase PostgreSQL 17.12** database and **Flutter mobile offline-first app** completely intact.

---

## 1. Motivation & Hosting Driver

Prior free-hosting audits (`docs/hosting_audit/FREE_HOSTING_COMPATIBILITY_REPORT.md`) confirmed that deploying a persistent Node.js Fastify Admin Backend (`:4001`) on major PaaS platforms (Render, Railway, Fly.io, Heroku) now requires a payment card or imposes restrictive credit expiry. By contrast, **Streamlit Community Cloud** provides free public HTTPS hosting directly from GitHub with no credit card requirement, and Python's `psycopg` connects directly over TLS (`sslmode=require`) to the existing Supabase PostgreSQL 17.12 Supavisor pooler.

## 2. Target Architecture

| Layer | Before Migration | After Migration | Status |
|---|---|---|---|
| **Mobile App** | Flutter Android + SQLite/Drift offline-first | **Unchanged** (zero rewrite) | Preserved |
| **User Sync Backend** | Fastify 5 (`backend/src/server.js`, `:4000`) | **Preserved** for Flutter `/sync/pull`, `/sync/mutations`, `/auth/*` | Preserved |
| **Web Admin UI** | React 19 + TypeScript + Vite (`web_admin/`) | **Python Streamlit (`streamlit_admin/app.py`)** | Replaced (`web_admin/` archived as rollback reference) |
| **Admin Backend API** | Fastify 5 (`backend/src/adminServer.js`, `:4001`) | **Embedded Python Service Layer (`streamlit_admin/services/`)** | Replaced for Web Admin (`backend/` preserved for User Sync & rollback) |
| **Cloud Database** | Supabase PostgreSQL 17.12 (26 tables, 21 RLS policies) | **Unchanged** (zero schema changes, zero migrations required) | Shared & Intact |

## 3. Phased Execution Blueprint

1. **Baseline & Branch Isolation**: Branch `feature/streamlit-web-admin-migration` from `main` without touching `main` or production data.
2. **Functional Inventory**: Map every React Web Admin screen and Fastify Admin Backend endpoint (`auth`, `workspaces`, `members`, `custom roles`, `warehouses`, `GPS locations`, `categories`, `products`, `packaging`, `batches/quarantine`, `balances`, `ledger`, `disposals`, `reversals`, `reservations`, `transfers`, `reports/CSV`, `notifications`, `audit logs`).
3. **Security & Compatibility Design**: Confirm Node.js <-> Python `scrypt` password hash parity, per-session `st.session_state` isolation, transaction-local PostgreSQL RLS context (`set_config`), and exact RBAC rules (`RBAC-01`, `RBAC-02`, `OPEN-WS-08`, `OPEN-REV-04`, `D05`, `D07`, `D20`, `POLICY-GAP-INV-01`).
4. **Modular Streamlit Implementation**: Build `streamlit_admin/` with clear separation of `config/`, `utils/`, `auth/`, `services/`, `components/`, `pages/` (11 pages), and `app.py`.
5. **Automated & Live Read-Only Verification**: Run `compileall`, `pytest` (unit + RBAC + `AppTest` UI smoke across all 11 pages), read-only live Supabase PostgreSQL 17.12 verification, and zero-regression checks on `backend/` (`35/35`) and Flutter (`116/116`).
6. **Safe Retirement Strategy**: Retain `web_admin/` and `backend/` in the repository as documented rollback/Flutter-sync components rather than destructively deleting shared sync code.
7. **Deployment Handoff**: Push `feature/streamlit-web-admin-migration` and provide exact Streamlit Community Cloud owner deployment steps.

## 4. Safe Retirement & Rollback Policy

- **`web_admin/`**: Retained in-repo as read-only legacy archive until the owner completes public Streamlit Community Cloud verification and decides to archive or prune it in a follow-up PR.
- **`backend/src/server.js` (User Backend)**: **Must remain active** — Flutter's `HttpRestApiService` relies on its REST endpoints (`/auth/*`, `/sync/pull`, `/sync/mutations`, `/uploads/images`).
- **`backend/src/adminServer.js` (Admin Backend)**: No longer required for public Web Admin hosting; retained alongside `backend/` so `npm test` (`35/35`) and rollback remain 100% functional.
