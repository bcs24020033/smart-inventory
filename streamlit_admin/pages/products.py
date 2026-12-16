"""Products Catalog, Optimistic-Lock Edit, Archive, and Versioned Packaging Configs page."""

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


def render_products_page(services: ServiceContainer, session: AdminSession) -> None:
    ws = session.active_workspace
    if not ws:
        return
    ws_id = ws["workspace_id"]
    can_write = role_has_permission(
        session.active_role, "catalog:write", session.active_custom_permissions_json
    ) and ws["workspace_status"] == "ACTIVE"

    render_page_header(
        "Product Catalog",
        "Manage SKUs, fractional & batch-tracking policies, low-stock thresholds, and versioned packaging conversions.",
        badge_text=ws["workspace_name"],
    )

    try:
        categories = services.catalog.list_categories(session.user_id, ws_id)
        units = services.catalog.list_units(session.user_id, ws_id)
    except Exception as exc:
        handle_action_error(exc)
        return

    c1, c2, c3 = st.columns([2, 1.5, 1])
    with c1:
        search = st.text_input("Search SKU / Name / Barcode", key="prd_search")
    with c2:
        cat_filter_map = {"All Categories": None, **{c["name"]: c["id"] for c in categories}}
        sel_cat_filter = st.selectbox("Category", list(cat_filter_map.keys()), key="prd_cat_filter")
    with c3:
        status_filter = st.selectbox("Status", ["ALL", "ACTIVE", "ARCHIVED"], key="prd_status_filter")

    try:
        products = services.catalog.list_products(
            session.user_id,
            ws_id,
            search=search,
            category_id=cat_filter_map[sel_cat_filter],
            status=status_filter,
        )
    except Exception as exc:
        handle_action_error(exc)
        products = []

    rows = [
        {
            "SKU": p["sku"],
            "Name": p["name"],
            "Category": p["category_name"],
            "Barcode": p.get("barcode") or "—",
            "Base Unit": p["base_unit_code"],
            "On Hand": f"{format_scaled(p['total_on_hand_scaled'])} {p['base_unit_code']}",
            "Threshold": format_scaled(p["low_stock_threshold_scaled"]),
            "Batch Tracked": "YES" if int(p["batch_tracking_enabled"]) == 1 else "NO",
            "Fractional": f"YES ({p['max_decimal_places']}dp)" if int(p["allow_fractional"]) == 1 else "NO",
            "Status": p["status"],
            "Ver": p["version"],
        }
        for p in products
    ]
    render_paginated_dataframe(rows, key_prefix="prd_table", empty_message="No products match the filters.")

    if not can_write:
        st.caption("Read-only view (requires catalog:write on an ACTIVE workspace to modify products).")
        return

    t_create, t_edit, t_pkg = st.tabs(["Create Product", "Edit / Archive Product", "Packaging Conversions"])

    with t_create:
        active_cats = [c for c in categories if c["status"] == "ACTIVE"]
        if not active_cats or not units:
            st.info("Create an active category first before adding products.")
        else:
            with st.form("create_product_form"):
                col1, col2 = st.columns(2)
                with col1:
                    sku = st.text_input("SKU *", placeholder="e.g. MILK-1L-001")
                    name = st.text_input("Product Name *", placeholder="e.g. Organic Whole Milk 1L")
                    cat_map = {c["name"]: c["id"] for c in active_cats}
                    cat_name = st.selectbox("Category *", list(cat_map.keys()))
                    barcode = st.text_input("Barcode (optional)")
                with col2:
                    u_map = {f"{u['code']} — {u['name']} ({u['dimension']})": u["id"] for u in units}
                    unit_label = st.selectbox("Base Unit *", list(u_map.keys()))
                    low_thresh = st.text_input("Low Stock Threshold", value="10")
                    allow_frac = st.checkbox("Allow Fractional Quantities", value=False)
                    max_dp = st.number_input("Max Decimal Places (0–6)", min_value=0, max_value=6, value=2)
                    batch_track = st.checkbox("Enable Batch & Expiration Tracking", value=True)
                desc = st.text_area("Description", height=68)
                if st.form_submit_button("Create Product", type="primary"):
                    if run_safe_action(
                        lambda: services.catalog.create_product(
                            session.user_id,
                            ws_id,
                            category_id=cat_map[cat_name],
                            sku=sku,
                            name=name,
                            base_unit_id=u_map[unit_label],
                            description=desc,
                            barcode=barcode,
                            allow_fractional=allow_frac,
                            max_decimal_places=int(max_dp),
                            batch_tracking_enabled=batch_track,
                            low_stock_threshold=low_thresh,
                        ),
                        f"Product '{sku.strip().upper()}' created.",
                    ):
                        st.rerun()

    with t_edit:
        if not products:
            st.info("No products available to edit.")
        else:
            p_map = {f"{p['sku']} — {p['name']} ({p['status']}, v{p['version']})": p for p in products}
            sel_p_label = st.selectbox("Select Product", list(p_map.keys()), key="edit_prd_select")
            prod = p_map[sel_p_label]
            with st.form("edit_product_form"):
                c1, c2 = st.columns(2)
                with c1:
                    new_name = st.text_input("Name", value=prod["name"])
                    new_barcode = st.text_input("Barcode", value=prod.get("barcode") or "")
                    new_thresh = st.text_input(
                        "Low Stock Threshold",
                        value=format_scaled(prod["low_stock_threshold_scaled"]),
                    )
                with c2:
                    new_status = st.selectbox(
                        "Status",
                        ["ACTIVE", "ARCHIVED"],
                        index=0 if prod["status"] == "ACTIVE" else 1,
                    )
                    new_frac = st.checkbox(
                        "Allow Fractional", value=bool(int(prod["allow_fractional"]))
                    )
                    new_dp = st.number_input(
                        "Max Decimal Places", min_value=0, max_value=6, value=int(prod["max_decimal_places"])
                    )
                    new_batch = st.checkbox(
                        "Batch Tracking Enabled (locked after activity)",
                        value=bool(int(prod["batch_tracking_enabled"])),
                    )
                new_desc = st.text_area("Description", value=prod.get("description") or "", height=68)
                confirm_archive = True
                if new_status == "ARCHIVED" and prod["status"] == "ACTIVE":
                    confirm_archive = st.checkbox(
                        f"Confirm archiving SKU {prod['sku']}", value=False
                    )
                if st.form_submit_button("Save Product Changes", type="primary"):
                    if not confirm_archive:
                        st.warning("Please tick the confirmation box to archive this product.")
                    elif run_safe_action(
                        lambda: services.catalog.update_product(
                            session.user_id,
                            ws_id,
                            prod["id"],
                            expected_version=int(prod["version"]),
                            name=new_name,
                            description=new_desc,
                            barcode=new_barcode,
                            allow_fractional=new_frac,
                            max_decimal_places=int(new_dp),
                            batch_tracking_enabled=new_batch,
                            low_stock_threshold=new_thresh,
                            status=new_status,
                        ),
                        f"Updated product {prod['sku']}.",
                    ):
                        st.rerun()

    with t_pkg:
        if not products:
            st.info("No products available.")
        else:
            p_map2 = {f"{p['sku']} — {p['name']} (base: {p['base_unit_code']})": p for p in products}
            sel_pkg_p = p_map2[st.selectbox("Product", list(p_map2.keys()), key="pkg_prd_sel")]
            cfgs = services.catalog.list_packaging_configs(session.user_id, ws_id, sel_pkg_p["id"])
            if cfgs:
                render_paginated_dataframe(
                    [
                        {
                            "Packaging Unit": f"{c['packaging_unit_code']} ({c['packaging_unit_name']})",
                            "Ratio (Base / Pkg)": f"{c['conversion_numerator']} / {c['conversion_denominator']}",
                            "Version": c["version"],
                            "Active": "YES" if int(c["is_active"]) == 1 else "NO",
                            "Effective From": c["effective_from"],
                        }
                        for c in cfgs
                    ],
                    key_prefix="pkg_tbl",
                )
            else:
                st.info("No packaging conversions configured for this product.")

            pkg_units = [u for u in units if u["id"] != sel_pkg_p["base_unit_id"]]
            if pkg_units:
                with st.form("upsert_pkg_form"):
                    pu_map = {f"{u['code']} — {u['name']}": u["id"] for u in pkg_units}
                    pu_label = st.selectbox("Packaging Unit", list(pu_map.keys()))
                    pc1, pc2 = st.columns(2)
                    with pc1:
                        num = st.number_input("Conversion Numerator (base units)", min_value=1, value=12)
                    with pc2:
                        den = st.number_input("Conversion Denominator", min_value=1, value=1)
                    if st.form_submit_button("Save Versioned Packaging Ratio"):
                        if run_safe_action(
                            lambda: services.catalog.upsert_packaging_config(
                                session.user_id,
                                ws_id,
                                sel_pkg_p["id"],
                                packaging_unit_id=pu_map[pu_label],
                                conversion_numerator=int(num),
                                conversion_denominator=int(den),
                            ),
                            "Saved new packaging conversion version.",
                        ):
                            st.rerun()
