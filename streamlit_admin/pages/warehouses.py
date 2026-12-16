"""Warehouses & GPS-Enabled Storage Locations Management page."""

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


def render_warehouses_page(services: ServiceContainer, session: AdminSession) -> None:
    ws = session.active_workspace
    if not ws:
        return
    ws_id = ws["workspace_id"]
    can_write = role_has_permission(
        session.active_role, "catalog:write", session.active_custom_permissions_json
    ) and ws["workspace_status"] == "ACTIVE"

    render_page_header(
        "Warehouses & Storage Locations",
        "Manage facilities, zones, and GPS-tagged storage locations.",
        badge_text=ws["workspace_name"],
    )

    tab_wh, tab_loc = st.tabs(["Warehouses", "GPS Storage Locations"])

    try:
        warehouses = services.catalog.list_warehouses(session.user_id, ws_id, include_archived=True)
        locations = services.catalog.list_locations(session.user_id, ws_id, include_archived=True)
    except Exception as exc:
        handle_action_error(exc)
        return

    with tab_wh:
        render_paginated_dataframe(
            [
                {
                    "Code": w["code"],
                    "Name": w["name"],
                    "Address": w["address"],
                    "Locations": w["location_count"],
                    "Status": w["status"],
                    "Ver": w["version"],
                }
                for w in warehouses
            ],
            key_prefix="wh_tbl",
            empty_message="No warehouses created yet.",
        )

        if can_write:
            c1, c2 = st.columns(2)
            with c1:
                with st.form("create_wh_form"):
                    st.subheader("Create Warehouse")
                    code = st.text_input("Code *", placeholder="e.g. WH-EAST")
                    name = st.text_input("Name *", placeholder="e.g. East Coast Cold Hub")
                    addr = st.text_input("Address", placeholder="123 Industrial Park")
                    if st.form_submit_button("Create Warehouse", type="primary"):
                        if run_safe_action(
                            lambda: services.catalog.create_warehouse(
                                session.user_id, ws_id, code=code, name=name, address=addr
                            ),
                            f"Warehouse '{code.strip().upper()}' created.",
                        ):
                            st.rerun()
            with c2:
                st.subheader("Edit / Archive Warehouse")
                if warehouses:
                    wmap = {f"{w['code']} — {w['name']} ({w['status']})": w for w in warehouses}
                    sel_w = wmap[st.selectbox("Select Warehouse", list(wmap.keys()), key="wh_edit_sel")]
                    with st.form("edit_wh_form"):
                        new_name = st.text_input("Name", value=sel_w["name"])
                        new_addr = st.text_input("Address", value=sel_w["address"])
                        new_status = st.selectbox(
                            "Status",
                            ["ACTIVE", "ARCHIVED"],
                            index=0 if sel_w["status"] == "ACTIVE" else 1,
                        )
                        if st.form_submit_button("Update Warehouse"):
                            if run_safe_action(
                                lambda: services.catalog.update_warehouse(
                                    session.user_id,
                                    ws_id,
                                    sel_w["id"],
                                    name=new_name,
                                    address=new_addr,
                                    status=new_status,
                                ),
                                f"Updated warehouse {sel_w['code']}.",
                            ):
                                st.rerun()

    with tab_loc:
        render_paginated_dataframe(
            [
                {
                    "Warehouse": f"{l['warehouse_code']} ({l['warehouse_name']})",
                    "Location Code": l["code"],
                    "Name": l["name"],
                    "Zone": l["zone"],
                    "Latitude": l["latitude"] if l["latitude"] is not None else "—",
                    "Longitude": l["longitude"] if l["longitude"] is not None else "—",
                    "Status": l["status"],
                }
                for l in locations
            ],
            key_prefix="loc_tbl",
            empty_message="No storage locations created yet.",
        )

        if can_write:
            active_whs = [w for w in warehouses if w["status"] == "ACTIVE"]
            if not active_whs:
                st.info("Create an active warehouse before adding storage locations.")
            else:
                with st.form("create_loc_form"):
                    st.subheader("Add Storage Location")
                    aw_map = {f"{w['code']} — {w['name']}": w["id"] for w in active_whs}
                    c1, c2 = st.columns(2)
                    with c1:
                        wh_choice = st.selectbox("Warehouse *", list(aw_map.keys()))
                        code = st.text_input("Location Code *", placeholder="e.g. A1-COLD-01")
                        name = st.text_input("Location Name *", placeholder="e.g. Cold Room Aisle 1")
                    with c2:
                        zone = st.text_input("Zone", value="GENERAL")
                        use_gps = st.checkbox("Attach GPS Coordinates", value=False)
                        lat = st.number_input("Latitude", min_value=-90.0, max_value=90.0, value=3.1390, format="%.6f")
                        lng = st.number_input("Longitude", min_value=-180.0, max_value=180.0, value=101.6869, format="%.6f")
                    if st.form_submit_button("Create Storage Location", type="primary"):
                        if run_safe_action(
                            lambda: services.catalog.create_location(
                                session.user_id,
                                ws_id,
                                warehouse_id=aw_map[wh_choice],
                                code=code,
                                name=name,
                                zone=zone,
                                latitude=float(lat) if use_gps else None,
                                longitude=float(lng) if use_gps else None,
                            ),
                            f"Location '{code.strip().upper()}' created.",
                        ):
                            st.rerun()
