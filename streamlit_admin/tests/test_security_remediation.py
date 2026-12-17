"""Security remediation regression tests for Phase 2 findings (SEC-ST-001 through SEC-ST-006)."""

from __future__ import annotations

import os
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import MagicMock, patch

import pytest
from streamlit.testing.v1 import AppTest

from streamlit_admin.auth.rbac import LoginRateLimiter
from streamlit_admin.auth.session import SESSION_KEY, SUPABASE_CLIENT_KEY
from streamlit_admin.config.settings import AppSettings
from streamlit_admin.services.auth_service import AuthService
from streamlit_admin.services.supabase_client import DatabaseClient
from streamlit_admin.utils.crypto import (
    MAX_PASSWORD_LENGTH,
    hash_password,
    verify_password,
)
from streamlit_admin.utils.quantity_math import DomainError


# ── SEC-ST-001: Stored XSS Prevention in Sidebar Identity Rendering ───────────
def test_sec_st_001_sidebar_escapes_html_in_display_name(env) -> None:
    svc, ids = env
    xss_payload = '<img src=x onerror="alert(1)">'
    with svc.db.transaction() as tx:
        tx.execute(
            "UPDATE users SET display_name = ? WHERE id = ?",
            (xss_payload, ids["owner"]),
        )

    app_path = Path(__file__).resolve().parents[1] / "app.py"
    with patch.dict(
        os.environ,
        {
            "STREAMLIT_SQLITE_PATH": str(ids["db_path"]),
            "DATABASE_URL": "",
            "APP_ENV": "test",
        },
    ):
        at = AppTest.from_file(str(app_path), default_timeout=20)
        at.run()
        at.text_input[0].set_value("owner@test.local")
        at.text_input[1].set_value("TestPass!2026")
        at.button[0].click().run()

        assert not at.exception
        sidebar_markdowns = [m.value for m in at.sidebar.markdown]
        joined = "\n".join(sidebar_markdowns)
        assert "<img src=x" not in joined
        assert "&lt;img src=x onerror=&quot;alert(1)&quot;&gt;" in joined


# ── SEC-ST-002: Cross-Workspace Foreign-Key / BOLA Reference Isolation ────────
def test_sec_st_002_update_product_blocks_cross_workspace_category(env) -> None:
    svc, ids = env
    beta_cat = svc.catalog.create_category(
        ids["owner"], ids["ws_beta"], name="Beta Restricted Cat"
    )
    with pytest.raises(DomainError) as exc:
        svc.catalog.update_product(
            ids["owner"],
            ids["ws_alpha"],
            "prd_milk",
            category_id=beta_cat["id"],
        )
    assert exc.value.status_code == 404
    assert exc.value.code == "NOT_FOUND"


def test_sec_st_002_update_member_blocks_cross_workspace_custom_role(env) -> None:
    svc, ids = env
    beta_role = svc.admin.create_custom_role(
        ids["owner"],
        ids["ws_beta"],
        name="Beta Auditor",
        permissions=["workspace:read", "audit:read"],
    )
    with pytest.raises(DomainError) as exc:
        svc.admin.update_member(
            ids["owner"],
            ids["ws_alpha"],
            "mem_3",
            custom_role_id=beta_role["id"],
        )
    assert exc.value.status_code == 404
    assert exc.value.code == "NOT_FOUND"


def test_sec_st_002_reservation_and_transfer_block_cross_workspace_refs(env) -> None:
    svc, ids = env
    beta_wh = svc.catalog.create_warehouse(
        ids["owner"], ids["ws_beta"], code="WH-B1", name="Beta Hub"
    )
    beta_loc = svc.catalog.create_location(
        ids["owner"],
        ids["ws_beta"],
        warehouse_id=beta_wh["id"],
        code="B-LOC-1",
        name="Beta Shelf",
    )

    # Cross-workspace location in reservation must be rejected
    with pytest.raises(DomainError) as res_exc:
        svc.inventory.create_reservation(
            ids["owner"],
            ids["ws_alpha"],
            location_id=beta_loc["id"],
            product_id="prd_milk",
            quantity=1,
            physical_batch_id="bat_1",
        )
    assert res_exc.value.status_code == 404

    # Batch bound to wrong product in reservation must be rejected
    with pytest.raises(DomainError) as batch_exc:
        svc.inventory.create_reservation(
            ids["owner"],
            ids["ws_alpha"],
            location_id="loc_a",
            product_id="prd_flour",
            quantity=1,
            physical_batch_id="bat_1",
        )
    assert batch_exc.value.status_code == 404

    # Cross-workspace destination location in transfer must be rejected
    with pytest.raises(DomainError) as trf_exc:
        svc.inventory.create_transfer(
            ids["owner"],
            ids["ws_alpha"],
            product_id="prd_milk",
            source_location_id="loc_a",
            destination_location_id=beta_loc["id"],
            quantity=1,
            physical_batch_id="bat_1",
        )
    assert trf_exc.value.status_code == 404

    # Batch bound to wrong product in transfer must be rejected
    with pytest.raises(DomainError) as trf_batch_exc:
        svc.inventory.create_transfer(
            ids["owner"],
            ids["ws_alpha"],
            product_id="prd_flour",
            source_location_id="loc_a",
            destination_location_id="loc_b",
            quantity=1,
            physical_batch_id="bat_1",
        )
    assert trf_batch_exc.value.status_code == 404


