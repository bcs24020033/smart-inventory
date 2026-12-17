"""Smart Inventory — Python Streamlit Web Admin Entrypoint.

Deployable directly on Streamlit Community Cloud (`streamlit_admin/app.py`) with zero
separate Node.js Admin Backend required, connecting directly to Supabase PostgreSQL 17.
"""

from __future__ import annotations

import html
import sys
from pathlib import Path

# Ensure repo root is on sys.path whether invoked via `streamlit run streamlit_admin/app.py`
# or `streamlit run app.py` inside `streamlit_admin/`.
_REPO_ROOT = Path(__file__).resolve().parents[1]
if str(_REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(_REPO_ROOT))

import streamlit as st

from streamlit_admin.auth.rbac import role_has_permission
from streamlit_admin.auth.session import (
    get_session,
    refresh_session_workspaces,
    switch_workspace,
)
from streamlit_admin.components.styles import inject_theme
from streamlit_admin.components.ui import handle_action_error, status_badge_html
from streamlit_admin.config.settings import load_settings
from streamlit_admin.pages.audit_logs import render_audit_logs_page
from streamlit_admin.pages.categories import render_categories_page
from streamlit_admin.pages.dashboard import render_dashboard_page
from streamlit_admin.pages.expiration import render_expiration_page
from streamlit_admin.pages.inventory import render_inventory_page
from streamlit_admin.pages.products import render_products_page
from streamlit_admin.pages.reports import render_reports_page
from streamlit_admin.pages.stock_movements import render_stock_movements_page
from streamlit_admin.pages.users import render_users_page
from streamlit_admin.pages.warehouses import render_warehouses_page
from streamlit_admin.pages.workspaces import render_workspaces_page
from streamlit_admin.services.container import ServiceContainer, build_services


@st.cache_resource
def _cached_pg_services(
    database_url: str,
    db_ssl_mode: str,
    db_use_app_role: bool,
    statement_timeout_ms: int,
    supabase_url: str,
    supabase_publishable_key: str,
    session_idle_timeout_minutes: int,
    app_env: str,
) -> ServiceContainer:
    """Cache ONLY the stateless DB pool & service container (ZERO user auth state)."""
    from streamlit_admin.config.settings import AppSettings

    cfg = AppSettings(
        database_url=database_url,
        db_ssl_mode=db_ssl_mode,
        db_use_app_role=db_use_app_role,
        statement_timeout_ms=statement_timeout_ms,
        supabase_url=supabase_url,
        supabase_publishable_key=supabase_publishable_key,
        session_idle_timeout_minutes=session_idle_timeout_minutes,
        app_env=app_env,
    )
    return build_services(cfg)


def _get_services() -> ServiceContainer:
    """Return stateless ServiceContainer (pooled for Postgres, per-path for SQLite tests)."""
    cfg = load_settings()
    if cfg.sqlite_path:
        return build_services(cfg)
    return _cached_pg_services(
        cfg.database_url,
        cfg.db_ssl_mode,
        cfg.db_use_app_role,
        cfg.statement_timeout_ms,
        cfg.supabase_url,
        cfg.supabase_publishable_key,
        cfg.session_idle_timeout_minutes,
        cfg.app_env,
    )


def _render_login_screen(services: ServiceContainer) -> None:
    _, center, _ = st.columns([1, 2, 1])
    with center:
        st.markdown(
            """
            <div class="si-login-hero">
              <div style="font-size:0.8rem;font-weight:700;letter-spacing:0.08em;color:#0284c7;text-transform:uppercase;">
                Smart Inventory • Enterprise Administration
              </div>
              <h1 style="margin:6px 0 4px 0;color:#0f172a;font-size:1.85rem;">Web Admin Portal</h1>
              <p style="margin:0 0 14px 0;color:#475569;font-size:0.92rem;">
                Authorized workspace administrators (<b>OWNER</b>, <b>ADMIN</b>, <b>MANAGER</b>) only.
                Standard staff and guest accounts are rejected.
              </p>
            </div>
            """,
            unsafe_allow_html=True,
        )
        st.write("")

        with st.form("admin_login_form", clear_on_submit=False):
            email = st.text_input("Admin Email", placeholder="owner@smartinventory.app")
            password = st.text_input("Password", type="password", placeholder="Enter password")
            use_sb_sdk = False
            if services.settings.has_supabase_auth_sdk:
                use_sb_sdk = st.checkbox(
                    "Authenticate via Supabase Auth (GoTrue) bridge", value=False
                )
            submitted = st.form_submit_button("Sign In to Admin Portal", type="primary", width="stretch")

        if submitted:
            try:
                services.auth.authenticate_admin(
                    email,
                    password,
                    session_state=st.session_state,
                    use_supabase_auth_sdk=use_sb_sdk,
                )
                st.rerun()
            except Exception as exc:
                handle_action_error(exc)

        with st.expander("Security & Connectivity Information", expanded=False):
            st.caption(
                "• All sessions are isolated per browser session in `st.session_state`.\n"
                "• Every workspace query sets transaction-local PostgreSQL RLS context (`app.current_workspace_id`, `app.current_user_id`).\n"
                "• Flutter mobile offline-first synchronization continues uninterrupted."
            )
            st.json(services.settings.safe_summary())


