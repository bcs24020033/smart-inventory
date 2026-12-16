"""Catalog, packaging conversion, ledger, D05 quarantine, RBAC-02 disposal, reversal, reservation & transfer tests."""

from __future__ import annotations

import pytest

from streamlit_admin.utils.quantity_math import DomainError, SCALE


def test_catalog_crud_optimistic_lock_and_policy_gap_inv_01(env) -> None:
    svc, ids = env
    ws, owner = ids["ws_alpha"], ids["owner"]

    wh = svc.catalog.create_warehouse(owner, ws, code="WH-02", name="North Cold Hub", address="Penang")
    assert wh["code"] == "WH-02"
    loc = svc.catalog.create_location(
        owner, ws, warehouse_id=wh["id"], code="N-01", name="Dock 1", zone="COLD", latitude=5.41, longitude=100.33
    )
    assert loc["latitude"] == 5.41

    cat = svc.catalog.create_category(owner, ws, name="Vaccines", description="Cold chain")
    prd = svc.catalog.create_product(
        owner,
        ws,
        category_id=cat["id"],
        sku="VAC-01",
        name="Vaccine Vial",
        base_unit_id="uom_ea",
        batch_tracking_enabled=True,
        low_stock_threshold=5,
    )
    assert prd["version"] == 1

    # Optimistic lock conflict on stale version
    updated = svc.catalog.update_product(owner, ws, prd["id"], expected_version=1, name="Vaccine Vial v2")
    assert updated["version"] == 2
    with pytest.raises(DomainError) as ver_err:
        svc.catalog.update_product(owner, ws, prd["id"], expected_version=1, name="Stale Write")
    assert ver_err.value.code == "VERSION_CONFLICT"

    # POLICY-GAP-INV-01: Once a batch exists, toggling batch_tracking_enabled is blocked
    svc.catalog.create_batch(owner, ws, product_id=prd["id"], batch_number="VAC-LOT-1", expiry_date="2027-05-01")
    with pytest.raises(DomainError) as pol_err:
        svc.catalog.update_product(owner, ws, prd["id"], batch_tracking_enabled=False)
    assert pol_err.value.code == "BATCH_POLICY_LOCKED"


def test_packaging_conversion_and_physical_unit_conversion(env) -> None:
    svc, ids = env
    ws, owner = ids["ws_alpha"], ids["owner"]

    # Versioned packaging config: 1 BOX = 12 EA for MILK-01
    pkg1 = svc.catalog.upsert_packaging_config(
        owner, ws, "prd_milk", packaging_unit_id="uom_box", conversion_numerator=12, conversion_denominator=1
    )
    assert pkg1["version"] == 1
    pkg2 = svc.catalog.upsert_packaging_config(
        owner, ws, "prd_milk", packaging_unit_id="uom_box", conversion_numerator=24, conversion_denominator=1
    )
    assert pkg2["version"] == 2

    # Stock in 2 BOX -> 48 EA
    tx = svc.inventory.record_movement(
        owner,
        ws,
        transaction_type="STOCK_IN",
        location_id="loc_a",
        product_id="prd_milk",
        physical_batch_id="bat_1",
        quantity=2,
        unit_id="uom_box",
        reason_code="PURCHASE",
    )
    assert int(tx["quantity_delta_scaled"]) == 48 * SCALE

    # Physical unit conversion: 1.5 KG of FLOUR-01 (base G) -> 1500 G
    tx_kg = svc.inventory.record_movement(
        owner,
        ws,
        transaction_type="STOCK_IN",
        location_id="loc_a",
        product_id="prd_flour",
        quantity="1.5",
        unit_id="uom_kg",
        reason_code="BULK_IN",
    )
    assert int(tx_kg["quantity_delta_scaled"]) == 1500 * SCALE


def test_d05_quarantine_blocks_in_out_upward_adj_reserve_and_transfer(env) -> None:
    svc, ids = env
    ws, owner = ids["ws_alpha"], ids["owner"]

    svc.inventory.record_movement(
        owner, ws, transaction_type="STOCK_IN", location_id="loc_a", product_id="prd_milk",
        physical_batch_id="bat_1", quantity=20, reason_code="INIT"
    )
    svc.catalog.set_batch_quarantine(owner, ws, "bat_1", is_quarantined=True, reason="Cold chain breach")

    for tx_type, direction in [("STOCK_IN", "IN"), ("STOCK_OUT", "OUT"), ("ADJUSTMENT", "IN")]:
        with pytest.raises(DomainError) as err:
            svc.inventory.record_movement(
                owner, ws, transaction_type=tx_type, direction=direction,
                location_id="loc_a", product_id="prd_milk", physical_batch_id="bat_1", quantity=1
            )
        assert err.value.code == "BATCH_QUARANTINED"

    with pytest.raises(DomainError) as rsv_err:
        svc.inventory.create_reservation(
            owner, ws, location_id="loc_a", product_id="prd_milk", physical_batch_id="bat_1", quantity=1
        )
    assert rsv_err.value.code == "BATCH_QUARANTINED"

    with pytest.raises(DomainError) as trf_err:
        svc.inventory.create_transfer(
            owner, ws, product_id="prd_milk", physical_batch_id="bat_1",
            source_location_id="loc_a", destination_location_id="loc_b", quantity=1
        )
    assert trf_err.value.code == "BATCH_QUARANTINED"

    # Downward ADJUSTMENT and DISPOSAL request ARE allowed on quarantined batches
    adj_down = svc.inventory.record_movement(
        owner, ws, transaction_type="ADJUSTMENT", direction="OUT",
        location_id="loc_a", product_id="prd_milk", physical_batch_id="bat_1", quantity=2, reason_code="DAMAGE"
    )
    assert int(adj_down["quantity_delta_scaled"]) == -2 * SCALE


