"""Per-browser-session state manager for Streamlit Web Admin.

CRITICAL SECURITY INVARIANT:
- Every authenticated user's session, workspace selection, and optional Supabase Auth SDK
  client MUST live exclusively inside `st.session_state` (isolated per Streamlit browser
  session). NEVER store authenticated state or a logged-in Supabase client in module
  globals or `@st.cache_resource`.
"""

from __future__ import annotations

import secrets
import time
from dataclasses import dataclass, field
from typing import Any, MutableMapping

SESSION_KEY = "_smart_inventory_admin_session"
SUPABASE_CLIENT_KEY = "_smart_inventory_supabase_auth_client"


@dataclass
class AdminSession:
    session_id: str
    user_id: str
    email: str
    display_name: str
    auth_provider: str  # "postgres_scrypt" | "supabase_gotrue"
    workspaces: list[dict[str, Any]] = field(default_factory=list)
    active_workspace_id: str = ""
    authenticated_at: float = field(default_factory=time.time)
    last_activity_at: float = field(default_factory=time.time)

    @property
    def active_workspace(self) -> dict[str, Any] | None:
        for ws in self.workspaces:
            if ws.get("workspace_id") == self.active_workspace_id:
                return ws
        return self.workspaces[0] if self.workspaces else None

    @property
    def active_role(self) -> str:
        ws = self.active_workspace
        return str(ws.get("role") or "") if ws else ""

    @property
    def active_custom_permissions_json(self) -> str | None:
        ws = self.active_workspace
        return ws.get("custom_permissions_json") if ws else None


def get_session(
    state: MutableMapping[str, Any],
    *,
    idle_timeout_minutes: int = 60,
) -> AdminSession | None:
    """Return active session from `state` if present and not idle-expired; else None."""
    sess = state.get(SESSION_KEY)
    if not isinstance(sess, AdminSession):
        return None
    now = time.time()
    if (now - sess.last_activity_at) > max(60, idle_timeout_minutes * 60):
        clear_session(state)
        return None
    sess.last_activity_at = now
    return sess


def set_session(
    state: MutableMapping[str, Any],
    *,
    user_id: str,
    email: str,
    display_name: str,
    workspaces: list[dict[str, Any]],
    auth_provider: str = "postgres_scrypt",
    active_workspace_id: str | None = None,
) -> AdminSession:
    """Store a freshly authenticated admin session inside the caller's session_state."""
    default_ws_id = active_workspace_id or (
        workspaces[0]["workspace_id"] if workspaces else ""
    )
    sess = AdminSession(
        session_id=f"sess_{secrets.token_hex(12)}",
        user_id=user_id,
        email=email,
        display_name=display_name,
        auth_provider=auth_provider,
        workspaces=list(workspaces),
        active_workspace_id=default_ws_id,
    )
    state[SESSION_KEY] = sess
    return sess


def switch_workspace(state: MutableMapping[str, Any], workspace_id: str) -> AdminSession | None:
    sess = state.get(SESSION_KEY)
    if not isinstance(sess, AdminSession):
        return None
    if any(w.get("workspace_id") == workspace_id for w in sess.workspaces):
        sess.active_workspace_id = workspace_id
        sess.last_activity_at = time.time()
    return sess


def refresh_session_workspaces(
    state: MutableMapping[str, Any],
    workspaces: list[dict[str, Any]],
) -> AdminSession | None:
    sess = state.get(SESSION_KEY)
    if not isinstance(sess, AdminSession):
        return None
    sess.workspaces = list(workspaces)
    if not any(w.get("workspace_id") == sess.active_workspace_id for w in workspaces):
        sess.active_workspace_id = workspaces[0]["workspace_id"] if workspaces else ""
    sess.last_activity_at = time.time()
    return sess


def clear_session(state: MutableMapping[str, Any]) -> None:
    """Clear all authentication & per-session Supabase auth state (logout)."""
    sb_client = state.pop(SUPABASE_CLIENT_KEY, None)
    if sb_client is not None:
        try:
            sb_client.auth.sign_out()
        except Exception:
            pass
    state.pop(SESSION_KEY, None)
    # Remove any cached form/confirmation flags bound to the previous user
    for key in list(state.keys()):
        if isinstance(key, str) and key.startswith("_confirm_"):
            state.pop(key, None)
