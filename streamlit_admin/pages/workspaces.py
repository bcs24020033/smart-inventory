"""Workspaces Lifecycle Governance (D08 / RBAC-01), Account Security, and System Diagnostics page."""

from __future__ import annotations

import streamlit as st

from streamlit_admin.auth.rbac import role_has_permission
from streamlit_admin.auth.session import AdminSession, refresh_session_workspaces
from streamlit_admin.components.ui import (
    handle_action_error,
    render_kpi_card,
    render_page_header,
    render_paginated_dataframe,
    run_safe_action,
)
from streamlit_admin.services.container import ServiceContainer


def render_workspaces_page(services: ServiceContainer, session: AdminSession) -> None:
    ws = session.active_workspace
    if not ws:
        return
    ws_id = ws["workspace_id"]
    can_audit = role_has_permission(
        session.active_role, "audit:read", session.active_custom_permissions_json
    )

    render_page_header(
        "Workspaces, Governance & Diagnostics",
        "Manage multi-tenant workspace lifecycles (D08), account password security, and live Supabase health.",
        badge_text=f"{session.active_role} • {ws['workspace_status']}",
    )

    tab_gov, tab_ws, tab_acct, tab_diag = st.tabs(
        ["Governance Overview", "Workspaces & Lifecycle", "Account Security", "System Diagnostics"]
    )

    with tab_gov:
        if not can_audit:
            st.warning("Admin Governance Overview requires `audit:read` permission (OWNER or ADMIN).")
        else:
            try:
                ov = services.admin.get_admin_overview(session.user_id, ws_id)
                k1, k2, k3, k4 = st.columns(4)
                with k1:
                    render_kpi_card("Workspace Status", ov["workspace_status"], ov["workspace_name"], tone="info")
                with k2:
                    total_m = sum(ov["member_counts_by_role"].values())
                    render_kpi_card("Active Members", total_m, str(ov["member_counts_by_role"]), tone="success")
                with k3:
                    render_kpi_card("Pending Disposals", ov["pending_disposals"], "Awaiting RBAC-02 review", tone="warning")
                with k4:
                    render_kpi_card("Audit Log Entries", ov["total_audit_logs"], f"Pending variances: {ov['pending_transfer_variances']}", tone="info")

                st.subheader("Recent Governance Audit Activity")
                render_paginated_dataframe(
                    [
                        {
                            "Time": r["created_at"],
                            "Actor": f"{r['actor_name']} ({r['actor_role']})",
                            "Action": r["action"],
                            "Entity": f"{r['entity_type']}:{r['entity_id']}",
                            "Summary": r["summary"],
                        }
                        for r in ov["recent_audit_logs"]
                    ],
                    key_prefix="gov_recent_aud",
                    empty_message="No audit entries recorded yet.",
                )
            except Exception as exc:
                handle_action_error(exc)

    with tab_ws:
        render_paginated_dataframe(
            [
                {
                    "Workspace ID": w["workspace_id"],
                    "Name": w["workspace_name"],
                    "Status": w["workspace_status"],
                    "Your Role": w["role"],
                    "Description": w.get("workspace_description") or "",
                }
                for w in session.workspaces
            ],
            key_prefix="ws_list_tbl",
        )

        c1, c2 = st.columns(2)
        with c1:
            with st.form("create_workspace_form"):
                st.subheader("Create New Workspace")
                new_ws_name = st.text_input("Workspace Name *", placeholder="e.g. Regional Medical Depot")
                new_ws_desc = st.text_area("Description", height=68)
                if st.form_submit_button("Create Workspace", type="primary"):
                    if run_safe_action(
                        lambda: services.admin.create_workspace(
                            session.user_id, name=new_ws_name, description=new_ws_desc
                        ),
                        f"Workspace '{new_ws_name.strip()}' created (you are OWNER).",
                    ):
                        updated = services.auth.list_user_admin_workspaces(session.user_id)
                        refresh_session_workspaces(st.session_state, updated)
                        st.rerun()

        with c2:
            st.subheader("Workspace Lifecycle Status (OWNER Only — RBAC-01)")
            if session.active_role != "OWNER":
                st.info("Only a workspace OWNER can transition workspace status (ACTIVE / ARCHIVED / DELETED).")
            else:
                with st.form("ws_status_form"):
                    statuses = ["ACTIVE", "ARCHIVED", "DELETED"]
                    cur_idx = statuses.index(ws["workspace_status"]) if ws["workspace_status"] in statuses else 0
                    target_status = st.selectbox("Target Status", statuses, index=cur_idx)
                    confirm_text = st.text_input(
                        f"Type `{ws['workspace_name']}` to confirm status change"
                    )
                    if st.form_submit_button("Apply Lifecycle Status", type="primary"):
                        if confirm_text.strip() != ws["workspace_name"]:
                            st.warning("Workspace name confirmation did not match.")
                        elif run_safe_action(
                            lambda: services.admin.update_workspace_status(
                                session.user_id, ws_id, status=target_status
                            ),
                            f"Workspace status changed to {target_status}.",
                        ):
                            updated = services.auth.list_user_admin_workspaces(session.user_id)
                            refresh_session_workspaces(st.session_state, updated)
                            st.rerun()

    with tab_acct:
        st.subheader("Change Your Password")
        with st.form("change_password_form"):
            cur_pw = st.text_input("Current Password", type="password")
            new_pw = st.text_input("New Password (min 8 chars)", type="password")
            conf_pw = st.text_input("Confirm New Password", type="password")
            if st.form_submit_button("Update Password", type="primary"):
                if new_pw != conf_pw:
                    st.error("New password and confirmation do not match.")
                else:
                    run_safe_action(
                        lambda: services.auth.change_password(session.user_id, cur_pw, new_pw),
                        "Password updated and prior refresh tokens revoked.",
                    )

    with tab_diag:
        st.subheader("Runtime & Database Diagnostics (Secrets Redacted)")
        st.json(services.settings.safe_summary())
        if st.button("Run Read-Only Database Health Check"):
            try:
                health = services.db.health_check()
                st.success(
                    f"Connected to {health['server_version']} "
                    f"({health['table_count']} tables, {health['rls_policy_count']} RLS policies)."
                )
                st.json(health)
            except Exception as exc:
                handle_action_error(exc)
