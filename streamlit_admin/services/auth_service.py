"""Admin authentication, workspace resolution, and authorization enforcement service.

Strict parity with Smart Inventory Architecture A admin realm (`backend/src/routes/authRoutes.js`):
- Rejects GUEST (`usr_guest_demo`) accounts outright.
- Rejects disabled (`is_active = 0`) accounts.
- Rejects normal `STAFF` / `USER` accounts with no admin-eligible workspace memberships.
- Verifies passwords against existing `public.users.password_hash` (`scrypt`) OR optional
  per-session Supabase GoTrue Auth when configured, then enforces authoritative PostgreSQL
  `workspace_memberships` RBAC on every request.
"""

from __future__ import annotations

from typing import Any, MutableMapping

from streamlit_admin.auth.rbac import (
    GLOBAL_LOGIN_RATE_LIMITER,
    GUEST_USER_ID,
    ActorContext,
    LoginRateLimiter,
    is_admin_portal_eligible,
)
from streamlit_admin.auth.session import (
    SUPABASE_CLIENT_KEY,
    clear_session,
    set_session,
)
from streamlit_admin.services.supabase_client import (
    DatabaseClient,
    DatabaseSession,
    create_isolated_supabase_auth_client,
)
from streamlit_admin.utils.crypto import generate_id, hash_password, utc_now_iso, verify_password
from streamlit_admin.utils.quantity_math import DomainError


