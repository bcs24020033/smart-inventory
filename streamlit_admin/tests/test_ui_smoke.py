"""End-to-end Streamlit UI smoke tests using `streamlit.testing.v1.AppTest`."""

from __future__ import annotations

from pathlib import Path

from streamlit.testing.v1 import AppTest

from streamlit_admin.tests.conftest import seed_sqlite_db

APP_FILE = str(Path(__file__).resolve().parents[1] / "app.py")


def test_ui_login_rejects_guest_and_staff_then_navigates_all_admin_pages(tmp_path: Path, monkeypatch) -> None:
    db_path = tmp_path / "ui_smoke.sqlite"
    seed_sqlite_db(db_path)
    monkeypatch.setenv("STREAMLIT_SQLITE_PATH", str(db_path))
    monkeypatch.setenv("APP_ENV", "test")

    at = AppTest.from_file(APP_FILE, default_timeout=15)
    at.run()
    assert not at.exception

    # 1. Guest login rejected in UI
    at.text_input[0].set_value("guest@test.local")
    at.text_input[1].set_value("TestPass!2026")
    at.button[0].click().run()
    assert not at.exception
    assert any("GUEST_ADMIN_FORBIDDEN" in e.value for e in at.error)

    # 2. Staff login rejected in UI
    at.text_input[0].set_value("staff@test.local")
    at.text_input[1].set_value("TestPass!2026")
    at.button[0].click().run()
    assert not at.exception
    assert any("ADMIN_ROLE_REQUIRED" in e.value for e in at.error)

    # 3. Owner login succeeds and loads Dashboard Overview
    at.text_input[0].set_value("owner@test.local")
    at.text_input[1].set_value("TestPass!2026")
    at.button[0].click().run()
    assert not at.exception
    assert len(at.sidebar.radio) == 1

    # 4. Traverse EVERY admin page and confirm zero uncaught exceptions
    nav_pages = list(at.sidebar.radio[0].options)
    assert "Dashboard Overview" in nav_pages
    assert "Audit Logs" in nav_pages
    assert len(nav_pages) == 11

    for page_name in nav_pages:
        at.sidebar.radio[0].set_value(page_name).run()
        assert not at.exception, f"Exception on page {page_name}: {at.exception}"

    # 5. Sign Out clears session and returns cleanly to login screen
    from streamlit_admin.auth.session import SESSION_KEY

    sign_out_btn = [b for b in at.sidebar.button if b.label == "Sign Out"][0]
    sign_out_btn.click().run()
    assert not at.exception
    assert SESSION_KEY not in at.session_state
    assert any(b.label == "Sign In to Admin Portal" for b in at.button)


def test_ui_manager_does_not_see_audit_logs_nav(tmp_path: Path, monkeypatch) -> None:
    db_path = tmp_path / "ui_manager.sqlite"
    seed_sqlite_db(db_path)
    monkeypatch.setenv("STREAMLIT_SQLITE_PATH", str(db_path))
    monkeypatch.setenv("APP_ENV", "test")

    at = AppTest.from_file(APP_FILE, default_timeout=15)
    at.run()
    at.text_input[0].set_value("manager@test.local")
    at.text_input[1].set_value("TestPass!2026")
    at.button[0].click().run()
    assert not at.exception

    nav_pages = list(at.sidebar.radio[0].options)
    assert "Audit Logs" not in nav_pages
    assert len(nav_pages) == 10
