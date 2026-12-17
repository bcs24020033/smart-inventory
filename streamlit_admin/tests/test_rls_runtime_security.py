"""Regression tests for SEC-ST-003 runtime RLS role switching, pooling isolation, and RLS-DEF-001."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any

import pytest

from streamlit_admin.config.settings import AppSettings
from streamlit_admin.services.supabase_client import DatabaseClient
from streamlit_admin.utils.quantity_math import DomainError


@dataclass
class _FakeDesc:
    name: str


class _FakePgCursor:
    def __init__(self, conn: "_FakePgConnection") -> None:
        self._conn = conn
        self._rows: list[tuple[Any, ...]] = []
        self.description: list[_FakeDesc] = []
        self.rowcount: int = 0

    def __enter__(self) -> "_FakePgCursor":
        return self

    def __exit__(self, exc_type, exc, tb) -> None:
        return None

    def execute(self, sql: str, params: tuple[Any, ...] = ()) -> None:
        self._conn.history.append(("EXEC", sql, params, self._conn.read_only))
        norm = " ".join(sql.split())
        if norm == "SET LOCAL ROLE smart_inventory_app":
            self._conn.local_role = "smart_inventory_app"
            self.rowcount = 0
            self._rows = []
            self.description = []
            return
        if "set_config('app.current_workspace_id'" in norm and "set_config('app.current_user_id'" in norm:
            self._conn.local_ws = str(params[0])
            self._conn.local_uid = str(params[1])
            self.description = [_FakeDesc("ws"), _FakeDesc("uid")]
            self._rows = [(self._conn.local_ws, self._conn.local_uid)]
            self.rowcount = 1
            return
        if "set_config('app.current_workspace_id'" in norm:
            self._conn.local_ws = str(params[0])
            self.description = [_FakeDesc("ws")]
            self._rows = [(self._conn.local_ws,)]
            self.rowcount = 1
            return
        if "set_config('app.current_user_id'" in norm:
            self._conn.local_uid = str(params[0])
            self.description = [_FakeDesc("uid")]
            self._rows = [(self._conn.local_uid,)]
            self.rowcount = 1
            return
        if norm == "SELECT current_user, app_ws, app_uid":
            self.description = [_FakeDesc("role"), _FakeDesc("ws"), _FakeDesc("uid")]
            self._rows = [(self._conn.local_role, self._conn.local_ws, self._conn.local_uid)]
            self.rowcount = 1
            return
        self.description = [_FakeDesc("ok")]
        self._rows = [(1,)]
        self.rowcount = 1

    def fetchone(self):
        return self._rows[0] if self._rows else None

    def fetchall(self):
        return list(self._rows)


class _FakePgConnection:
    """In-memory psycopg-compatible connection tracking transaction-local ROLE & GUCs."""

    def __init__(self, conn_id: int) -> None:
        self.conn_id = conn_id
        self.closed = False
        self.read_only = False
        self.local_role = "postgres"
        self.local_ws: str | None = None
        self.local_uid: str | None = None
        self.history: list[tuple[Any, ...]] = []

    def cursor(self) -> _FakePgCursor:
        return _FakePgCursor(self)

    def _reset_tx_local_state(self) -> None:
        self.local_role = "postgres"
        self.local_ws = None
        self.local_uid = None

    def commit(self) -> None:
        self.history.append(("COMMIT", self.local_role, self.local_ws, self.local_uid))
        self._reset_tx_local_state()

    def rollback(self) -> None:
        self.history.append(("ROLLBACK", self.local_role, self.local_ws, self.local_uid))
        self._reset_tx_local_state()

    def close(self) -> None:
        self.closed = True
        self._reset_tx_local_state()
        self.history.append(("CLOSE",))


def _make_fake_pg_client(*, db_use_app_role: bool, pool_size: int = 1) -> tuple[DatabaseClient, list[_FakePgConnection]]:
    settings = AppSettings(
        database_url="postgresql://postgres:placeholder@db.local.test:5432/postgres",
        db_use_app_role=db_use_app_role,
        sqlite_path="",
    )
    client = DatabaseClient(settings, pool_size=pool_size)
    created: list[_FakePgConnection] = []

    def _fake_connect() -> _FakePgConnection:
        conn = _FakePgConnection(len(created) + 1)
        created.append(conn)
        return conn

    client._connect_fresh_pg = _fake_connect  # type: ignore[method-assign]
    return client, created


def test_pg_transaction_applies_local_role_and_context_when_db_use_app_role_true() -> None:
    client, created = _make_fake_pg_client(db_use_app_role=True, pool_size=1)

    # Tx 1: Workspace A as Alice -> SET LOCAL ROLE + set_config(ws_a, u_a)
    with client.transaction(workspace_id="ws_a", user_id="u_a") as tx:
        state = tx.query_one("SELECT current_user, app_ws, app_uid")
        assert state == {"role": "smart_inventory_app", "ws": "ws_a", "uid": "u_a"}

    assert len(created) == 1
    conn = created[0]
    assert conn.local_role == "postgres"
    assert conn.local_ws is None
    assert conn.local_uid is None
    assert conn.read_only is False

    # Tx 2: Reuses SAME pooled connection for Workspace B as Bob -> zero leakage from ws_a
    with client.transaction(workspace_id="ws_b", user_id="u_b", read_only=True) as tx:
        state = tx.query_one("SELECT current_user, app_ws, app_uid")
        assert state == {"role": "smart_inventory_app", "ws": "ws_b", "uid": "u_b"}
        assert conn.read_only is True

    assert len(created) == 1  # Pooled connection reused
    assert conn.read_only is False
    assert conn.local_role == "postgres"
    assert conn.local_ws is None
    assert conn.local_uid is None


def test_pg_transaction_skips_local_role_when_disabled_or_force_app_role_false() -> None:
    client_off, created_off = _make_fake_pg_client(db_use_app_role=False)
    with client_off.transaction(workspace_id="ws_a", user_id="u_a") as tx:
        state = tx.query_one("SELECT current_user, app_ws, app_uid")
        assert state == {"role": "postgres", "ws": "ws_a", "uid": "u_a"}
    assert len(created_off) == 1

    client_on, _ = _make_fake_pg_client(db_use_app_role=True)
    with client_on.transaction(read_only=True, force_app_role=False) as tx:
        state = tx.query_one("SELECT current_user, app_ws, app_uid")
        assert state == {"role": "postgres", "ws": None, "uid": None}


def test_pg_pool_rollback_and_broken_connection_eviction() -> None:
    client, created = _make_fake_pg_client(db_use_app_role=True, pool_size=1)

    # 1. DomainError rolls back cleanly, resets transaction-local state, and safely returns conn to pool
    with pytest.raises(DomainError):
        with client.transaction(workspace_id="ws_a", user_id="u_a") as tx:
            assert tx.query_one("SELECT current_user, app_ws, app_uid") == {
                "role": "smart_inventory_app",
                "ws": "ws_a",
                "uid": "u_a",
            }
            raise DomainError(403, "RLS_POLICY_DENIED", "Denied")

    assert len(created) == 1
    assert created[0].closed is False
    assert created[0].local_role == "postgres"
    assert created[0].local_ws is None

    # Next checkout on same pooled conn without context has ZERO stale ws_a state
    with client.transaction(read_only=True) as tx:
        state = tx.query_one("SELECT current_user, app_ws, app_uid")
        assert state == {"role": "smart_inventory_app", "ws": None, "uid": None}
    assert len(created) == 1

    # 2. Unexpected non-DomainError exception marks connection broken and closes it instead of returning to pool
    with pytest.raises(RuntimeError):
        with client.transaction(workspace_id="ws_a", user_id="u_a") as tx:
            raise RuntimeError("socket drop")

    assert created[0].closed is True

    # Next checkout opens a brand-new connection
    with client.transaction(workspace_id="ws_b", user_id="u_b", read_only=True) as tx:
        state = tx.query_one("SELECT current_user, app_ws, app_uid")
        assert state == {"role": "smart_inventory_app", "ws": "ws_b", "uid": "u_b"}
    assert len(created) == 2


def test_rls_def_001_bootstrap_vs_workspace_scoped_app_role_contract(env) -> None:
    """Verify pre-workspace bootstrap calls opt out (`force_app_role=False`) while
    every workspace-scoped service call passes workspace_id + user_id with default
    app-role enforcement (`force_app_role=None`)."""
    svc, ids = env
    recorded: list[dict[str, Any]] = []
    orig_tx = svc.db.transaction

    def _spy_transaction(**kwargs: Any):
        recorded.append(dict(kwargs))
        return orig_tx(**kwargs)

    svc.db.transaction = _spy_transaction  # type: ignore[method-assign]

    # Pre-workspace / bootstrap methods MUST explicitly set force_app_role=False
    svc.auth.authenticate_admin("owner@test.local", "TestPass!2026")
    assert recorded[-1].get("force_app_role") is False

    ok, _ = svc.auth.verify_live_session(ids["owner"])
    assert ok is True
    assert recorded[-1].get("force_app_role") is False

    svc.auth.list_user_admin_workspaces(ids["owner"])
    assert recorded[-1].get("force_app_role") is False

    svc.admin.create_workspace(ids["owner"], name="RLS Bootstrap Clinic")
    assert recorded[-1].get("force_app_role") is False

    # Workspace-scoped service methods MUST pass both workspace_id & user_id and NEVER disable app_role
    recorded.clear()
    svc.admin.get_admin_overview(ids["owner"], ids["ws_alpha"])
    svc.catalog.list_products(ids["owner"], ids["ws_alpha"])
    svc.inventory.list_balances(ids["owner"], ids["ws_alpha"])
    svc.reports.get_dashboard_summary(ids["owner"], ids["ws_alpha"])
    svc.admin.list_audit_logs(ids["owner"], ids["ws_alpha"])

    assert len(recorded) == 5
    for call in recorded:
        assert call.get("workspace_id") == ids["ws_alpha"]
        assert call.get("user_id") == ids["owner"]
        assert call.get("force_app_role") is None