def main() -> None:
    st.set_page_config(
        page_title="Smart Inventory — Web Admin",
        page_icon="📦",
        layout="wide",
        initial_sidebar_state="expanded",
    )
    inject_theme()
    services = _get_services()

    session = get_session(
        st.session_state,
        idle_timeout_minutes=services.settings.session_idle_timeout_minutes,
    )
    if session is None:
        _render_login_screen(services)
        return

    # Re-verify live admin access on render so revoked/disabled accounts cannot retain a stale sidebar.
    is_live_admin, live_workspaces = services.auth.verify_live_session(session.user_id)
    if not is_live_admin:
        services.auth.logout(st.session_state)
        st.warning("Your administrator session is no longer active. Please sign in again.")
        _render_login_screen(services)
        return
    session = refresh_session_workspaces(st.session_state, live_workspaces) or session

    with st.sidebar:
        st.markdown("### 📦 Smart Inventory Admin")
        safe_name = html.escape(str(session.display_name or ""))
        safe_email = html.escape(str(session.email or ""))
        st.markdown(
            f"**{safe_name}**  \n"
            f"<code>{safe_email}</code>  \n"
            f"{status_badge_html(session.active_role)}",
            unsafe_allow_html=True,
        )
        st.divider()

        # Multi-workspace switcher
        if session.workspaces:
            ws_labels = [
                f"{w['workspace_name']} ({w['role']} • {w['workspace_status']})"
                for w in session.workspaces
            ]
            ws_ids = [w["workspace_id"] for w in session.workspaces]
            cur_idx = (
                ws_ids.index(session.active_workspace_id)
                if session.active_workspace_id in ws_ids
                else 0
            )
            selected_idx = st.selectbox(
                "Active Workspace",
                options=list(range(len(ws_labels))),
                format_func=lambda i: ws_labels[i],
                index=cur_idx,
                key="sidebar_ws_switcher",
            )
            if ws_ids[selected_idx] != session.active_workspace_id:
                switch_workspace(st.session_state, ws_ids[selected_idx])
                st.rerun()

        st.divider()

        can_audit = role_has_permission(
            session.active_role, "audit:read", session.active_custom_permissions_json
        )
        nav_options = [
            "Dashboard Overview",
            "Inventory Management",
            "Products",
            "Categories",
            "Warehouses & Locations",
            "Stock Movements & Transfers",
            "Expiration & Quarantine",
            "Users & Roles",
            "Workspaces & Governance",
            "Reports & CSV Exports",
        ]
        if can_audit:
            nav_options.append("Audit Logs")

        page = st.radio("Navigation", nav_options, key="sidebar_nav_radio")
        st.divider()

        if st.button("Sign Out", width="stretch", key="sidebar_sign_out"):
            services.auth.logout(st.session_state)
            st.rerun()

        st.caption(f"Auth: {session.auth_provider} • Env: {services.settings.app_env}")

    if page == "Dashboard Overview":
        render_dashboard_page(services, session)
    elif page == "Inventory Management":
        render_inventory_page(services, session)
    elif page == "Products":
        render_products_page(services, session)
    elif page == "Categories":
        render_categories_page(services, session)
    elif page == "Warehouses & Locations":
        render_warehouses_page(services, session)
    elif page == "Stock Movements & Transfers":
        render_stock_movements_page(services, session)
    elif page == "Expiration & Quarantine":
        render_expiration_page(services, session)
    elif page == "Users & Roles":
        render_users_page(services, session)
    elif page == "Workspaces & Governance":
        render_workspaces_page(services, session)
    elif page == "Reports & CSV Exports":
        render_reports_page(services, session)
    elif page == "Audit Logs":
        render_audit_logs_page(services, session)


if __name__ == "__main__":
    main()
