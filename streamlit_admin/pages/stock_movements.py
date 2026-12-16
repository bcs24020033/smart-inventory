"""Stock Movements, Disposal Approval (RBAC-02), Reversals (D07), and Transfers (D20) page."""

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


def render_stock_movements_page(services: ServiceContainer, session: AdminSession) -> None:
    ws = session.active_workspace
    if not ws:
        return
    ws_id = ws["workspace_id"]
    is_active_ws = ws["workspace_status"] == "ACTIVE"
    can_write = role_has_permission(
        session.active_role, "inventory:write", session.active_custom_permissions_json
    ) and is_active_ws
    can_approve_disp = role_has_permission(
        session.active_role, "disposal:approve", session.active_custom_permissions_json
    ) and is_active_ws
    can_reverse = role_has_permission(
        session.active_role, "reversal:post", session.active_custom_permissions_json
    ) and is_active_ws
    can_trf_var = role_has_permission(
        session.active_role, "transfer:variance_approve", session.active_custom_permissions_json
    ) and is_active_ws

    render_page_header(
        "Stock Movements & Transfers",
        "Append-only stock ledger (D07), disposal approval governance (RBAC-02), reversals, and multi-event transfers (D20).",
        badge_text=ws["workspace_name"],
    )

    tab_ledger, tab_post, tab_disp, tab_rev, tab_trf = st.tabs(
        ["Ledger History", "Record Movement", "Disposal Approvals", "Reversals", "Stock Transfers"]
    )

    with tab_ledger:
        f1, f2, f3 = st.columns([2, 1, 1])
        with f1:
            search = st.text_input("Search SKU / Reason / Notes / Tx ID", key="tx_search")
        with f2:
            tx_type = st.selectbox(
                "Type",
                [
                    "ALL",
                    "STOCK_IN",
                    "STOCK_OUT",
                    "ADJUSTMENT",
                    "DISPOSAL",
                    "REVERSAL",
                    "TRANSFER_OUT",
                    "TRANSFER_IN",
                    "TRANSFER_VARIANCE",
                ],
                key="tx_type_f",
            )
        with f3:
            tx_status = st.selectbox(
                "Status", ["ALL", "POSTED", "PENDING_APPROVAL", "REJECTED"], key="tx_status_f"
            )

        try:
            txs = services.inventory.list_transactions(
                session.user_id,
                ws_id,
                transaction_type=tx_type,
                status=tx_status,
                search=search,
                limit=300,
            )
        except Exception as exc:
            handle_action_error(exc)
            txs = []

        render_paginated_dataframe(
            [
                {
                    "ID": t["id"],
                    "Timestamp": t["created_at"],
                    "Type": t["transaction_type"],
                    "Status": t["status"],
                    "SKU": t["sku"],
                    "Product": t["product_name"],
                    "Location": t["location_code"],
                    "Batch": t.get("batch_number") or "—",
                    "Delta": f"{format_scaled(t['quantity_delta_scaled'])} {t['base_unit_code']}",
                    "Reason": t["reason_code"],
                    "By": t["created_by_name"],
                    "Approved By": t.get("approved_by_name") or "—",
                }
                for t in txs
            ],
            key_prefix="tx_ledger_tbl",
            empty_message="No stock transactions found.",
        )

    with tab_post:
        if not can_write:
            st.info("Requires inventory:write permission on an ACTIVE workspace.")
        else:
            products = services.catalog.list_products(session.user_id, ws_id, status="ACTIVE")
            locations = services.catalog.list_locations(session.user_id, ws_id, include_archived=False)
            units = services.catalog.list_units(session.user_id, ws_id)
            if not products or not locations:
                st.info("Create at least one active product and storage location first.")
            else:
                p_map = {f"{p['sku']} — {p['name']} (base: {p['base_unit_code']})": p for p in products}
                sel_p = p_map[st.selectbox("Product *", list(p_map.keys()), key="mv_prod_sel")]

                batch_id = None
                if int(sel_p["batch_tracking_enabled"]) == 1:
                    batches = services.catalog.list_batches(
                        session.user_id, ws_id, product_id=sel_p["id"]
                    )
                    if batches:
                        b_map = {
                            f"{b['batch_number']} | exp: {b.get('expiry_date') or 'N/A'}"
                            + (" [QUARANTINED]" if int(b["is_quarantined"]) == 1 else ""): b["id"]
                            for b in batches
                        }
                        batch_id = b_map[st.selectbox("Physical Batch *", list(b_map.keys()), key="mv_batch_sel")]
                    else:
                        st.warning("This batch-tracked product has no batches yet. Create one in Expiration / Batches.")

                with st.form("record_movement_form"):
                    c1, c2 = st.columns(2)
                    with c1:
                        mv_type = st.selectbox(
                            "Movement Type *",
                            ["STOCK_IN", "STOCK_OUT", "ADJUSTMENT", "DISPOSAL"],
                        )
                        direction = st.selectbox(
                            "Adjustment Direction (for ADJUSTMENT only)", ["IN", "OUT"]
                        )
                        l_map = {f"{l['code']} — {l['name']}": l["id"] for l in locations}
                        loc_choice = st.selectbox("Storage Location *", list(l_map.keys()))
                    with c2:
                        qty = st.text_input("Quantity *", value="1")
                        u_map = {f"{u['code']} — {u['name']}": u["id"] for u in units}
                        default_u_idx = next(
                            (i for i, u in enumerate(units) if u["id"] == sel_p["base_unit_id"]), 0
                        )
                        unit_label = st.selectbox("Unit", list(u_map.keys()), index=default_u_idx)
                        reason = st.text_input("Reason Code *", value="STOCK_UPDATE")
                    notes = st.text_area("Notes", height=64)
                    if st.form_submit_button("Submit Movement", type="primary"):
                        if run_safe_action(
                            lambda: services.inventory.record_movement(
                                session.user_id,
                                ws_id,
                                transaction_type=mv_type,
                                location_id=l_map[loc_choice],
                                product_id=sel_p["id"],
                                quantity=qty,
                                unit_id=u_map[unit_label],
                                physical_batch_id=batch_id,
                                direction=direction,
                                reason_code=reason,
                                notes=notes,
                            ),
                            f"{mv_type} recorded successfully."
                            + (" (Awaiting independent approver — RBAC-02)" if mv_type == "DISPOSAL" else ""),
                        ):
                            st.rerun()

    with tab_disp:
        pending = services.inventory.list_transactions(
            session.user_id, ws_id, transaction_type="DISPOSAL", status="PENDING_APPROVAL", limit=100
        )
        if not pending:
            st.success("No pending disposal approvals.")
        else:
            for item in pending:
                is_self = item["created_by_user_id"] == session.user_id
                with st.expander(
                    f"Disposal {item['id']} — {item['sku']} ({format_scaled(item['original_quantity_scaled'])} {item['base_unit_code']}) by {item['created_by_name']}",
                    expanded=True,
                ):
                    st.write(
                        f"**Location:** {item['location_code']} | **Batch:** {item.get('batch_number') or '—'} | "
                        f"**Reason:** {item['reason_code']} | **Notes:** {item['notes'] or '—'}"
                    )
                    if is_self:
                        st.warning(
                            "RBAC-02 Segregation of Duties: You requested this disposal, so another ADMIN/OWNER/MANAGER must approve or reject it."
                        )
                    elif can_approve_disp:
                        decision_note = st.text_input(
                            "Reviewer Notes", key=f"disp_note_{item['id']}"
                        )
                        bc1, bc2 = st.columns(2)
                        with bc1:
                            if st.button("Approve & Post Disposal", key=f"disp_ok_{item['id']}", type="primary"):
                                if run_safe_action(
                                    lambda tid=item["id"], dn=decision_note: services.inventory.review_disposal(
                                        session.user_id, ws_id, tid, approve=True, decision_notes=dn
                                    ),
                                    f"Disposal {item['id']} approved and posted.",
                                ):
                                    st.rerun()
                        with bc2:
                            if st.button("Reject Disposal", key=f"disp_rej_{item['id']}"):
                                if run_safe_action(
                                    lambda tid=item["id"], dn=decision_note: services.inventory.review_disposal(
                                        session.user_id, ws_id, tid, approve=False, decision_notes=dn
                                    ),
                                    f"Disposal {item['id']} rejected.",
                                ):
                                    st.rerun()

    with tab_rev:
        if not can_reverse:
            st.info("Requires reversal:post permission on an ACTIVE workspace.")
        else:
            posted_txs = [
                t
                for t in services.inventory.list_transactions(
                    session.user_id, ws_id, status="POSTED", limit=100
                )
                if t["transaction_type"] in ("STOCK_IN", "STOCK_OUT", "ADJUSTMENT", "DISPOSAL")
            ]
            if not posted_txs:
                st.info("No reversible POSTED transactions found.")
            else:
                with st.form("reverse_tx_form"):
                    rmap = {
                        f"{t['id']} | {t['transaction_type']} | {t['sku']} ({format_scaled(t['quantity_delta_scaled'])})": t["id"]
                        for t in posted_txs
                    }
                    sel_tx = st.selectbox("Original Posted Transaction *", list(rmap.keys()))
                    rev_qty = st.text_input("Quantity to Reverse (leave blank for full remaining)")
                    rev_reason = st.text_input("Reversal Reason *", placeholder="e.g. Data entry correction")
                    confirm_rev = st.checkbox("Confirm posting immutable compensating REVERSAL entry")
                    if st.form_submit_button("Post Reversal", type="primary"):
                        if not confirm_rev:
                            st.warning("Please confirm before posting a ledger reversal.")
                        elif run_safe_action(
                            lambda: services.inventory.reverse_transaction(
                                session.user_id,
                                ws_id,
                                rmap[sel_tx],
                                quantity=rev_qty.strip() or None,
                                reason=rev_reason,
                            ),
                            "Compensating reversal posted.",
                        ):
                            st.rerun()

    with tab_trf:
        transfers = services.inventory.list_transfers(session.user_id, ws_id)
        render_paginated_dataframe(
            [
                {
                    "ID": t["id"],
                    "Status": t["status"],
                    "SKU": t["sku"],
                    "From -> To": f"{t['source_code']} -> {t['destination_code']}",
                    "Requested": format_scaled(t["requested_quantity_scaled"]),
                    "Shipped": format_scaled(t["shipped_quantity_scaled"]),
                    "Received": format_scaled(t["received_quantity_scaled"]),
                    "Variance": format_scaled(t["variance_quantity_scaled"]),
                    "Updated": t["updated_at"],
                }
                for t in transfers
            ],
            key_prefix="trf_tbl",
            empty_message="No stock transfers created yet.",
        )

        if can_write:
            products = services.catalog.list_products(session.user_id, ws_id, status="ACTIVE")
            locations = services.catalog.list_locations(session.user_id, ws_id, include_archived=False)
            if products and len(locations) >= 2:
                with st.expander("Create Transfer", expanded=False):
                    with st.form("create_trf_form"):
                        pmap = {f"{p['sku']} — {p['name']}": p["id"] for p in products}
                        lmap = {f"{l['code']} — {l['name']}": l["id"] for l in locations}
                        p_ch = st.selectbox("Product", list(pmap.keys()))
                        c1, c2 = st.columns(2)
                        with c1:
                            src_ch = st.selectbox("Source Location", list(lmap.keys()), index=0)
                        with c2:
                            dst_ch = st.selectbox("Destination Location", list(lmap.keys()), index=1)
                        qty = st.text_input("Transfer Quantity", value="1")
                        notes = st.text_input("Notes", value="")
                        if st.form_submit_button("Create Transfer"):
                            if run_safe_action(
                                lambda: services.inventory.create_transfer(
                                    session.user_id,
                                    ws_id,
                                    product_id=pmap[p_ch],
                                    source_location_id=lmap[src_ch],
                                    destination_location_id=lmap[dst_ch],
                                    quantity=qty,
                                    notes=notes,
                                ),
                                "Stock transfer requested.",
                            ):
                                st.rerun()

            actionable = [t for t in transfers if t["status"] not in ("COMPLETED", "CANCELLED")]
            for trf in actionable[:10]:
                with st.expander(f"Manage Transfer {trf['id']} ({trf['status']}) — {trf['sku']}", expanded=False):
                    if trf["status"] in ("REQUESTED", "PARTIALLY_SHIPPED"):
                        rem_ship = int(trf["requested_quantity_scaled"]) - int(trf["shipped_quantity_scaled"])
                        ship_qty = st.text_input(
                            "Ship Qty", value=format_scaled(rem_ship), key=f"ship_q_{trf['id']}"
                        )
                        if st.button("Ship Transfer", key=f"ship_b_{trf['id']}", type="primary"):
                            if run_safe_action(
                                lambda tid=trf["id"], sq=ship_qty: services.inventory.ship_transfer(
                                    session.user_id, ws_id, tid, quantity=sq
                                ),
                                f"Shipped transfer {trf['id']}.",
                            ):
                                st.rerun()
                    if trf["status"] in ("IN_TRANSIT", "PARTIALLY_SHIPPED", "PARTIALLY_RECEIVED"):
                        in_transit = int(trf["shipped_quantity_scaled"]) - int(trf["received_quantity_scaled"])
                        recv_qty = st.text_input(
                            "Receive Qty", value=format_scaled(in_transit), key=f"recv_q_{trf['id']}"
                        )
                        fin_var = st.checkbox("Finalize with variance (if short)", key=f"fin_v_{trf['id']}")
                        var_reason = st.text_input("Variance reason (if any)", key=f"var_r_{trf['id']}")
                        if st.button("Receive Transfer", key=f"recv_b_{trf['id']}", type="primary"):
                            if run_safe_action(
                                lambda tid=trf["id"], rq=recv_qty, fv=fin_var, vr=var_reason: services.inventory.receive_transfer(
                                    session.user_id,
                                    ws_id,
                                    tid,
                                    quantity=rq,
                                    finalize_with_variance=fv,
                                    variance_reason=vr,
                                ),
                                f"Received transfer {trf['id']}.",
                            ):
                                st.rerun()
                    if trf["status"] == "VARIANCE_PENDING_APPROVAL" and can_trf_var:
                        if st.button(
                            "Approve Variance & Post Compensating Ledger Row (D20)",
                            key=f"app_var_{trf['id']}",
                            type="primary",
                        ):
                            if run_safe_action(
                                lambda tid=trf["id"]: services.inventory.approve_transfer_variance(
                                    session.user_id, ws_id, tid
                                ),
                                f"Transfer variance approved for {trf['id']}.",
                            ):
                                st.rerun()
