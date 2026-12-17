-- ============================================================================
-- PROPOSED MIGRATION (OWNER APPROVAL REQUIRED — NOT AUTO-APPLIED TO PRODUCTION)
-- Smart Inventory — Split Workspaces RLS Policy for Active OWNER Lifecycle
-- Defect ID: RLS-DEF-003 (SEC-ST-003 Complete RLS Remediation)
-- ============================================================================
-- Problem Solved:
--   In `backend/supabase/migrations/002_rls_and_workspace_isolation.sql`,
--   `workspaces_member_access` was defined as a single `FOR ALL` policy:
--     USING (app_is_active_workspace_member(id))
--     WITH CHECK (created_by_user_id = app_current_user_id())
--   This caused three security/functional issues under `smart_inventory_app`:
--     1. A promoted second active `OWNER` (not `created_by_user_id`) was
--        blocked (SQLSTATE 42501) from updating workspace lifecycle status
--        (`ACTIVE` / `ARCHIVED` / `DELETED`).
--     2. An original creator who was later demoted to a non-OWNER role still
--        satisfied `created_by_user_id = app_current_user_id()` at the DB layer.
--     3. `FOR ALL` permitted physical `DELETE FROM workspaces` for any active
--        member, contradicting Smart Inventory's soft-delete lifecycle policy.
--
-- Proposed Fix:
--   1. Harden `app_is_active_workspace_member(TEXT)` with fixed `search_path`
--      and active-user verification (`users.is_active = 1`).
--   2. Add `app_is_active_workspace_owner(TEXT)` (`SECURITY DEFINER`, fixed
--      `search_path`) verifying BOTH `workspace_memberships.role = 'OWNER'`
--      AND `status = 'ACTIVE'` AND `users.is_active = 1`.
--   3. Replace `workspaces_member_access` with explicit per-command policies:
--      - `workspaces_select_member` (`FOR SELECT`): active workspace members.
--      - `workspaces_insert_creator` (`FOR INSERT`): authenticated active
--        creator only (`created_by_user_id = app_current_user_id()`).
--      - `workspaces_update_owner` (`FOR UPDATE`): active OWNER AND scoped
--        to the active transaction workspace (`id = app_current_workspace_id()`).
--      - `DELETE`: intentionally NO policy (default-deny under PostgreSQL RLS).
--   4. Protect `workspaces.created_by_user_id` and `workspaces.id` against
--      mutation via an immutability trigger.
--
-- Placement Note:
--   Intentionally stored under `docs/final_security/` (outside
--   `backend/supabase/migrations/`) so automated migration runners NEVER
--   apply it to production without explicit owner review and authorization.
--
-- Owner Action (ONLY after reviewing `SEC_ST_003_COMPLETE_REMEDIATION_REPORT.md`):
--   1. Apply `docs/final_security/proposed_004_grant_app_role.sql` first.
--   2. Apply this file in Supabase Dashboard -> SQL Editor as project owner.
--   3. Enable `DB_USE_APP_ROLE=true` in Streamlit, User Backend, and Admin Backend.
-- ============================================================================

-- 1. Harden existing active-member helper (fixed search_path + active user check)
CREATE OR REPLACE FUNCTION public.app_is_active_workspace_member(target_workspace_id TEXT)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.workspace_memberships wm
    JOIN public.users u ON u.id = wm.user_id
    WHERE wm.workspace_id = target_workspace_id
      AND wm.user_id = public.app_current_user_id()
      AND wm.status = 'ACTIVE'
      AND u.is_active = 1
  );
$$;

-- 2. Add active-OWNER helper (fixed search_path + OWNER role + ACTIVE membership + active user)
CREATE OR REPLACE FUNCTION public.app_is_active_workspace_owner(target_workspace_id TEXT)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.workspace_memberships wm
    JOIN public.users u ON u.id = wm.user_id
    WHERE wm.workspace_id = target_workspace_id
      AND wm.user_id = public.app_current_user_id()
      AND wm.role = 'OWNER'
      AND wm.status = 'ACTIVE'
      AND u.is_active = 1
  );
$$;

