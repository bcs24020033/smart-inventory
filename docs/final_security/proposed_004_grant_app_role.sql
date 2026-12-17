-- ============================================================================
-- PROPOSED MIGRATION (OWNER APPROVAL REQUIRED — NOT AUTO-APPLIED TO PRODUCTION)
-- Smart Inventory — Enable Runtime RLS Role Switching for SEC-ST-003
-- ============================================================================
-- Purpose:
--   All 21 tenant tables already enforce FORCE ROW LEVEL SECURITY for the
--   `smart_inventory_app` NOLOGIN role (`backend/supabase/migrations/002_rls_and_workspace_isolation.sql`).
--   On Supabase PostgreSQL 17, the default `postgres` connection role has
--   `rolbypassrls = true` and lacks membership in `smart_inventory_app`, causing
--   `SET LOCAL ROLE smart_inventory_app` to fail with SQLSTATE 42501.
--
-- Placement Note:
--   Kept intentionally under `docs/final_security/` (outside
--   `backend/supabase/migrations/`) so automated migration runners NEVER apply
--   it without explicit owner review and authorization.
--
-- Owner Action:
--   1. Review this SQL carefully.
--   2. Run it in the Supabase Dashboard -> SQL Editor (as project owner).
--   3. After verifying `SET LOCAL ROLE smart_inventory_app;` succeeds in a
--      read-only test transaction, set `DB_USE_APP_ROLE = "true"` in Streamlit
--      Community Cloud Secrets and Node.js backend production environment vars.
-- ============================================================================

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'smart_inventory_app') THEN
    EXECUTE 'GRANT smart_inventory_app TO postgres';
  ELSE
    RAISE EXCEPTION 'Role smart_inventory_app does not exist. Apply 002_rls_and_workspace_isolation.sql first.';
  END IF;
END
$$;

-- Optional post-execution verification (run manually in a transaction):
-- BEGIN;
-- SET LOCAL ROLE smart_inventory_app;
-- SELECT current_user, current_setting('app.current_workspace_id', true);
-- ROLLBACK;
