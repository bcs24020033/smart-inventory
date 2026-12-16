"""Security, authentication, scrypt parity, session isolation, rate limiting, and CSV tests."""

from __future__ import annotations

import subprocess
import time
from pathlib import Path

import pytest

from streamlit_admin.auth.session import AdminSession, get_session, set_session
from streamlit_admin.services.supabase_client import _translate_qmarks_to_pg
from streamlit_admin.utils.crypto import hash_password, verify_password
from streamlit_admin.utils.csv_export import rows_to_safe_csv, sanitize_csv_cell
from streamlit_admin.utils.quantity_math import DomainError


def test_node_python_scrypt_cross_compatibility() -> None:
    repo_root = Path(__file__).resolve().parents[2]
    node_hash = subprocess.check_output(
        [
            "node",
            "-e",
            "import('./backend/src/security/crypto.js').then(m => console.log(m.hashPassword('CrossCompat!2026')))",
        ],
        cwd=str(repo_root),
        text=True,
    ).strip()
    assert verify_password("CrossCompat!2026", node_hash) is True
    assert verify_password("WrongPassword!2026", node_hash) is False

    py_hash = hash_password("PythonOrigin!2026")
    node_verify = subprocess.check_output(
        [
            "node",
            "-e",
            f"import('./backend/src/security/crypto.js').then(m => console.log(m.verifyPassword('PythonOrigin!2026', '{py_hash}')))",
        ],
        cwd=str(repo_root),
        text=True,
    ).strip()
    assert node_verify == "true"


def test_owner_admin_manager_can_login(env) -> None:
    svc, ids = env
    for email, expected_role in [
        ("owner@test.local", "OWNER"),
        ("admin@test.local", "ADMIN"),
        ("manager@test.local", "MANAGER"),
    ]:
        state: dict = {}
        res = svc.auth.authenticate_admin(email, "TestPass!2026", session_state=state)
        assert res["email"] == email
        sess = get_session(state)
        assert isinstance(sess, AdminSession)
        assert sess.active_role == expected_role


def test_staff_guest_disabled_and_invalid_credentials_rejected(env) -> None:
    svc, ids = env
    with pytest.raises(DomainError) as staff_err:
        svc.auth.authenticate_admin("staff@test.local", "TestPass!2026")
    assert staff_err.value.status_code == 403
    assert staff_err.value.code == "ADMIN_ROLE_REQUIRED"

    with pytest.raises(DomainError) as guest_err:
        svc.auth.authenticate_admin("guest@test.local", "TestPass!2026")
    assert guest_err.value.status_code == 403
    assert guest_err.value.code == "GUEST_ADMIN_FORBIDDEN"

    with pytest.raises(DomainError) as dis_err:
        svc.auth.authenticate_admin("disabled@test.local", "TestPass!2026")
    assert dis_err.value.status_code == 403
    assert dis_err.value.code == "ACCOUNT_DISABLED"

    with pytest.raises(DomainError) as bad_err:
        svc.auth.authenticate_admin("owner@test.local", "WrongPass!999")
    assert bad_err.value.status_code == 401


def test_login_rate_limiting(env) -> None:
    svc, _ = env
    for _ in range(5):
        with pytest.raises(DomainError) as err:
            svc.auth.authenticate_admin("owner@test.local", "BadPassword!1")
        assert err.value.status_code == 401

    with pytest.raises(DomainError) as limited:
        svc.auth.authenticate_admin("owner@test.local", "TestPass!2026")
    assert limited.value.status_code == 429
    assert limited.value.code == "RATE_LIMITED"


def test_per_session_isolation_and_logout_and_idle_timeout(env) -> None:
    svc, _ = env
    state_a: dict = {}
    state_b: dict = {}

    svc.auth.authenticate_admin("owner@test.local", "TestPass!2026", session_state=state_a)
    svc.auth.authenticate_admin("manager@test.local", "TestPass!2026", session_state=state_b)

    sess_a = get_session(state_a)
    sess_b = get_session(state_b)
    assert sess_a is not None and sess_b is not None
    assert sess_a.user_id != sess_b.user_id
    assert sess_a.active_role == "OWNER"
    assert sess_b.active_role == "MANAGER"

    # Logout of A does not affect B
    svc.auth.logout(state_a)
    assert get_session(state_a) is None
    assert get_session(state_b) is not None

    # Simulate idle timeout expiration on B
    sess_b.last_activity_at = time.time() - 7200
    assert get_session(state_b, idle_timeout_minutes=60) is None


def test_password_change_updates_hash_and_revokes_old_password(env) -> None:
    svc, ids = env
    svc.auth.change_password(ids["admin"], "TestPass!2026", "NewStrong!2026")
    with pytest.raises(DomainError) as old_err:
        svc.auth.authenticate_admin("admin@test.local", "TestPass!2026")
    assert old_err.value.status_code == 401
    ok = svc.auth.authenticate_admin("admin@test.local", "NewStrong!2026")
    assert ok["user_id"] == ids["admin"]


def test_csv_formula_injection_sanitization() -> None:
    assert sanitize_csv_cell("=CMD|' /C calc'!A0") == "'=CMD|' /C calc'!A0"
    assert sanitize_csv_cell("+1+1") == "'+1+1"
    assert sanitize_csv_cell("-2+3") == "'-2+3"
    assert sanitize_csv_cell("@SUM(A1:A2)") == "'@SUM(A1:A2)"
    assert sanitize_csv_cell("\t=1") == "'\t=1"
    assert sanitize_csv_cell("Normal SKU-01") == "Normal SKU-01"

    csv_out = rows_to_safe_csv([{"name": "=HYPERLINK(\"http://evil\")", "qty": "10"}])
    assert "'=HYPERLINK" in csv_out


def test_sql_placeholder_translation_skips_literals() -> None:
    sql = "SELECT * FROM products WHERE name = 'what?' AND workspace_id = ? AND sku = ?"
    translated = _translate_qmarks_to_pg(sql)
    assert translated == "SELECT * FROM products WHERE name = 'what?' AND workspace_id = %s AND sku = %s"
