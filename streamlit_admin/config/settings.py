"""Centralized runtime settings loader for Smart Inventory Streamlit Web Admin.

Resolution order (strictly server-side, never logging secret values):
1. Streamlit `st.secrets` (Streamlit Community Cloud & local `.streamlit/secrets.toml`)
2. Process environment variables (`os.environ`)
3. Local development fallback `backend/.env` (only when running locally and env/secrets unset)
"""

from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path
from typing import Mapping
from urllib.parse import urlparse


def _parse_dotenv_file(path: Path) -> dict[str, str]:
    """Parse a `.env` file safely, handling quoted values and inline `#` comments."""
    values: dict[str, str] = {}
    if not path.is_file():
        return values
    for raw_line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, val = line.split("=", 1)
        key = key.strip()
        val = val.strip()
        if not key:
            continue
        if len(val) >= 2 and val[0] in ("'", '"') and val[-1] == val[0]:
            val = val[1:-1]
        elif "#" in val:
            val = val.split("#", 1)[0].strip()
        values[key] = val
    return values


def _read_streamlit_secrets() -> dict[str, object]:
    """Return Streamlit secrets as a plain dict if available, else empty dict."""
    try:
        import streamlit as st

        secrets = getattr(st, "secrets", None)
        if secrets is None:
            return {}
        # Access safely without crashing when no secrets.toml exists
        return {k: secrets[k] for k in secrets.keys()}
    except Exception:
        return {}


def _clean_db_url(raw_url: str) -> str:
    val = (raw_url or "").strip()
    if len(val) >= 2 and val[0] in ("'", '"') and val[-1] == val[0]:
        val = val[1:-1].strip()
    if "#" in val and not val.startswith("sqlite"):
        # Strip accidental trailing inline comment outside URL fragments
        base, frag = val.split("#", 1)
        if " " in frag or "TLS" in frag or "Mode" in frag:
            val = base.strip()
    return val


def _parse_bool(value: object, default: bool = False) -> bool:
    if isinstance(value, bool):
        return value
    if value is None:
        return default
    return str(value).strip().lower() in ("1", "true", "yes", "on")


@dataclass(frozen=True)
class AppSettings:
    database_url: str
    db_ssl_mode: str = "require"
    db_use_app_role: bool = False
    statement_timeout_ms: int = 15_000
    connect_timeout_seconds: int = 10
    supabase_url: str = ""
    supabase_publishable_key: str = ""
    session_idle_timeout_minutes: int = 60
    app_env: str = "production"
    sqlite_path: str = ""

    @property
    def is_postgres(self) -> bool:
        return bool(self.database_url) and not bool(self.sqlite_path)

    @property
    def has_supabase_auth_sdk(self) -> bool:
        return bool(self.supabase_url and self.supabase_publishable_key)

    def safe_summary(self) -> dict[str, object]:
        """Return non-sensitive diagnostics safe to render in the UI or logs."""
        host = "(not configured)"
        port = None
        if self.sqlite_path:
            host = "sqlite-local"
        elif self.database_url:
            try:
                parsed = urlparse(self.database_url)
                host = parsed.hostname or "(invalid-url)"
                port = parsed.port
            except Exception:
                host = "(unparseable)"
        return {
            "app_env": self.app_env,
            "db_backend": "sqlite" if self.sqlite_path else "postgresql",
            "db_host": host,
            "db_port": port,
            "db_ssl_mode": self.db_ssl_mode,
            "db_use_app_role": self.db_use_app_role,
            "supabase_auth_sdk_enabled": self.has_supabase_auth_sdk,
            "session_idle_timeout_minutes": self.session_idle_timeout_minutes,
        }


def load_settings(
    overrides: Mapping[str, object] | None = None,
    allow_backend_dotenv_fallback: bool = True,
) -> AppSettings:
    """Load application settings from overrides -> st.secrets -> os.environ -> backend/.env."""
    merged: dict[str, object] = {}

    if allow_backend_dotenv_fallback:
        repo_root = Path(__file__).resolve().parents[2]
        dotenv_candidates = [
            repo_root / "streamlit_admin" / ".env",
            repo_root / "backend" / ".env",
        ]
        for candidate in reversed(dotenv_candidates):
            merged.update(_parse_dotenv_file(candidate))

    for k, v in os.environ.items():
        if v != "":
            merged[k] = v

    st_secrets = _read_streamlit_secrets()
    for k, v in st_secrets.items():
        if v is not None and v != "":
            merged[k] = v

    if overrides:
        for k, v in overrides.items():
            if v is not None:
                merged[k] = v

    raw_db_url = _clean_db_url(
        str(merged.get("DATABASE_URL") or merged.get("SUPABASE_DB_URL") or "")
    )
    sqlite_path = str(merged.get("STREAMLIT_SQLITE_PATH") or "").strip()

    is_local = "localhost" in raw_db_url or "127.0.0.1" in raw_db_url
    default_ssl = "disable" if is_local else "require"
    db_ssl_mode = str(merged.get("SUPABASE_DB_SSL") or default_ssl).strip().lower()
    if db_ssl_mode not in ("require", "verify-full", "verify-ca", "prefer", "disable"):
        db_ssl_mode = default_ssl

    supabase_url = str(merged.get("SUPABASE_URL") or "").strip()
    # Explicitly NEVER read SUPABASE_SERVICE_ROLE_KEY for client/auth SDK use.
    supabase_publishable_key = str(
        merged.get("SUPABASE_PUBLISHABLE_KEY")
        or merged.get("SUPABASE_ANON_KEY")
        or ""
    ).strip()

    try:
        idle_mins = max(5, int(merged.get("SESSION_IDLE_TIMEOUT_MINUTES") or 60))
    except (TypeError, ValueError):
        idle_mins = 60

    try:
        stmt_timeout = max(2000, int(merged.get("PG_STATEMENT_TIMEOUT_MS") or 15000))
    except (TypeError, ValueError):
        stmt_timeout = 15000

    return AppSettings(
        database_url=raw_db_url,
        db_ssl_mode=db_ssl_mode,
        db_use_app_role=_parse_bool(merged.get("DB_USE_APP_ROLE"), default=False),
        statement_timeout_ms=stmt_timeout,
        supabase_url=supabase_url,
        supabase_publishable_key=supabase_publishable_key,
        session_idle_timeout_minutes=idle_mins,
        app_env=str(merged.get("APP_ENV") or "production").strip(),
        sqlite_path=sqlite_path,
    )