-- Least-privilege execution grants
REVOKE ALL ON FUNCTION public.app_is_active_workspace_member(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.app_is_active_workspace_owner(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.app_is_active_workspace_member(TEXT) TO smart_inventory_app;
GRANT EXECUTE ON FUNCTION public.app_is_active_workspace_owner(TEXT) TO smart_inventory_app;

-- 3. Protect immutable workspace identity/creator fields from modification on UPDATE
CREATE OR REPLACE FUNCTION public.enforce_workspace_creator_immutable()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NEW.id IS DISTINCT FROM OLD.id THEN
    RAISE EXCEPTION 'workspaces.id is immutable' USING ERRCODE = '42501';
  END IF;
  IF NEW.created_by_user_id IS DISTINCT FROM OLD.created_by_user_id THEN
    RAISE EXCEPTION 'workspaces.created_by_user_id is immutable' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_workspaces_immutable_creator ON public.workspaces;
CREATE TRIGGER trg_workspaces_immutable_creator
BEFORE UPDATE ON public.workspaces
FOR EACH ROW
EXECUTE FUNCTION public.enforce_workspace_creator_immutable();

-- 4. Replace monolithic FOR ALL policy with explicit per-command RLS policies on workspaces
ALTER TABLE public.workspaces ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workspaces FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS workspaces_member_access ON public.workspaces;
DROP POLICY IF EXISTS workspaces_select_member ON public.workspaces;
DROP POLICY IF EXISTS workspaces_insert_creator ON public.workspaces;
DROP POLICY IF EXISTS workspaces_update_owner ON public.workspaces;

-- SELECT: Any active member of the workspace may inspect the workspace record.
CREATE POLICY workspaces_select_member ON public.workspaces
  AS PERMISSIVE
  FOR SELECT
  TO smart_inventory_app
  USING (public.app_is_active_workspace_member(id));

-- INSERT: Only the authenticated active user listed as `created_by_user_id` may insert.
CREATE POLICY workspaces_insert_creator ON public.workspaces
  AS PERMISSIVE
  FOR INSERT
  TO smart_inventory_app
  WITH CHECK (
    public.app_current_user_id() IS NOT NULL
    AND created_by_user_id = public.app_current_user_id()
    AND EXISTS (
      SELECT 1
      FROM public.users u
      WHERE u.id = public.app_current_user_id()
        AND u.is_active = 1
    )
  );

-- UPDATE: Only an active OWNER of the workspace, within a transaction explicitly
-- scoped to that same workspace (`id = app_current_workspace_id()`), may update it.
-- ADMIN, MANAGER, STAFF, GUEST, demoted creators, and revoked owners are DENIED.
CREATE POLICY workspaces_update_owner ON public.workspaces
  AS PERMISSIVE
  FOR UPDATE
  TO smart_inventory_app
  USING (
    id = public.app_current_workspace_id()
    AND public.app_is_active_workspace_owner(id)
  )
  WITH CHECK (
    id = public.app_current_workspace_id()
    AND public.app_is_active_workspace_owner(id)
  );

-- DELETE: Intentionally omitted (default-deny under PostgreSQL RLS).
-- Workspaces use soft lifecycle transitions (`status = 'DELETED'`) via UPDATE.

-- ============================================================================
-- Optional Rollback Reference (if ever required by owner):
--   DROP TRIGGER IF EXISTS trg_workspaces_immutable_creator ON public.workspaces;
--   DROP FUNCTION IF EXISTS public.enforce_workspace_creator_immutable();
--   DROP POLICY IF EXISTS workspaces_select_member ON public.workspaces;
--   DROP POLICY IF EXISTS workspaces_insert_creator ON public.workspaces;
--   DROP POLICY IF EXISTS workspaces_update_owner ON public.workspaces;
--   DROP FUNCTION IF EXISTS public.app_is_active_workspace_owner(TEXT);
--   CREATE POLICY workspaces_member_access ON public.workspaces
--     AS PERMISSIVE FOR ALL TO smart_inventory_app
--     USING (app_is_active_workspace_member(id))
--     WITH CHECK (created_by_user_id = app_current_user_id());
-- ============================================================================
