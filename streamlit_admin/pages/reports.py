"""Reports & Formula-Safe CSV Exports page."""

from __future__ import annotations

import pandas as pd
import streamlit as st

from streamlit_admin.auth.rbac import role_has_permission
from streamlit_admin.auth.session import AdminSession
from streamlit_admin.components.ui import handle_action_error, render_page_header
from streamlit_admin.services.container import ServiceContainer
from streamlit_admin.utils.quantity_math import format_scaled


def render_reports_page(services: ServiceContainer, session: AdminSession) -> None:
    ws = session.active_workspace
    if not ws:
        return
    ws_id = ws["workspace_id"]
    can_audit = role_has_permission(
        session.active_role, "audit:read", session.active_custom_permissions_json
    )

    render_page_header(
        "Reports & CSV Exports",
        "Operational inventory reports and spreadsheet-injection-safe CSV downloads.",
        badge_text=ws["workspace_name"],
    )

    try:
        summary = services.reports.get_dashboard_summary(session.user_id, ws_id, within_days=30)
    except Exception as exc:
        handle_action_error(exc)
        return

    st.subheader("One-Click Formula-Safe CSV Exports")
    st.caption(
        "All exported cells beginning with `=`, `+`, `-`, `@`, tab, or CR are prefixed with `'` to prevent spreadsheet formula injection."
    )

    e1, e2, e3, e4 = st.columns(4)
    datasets = [
        (e1, "balances", "Export Inventory Balances CSV", True),
        (e2, "transactions", "Export Stock Ledger CSV", True),
        (e3, "expiration", "Export Expiration / FEFO CSV", True),
        (e4, "audit", "Export Audit Logs CSV", can_audit),
    ]
    for col, key, label, allowed in datasets:
        with col:
            if not allowed:
                st.caption("Audit export requires `audit:read`.")
            else:
                try:
                    filename, csv_data = services.reports.export_csv(session.user_id, ws_id, key)
                    st.download_button(
                        label=label,
                        data=csv_data.encode("utf-8"),
                        file_name=filename,
                        mime="text/csv",
                        width="stretch",
                        key=f"dl_csv_{key}",
                    )
                except Exception as exc:
                    handle_action_error(exc)

    st.divider()
    c1, c2 = st.columns(2)
    with c1:
        st.subheader("Low Stock Summary")
        low_items = summary.get("low_stock_items") or []
        if low_items:
            st.dataframe(
                pd.DataFrame(
                    [
                        {
                            "SKU": r["sku"],
                            "Product": r["name"],
                            "Available": f"{format_scaled(r['available_scaled'])} {r['base_unit_code']}",
                            "Threshold": f"{format_scaled(r['low_stock_threshold_scaled'])} {r['base_unit_code']}",
                        }
                        for r in low_items
                    ]
                ),
                width="stretch",
                hide_index=True,
            )
        else:
            st.success("No low-stock SKUs detected.")

    with c2:
        st.subheader("Category Inventory Breakdown")
        cats = summary.get("category_stock") or []
        if cats:
            st.dataframe(pd.DataFrame(cats), width="stretch", hide_index=True)
        else:
            st.info("No categories populated yet.")
