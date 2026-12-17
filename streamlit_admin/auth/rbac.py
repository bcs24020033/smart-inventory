"""Authoritative RBAC permission matrix & login rate limiting.

Direct Python port of `backend/src/security/rbac.js` (D04, RBAC-01..03, OPEN-WS-07).
"""

from __future__ import annotations

import json
import threading
import time
from collections import deque
from dataclasses import dataclass
from typing import Iterable

from streamlit_admin.utils.quantity_math import DomainError

GUEST_USER_ID = "usr_guest_demo"
ADMIN_ELIGIBLE_ROLES = frozenset({"OWNER", "ADMIN", "MANAGER"})
ADMIN_ELIGIBLE_CUSTOM_PERMS = frozenset({"audit:read", "member:manage", "workspace:manage"})

VALID_CUSTOM_PERMISSIONS: frozenset[str] = frozenset(
    {
        "workspace:read",
        "member:manage",
        "catalog:write",
        "inventory:read",
        "inventory:write",
        "disposal:request",
        "disposal:approve",
        "reversal:post",
        "batch:quarantine",
        "transfer:create",
        "transfer:ship",
        "transfer:receive",
        "transfer:variance_approve",
        "report:read",
        "audit:read",
        "notification:read",
        "sync:execute",
    }
)

BUILT_IN_PERMISSIONS: dict[str, frozenset[str]] = {
    "OWNER": frozenset(
        {
            "*",
            "workspace:read",
            "workspace:manage",
            "workspace:status",
            "role:manage",
            "member:manage",
            "catalog:write",
            "inventory:read",
            "inventory:write",
            "disposal:request",
            "disposal:approve",
            "reversal:post",
            "batch:quarantine",
            "transfer:create",
            "transfer:ship",
            "transfer:receive",
            "transfer:variance_approve",
            "report:read",
            "audit:read",
            "notification:read",
            "sync:execute",
        }
    ),
    "ADMIN": frozenset(
        {
            "workspace:read",
            "workspace:manage",
            "member:manage",
            "catalog:write",
            "inventory:read",
            "inventory:write",
            "disposal:request",
            "disposal:approve",
            "reversal:post",
            "batch:quarantine",
            "transfer:create",
            "transfer:ship",
            "transfer:receive",
            "transfer:variance_approve",
            "report:read",
            "audit:read",
            "notification:read",
            "sync:execute",
        }
    ),
    "MANAGER": frozenset(
        {
            "workspace:read",
            "catalog:write",
            "inventory:read",
            "inventory:write",
            "disposal:request",
            "disposal:approve",
            "reversal:post",
            "batch:quarantine",
            "transfer:create",
            "transfer:ship",
            "transfer:receive",
            "transfer:variance_approve",
            "report:read",
            "notification:read",
            "sync:execute",
        }
    ),
    "STAFF": frozenset(
        {
            "workspace:read",
            "inventory:read",
            "inventory:write",
            "disposal:request",
            "transfer:create",
            "transfer:ship",
            "transfer:receive",
            "report:read",
            "notification:read",
            "sync:execute",
        }
    ),
}


def parse_custom_permissions(permissions_json: str | None) -> frozenset[str]:
    if not permissions_json:
        return frozenset()
    try:
        parsed = json.loads(permissions_json)
        if isinstance(parsed, list):
            return frozenset(str(p) for p in parsed if str(p) in VALID_CUSTOM_PERMISSIONS)
    except (TypeError, ValueError):
        pass
    return frozenset()


def effective_permissions(role: str, custom_permissions_json: str | None = None) -> frozenset[str]:
    base = BUILT_IN_PERMISSIONS.get((role or "").upper(), frozenset())
    custom = parse_custom_permissions(custom_permissions_json)
    return base | custom


def role_has_permission(
    role: str,
    permission: str,
    custom_permissions_json: str | None = None,
) -> bool:
    perms = effective_permissions(role, custom_permissions_json)
    if "*" in perms:
        return True
    return permission in perms


def is_admin_portal_eligible(
    role: str,
    custom_permissions_json: str | None = None,
) -> bool:
    """Return True if a workspace membership grants Web Admin access."""
    if (role or "").upper() in ADMIN_ELIGIBLE_ROLES:
        return True
    custom = parse_custom_permissions(custom_permissions_json)
    return bool(custom & ADMIN_ELIGIBLE_CUSTOM_PERMS)


