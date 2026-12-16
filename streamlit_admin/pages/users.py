"""Users, Workspace Memberships, Role Governance (OPEN-WS-08), and Custom Roles page."""

from __future__ import annotations

import json
import streamlit as st

from streamlit_admin.auth.rbac import VALID_CUSTOM_PERMISSIONS, role_has_permission
from streamlit_admin.auth.session import AdminSession
from streamlit_admin.components.ui import (
    handle_action_error,
    render_page_header,
    render_paginated_dataframe,
    run_safe_action,
)
from streamlit_admin.services.container import ServiceContainer


def render_users_page(services: ServiceContainer, session: AdminSession) -> None:
    ws = session.active_workspace
    if not ws:
        return
    ws_id = ws["workspace_id"]
    is_active = ws["workspace_status"] == "ACTIVE"
    can_manage_members = role_has_permission(
        session.active_role, "member:manage", session.active_custom_permissions_json
    ) and is_active
    can_manage_roles = role_has_permission(
        session.active_role, "role:manage", session.active_custom_permissions_json
    ) and is_active

    render_page_header(
        "Users, Members & RBAC Roles",
        "Manage workspace memberships, enforce sole-OWNER safety (OPEN-WS-08), and configure OWNER-managed custom roles.",
        badge_text=f"{session.active_role} • {ws['workspace_name']}",
    )

    tab_mem, tab_roles = st.tabs(["Workspace Members", "Custom Roles (OWNER)"])

    try:
        members = services.admin.list_members(session.user_id, ws_id)
        custom_roles = services.admin.list_custom_roles(session.user_id, ws_id)
    except Exception as exc:
        handle_action_error(exc)
        return

    with tab_mem:
        render_paginated_dataframe(
            [
                {
                    "Display Name": m["display_name"],
                    "Email": m["email"],
                    "Role": m["role"],
                    "Custom Role": m.get("custom_role_name") or "—",
                    "Membership Status": m["status"],
                    "Account Active": "YES" if int(m.get("is_active") or 0) == 1 else "NO",
                    "Updated": m["updated_at"],
                }
                for m in members
            ],
            key_prefix="mem_tbl",
            empty_message="No members found in this workspace.",
        )

        if not can_manage_members:
            st.info("Viewing only. Requires member:manage (OWNER or ADMIN) on an ACTIVE workspace to modify members.")
        else:
            c1, c2 = st.columns(2)
            cr_map = {"None": None, **{r["name"]: r["id"] for r in custom_roles}}
            assignable_roles = ["OWNER", "ADMIN", "MANAGER", "STAFF"] if session.active_role == "OWNER" else ["ADMIN", "MANAGER", "STAFF"]

            with c1:
                with st.form("invite_member_form"):
                    st.subheader("Add / Invite Member")
                    email = st.text_input("Email *", placeholder="user@company.com")
                    display_name = st.text_input("Display Name (for new user)")
                    role = st.selectbox("Workspace Role *", assignable_roles, index=len(assignable_roles) - 1)
                    cr_choice = st.selectbox("Custom Role (optional)", list(cr_map.keys()))
                    init_pw = st.text_input(
                        "Initial Password (required only if account does not exist yet)",
                        type="password",
                    )
                    if st.form_submit_button("Add Member", type="primary"):
                        if run_safe_action(
                            lambda: services.admin.invite_or_add_member(
                                session.user_id,
                                ws_id,
                                email=email,
                                role=role,
                                display_name=display_name,
                                initial_password=init_pw or None,
                                custom_role_id=cr_map[cr_choice],
                            ),
                            f"Added {email.strip().lower()} as {role}.",
                        ):
                            st.rerun()

            with c2:
                st.subheader("Update / Revoke Membership")
                mmap = {f"{m['email']} ({m['role']} • {m['status']})": m for m in members}
                sel_m = mmap[st.selectbox("Select Member", list(mmap.keys()), key="upd_mem_sel")]
                with st.form("update_member_form"):
                    role_opts = ["OWNER", "ADMIN", "MANAGER", "STAFF"]
                    cur_r_idx = role_opts.index(sel_m["role"]) if sel_m["role"] in role_opts else 3
                    new_role = st.selectbox("Role", role_opts, index=cur_r_idx)
                    new_status = st.selectbox(
                        "Membership Status",
                        ["ACTIVE", "REVOKED"],
                        index=0 if sel_m["status"] == "ACTIVE" else 1,
                    )
                    confirm_revoke = True
                    if new_status == "REVOKED" and sel_m["status"] == "ACTIVE":
                        confirm_revoke = st.checkbox(f"Confirm revoking access for {sel_m['email']}", value=False)
                    if st.form_submit_button("Save Membership"):
                        if not confirm_revoke:
                            st.warning("Please confirm before revoking a member's access.")
                        elif run_safe_action(
                            lambda: services.admin.update_member(
                                session.user_id,
                                ws_id,
                                sel_m["membership_id"],
                                role=new_role,
                                status=new_status,
                            ),
                            f"Updated membership for {sel_m['email']}.",
                        ):
                            st.rerun()

    with tab_roles:
        render_paginated_dataframe(
            [
                {
                    "Role Name": r["name"],
                    "Description": r["description"],
                    "Permissions": ", ".join(json.loads(r["permissions_json"])),
                    "Created": r["created_at"],
                }
                for r in custom_roles
            ],
            key_prefix="cr_tbl",
            empty_message="No custom roles created in this workspace yet.",
        )

        if not can_manage_roles:
            st.info("Custom role creation is strictly OWNER-only (RBAC-01).")
        else:
            with st.form("create_custom_role_form"):
                st.subheader("Create Custom Role (OWNER Only)")
                r_name = st.text_input("Role Name *", placeholder="e.g. Auditor")
                r_desc = st.text_input("Description", placeholder="Read-only compliance auditor")
                perms = st.multiselect(
                    "Allowed Permissions *",
                    sorted(VALID_CUSTOM_PERMISSIONS),
                    default=["workspace:read", "report:read", "audit:read"],
                )
                if st.form_submit_button("Create Custom Role", type="primary"):
                    if run_safe_action(
                        lambda: services.admin.create_custom_role(
                            session.user_id, ws_id, name=r_name, permissions=perms, description=r_desc
                        ),
                        f"Custom role '{r_name.strip()}' created.",
                    ):
                        st.rerun()
