"""Dashboard Overview page: KPI cards, Plotly charts, low-stock watchlist, and notifications."""

from __future__ import annotations

import pandas as pd
import plotly.express as px
import streamlit as st

from streamlit_admin.auth.session import AdminSession
from streamlit_admin.components.ui import (
    handle_action_error,
    render_kpi_card,
    render_page_header,
    run_safe_action,
)
from streamlit_admin.services.container import ServiceContainer
from streamlit_admin.utils.quantity_math import format_scaled


def render_dashboard_page(services: ServiceContainer, session: AdminSession) -> None:
    ws = session.active_workspace
    if not ws:
        st.warning("No active admin workspace selected.")
        return

    ws_id = ws["workspace_id"]
    render_page_header(
        "Executive Inventory Dashboard",
        f"Real-time Supabase PostgreSQL telemetry for {ws['workspace_name']}",
        badge_text=f"{session.active_role} • {ws['workspace_status']}",
    )

    try:
        summary = services.reports.get_dashboard_summary(session.user_id, ws_id, within_days=30)
    except Exception as exc:
        handle_action_error(exc)
        return

    k1, k2, k3, k4 = st.columns(4)
    with k1:
        render_kpi_card(
            "Active Products",
            summary["active_products"],
            f"{summary['active_warehouses']} active warehouse(s)",
            tone="info",
        )
    with k2:
        render_kpi_card(
            "Total On-Hand",
            format_scaled(summary["total_on_hand_scaled"]),
            f"Available: {format_scaled(summary['total_available_scaled'])} | Reserved: {format_scaled(summary['total_reserved_scaled'])}",
            tone="success",
        )
    with k3:
        render_kpi_card(
            "Low Stock Alerts",
            summary["low_stock_count"],
            f"Pending disposals: {summary['pending_disposals']}",
            tone="warning" if summary["low_stock_count"] > 0 else "success",
        )
    with k4:
        render_kpi_card(
            "Expiring / Expired",
            f"{summary['expiring_soon_batches']} / {summary['expired_batches']}",
            f"Quarantined batches: {summary['quarantined_batches']}",
            tone="danger" if summary["expired_batches"] > 0 else "warning",
        )

    ch1, ch2 = st.columns(2)
    with ch1:
        st.subheader("Stock On-Hand by Category")
        cat_data = summary.get("category_stock") or []
        if cat_data:
            df_cat = pd.DataFrame(cat_data)
            fig = px.bar(
                df_cat,
                x="category_name",
                y="on_hand",
                text="sku_count",
                color="on_hand",
                color_continuous_scale="Blues",
                labels={"category_name": "Category", "on_hand": "On-Hand Qty"},
            )
            fig.update_layout(
                margin=dict(l=10, r=10, t=20, b=10),
                paper_bgcolor="rgba(0,0,0,0)",
                plot_bgcolor="rgba(255,255,255,0.6)",
                coloraxis_showscale=False,
            )
            st.plotly_chart(fig, width="stretch")
        else:
            st.info("No category stock data available yet.")

    with ch2:
        st.subheader("Posted Ledger Movements")
        mov_data = summary.get("movement_summary") or []
        if mov_data:
            df_mov = pd.DataFrame(mov_data)
            fig2 = px.pie(
                df_mov,
                names="transaction_type",
                values="tx_count",
                hole=0.45,
                color_discrete_sequence=px.colors.sequential.Blues_r,
            )
            fig2.update_layout(
                margin=dict(l=10, r=10, t=20, b=10),
                paper_bgcolor="rgba(0,0,0,0)",
            )
            st.plotly_chart(fig2, width="stretch")
        else:
            st.info("No posted stock movements recorded yet.")

    col_low, col_ntf = st.columns([3, 2])
    with col_low:
        st.subheader("Low Stock Watchlist")
        low_items = summary.get("low_stock_items") or []
        if low_items:
            rows = [
                {
                    "SKU": r["sku"],
                    "Product": r["name"],
                    "Available": f"{format_scaled(r['available_scaled'])} {r['base_unit_code']}",
                    "Threshold": f"{format_scaled(r['low_stock_threshold_scaled'])} {r['base_unit_code']}",
                }
                for r in low_items
            ]
            st.dataframe(pd.DataFrame(rows), width="stretch", hide_index=True)
        else:
            st.success("All active products are above their low-stock thresholds.")

    with col_ntf:
        st.subheader(f"Notifications ({summary['unread_notifications']} unread)")
        try:
            notifs = services.admin.list_notifications(session.user_id, ws_id, limit=12)
        except Exception as exc:
            handle_action_error(exc)
            notifs = []

        if not notifs:
            st.info("No workspace notifications.")
        else:
            for n in notifs[:8]:
                icon = "🔴" if n["severity"] == "CRITICAL" else ("🟠" if n["severity"] == "WARNING" else "🔵")
                read_tag = "Read" if int(n.get("is_read") or 0) == 1 else "Unread"
                with st.expander(f"{icon} {n['title']} ({read_tag})", expanded=False):
                    st.write(n["body"])
                    st.caption(f"Type: {n['type']} • {n['created_at']}")
                    if int(n.get("is_read") or 0) == 0:
                        if st.button("Mark as Read", key=f"ntf_read_{n['id']}"):
                            if run_safe_action(
                                lambda nid=n["id"]: services.admin.mark_notification_read(
                                    session.user_id, ws_id, nid
                                ),
                                "Notification marked as read.",
                            ):
                                st.rerun()