def require_permission(
    role: str,
    permission: str,
    custom_permissions_json: str | None = None,
    *,
    action_label: str | None = None,
) -> None:
    if not role_has_permission(role, permission, custom_permissions_json):
        detail = f" ({action_label})" if action_label else ""
        raise DomainError(
            403,
            "FORBIDDEN",
            f"Role '{role}' lacks required permission '{permission}'{detail}.",
        )


def validate_custom_permission_list(permissions: Iterable[str]) -> list[str]:
    cleaned = sorted({str(p).strip() for p in permissions if str(p).strip()})
    if not cleaned:
        raise DomainError(
            400, "INVALID_PERMISSIONS", "A custom role must grant at least one permission."
        )
    invalid = [p for p in cleaned if p not in VALID_CUSTOM_PERMISSIONS]
    if invalid:
        raise DomainError(
            400,
            "INVALID_PERMISSIONS",
            f"Disallowed or unknown custom permissions: {', '.join(invalid)}",
        )
    return cleaned


@dataclass(frozen=True)
class ActorContext:
    user_id: str
    email: str
    display_name: str
    workspace_id: str
    workspace_name: str
    workspace_status: str
    role: str
    custom_role_id: str | None = None
    custom_permissions_json: str | None = None

    def can(self, permission: str) -> bool:
        return role_has_permission(self.role, permission, self.custom_permissions_json)


class LoginRateLimiter:
    """Thread-safe bounded sliding-window rate limiter for admin sign-in attempts."""

    def __init__(
        self,
        max_attempts: int = 8,
        window_seconds: int = 300,
        max_tracked_keys: int = 5000,
    ) -> None:
        self.max_attempts = max_attempts
        self.window_seconds = window_seconds
        self.max_tracked_keys = max(1, int(max_tracked_keys))
        self._lock = threading.Lock()
        self._attempts: dict[str, deque[float]] = {}

    def _prune_key(self, key: str, now: float) -> deque[float] | None:
        bucket = self._attempts.get(key)
        if bucket is None:
            return None
        cutoff = now - self.window_seconds
        while bucket and bucket[0] < cutoff:
            bucket.popleft()
        if not bucket:
            self._attempts.pop(key, None)
            return None
        return bucket

    def _evict_if_needed(self, now: float) -> None:
        if len(self._attempts) < self.max_tracked_keys:
            return
        cutoff = now - self.window_seconds
        expired_keys = [
            k for k, b in self._attempts.items() if not b or b[-1] < cutoff
        ]
        for k in expired_keys:
            self._attempts.pop(k, None)
        while len(self._attempts) >= self.max_tracked_keys:
            oldest_key = min(
                self._attempts.items(),
                key=lambda kv: kv[1][-1] if kv[1] else 0.0,
            )[0]
            self._attempts.pop(oldest_key, None)

    def check_allowed(self, key: str) -> None:
        norm = (key or "").strip().lower()
        now = time.monotonic()
        with self._lock:
            bucket = self._prune_key(norm, now)
            if bucket is not None and len(bucket) >= self.max_attempts:
                retry_after = max(1, int(self.window_seconds - (now - bucket[0])))
                raise DomainError(
                    429,
                    "RATE_LIMITED",
                    f"Too many failed sign-in attempts. Try again in {retry_after} second(s).",
                    {"retry_after_seconds": retry_after},
                )

    def record_failure(self, key: str) -> None:
        norm = (key or "").strip().lower()
        now = time.monotonic()
        with self._lock:
            bucket = self._prune_key(norm, now)
            if bucket is None:
                self._evict_if_needed(now)
                bucket = deque()
                self._attempts[norm] = bucket
            bucket.append(now)

    def record_success(self, key: str) -> None:
        norm = (key or "").strip().lower()
        with self._lock:
            self._attempts.pop(norm, None)

    @property
    def tracked_key_count(self) -> int:
        with self._lock:
            return len(self._attempts)


GLOBAL_LOGIN_RATE_LIMITER = LoginRateLimiter(max_attempts=8, window_seconds=300)
