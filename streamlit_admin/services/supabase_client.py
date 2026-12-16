"""Database & Supabase client layer with transaction-local RLS context support.

Supports:
1. Production PostgreSQL 17 (Supabase) via `psycopg` with TLS (`sslmode=require`),
   transaction-local `set_config('app.current_workspace_id', ..., true)` &
   `set_config('app.current_user_id', ..., true)`, and optional
   `SET LOCAL ROLE smart_inventory_app` when `DB_USE_APP_ROLE=true`.
2. Isolated SQLite adapter for fast, deterministic `pytest` unit & UI tests.
3. Optional per-session isolated `supabase-py` Auth client (stored in `st.session_state`,
   NEVER shared globally).
"""

from __future__ import annotations

import queue
import sqlite3
import time
from contextlib import contextmanager
from datetime import datetime
from typing import Any, Iterator, Sequence
from urllib.parse import parse_qsl, urlencode, urlparse, urlunparse

from streamlit_admin.config.settings import AppSettings
from streamlit_admin.utils.quantity_math import DomainError


def _translate_qmarks_to_pg(sql: str) -> str:
    """Convert `?` positional placeholders to `%s` while ignoring quoted string literals."""
    out: list[str] = []
    in_single = False
    in_double = False
    for ch in sql:
        if ch == "'" and not in_double:
            in_single = not in_single
            out.append(ch)
        elif ch == '"' and not in_single:
            in_double = not in_double
            out.append(ch)
        elif ch == "?" and not in_single and not in_double:
            out.append("%s")
        else:
            out.append(ch)
    return "".join(out)


def _strip_sslmode_query(database_url: str) -> str:
    """Remove sslmode query param so explicit `sslmode` kwarg controls TLS consistently."""
    try:
        parsed = urlparse(database_url)
        if not parsed.query:
            return database_url
        pairs = [(k, v) for k, v in parse_qsl(parsed.query, keep_blank_values=True) if k.lower() != "sslmode"]
        return urlunparse(parsed._replace(query=urlencode(pairs)))
    except Exception:
        return database_url


def _normalize_row(row: dict[str, Any] | None) -> dict[str, Any] | None:
    if row is None:
        return None
    normalized: dict[str, Any] = {}
    for k, v in row.items():
        if isinstance(v, datetime):
            normalized[k] = v.isoformat()
        else:
            normalized[k] = v
    return normalized


def map_db_error(exc: Exception) -> Exception:
    """Normalize PostgreSQL and SQLite constraint/trigger errors into DomainError."""
    if isinstance(exc, DomainError):
        return exc

    sqlstate = getattr(exc, "sqlstate", None)
    msg = str(exc)

    if sqlstate == "23505" or "UNIQUE constraint failed" in msg:
        return DomainError(
            409,
            "DUPLICATE_RECORD",
            "A record with the same unique key already exists in this scope.",
            {"db_code": sqlstate or "SQLITE_UNIQUE"},
        )
    if (
        sqlstate in ("23503", "23514", "23502")
        or "FOREIGN KEY constraint failed" in msg
        or "CHECK constraint failed" in msg
        or "NOT NULL constraint failed" in msg
    ):
        return DomainError(
            422,
            "CONSTRAINT_VIOLATION",
            "Operation violates a relational or domain integrity constraint.",
            {"db_code": sqlstate or "SQLITE_CONSTRAINT"},
        )
    if sqlstate == "P0001" or "immutable" in msg.lower() or "append-only" in msg.lower():
        return DomainError(
            422,
            "IMMUTABILITY_VIOLATION",
            msg or "Immutable ledger or audit record cannot be modified or deleted.",
            {"db_code": sqlstate or "IMMUTABLE"},
        )
    if sqlstate == "42501":
        return DomainError(
            403,
            "RLS_POLICY_DENIED",
            "Database row-level security policy denied cross-workspace or unauthorized access.",
            {"db_code": sqlstate},
        )
    return exc