class AuthService:
    def __init__(
        self,
        db: DatabaseClient,
        rate_limiter: LoginRateLimiter | None = None,
    ) -> None:
        self.db = db
        self.rate_limiter = rate_limiter or GLOBAL_LOGIN_RATE_LIMITER

    def _fetch_admin_workspaces(
        self, tx: DatabaseSession, user_id: str
    ) -> list[dict[str, Any]]:
        rows = tx.query_all(
            """
            SELECT wm.workspace_id,
                   w.name AS workspace_name,
                   w.description AS workspace_description,
                   w.status AS workspace_status,
                   w.version AS workspace_version,
                   wm.role,
                   wm.custom_role_id,
                   cr.name AS custom_role_name,
                   cr.permissions_json AS custom_permissions_json
            FROM workspace_memberships wm
            JOIN workspaces w ON w.id = wm.workspace_id
            LEFT JOIN custom_roles cr ON cr.id = wm.custom_role_id
            WHERE wm.user_id = ?
              AND wm.status = 'ACTIVE'
            ORDER BY CASE w.status WHEN 'ACTIVE' THEN 0 WHEN 'ARCHIVED' THEN 1 ELSE 2 END,
                     w.created_at ASC
            """,
            (user_id,),
        )
        return [
            r
            for r in rows
            if is_admin_portal_eligible(r.get("role", ""), r.get("custom_permissions_json"))
        ]

    def authenticate_admin(
        self,
        email: str,
        password: str,
        *,
        session_state: MutableMapping[str, Any] | None = None,
        use_supabase_auth_sdk: bool = False,
    ) -> dict[str, Any]:
        """Authenticate an administrator and return user + eligible workspaces.

        Raises DomainError(400/401/403/429) on validation, credential, role, or rate-limit failure.
        """
        norm_email = (email or "").strip().lower()
        if not norm_email or not password:
            raise DomainError(400, "MISSING_CREDENTIALS", "Email and password are required.")

        self.rate_limiter.check_allowed(norm_email)

        auth_provider = "postgres_scrypt"
        if use_supabase_auth_sdk and self.db.settings.has_supabase_auth_sdk:
            sb_client = create_isolated_supabase_auth_client(self.db.settings)
            try:
                auth_resp = sb_client.auth.sign_in_with_password(
                    {"email": norm_email, "password": password}
                )
                if not getattr(auth_resp, "user", None):
                    self.rate_limiter.record_failure(norm_email)
                    raise DomainError(401, "INVALID_CREDENTIALS", "Invalid email or password.")
                if session_state is not None:
                    session_state[SUPABASE_CLIENT_KEY] = sb_client
                auth_provider = "supabase_gotrue"
            except DomainError:
                raise
            except Exception as exc:
                self.rate_limiter.record_failure(norm_email)
                raise DomainError(
                    401, "INVALID_CREDENTIALS", "Invalid email or password."
                ) from exc

        with self.db.transaction(read_only=True) as tx:
            user = tx.query_one(
                """
                SELECT id, email, display_name, password_hash, is_active
                FROM users
                WHERE LOWER(email) = LOWER(?)
                """,
                (norm_email,),
            )

            if not user:
                self.rate_limiter.record_failure(norm_email)
                raise DomainError(401, "INVALID_CREDENTIALS", "Invalid email or password.")

            if user["id"] == GUEST_USER_ID:
                self.rate_limiter.record_failure(norm_email)
                raise DomainError(
                    403,
                    "GUEST_ADMIN_FORBIDDEN",
                    "Guest accounts are strictly prohibited from signing into the Web Admin portal.",
                )

            if int(user.get("is_active") or 0) != 1:
                self.rate_limiter.record_failure(norm_email)
                raise DomainError(
                    403,
                    "ACCOUNT_DISABLED",
                    "This user account is disabled.",
                )

            if auth_provider == "postgres_scrypt":
                if not verify_password(password, str(user.get("password_hash") or "")):
                    self.rate_limiter.record_failure(norm_email)
                    raise DomainError(401, "INVALID_CREDENTIALS", "Invalid email or password.")

            admin_workspaces = self._fetch_admin_workspaces(tx, user["id"])
            if not admin_workspaces:
                self.rate_limiter.record_failure(norm_email)
                raise DomainError(
                    403,
                    "ADMIN_ROLE_REQUIRED",
                    "Access denied: an active OWNER, ADMIN, or MANAGER workspace role is required for the Web Admin portal.",
                )

        self.rate_limiter.record_success(norm_email)

        result = {
            "user_id": user["id"],
            "email": user["email"],
            "display_name": user["display_name"],
            "auth_provider": auth_provider,
            "workspaces": admin_workspaces,
        }
        if session_state is not None:
            set_session(
                session_state,
                user_id=result["user_id"],
                email=result["email"],
                display_name=result["display_name"],
                workspaces=result["workspaces"],
                auth_provider=auth_provider,
            )
        return result

    def logout(self, session_state: MutableMapping[str, Any]) -> None:
        clear_session(session_state)

    def resolve_actor(
        self,
        tx: DatabaseSession,
        user_id: str,
        workspace_id: str,
        *,
        require_active_workspace: bool = False,
    ) -> ActorContext:
        """Authoritatively re-verify user + active admin workspace membership inside a DB tx."""
        if not user_id or user_id == GUEST_USER_ID:
            raise DomainError(403, "GUEST_ADMIN_FORBIDDEN", "Unauthorized actor.")

        row = tx.query_one(
            """
            SELECT u.id AS user_id,
                   u.email,
                   u.display_name,
                   u.is_active,
                   w.id AS workspace_id,
                   w.name AS workspace_name,
                   w.status AS workspace_status,
                   wm.role,
                   wm.custom_role_id,
                   cr.permissions_json AS custom_permissions_json
            FROM users u
            JOIN workspace_memberships wm
              ON wm.user_id = u.id AND wm.workspace_id = ? AND wm.status = 'ACTIVE'
            JOIN workspaces w
              ON w.id = wm.workspace_id
            LEFT JOIN custom_roles cr
              ON cr.id = wm.custom_role_id
            WHERE u.id = ?
            """,
            (workspace_id, user_id),
        )
        if not row or int(row.get("is_active") or 0) != 1:
            raise DomainError(
                403,
                "WORKSPACE_ACCESS_DENIED",
                "Active workspace membership could not be verified for this user.",
            )

        if not is_admin_portal_eligible(row["role"], row.get("custom_permissions_json")):
            raise DomainError(
                403,
                "ADMIN_ROLE_REQUIRED",
                "Active admin role (OWNER, ADMIN, or MANAGER) is required.",
            )

        if require_active_workspace and row["workspace_status"] != "ACTIVE":
            raise DomainError(
                409,
                "WORKSPACE_NOT_ACTIVE",
                f"Workspace is currently {row['workspace_status']}; write operations are disabled.",
            )

        return ActorContext(
            user_id=row["user_id"],
            email=row["email"],
            display_name=row["display_name"],
            workspace_id=row["workspace_id"],
            workspace_name=row["workspace_name"],
            workspace_status=row["workspace_status"],
            role=row["role"],
            custom_role_id=row.get("custom_role_id"),
            custom_permissions_json=row.get("custom_permissions_json"),
        )

    def list_user_admin_workspaces(self, user_id: str) -> list[dict[str, Any]]:
        with self.db.transaction(read_only=True) as tx:
            return self._fetch_admin_workspaces(tx, user_id)

    def change_password(
        self,
        user_id: str,
        current_password: str,
        new_password: str,
    ) -> None:
        if len(new_password or "") < 8:
            raise DomainError(
                400, "WEAK_PASSWORD", "New password must be at least 8 characters long."
            )
        with self.db.transaction() as tx:
            user = tx.query_one(
                "SELECT id, password_hash, is_active FROM users WHERE id = ?",
                (user_id,),
            )
            if not user or int(user.get("is_active") or 0) != 1:
                raise DomainError(403, "ACCOUNT_DISABLED", "Account is not active.")
            if not verify_password(current_password, str(user.get("password_hash") or "")):
                raise DomainError(401, "INVALID_CREDENTIALS", "Current password is incorrect.")
            new_hash = hash_password(new_password)
            now = utc_now_iso()
            tx.execute(
                "UPDATE users SET password_hash = ?, updated_at = ? WHERE id = ?",
                (new_hash, now, user_id),
            )
            # Revoke existing refresh tokens for safety
            tx.execute(
                "UPDATE refresh_tokens SET revoked_at = ? WHERE user_id = ? AND revoked_at IS NULL",
                (now, user_id),
            )

    def write_audit_log(
        self,
        tx: DatabaseSession,
        actor: ActorContext,
        *,
        action: str,
        entity_type: str,
        entity_id: str,
        summary: str,
        metadata: dict[str, Any] | None = None,
    ) -> str:
        import json

        audit_id = generate_id("aud")
        tx.execute(
            """
            INSERT INTO audit_logs
              (id, workspace_id, actor_user_id, actor_role, action, entity_type, entity_id, summary, metadata_json, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                audit_id,
                actor.workspace_id,
                actor.user_id,
                actor.role,
                action,
                entity_type,
                entity_id,
                summary,
                json.dumps(metadata or {}, separators=(",", ":")),
                utc_now_iso(),
            ),
        )
        return audit_id