# ── SEC-ST-004: Maximum Password Length DoS Guard (>128 chars) ────────────────
def test_sec_st_004_password_length_limit_enforced(env) -> None:
    svc, ids = env
    oversized = "A" * (MAX_PASSWORD_LENGTH + 1)

    with pytest.raises(ValueError):
        hash_password(oversized)

    valid_hash = hash_password("ValidPass!2026")
    assert verify_password(oversized, valid_hash) is False

    with pytest.raises(DomainError) as login_exc:
        svc.auth.authenticate_admin("owner@test.local", oversized)
    assert login_exc.value.status_code == 400
    assert login_exc.value.code == "PASSWORD_TOO_LONG"

    with pytest.raises(DomainError) as chg_exc:
        svc.auth.change_password(ids["owner"], "TestPass!2026", oversized)
    assert chg_exc.value.status_code == 400
    assert chg_exc.value.code == "PASSWORD_TOO_LONG"

    with pytest.raises(DomainError) as invite_exc:
        svc.admin.invite_or_add_member(
            ids["owner"],
            ids["ws_alpha"],
            email="newuser@test.local",
            role="STAFF",
            initial_password=oversized,
        )
    assert invite_exc.value.status_code == 400
    assert invite_exc.value.code == "PASSWORD_TOO_LONG"


# ── SEC-ST-005: Bounded Rate Limiter Memory & Unknown-User Timing Work ────────
def test_sec_st_005_rate_limiter_bounds_tracked_keys() -> None:
    limiter = LoginRateLimiter(max_attempts=3, window_seconds=300, max_tracked_keys=25)
    for i in range(100):
        limiter.record_failure(f"spray-{i}@example.com")
    assert limiter.tracked_key_count <= 25

    # Checking an unseen email must not grow tracked keys
    before = limiter.tracked_key_count
    limiter.check_allowed("unseen@example.com")
    assert limiter.tracked_key_count == before


def test_sec_st_005_unknown_email_executes_dummy_scrypt(env) -> None:
    svc, _ = env
    with patch(
        "streamlit_admin.services.auth_service.verify_password", wraps=verify_password
    ) as spy_verify:
        with pytest.raises(DomainError) as exc:
            svc.auth.authenticate_admin("nonexistent@test.local", "WrongPass!2026")
        assert exc.value.status_code == 401
        assert spy_verify.call_count == 1


# ── SEC-ST-006: No Orphaned GoTrue Client on RBAC Rejection + Live Revocation ─
def test_sec_st_006_gotrue_client_signed_out_and_not_saved_on_rbac_failure(env) -> None:
    _, ids = env
    settings = AppSettings(
        database_url="",
        sqlite_path=str(ids["db_path"]),
        supabase_url="https://example.supabase.co",
        supabase_publishable_key="sb_publishable_test_key",
        app_env="test",
    )
    db = DatabaseClient(settings)
    auth = AuthService(db, rate_limiter=LoginRateLimiter(max_attempts=5, window_seconds=60))

    fake_sb = MagicMock()
    fake_sb.auth.sign_in_with_password.return_value = SimpleNamespace(
        user=SimpleNamespace(email="staff@test.local")
    )
    session_state: dict[str, object] = {}

    with patch(
        "streamlit_admin.services.auth_service.create_isolated_supabase_auth_client",
        return_value=fake_sb,
    ):
        with pytest.raises(DomainError) as exc:
            auth.authenticate_admin(
                "staff@test.local",
                "TestPass!2026",
                session_state=session_state,
                use_supabase_auth_sdk=True,
            )
    assert exc.value.status_code == 403
    assert exc.value.code == "ADMIN_ROLE_REQUIRED"
    assert SUPABASE_CLIENT_KEY not in session_state
    assert SESSION_KEY not in session_state
    fake_sb.auth.sign_out.assert_called_once()


def test_sec_st_006_live_session_auto_cleared_when_admin_revoked(env) -> None:
    svc, ids = env
    app_path = Path(__file__).resolve().parents[1] / "app.py"
    with patch.dict(
        os.environ,
        {
            "STREAMLIT_SQLITE_PATH": str(ids["db_path"]),
            "DATABASE_URL": "",
            "APP_ENV": "test",
        },
    ):
        at = AppTest.from_file(str(app_path), default_timeout=20)
        at.run()
        at.text_input[0].set_value("admin@test.local")
        at.text_input[1].set_value("TestPass!2026")
        at.button[0].click().run()
        assert not at.exception
        assert SESSION_KEY in at.session_state

        # Revoke admin Bob's membership in DB while session is active
        svc.admin.update_member(ids["owner"], ids["ws_alpha"], "mem_2", status="REVOKED")

        # Next rerun must detect revocation, clear session, and return to login screen
        at.run()
        assert not at.exception
        assert SESSION_KEY not in at.session_state
        assert len(at.warning) >= 1