class DatabaseSession:
    """Active transactional query handle (dialect-agnostic `?` placeholders)."""

    def __init__(self, conn: Any, dialect: str) -> None:
        self._conn = conn
        self.dialect = dialect

    def query_one(self, sql: str, params: Sequence[Any] = ()) -> dict[str, Any] | None:
        try:
            if self.dialect == "postgres":
                pg_sql = _translate_qmarks_to_pg(sql)
                with self._conn.cursor() as cur:
                    cur.execute(pg_sql, tuple(params))
                    row = cur.fetchone()
                    if row is None:
                        return None
                    cols = [desc.name for desc in cur.description]
                    return _normalize_row(dict(zip(cols, row)))
            else:
                cur = self._conn.execute(sql, tuple(params))
                row = cur.fetchone()
                return _normalize_row(dict(row)) if row is not None else None
        except Exception as exc:
            raise map_db_error(exc) from exc

    def query_all(self, sql: str, params: Sequence[Any] = ()) -> list[dict[str, Any]]:
        try:
            if self.dialect == "postgres":
                pg_sql = _translate_qmarks_to_pg(sql)
                with self._conn.cursor() as cur:
                    cur.execute(pg_sql, tuple(params))
                    rows = cur.fetchall()
                    if not rows:
                        return []
                    cols = [desc.name for desc in cur.description]
                    return [_normalize_row(dict(zip(cols, r))) for r in rows]  # type: ignore[misc]
            else:
                cur = self._conn.execute(sql, tuple(params))
                return [_normalize_row(dict(r)) for r in cur.fetchall()]  # type: ignore[misc]
        except Exception as exc:
            raise map_db_error(exc) from exc

    def execute(self, sql: str, params: Sequence[Any] = ()) -> int:
        try:
            if self.dialect == "postgres":
                pg_sql = _translate_qmarks_to_pg(sql)
                with self._conn.cursor() as cur:
                    cur.execute(pg_sql, tuple(params))
                    return int(cur.rowcount or 0)
            else:
                cur = self._conn.execute(sql, tuple(params))
                return int(cur.rowcount or 0)
        except Exception as exc:
            raise map_db_error(exc) from exc


