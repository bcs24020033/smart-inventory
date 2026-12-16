"""Inventory Balances & Soft Reservations Management page."""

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
from streamlit_admin.utils.quantity_math import format_scaled


def render_inventory_page(services: ServiceContainer, session: AdminSession) -> None:
    ws = session.active_workspace
    if not ws:
        return
    ws_id = ws["workspace_id"]
    can_write = role_has_permission(
        session.active_role, "inventory:write", session.active_custom_permissions_json
    )

    render_page_header(
        "Inventory Management",
        "Unified balances across warehouses, GPS storage locations, batches, and soft reservations.",
        badge_text=ws["workspace_name"],
    )

    tab_bal, tab_res = st.tabs(["Stock Balances", "Reservations (Soft Leases)"])

    with tab_bal:
        try:
            warehouses = services.catalog.list_warehouses(session.user_id, ws_id)
            categories = services.catalog.list_categories(session.user_id, ws_id)
        except Exception as exc:
            handle_action_error(exc)
            return

        f1, f2, f3, f4, f5 = st.columns([2, 1.5, 1.5, 1, 1])
        with f1:
            search = st.text_input("Search SKU / Product / Location / Batch", key="inv_bal_search")
        with f2:
            wh_map = {"All Warehouses": None, **{f"{w['code']} — {w['name']}": w["id"] for w in warehouses}}
            sel_wh = st.selectbox("Warehouse", list(wh_map.keys()), key="inv_bal_wh")
        with f3:
            cat_map = {"All Categories": None, **{c["name"]: c["id"] for c in categories}}
            sel_cat = st.selectbox("Category", list(cat_map.keys()), key="inv_bal_cat")
        with f4:
            low_only = st.checkbox("Low stock", key="inv_bal_low")
        with f5:
            q_only = st.checkbox("Quarantined", key="inv_bal_q")

        try:
            balances = services.inventory.list_balances(
                session.user_id,
                ws_id,
                search=search,
                warehouse_id=wh_map[sel_wh],
                category_id=cat_map[sel_cat],
                low_stock_only=low_only,
                quarantined_only=q_only,
            )
        except Exception as exc:
            handle_action_error(exc)
            balances = []

        table_rows = [
            {
                "SKU": b["sku"],
                "Product": b["product_name"],
                "Category": b["category_name"],
                "Warehouse": b["warehouse_code"],
                "Location": f"{b['location_code']} ({b['location_name']})",
                "Batch": b.get("batch_number") or "—",
                "Expiry": b.get("expiry_date") or "—",
                "Quarantined": "YES" if int(b.get("is_quarantined") or 0) == 1 else "NO",
                "On Hand": f"{format_scaled(b['on_hand_quantity_scaled'])} {b['base_unit_code']}",
                "Reserved": f"{format_scaled(b['reserved_quantity_scaled'])} {b['base_unit_code']}",
                "Available": f"{format_scaled(b['available_quantity_scaled'])} {b['base_unit_code']}",
                "Threshold": format_scaled(b["low_stock_threshold_scaled"]),
            }
            for b in balances
        ]
        render_paginated_dataframe(
            table_rows,
            key_prefix="inv_balances",
            empty_message="No inventory balances found for the selected filters.",
        )

    with tab_res:
        res_status = st.selectbox(
            "Filter Reservation Status",
            ["ALL", "ACTIVE", "COMMITTED", "RELEASED", "EXPIRED"],
            key="rsv_status_filter",
        )
        try:
            reservations = services.inventory.list_reservations(
                session.user_id, ws_id, status=res_status
            )
        except Exception as exc:
            handle_action_error(exc)
            reservations = []

        res_rows = [
            {
                "ID": r["id"],
                "Status": r["status"],
                "SKU": r["sku"],
                "Product": r["product_name"],
                "Location": r["location_code"],
                "Batch": r.get("batch_number") or "—",
                "Qty": f"{format_scaled(r['quantity_scaled'])} {r['base_unit_code']}",
                "Expires At": r["expires_at"],
                "Reason": r["reason"],
                "By": r["created_by_name"],
            }
            for r in reservations
        ]
        render_paginated_dataframe(
            res_rows,
            key_prefix="inv_reservations",
            empty_message="No reservations found.",
        )

        if can_write and ws["workspace_status"] == "ACTIVE":
            col_new, col_rel = st.columns(2)
            with col_new:
                with st.expander("Create Soft Reservation", expanded=False):
                    products = services.catalog.list_products(session.user_id, ws_id, status="ACTIVE")
                    locations = services.catalog.list_locations(session.user_id, ws_id, include_archived=False)
                    if not products or not locations:
                        st.info("Create at least one active product and storage location first.")
                    else:
                        with st.form("create_reservation_form"):
                            p_map = {f"{p['sku']} — {p['name']}": p for p in products}
                            l_map = {f"{l['code']} — {l['name']}": l["id"] for l in locations}
                            p_choice = st.selectbox("Product", list(p_map.keys()))
                            sel_prod = p_map[p_choice]
                            loc_choice = st.selectbox("Location", list(l_map.keys()))
                            batch_id = None
                            if int(sel_prod.get("batch_tracking_enabled") or 0) == 1:
                                batches = services.catalog.list_batches(
                                    session.user_id, ws_id, product_id=sel_prod["id"]
                                )
                                b_map = {f"{b['batch_number']} (exp: {b.get('expiry_date') or 'N/A'})": b["id"] for b in batches}
                                if b_map:
                                    batch_id = b_map[st.selectbox("Batch", list(b_map.keys()))]
                                else:
                                    st.warning("This batch-tracked product has no batches yet.")
                            qty = st.text_input("Quantity", value="1")
                            ttl = st.number_input("TTL (minutes)", min_value=1, max_value=10080, value=60)
                            reason = st.text_input("Reason", value="Order allocation")
                            if st.form_submit_button("Reserve Stock"):
                                if run_safe_action(
                                    lambda: services.inventory.create_reservation(
                                        session.user_id,
                                        ws_id,
                                        location_id=l_map[loc_choice],
                                        product_id=sel_prod["id"],
                                        quantity=qty,
                                        physical_batch_id=batch_id,
                                        ttl_minutes=int(ttl),
                                        reason=reason,
                                    ),
                                    "Reservation created.",
                                ):
                                    st.rerun()

            with col_rel:
                active_res = [r for r in reservations if r["status"] == "ACTIVE"]
                with st.expander("Release Active Reservation", expanded=False):
                    if not active_res:
                        st.info("No active reservations to release.")
                    else:
                        r_map = {
                            f"{r['id']} | {r['sku']} ({format_scaled(r['quantity_scaled'])})": r["id"]
                            for r in active_res
                        }
                        sel_r = st.selectbox("Select Active Reservation", list(r_map.keys()), key="rel_rsv_sel")
                        if st.button("Release Reservation", type="primary", key="rel_rsv_btn"):
                            if run_safe_action(
                                lambda: services.inventory.release_reservation(
                                    session.user_id, ws_id, r_map[sel_r]
                                ),
                                "Reservation released.",
                            ):
                                st.rerun()
