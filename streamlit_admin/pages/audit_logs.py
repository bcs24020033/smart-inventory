"""Append-Only Audit Logs page (`audit:read` permission required — OWNER / ADMIN)."""

from __future__ import annotations

import streamlit as st

from streamlit_admin.auth.rbac import role_has_permission
from streamlit_admin.auth.session import AdminSession
from streamlit_admin.components.ui import (
    handle_action_error,
    render_page_header,
    render_paginated_dataframe,
)
from streamlit_admin.services.container import ServiceContainer


def render_audit_logs_page(services: ServiceContainer, session: AdminSession) -> None:
    ws = session.active_workspace
    if not ws:
        return
    ws_id = ws["workspace_id"]

    render_page_header(
        "Immutable Audit Trail (D02)",
        "Append-only administrative and inventory governance log protected by PostgreSQL triggers.",
        badge_text=f"{session.active_role} • {ws['workspace_name']}",
    )

    if not role_has_permission(
        session.active_role, "audit:read", session.active_custom_permissions_json
    ):
        st.error(
            "Access Denied (FORBIDDEN): Viewing immutable audit logs requires `audit:read` permission (OWNER or ADMIN)."
        )
        return

    f1, f2, f3 = st.columns([2, 1, 1])
    with f1:
        search = st.text_input("Search action / summary / actor email / entity ID", key="aud_search")
    with f2:
        entity_type = st.selectbox(
            "Entity Type",
            [
                "ALL",
                "WORKSPACE",
                "WORKSPACE_MEMBERSHIP",
                "CUSTOM_ROLE",
                "WAREHOUSE",
                "STORAGE_LOCATION",
                "CATEGORY",
                "PRODUCT",
                "PACKAGING_CONFIG",
                "PHYSICAL_BATCH",
                "STOCK_TRANSACTION",
                "RESERVATION",
                "STOCK_TRANSFER",
            ],
            key="aud_entity_f",
        )
    with f3:
        limit = st.selectbox("Max Rows", [100, 250, 500, 1000], index=1, key="aud_limit")

    try:
        logs = services.admin.list_audit_logs(
            session.user_id,
            ws_id,
            search=search,
            entity_type=entity_type,
            limit=int(limit),
        )
    except Exception as exc:
        handle_action_error(exc)
        return

    render_paginated_dataframe(
        [
            {
                "Timestamp": r["created_at"],
                "Actor": f"{r['actor_name']} <{r['actor_email']}>",
                "Role": r["actor_role"],
                "Action": r["action"],
                "Entity Type": r["entity_type"],
                "Entity ID": r["entity_id"],
                "Summary": r["summary"],
            }
            for r in logs
        ],
        key_prefix="aud_tbl",
        empty_message="No audit log entries match the current filters.",
    )