class DatabaseClient:
    """Connection manager wrapping Supabase PostgreSQL (pooled) or SQLite test DBs.

    Security invariant for PostgreSQL pooling:
    - Connections carry ZERO user identity between checkouts.
    - Every transaction runs with `autocommit=False`, applies transaction-local
      `set_config('app.current_workspace_id', ..., true)` / `app.current_user_id`,
      and finishes with `COMMIT` or `ROLLBACK` before returning to the pool.
    """

    def __init__(self, settings: AppSettings, *, pool_size: int = 4, max_idle_seconds: float = 120.0) -> None:
        self.settings = settings
        self.dialect = "sqlite" if settings.sqlite_path else "postgres"
        self._pool: queue.LifoQueue[tuple[Any, float]] = queue.LifoQueue(maxsize=max(1, pool_size))
        self._max_idle_seconds = max_idle_seconds

    def _connect_fresh_pg(self) -> Any:
        if not self.settings.database_url:
            raise DomainError(
                503,
                "DATABASE_NOT_CONFIGURED",
                "DATABASE_URL is not configured in Streamlit secrets or environment.",
            )
        import psycopg

        clean_url = _strip_sslmode_query(self.settings.database_url)
        return psycopg.connect(
            clean_url,
            sslmode=self.settings.db_ssl_mode,
            connect_timeout=self.settings.connect_timeout_seconds,
            autocommit=False,
            application_name="smart-inventory-streamlit-admin",
            options=f"-c statement_timeout={self.settings.statement_timeout_ms}",
        )

    def _acquire_connection(self, *, read_only: bool = False) -> Any:
        if self.dialect == "sqlite":
            conn = sqlite3.connect(self.settings.sqlite_path, timeout=15.0)
            conn.row_factory = sqlite3.Row
            conn.execute("PRAGMA foreign_keys = ON;")
            if read_only:
                conn.execute("PRAGMA query_only = ON;")
            return conn

        now = time.monotonic()
        while True:
            try:
                conn, returned_at = self._pool.get_nowait()
            except queue.Empty:
                conn = self._connect_fresh_pg()
                break
            if conn.closed or (now - returned_at) > self._max_idle_seconds:
                try:
                    conn.close()
                except Exception:
                    pass
                continue
            break

        conn.read_only = read_only
        return conn

    def _release_connection(self, conn: Any, *, broken: bool = False) -> None:
        if self.dialect == "sqlite":
            try:
                conn.close()
            except Exception:
                pass
            return

        if broken or conn.closed:
            try:
                conn.close()
            except Exception:
                pass
            return

        try:
            conn.rollback()
            conn.read_only = False
            self._pool.put_nowait((conn, time.monotonic()))
        except Exception:
            try:
                conn.close()
            except Exception:
                pass

    @contextmanager
    def transaction(
        self,
        *,
        workspace_id: str | None = None,
        user_id: str | None = None,
        read_only: bool = False,
        force_app_role: bool | None = None,
    ) -> Iterator[DatabaseSession]:
        """Execute work inside a transaction with RLS tenant session variables applied."""
        conn = self._acquire_connection(read_only=read_only)
        broken = False
        try:
            db = DatabaseSession(conn, self.dialect)
            if self.dialect == "postgres":
                use_app_role = (
                    self.settings.db_use_app_role
                    if force_app_role is None
                    else force_app_role
                )
                if use_app_role:
                    db.execute("SET LOCAL ROLE smart_inventory_app")
                if workspace_id and user_id:
                    db.query_one(
                        "SELECT set_config('app.current_workspace_id', ?, true), set_config('app.current_user_id', ?, true)",
                        (str(workspace_id), str(user_id)),
                    )
                elif workspace_id:
                    db.query_one(
                        "SELECT set_config('app.current_workspace_id', ?, true)",
                        (str(workspace_id),),
                    )
                elif user_id:
                    db.query_one(
                        "SELECT set_config('app.current_user_id', ?, true)",
                        (str(user_id),),
                    )
            yield db
            if read_only:
                conn.rollback()
            else:
                conn.commit()
        except Exception as exc:
            if not isinstance(exc, DomainError):
                broken = True
            try:
                conn.rollback()
            except Exception:
                broken = True
            raise
        finally:
            self._release_connection(conn, broken=broken)

    def health_check(self) -> dict[str, Any]:
        """Run a read-only database connectivity & schema readiness check."""
        with self.transaction(read_only=True) as db:
            if self.dialect == "postgres":
                row = db.query_one(
                    "SELECT current_database() AS db_name, current_user AS db_user, version() AS server_version"
                )
                tbl = db.query_one(
                    "SELECT count(*) AS cnt FROM information_schema.tables WHERE table_schema = 'public'"
                )
                pol = db.query_one(
                    "SELECT count(*) AS cnt FROM pg_policies WHERE schemaname = 'public'"
                )
                return {
                    "ok": True,
                    "dialect": "postgres",
                    "database": (row or {}).get("db_name", "postgres"),
                    "db_user": (row or {}).get("db_user", ""),
                    "server_version": str((row or {}).get("server_version", "")).split(",")[0],
                    "table_count": int((tbl or {}).get("cnt", 0)),
                    "rls_policy_count": int((pol or {}).get("cnt", 0)),
                }
            row = db.query_one("SELECT sqlite_version() AS ver")
            tbl = db.query_one(
                "SELECT count(*) AS cnt FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'"
            )
            return {
                "ok": True,
                "dialect": "sqlite",
                "database": self.settings.sqlite_path,
                "db_user": "sqlite",
                "server_version": f"SQLite {(row or {}).get('ver', '')}",
                "table_count": int((tbl or {}).get("cnt", 0)),
                "rls_policy_count": 0,
            }


def create_isolated_supabase_auth_client(settings: AppSettings) -> Any | None:
    """Create a fresh, per-session Supabase Auth client (NEVER cached globally).

    Uses ONLY `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` / `SUPABASE_ANON_KEY`.
    """
    if not settings.has_supabase_auth_sdk:
        return None
    from supabase import create_client

    return create_client(settings.supabase_url, settings.supabase_publishable_key)
