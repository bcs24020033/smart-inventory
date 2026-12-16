"""Expiration Tracking (FEFO), Batch Management, and Quarantine Controls (D05) page."""

from __future__ import annotations

import streamlit as st

from streamlit_admin.auth.rbac import role_has_permission
from streamlit_admin.auth.session import AdminSession
from streamlit_admin.components.ui import (
    handle_action_error,
    render_kpi_card,
    render_page_header,
    render_paginated_dataframe,
    run_safe_action,
)
from streamlit_admin.services.container import ServiceContainer


def render_expiration_page(services: ServiceContainer, session: AdminSession) -> None:
    ws = session.active_workspace
    if not ws:
        return
    ws_id = ws["workspace_id"]
    is_active = ws["workspace_status"] == "ACTIVE"
    can_write = role_has_permission(
        session.active_role, "catalog:write", session.active_custom_permissions_json
    ) and is_active
    can_quarantine = role_has_permission(
        session.active_role, "batch:quarantine", session.active_custom_permissions_json
    ) and is_active

    render_page_header(
        "Expiration & Batch Quarantine (FEFO)",
        "Monitor expiring/expired physical batches and enforce D05 quarantine blocks.",
        badge_text=ws["workspace_name"],
    )

    f1, f2 = st.columns([1, 1])
    with f1:
        within_days = st.slider("Alert Horizon (days)", min_value=7, max_value=180, value=30, key="exp_days")
    with f2:
        show_healthy = st.checkbox("Include healthy / non-expiring batches", value=True, key="exp_healthy")

    try:
        report = services.reports.get_expiration_report(
            session.user_id, ws_id, within_days=within_days, include_healthy=show_healthy
        )
    except Exception as exc:
        handle_action_error(exc)
        return

    expired = sum(1 for r in report if r["expiry_status"] == "EXPIRED")
    critical = sum(1 for r in report if r["expiry_status"] == "CRITICAL_7D")
    warning = sum(1 for r in report if r["expiry_status"] == "WARNING_30D")
    quarantined = sum(1 for r in report if r["expiry_status"] == "QUARANTINED")

    k1, k2, k3, k4 = st.columns(4)
    with k1:
        render_kpi_card("Expired", expired, "Past expiry date", tone="danger" if expired else "success")
    with k2:
        render_kpi_card("Critical (<= 7d)", critical, "Immediate FEFO priority", tone="danger" if critical else "info")
    with k3:
        render_kpi_card("Warning (<= 30d)", warning, "Upcoming expiration", tone="warning" if warning else "info")
    with k4:
        render_kpi_card("Quarantined", quarantined, "Blocked for sale/transfer (D05)", tone="warning" if quarantined else "success")

    render_paginated_dataframe(
        [
            {
                "Status": r["expiry_status"],
                "SKU": r["sku"],
                "Product": r["product_name"],
                "Batch #": r["batch_number"],
                "Expiry Date": r.get("expiry_date") or "—",
                "Days Left": r["days_remaining"] if r["days_remaining"] is not None else "—",
                "On Hand": f"{r['on_hand_display']} {r['base_unit_code']}",
                "Quarantine Reason": r.get("quarantine_reason") or "—",
            }
            for r in report
        ],
        key_prefix="exp_tbl",
        empty_message="No physical batches match the current filters.",
    )

    c1, c2 = st.columns(2)
    with c1:
        if can_write:
            st.subheader("Register Physical Batch")
            prods = [
                p
                for p in services.catalog.list_products(session.user_id, ws_id, status="ACTIVE")
                if int(p["batch_tracking_enabled"]) == 1
            ]
            if not prods:
                st.info("No batch-tracked active products available.")
            else:
                with st.form("create_batch_form"):
                    pmap = {f"{p['sku']} — {p['name']}": p["id"] for p in prods}
                    p_sel = st.selectbox("Batch-Tracked Product *", list(pmap.keys()))
                    batch_num = st.text_input("Batch Number *", placeholder="e.g. LOT-2026-09A")
                    mfg_date = st.text_input("Manufactured Date (YYYY-MM-DD)", value="")
                    exp_date = st.text_input("Expiry Date (YYYY-MM-DD)", placeholder="e.g. 2027-06-30")
                    if st.form_submit_button("Create Batch", type="primary"):
                        if run_safe_action(
                            lambda: services.catalog.create_batch(
                                session.user_id,
                                ws_id,
                                product_id=pmap[p_sel],
                                batch_number=batch_num,
                                manufactured_date=mfg_date or None,
                                expiry_date=exp_date or None,
                            ),
                            f"Batch '{batch_num.strip().upper()}' created.",
                        ):
                            st.rerun()

    with c2:
        if can_quarantine:
            st.subheader("Quarantine / Release Batch (D05)")
            all_batches = services.catalog.list_batches(session.user_id, ws_id)
            if not all_batches:
                st.info("No batches available.")
            else:
                bmap = {
                    f"{b['batch_number']} | {b['sku']} | {'QUARANTINED' if int(b['is_quarantined']) == 1 else 'ACTIVE'}": b
                    for b in all_batches
                }
                sel_b = bmap[st.selectbox("Select Batch", list(bmap.keys()), key="q_batch_sel")]
                currently_q = int(sel_b["is_quarantined"]) == 1
                with st.form("quarantine_batch_form"):
                    if not currently_q:
                        reason = st.text_input("Quarantine Reason *", placeholder="e.g. Temperature excursion / Recall")
                        confirm_q = st.checkbox(f"Confirm quarantining batch {sel_b['batch_number']}")
                        if st.form_submit_button("Quarantine Batch", type="primary"):
                            if not confirm_q:
                                st.warning("Please tick confirmation before quarantining.")
                            elif run_safe_action(
                                lambda: services.catalog.set_batch_quarantine(
                                    session.user_id, ws_id, sel_b["id"], is_quarantined=True, reason=reason
                                ),
                                f"Batch {sel_b['batch_number']} quarantined.",
                            ):
                                st.rerun()
                    else:
                        st.info(f"Current Quarantine Reason: {sel_b.get('quarantine_reason') or '—'}")
                        confirm_rel = st.checkbox(f"Confirm releasing batch {sel_b['batch_number']} back to ACTIVE")
                        if st.form_submit_button("Release from Quarantine"):
                            if not confirm_rel:
                                st.warning("Please tick confirmation before releasing.")
                            elif run_safe_action(
                                lambda: services.catalog.set_batch_quarantine(
                                    session.user_id, ws_id, sel_b["id"], is_quarantined=False
                                ),
                                f"Batch {sel_b['batch_number']} released from quarantine.",
                            ):
                                st.rerun()
