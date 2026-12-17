-- ============================================================================
-- PROPOSED MIGRATION (OWNER APPROVAL REQUIRED — NOT AUTO-APPLIED TO PRODUCTION)
-- Smart Inventory — Enable Runtime RLS Role Switching for SEC-ST-003
-- ============================================================================
-- Purpose:
--   All 21 tenant tables already enforce FORCE ROW LEVEL SECURITY for the
--   `smart_inventory_app` NOLOGIN role (`backend/supabase/migrations/002_rls_and_workspace_isolation.sql`).
--   On Supabase PostgreSQL 17, `pg_auth_members` shows `postgres` holds
--   `admin_option = true` on `smart_inventory_app`, but `inherit_option = false`
--   and `set_option = false` (`pg_has_role('postgres', 'smart_inventory_app', 'SET') = false`),
--   causing `SET LOCAL ROLE smart_inventory_app` to fail with SQLSTATE 42501.
--
-- Placement Note:
--   Kept intentionally under `docs/final_security/` (outside
--   `backend/supabase/migrations/`) so automated migration runners NEVER apply
--   it without explicit owner review and authorization.
--
-- Owner Action:
--   1. Review this SQL and `docs/final_security/SEC_ST_003_RLS_RUNTIME_FINAL_VERIFICATION.md`.
--   2. Run ONLY in Supabase Dashboard -> SQL Editor (as project owner) once approved.
--   3. Verify `pg_has_role('postgres', 'smart_inventory_app', 'SET')` returns `true`
--      and `SET LOCAL ROLE smart_inventory_app` succeeds inside a rolled-back tx.
--   4. Set `DB_USE_APP_ROLE = "true"` in Streamlit Community Cloud Secrets.
--      (Note: Node.js Backend requires route-level `withWorkspaceContext` adoption
--      before it can enforce `smart_inventory_app` RLS at runtime — see RLS-DEF-002.)
-- ============================================================================

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'smart_inventory_app') THEN
    EXECUTE 'GRANT smart_inventory_app TO postgres WITH INHERIT FALSE, SET TRUE';
  ELSE
    RAISE EXCEPTION 'Role smart_inventory_app does not exist. Apply 002_rls_and_workspace_isolation.sql first.';
  END IF;
END
$$;

-- Optional post-execution verification (run manually in a read-only rolled-back tx):
-- BEGIN;
-- SELECT pg_has_role('postgres', 'smart_inventory_app', 'SET') AS has_set_option;
-- SET LOCAL ROLE smart_inventory_app;
-- SELECT current_user, session_user, current_setting('app.current_workspace_id', true);
-- ROLLBACK;
