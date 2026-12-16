-- =============================================================================
-- Smart Inventory — Supabase PostgreSQL Row Level Security & Workspace Isolation
-- Defense-in-Depth: Even if a query runs under a non-superuser role, PostgreSQL
-- RLS enforces strict active-workspace tenant isolation using transaction-local
-- context (`SET LOCAL app.current_workspace_id`, `SET LOCAL app.current_user_id`).
-- =============================================================================

-- Helper functions reading transaction-local session context (Supavisor Transaction-mode safe)
CREATE OR REPLACE FUNCTION app_current_workspace_id()
RETURNS TEXT AS $$
  SELECT NULLIF(current_setting('app.current_workspace_id', true), '');
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION app_current_user_id()
RETURNS TEXT AS $$
  SELECT NULLIF(current_setting('app.current_user_id', true), '');
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION app_is_active_workspace_member(target_workspace_id TEXT)
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1
    FROM workspace_memberships wm
    WHERE wm.workspace_id = target_workspace_id
      AND wm.user_id = app_current_user_id()
      AND wm.status = 'ACTIVE'
  );
$$ LANGUAGE sql STABLE SECURITY DEFINER;

-- Least-privilege runtime role for application-level queries (separate from migration owner)
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'smart_inventory_app') THEN
    CREATE ROLE smart_inventory_app NOLOGIN;
  END IF;
END
$$;

-- Revoke public/anon direct access (Flutter & Web Admin must authenticate via Fastify Backends)
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO smart_inventory_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO smart_inventory_app;
GRANT EXECUTE ON FUNCTION app_current_workspace_id() TO smart_inventory_app;
GRANT EXECUTE ON FUNCTION app_current_user_id() TO smart_inventory_app;
GRANT EXECUTE ON FUNCTION app_is_active_workspace_member(TEXT) TO smart_inventory_app;

-- Enable & Force RLS across all workspace-scoped tables
DO $$
DECLARE
  tbl TEXT;
  ws_tables TEXT[] := ARRAY[
    'custom_roles',
    'workspace_memberships',
    'warehouses',
    'storage_locations',
    'categories',
    'products',
    'product_packaging_configurations',
    'physical_batches',
    'inventory_balances',
    'inventory_reservations',
    'stock_transactions',
    'transaction_unit_snapshots',
    'transaction_reversals',
    'stock_transfers',
    'audit_logs',
    'notifications',
    'uploaded_files',
    'sync_idempotency_keys',
    'sync_cursors'
  ];
BEGIN
  FOREACH tbl IN ARRAY ws_tables LOOP
    EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY;', tbl);
    EXECUTE format('ALTER TABLE %I FORCE ROW LEVEL SECURITY;', tbl);

    EXECUTE format('DROP POLICY IF EXISTS workspace_isolation_policy ON %I;', tbl);
    EXECUTE format($p$
      CREATE POLICY workspace_isolation_policy ON %I
      AS PERMISSIVE
      FOR ALL
      TO smart_inventory_app
      USING (
        workspace_id = app_current_workspace_id()
        AND app_is_active_workspace_member(workspace_id)
      )
      WITH CHECK (
        workspace_id = app_current_workspace_id()
        AND app_is_active_workspace_member(workspace_id)
      );
    $p$, tbl);
  END LOOP;
END
$$;

-- Workspaces table RLS: user can only inspect workspaces where they hold an ACTIVE membership
ALTER TABLE workspaces ENABLE ROW LEVEL SECURITY;
ALTER TABLE workspaces FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS workspaces_member_access ON workspaces;
CREATE POLICY workspaces_member_access ON workspaces
  AS PERMISSIVE
  FOR ALL
  TO smart_inventory_app
  USING (app_is_active_workspace_member(id))
  WITH CHECK (created_by_user_id = app_current_user_id());

-- Notification reads RLS: user can only manage their own read receipts
ALTER TABLE notification_reads ENABLE ROW LEVEL SECURITY;
ALTER TABLE notification_reads FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS notification_reads_self_policy ON notification_reads;
CREATE POLICY notification_reads_self_policy ON notification_reads
  AS PERMISSIVE
  FOR ALL
  TO smart_inventory_app
  USING (user_id = app_current_user_id())
  WITH CHECK (user_id = app_current_user_id());
