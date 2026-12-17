# Smart Inventory — Python Streamlit Web Admin

Zero-cost, card-free public Web Admin portal built with **Python + Streamlit + Supabase PostgreSQL 17**, replacing the legacy React + Fastify Admin Backend (`:4001`) deployment while preserving full compatibility with the existing Supabase schema, RLS policies, scrypt credentials, and Flutter mobile offline-first synchronization.

## Architecture & Security Highlights
- **Direct Supabase PostgreSQL 17 Connectivity (`psycopg` + TLS `sslmode=require`)**: No separate Node.js Admin Backend needed for Web Admin operations.
- **100% Schema & Auth Parity**: Uses existing `public.users` (`scrypt$16384$8$1$...`), `workspace_memberships`, `custom_roles`, `inventory_balances`, `stock_transactions`, `physical_batches`, `stock_transfers`, `audit_logs`, and `notifications` without destructive migrations.
- **Per-Session Isolation & Live Revocation Detection (`SEC-ST-006`)**: Every authenticated session lives exclusively in `st.session_state`, cleans up per-login Supabase GoTrue clients atomically, and validates `users.is_active` + `users.updated_at` against the live DB to revoke stale sessions after password changes or deactivation.
- **XSS-Safe Rendering (`SEC-ST-001`)**: All user-supplied database strings rendered inside HTML/Markdown cards or badges are strictly escaped via `html.escape(..., quote=True)`.
- **Tenant Isolation & Cross-Workspace BOLA Guards (`SEC-ST-002`)**: Every workspace transaction sets `app.current_workspace_id` and `app.current_user_id` via `set_config(..., true)`, validates all referenced foreign keys (`category_id`, `warehouse_id`, `location_id`, `product_id`, `physical_batch_id`, `custom_role_id`) belong to the active workspace, and supports `SET LOCAL ROLE smart_inventory_app` via `DB_USE_APP_ROLE=true` (after owner executes `docs/final_security/proposed_004_grant_app_role.sql`).
- **Brute-Force & DoS Hardening (`SEC-ST-004`, `SEC-ST-005`)**: Enforces `MAX_PASSWORD_LENGTH = 128`, bounded LRU `LoginRateLimiter`, and dummy scrypt verification timing equalization for unknown emails.
- **Strict RBAC & Domain Policies**:
  - Rejects `GUEST` (`usr_guest_demo`), disabled users, and `STAFF`-only users.
  - `RBAC-01`: Workspace lifecycle changes and custom roles restricted to `OWNER`.
  - `RBAC-02`: Disposal self-approval prohibited.
  - `OPEN-WS-08`: Sole active `OWNER` protected against demotion/revocation.
  - `OPEN-REV-04`: Chained reversal blocked.
  - `D05`: Quarantined batches block `STOCK_IN`, `STOCK_OUT`, upward `ADJUSTMENT`, reservations, and transfers.
  - `POLICY-GAP-INV-01`: `batch_tracking_enabled` locked once activity exists.

## Local Development

```bash
pip install -r streamlit_admin/requirements.txt
cp streamlit_admin/.streamlit/secrets.toml.example streamlit_admin/.streamlit/secrets.toml
# Fill in DATABASE_URL in streamlit_admin/.streamlit/secrets.toml (never commit it)
streamlit run streamlit_admin/app.py
```

## Running Automated Tests (`29 / 29` PASS)

```bash
python -m compileall -q streamlit_admin
python -m pytest streamlit_admin/tests -v
```

Includes `20` baseline functional/RBAC/UI `AppTest` tests plus `9` Phase 2 security remediation tests in `streamlit_admin/tests/test_security_remediation.py`.

## Deploying to Streamlit Community Cloud ($0 / No Card Required)
- Deployment Guide: [`docs/streamlit_migration/DEPLOYMENT_GUIDE.md`](../docs/streamlit_migration/DEPLOYMENT_GUIDE.md)
- Hosting & Readiness Report: [`docs/final_security/PUBLIC_DEPLOYMENT_REPORT.md`](../docs/final_security/PUBLIC_DEPLOYMENT_REPORT.md)
- Optional Non-Bypassable RLS Grant (`SEC-ST-003`): [`docs/final_security/proposed_004_grant_app_role.sql`](../docs/final_security/proposed_004_grant_app_role.sql)
