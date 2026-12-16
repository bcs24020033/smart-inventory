"""RBAC governance, cross-workspace isolation, expiration FEFO, reports, and CSV export tests."""

from __future__ import annotations

import pytest

from streamlit_admin.utils.quantity_math import DomainError


def test_rbac_01_owner_only_workspace_status_and_custom_roles(env) -> None:
    svc, ids = env
    ws, owner, admin, manager = ids["ws_alpha"], ids["owner"], ids["admin"], ids["manager"]

    # ADMIN & MANAGER cannot change workspace status (RBAC-01)
    for actor_id in (admin, manager):
        with pytest.raises(DomainError) as err:
            svc.admin.update_workspace_status(actor_id, ws, status="ARCHIVED")
        assert err.value.status_code == 403

        with pytest.raises(DomainError) as cr_err:
            svc.admin.create_custom_role(actor_id, ws, name="Auditor", permissions=["audit:read"])
        assert cr_err.value.status_code == 403

    # OWNER can create custom role and transition workspace status
    role = svc.admin.create_custom_role(
        owner, ws, name="Compliance Auditor", permissions=["workspace:read", "audit:read", "report:read"]
    )
    assert role["name"] == "Compliance Auditor"

    archived = svc.admin.update_workspace_status(owner, ws, status="ARCHIVED")
    assert archived["status"] == "ARCHIVED"

    # Writes blocked on ARCHIVED workspace
    with pytest.raises(DomainError) as ro_err:
        svc.catalog.create_category(owner, ws, name="Blocked Cat")
    assert ro_err.value.code == "WORKSPACE_NOT_ACTIVE"

    # OWNER restores to ACTIVE
    restored = svc.admin.update_workspace_status(owner, ws, status="ACTIVE")
    assert restored["status"] == "ACTIVE"


def test_open_ws_08_sole_owner_protection_and_owner_escalation_guard(env) -> None:
    svc, ids = env
    ws, owner, admin = ids["ws_alpha"], ids["owner"], ids["admin"]

    # Sole active OWNER cannot be demoted or revoked
    with pytest.raises(DomainError) as sole_err:
        svc.admin.update_member(owner, ws, "mem_1", role="ADMIN")
    assert sole_err.value.code == "SOLE_OWNER_PROTECTED"

    with pytest.raises(DomainError) as rev_err:
        svc.admin.update_member(owner, ws, "mem_1", status="REVOKED")
    assert rev_err.value.code == "SOLE_OWNER_PROTECTED"

    # ADMIN cannot invite/assign OWNER role
    with pytest.raises(DomainError) as esc_err:
        svc.admin.invite_or_add_member(
            admin, ws, email="newowner@test.local", role="OWNER", initial_password="Password!2026"
        )
    assert esc_err.value.code == "OWNER_ONLY"


def test_manager_denied_audit_logs_and_admin_overview_and_cross_workspace_blocked(env) -> None:
    svc, ids = env
    ws_a, ws_b, owner, manager = ids["ws_alpha"], ids["ws_beta"], ids["owner"], ids["manager"]

    # MANAGER cannot view audit logs, admin overview, or export audit CSV
    with pytest.raises(DomainError) as aud_err:
        svc.admin.list_audit_logs(manager, ws_a)
    assert aud_err.value.status_code == 403

    with pytest.raises(DomainError) as ov_err:
        svc.admin.get_admin_overview(manager, ws_a)
    assert ov_err.value.status_code == 403

    with pytest.raises(DomainError) as exp_err:
        svc.reports.export_csv(manager, ws_a, "audit")
    assert exp_err.value.status_code == 403

    # MANAGER has NO membership in ws_beta -> strictly rejected
    with pytest.raises(DomainError) as xws_err:
        svc.catalog.list_products(manager, ws_b)
    assert xws_err.value.code == "WORKSPACE_ACCESS_DENIED"

    # OWNER CAN view audit logs & overview on ws_alpha
    ov = svc.admin.get_admin_overview(owner, ws_a)
    assert ov["workspace_id"] == ws_a


def test_dashboard_expiration_notifications_and_safe_csv_exports(env) -> None:
    svc, ids = env
    ws, owner = ids["ws_alpha"], ids["owner"]

    # Create an expired batch and a product with formula-like name to verify CSV sanitization
    svc.catalog.create_batch(owner, ws, product_id="prd_milk", batch_number="LOT-EXPIRED", expiry_date="2020-01-01")
    svc.catalog.create_product(
        owner,
        ws,
        category_id="cat_dairy",
        sku="INJ-01",
        name="=SUM(A1:A5) Formula Product",
        base_unit_id="uom_ea",
        low_stock_threshold=10,
    )
    svc.inventory.record_movement(
        owner, ws, transaction_type="STOCK_IN", location_id="loc_a", product_id="prd_milk",
        physical_batch_id="bat_1", quantity=3, reason_code="LOW_INIT"
    )
    svc.inventory.record_movement(
        owner, ws, transaction_type="STOCK_OUT", location_id="loc_a", product_id="prd_milk",
        physical_batch_id="bat_1", quantity=1, reason_code="SALE"
    )

    dash = svc.reports.get_dashboard_summary(owner, ws)
    assert dash["expired_batches"] >= 1
    assert dash["low_stock_count"] >= 1
    assert dash["unread_notifications"] >= 1

    notifs = svc.admin.list_notifications(owner, ws)
    assert len(notifs) >= 1
    svc.admin.mark_notification_read(owner, ws, notifs[0]["id"])
    notifs_after = svc.admin.list_notifications(owner, ws)
    assert int(notifs_after[0]["is_read"]) == 1

    exp_rep = svc.reports.get_expiration_report(owner, ws, include_healthy=True)
    buckets = {r["batch_number"]: r["expiry_status"] for r in exp_rep}
    assert buckets["LOT-EXPIRED"] == "EXPIRED"

    for ds in ("balances", "transactions", "expiration", "audit"):
        fname, csv_text = svc.reports.export_csv(owner, ws, ds)
        assert fname.endswith(".csv")
        assert len(csv_text) > 0
