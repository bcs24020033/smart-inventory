# Smart Inventory — Python Streamlit Web Admin

Zero-cost, card-free public Web Admin portal built with **Python + Streamlit + Supabase PostgreSQL 17**, replacing the legacy React + Fastify Admin Backend (`:4001`) deployment while preserving full compatibility with the existing Supabase schema, RLS policies, scrypt credentials, and Flutter mobile offline-first synchronization.

## Architecture Highlights
- **Direct Supabase PostgreSQL 17 Connectivity (`psycopg` + TLS `sslmode=require`)**: No separate Node.js Admin Backend needed for Web Admin operations.
- **100% Schema & Auth Parity**: Uses existing `public.users` (`scrypt$16384$8$1$...`), `workspace_memberships`, `custom_roles`, `inventory_balances`, `stock_transactions`, `physical_batches`, `stock_transfers`, `audit_logs`, and `notifications` without destructive migrations.
- **Per-Session Isolation**: Every authenticated session lives exclusively in `st.session_state` (never a global shared client).
- **Transaction-Local RLS Context**: Every workspace transaction sets `app.current_workspace_id` and `app.current_user_id` via `set_config(..., true)` and supports `SET LOCAL ROLE smart_inventory_app` via `DB_USE_APP_ROLE=true`.
- **Strict RBAC Enforcement**:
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

## Running Automated Tests

```bash
python -m pytest streamlit_admin/tests -v
```

## Deploying to Streamlit Community Cloud ($0 / No Card Required)
See [docs/streamlit_migration/DEPLOYMENT_GUIDE.md](../docs/streamlit_migration/DEPLOYMENT_GUIDE.md) for the exact step-by-step instructions.
