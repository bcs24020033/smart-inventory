"""Categories CRUD & Archive Management page."""

from __future__ import annotations

import streamlit as st

from streamlit_admin.auth.rbac import role_has_permission
from streamlit_admin.auth.session import AdminSession
from streamlit_admin.components.ui import (
    handle_action_error,
    render_page_header,
    render_paginated_dataframe,
    run_safe_action,
)
from streamlit_admin.services.container import ServiceContainer


def render_categories_page(services: ServiceContainer, session: AdminSession) -> None:
    ws = session.active_workspace
    if not ws:
        return
    ws_id = ws["workspace_id"]
    can_write = role_has_permission(
        session.active_role, "catalog:write", session.active_custom_permissions_json
    ) and ws["workspace_status"] == "ACTIVE"

    render_page_header(
        "Categories",
        "Organize workspace products into structured inventory categories.",
        badge_text=ws["workspace_name"],
    )

    try:
        cats = services.catalog.list_categories(session.user_id, ws_id, include_archived=True)
    except Exception as exc:
        handle_action_error(exc)
        return

    render_paginated_dataframe(
        [
            {
                "Name": c["name"],
                "Description": c["description"],
                "Products": c["product_count"],
                "Status": c["status"],
                "Version": c["version"],
                "Updated": c["updated_at"],
            }
            for c in cats
        ],
        key_prefix="cat_tbl",
        empty_message="No categories defined in this workspace.",
    )

    if not can_write:
        return

    c1, c2 = st.columns(2)
    with c1:
        with st.form("create_category_form"):
            st.subheader("Create Category")
            name = st.text_input("Category Name *", placeholder="e.g. Pharmaceuticals")
            desc = st.text_area("Description", height=68)
            if st.form_submit_button("Create Category", type="primary"):
                if run_safe_action(
                    lambda: services.catalog.create_category(
                        session.user_id, ws_id, name=name, description=desc
                    ),
                    f"Category '{name.strip()}' created.",
                ):
                    st.rerun()

    with c2:
        st.subheader("Edit / Archive Category")
        if not cats:
            st.info("No categories to edit.")
        else:
            cmap = {f"{c['name']} ({c['status']})": c for c in cats}
            sel = cmap[st.selectbox("Select Category", list(cmap.keys()), key="cat_edit_sel")]
            with st.form("edit_category_form"):
                new_name = st.text_input("Name", value=sel["name"])
                new_desc = st.text_area("Description", value=sel["description"], height=68)
                new_status = st.selectbox(
                    "Status",
                    ["ACTIVE", "ARCHIVED"],
                    index=0 if sel["status"] == "ACTIVE" else 1,
                )
                if st.form_submit_button("Update Category"):
                    if run_safe_action(
                        lambda: services.catalog.update_category(
                            session.user_id,
                            ws_id,
                            sel["id"],
                            name=new_name,
                            description=new_desc,
                            status=new_status,
                        ),
                        f"Category '{new_name.strip()}' updated.",
                    ):
                        st.rerun()