def test_rbac_02_disposal_self_approval_blocked_and_peer_approval_succeeds(env) -> None:
    svc, ids = env
    ws, owner, admin = ids["ws_alpha"], ids["owner"], ids["admin"]

    svc.inventory.record_movement(
        owner, ws, transaction_type="STOCK_IN", location_id="loc_a", product_id="prd_milk",
        physical_batch_id="bat_1", quantity=10, reason_code="INIT"
    )
    disp = svc.inventory.record_movement(
        owner, ws, transaction_type="DISPOSAL", location_id="loc_a", product_id="prd_milk",
        physical_batch_id="bat_1", quantity=3, reason_code="EXPIRED"
    )
    assert disp["status"] == "PENDING_APPROVAL"

    # Self-approval MUST fail (RBAC-02)
    with pytest.raises(DomainError) as self_err:
        svc.inventory.review_disposal(owner, ws, disp["id"], approve=True)
    assert self_err.value.code == "SELF_APPROVAL_PROHIBITED"

    # Independent admin approval succeeds and deducts stock
    approved = svc.inventory.review_disposal(admin, ws, disp["id"], approve=True, decision_notes="Verified")
    assert approved["status"] == "POSTED"
    bals = svc.inventory.list_balances(owner, ws)
    milk_bal = [b for b in bals if b["product_id"] == "prd_milk"][0]
    assert int(milk_bal["on_hand_quantity_scaled"]) == 7 * SCALE


def test_reversals_and_open_rev_04_chained_reversal_block(env) -> None:
    svc, ids = env
    ws, owner = ids["ws_alpha"], ids["owner"]

    orig = svc.inventory.record_movement(
        owner, ws, transaction_type="STOCK_IN", location_id="loc_a", product_id="prd_milk",
        physical_batch_id="bat_1", quantity=10, reason_code="RECEIPT"
    )
    rev = svc.inventory.reverse_transaction(owner, ws, orig["id"], quantity=4, reason="Over-counted")
    assert rev["transaction_type"] == "REVERSAL"
    assert int(rev["quantity_delta_scaled"]) == -4 * SCALE

    # Chained reversal forbidden (OPEN-REV-04)
    with pytest.raises(DomainError) as chain_err:
        svc.inventory.reverse_transaction(owner, ws, rev["id"], quantity=1, reason="Reverse reversal")
    assert chain_err.value.code == "CHAINED_REVERSAL_FORBIDDEN"

    # Exceeding remaining reversible quantity (6 remaining) fails
    with pytest.raises(DomainError) as over_err:
        svc.inventory.reverse_transaction(owner, ws, orig["id"], quantity=7, reason="Too much")
    assert over_err.value.code == "REVERSAL_EXCEEDS_ORIGINAL"


def test_reservations_and_multi_event_transfer_with_d20_variance(env) -> None:
    svc, ids = env
    ws, owner, manager = ids["ws_alpha"], ids["owner"], ids["manager"]

    svc.inventory.record_movement(
        owner, ws, transaction_type="STOCK_IN", location_id="loc_a", product_id="prd_flour",
        quantity=100, reason_code="INIT"
    )
    rsv = svc.inventory.create_reservation(
        owner, ws, location_id="loc_a", product_id="prd_flour", quantity=40, ttl_minutes=30, reason="Order #1"
    )
    assert rsv["status"] == "ACTIVE"

    # Available is 60, trying to reserve 70 must fail
    with pytest.raises(DomainError) as avail_err:
        svc.inventory.create_reservation(
            owner, ws, location_id="loc_a", product_id="prd_flour", quantity=70
        )
    assert avail_err.value.code == "INSUFFICIENT_AVAILABLE_STOCK"

    svc.inventory.release_reservation(owner, ws, rsv["id"])

    # Multi-event transfer with shrinkage variance (D20)
    trf = svc.inventory.create_transfer(
        owner, ws, product_id="prd_flour", source_location_id="loc_a", destination_location_id="loc_b", quantity=25
    )
    shipped = svc.inventory.ship_transfer(owner, ws, trf["id"], quantity=25)
    assert shipped["status"] == "IN_TRANSIT"

    received = svc.inventory.receive_transfer(
        owner, ws, trf["id"], quantity=22, finalize_with_variance=True, variance_reason="3g spillage"
    )
    assert received["status"] == "VARIANCE_PENDING_APPROVAL"
    assert int(received["variance_quantity_scaled"]) == -3 * SCALE

    completed = svc.inventory.approve_transfer_variance(manager, ws, trf["id"], notes="Accepted loss")
    assert completed["status"] == "COMPLETED"

    txs = svc.inventory.list_transactions(owner, ws, transaction_type="TRANSFER_VARIANCE")
    assert len(txs) == 1
    assert int(txs[0]["quantity_delta_scaled"]) == -3 * SCALE
