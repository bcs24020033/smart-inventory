"""Workspace governance, membership RBAC, custom roles, audit log, and notification service.

Enforces:
- RBAC-01: OWNER-only workspace lifecycle status transitions & custom role creation
- OPEN-WS-08: Sole active OWNER protection against demotion or revocation
- D02: Append-only audit log viewing & filtering
- D03: Workspace notifications with per-user read receipts
"""

from __future__ import annotations

import json
from typing import Any

from streamlit_admin.auth.rbac import (
    GUEST_USER_ID,
    require_permission,
    validate_custom_permission_list,
)
from streamlit_admin.services.auth_service import AuthService
from streamlit_admin.services.supabase_client import DatabaseClient
from streamlit_admin.utils.crypto import (
    MAX_PASSWORD_LENGTH,
    MIN_PASSWORD_LENGTH,
    generate_id,
    hash_password,
    utc_now_iso,
)
from streamlit_admin.utils.quantity_math import DomainError


class AdminService:
    def __init__(self, db: DatabaseClient, auth: AuthService) -> None:
        self.db = db
        self.auth = auth

    # ── Admin Overview (audit:read) ──────────────────────────────────────────
    def get_admin_overview(self, user_id: str, workspace_id: str) -> dict[str, Any]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id)
            require_permission(
                actor.role,
                "audit:read",
                actor.custom_permissions_json,
                action_label="view admin governance overview",
            )
            member_counts = tx.query_all(
                """
                SELECT role, COUNT(*) AS cnt
                FROM workspace_memberships
                WHERE workspace_id = ? AND status = 'ACTIVE'
                GROUP BY role
                """,
                (workspace_id,),
            )
            pending_disposals = tx.query_one(
                """
                SELECT COUNT(*) AS cnt FROM stock_transactions
                WHERE workspace_id = ? AND transaction_type = 'DISPOSAL' AND status = 'PENDING_APPROVAL'
                """,
                (workspace_id,),
            )
            pending_variances = tx.query_one(
                """
                SELECT COUNT(*) AS cnt FROM stock_transfers
                WHERE workspace_id = ? AND status = 'VARIANCE_PENDING_APPROVAL'
                """,
                (workspace_id,),
            )
            total_audit = tx.query_one(
                "SELECT COUNT(*) AS cnt FROM audit_logs WHERE workspace_id = ?",
                (workspace_id,),
            )
            recent_audits = tx.query_all(
                """
                SELECT a.id, a.action, a.entity_type, a.entity_id, a.summary,
                       a.actor_role, u.display_name AS actor_name, a.created_at
                FROM audit_logs a
                JOIN users u ON u.id = a.actor_user_id
                WHERE a.workspace_id = ?
                ORDER BY a.created_at DESC
                LIMIT 10
                """,
                (workspace_id,),
            )
            return {
                "workspace_id": actor.workspace_id,
                "workspace_name": actor.workspace_name,
                "workspace_status": actor.workspace_status,
                "actor_role": actor.role,
                "member_counts_by_role": {r["role"]: int(r["cnt"]) for r in member_counts},
                "pending_disposals": int((pending_disposals or {}).get("cnt") or 0),
                "pending_transfer_variances": int((pending_variances or {}).get("cnt") or 0),
                "total_audit_logs": int((total_audit or {}).get("cnt") or 0),
                "recent_audit_logs": recent_audits,
            }

    # ── Workspaces (D08, RBAC-01) ────────────────────────────────────────────
    def create_workspace(
        self,
        user_id: str,
        *,
        name: str,
        description: str = "",
    ) -> dict[str, Any]:
        clean_name = (name or "").strip()
        if not clean_name:
            raise DomainError(400, "VALIDATION_ERROR", "Workspace name is required.")
        if user_id == GUEST_USER_ID:
            raise DomainError(403, "GUEST_ADMIN_FORBIDDEN", "Guests cannot create workspaces.")

        # Initial workspace + OWNER membership bootstrap creates the very first
        # workspace_memberships row before app_is_active_workspace_member(ws_id)
        # can evaluate true (RLS-DEF-001).
        with self.db.transaction(user_id=user_id, force_app_role=False) as tx:
            user = tx.query_one(
                "SELECT id, is_active FROM users WHERE id = ?",
                (user_id,),
            )
            if not user or int(user.get("is_active") or 0) != 1:
                raise DomainError(403, "ACCOUNT_DISABLED", "Active user required.")

            ws_id = generate_id("ws")
            mem_id = generate_id("mem")
            now = utc_now_iso()
            tx.execute(
                """
                INSERT INTO workspaces (id, name, description, status, version, created_by_user_id, created_at, updated_at)
                VALUES (?, ?, ?, 'ACTIVE', 1, ?, ?, ?)
                """,
                (ws_id, clean_name, (description or "").strip(), user_id, now, now),
            )
            tx.execute(
                """
                INSERT INTO workspace_memberships
                  (id, workspace_id, user_id, role, custom_role_id, status, invited_by_user_id, created_at, updated_at)
                VALUES (?, ?, ?, 'OWNER', NULL, 'ACTIVE', ?, ?, ?)
                """,
                (mem_id, ws_id, user_id, user_id, now, now),
            )
            tx.execute(
                """
                INSERT INTO audit_logs
                  (id, workspace_id, actor_user_id, actor_role, action, entity_type, entity_id, summary, metadata_json, created_at)
                VALUES (?, ?, ?, 'OWNER', 'WORKSPACE_CREATED', 'WORKSPACE', ?, ?, '{}', ?)
                """,
                (generate_id("aud"), ws_id, user_id, ws_id, f"Created workspace '{clean_name}'", now),
            )
            return tx.query_one("SELECT * FROM workspaces WHERE id = ?", (ws_id,)) or {}

    def update_workspace_status(
        self,
        user_id: str,
        workspace_id: str,
        *,
        status: str,
    ) -> dict[str, Any]:
        """RBAC-01: OWNER-only workspace lifecycle state transition (ACTIVE | ARCHIVED | DELETED)."""
        target = (status or "").strip().upper()
        if target not in ("ACTIVE", "ARCHIVED", "DELETED"):
            raise DomainError(
                400, "INVALID_STATUS", "Workspace status must be ACTIVE, ARCHIVED, or DELETED."
            )

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=False)
            require_permission(
                actor.role,
                "workspace:status",
                actor.custom_permissions_json,
                action_label="change workspace lifecycle status (OWNER only)",
            )
            if actor.role != "OWNER":
                raise DomainError(
                    403, "OWNER_ONLY", "Only a workspace OWNER can change workspace status (RBAC-01)."
                )
            now = utc_now_iso()
            tx.execute(
                "UPDATE workspaces SET status = ?, version = version + 1, updated_at = ? WHERE id = ?",
                (target, now, workspace_id),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="WORKSPACE_STATUS_CHANGED",
                entity_type="WORKSPACE",
                entity_id=workspace_id,
                summary=f"Changed workspace status from {actor.workspace_status} to {target}",
            )
            return tx.query_one("SELECT * FROM workspaces WHERE id = ?", (workspace_id,)) or {}

    # ── Members & Users (OPEN-WS-08) ─────────────────────────────────────────
    def list_members(self, user_id: str, workspace_id: str) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id)
            require_permission(actor.role, "workspace:read", actor.custom_permissions_json)
            return tx.query_all(
                """
                SELECT wm.id AS membership_id, wm.workspace_id, wm.user_id,
                       u.email, u.display_name, u.is_active,
                       wm.role, wm.custom_role_id, cr.name AS custom_role_name,
                       wm.status, wm.created_at, wm.updated_at
                FROM workspace_memberships wm
                JOIN users u ON u.id = wm.user_id
                LEFT JOIN custom_roles cr ON cr.id = wm.custom_role_id
                WHERE wm.workspace_id = ?
                ORDER BY wm.status ASC,
                         CASE wm.role WHEN 'OWNER' THEN 0 WHEN 'ADMIN' THEN 1 WHEN 'MANAGER' THEN 2 ELSE 3 END,
                         u.display_name ASC
                """,
                (workspace_id,),
            )

    def invite_or_add_member(
        self,
        user_id: str,
        workspace_id: str,
        *,
        email: str,
        role: str,
        display_name: str = "",
        initial_password: str | None = None,
        custom_role_id: str | None = None,
    ) -> dict[str, Any]:
        norm_email = (email or "").strip().lower()
        clean_role = (role or "").strip().upper()
        if not norm_email or "@" not in norm_email:
            raise DomainError(400, "INVALID_EMAIL", "A valid email address is required.")
        if clean_role not in ("OWNER", "ADMIN", "MANAGER", "STAFF"):
            raise DomainError(400, "INVALID_ROLE", "Role must be OWNER, ADMIN, MANAGER, or STAFF.")

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "member:manage", actor.custom_permissions_json)
            if clean_role == "OWNER" and actor.role != "OWNER":
                raise DomainError(
                    403, "OWNER_ONLY", "Only an existing workspace OWNER can assign the OWNER role."
                )

            if custom_role_id:
                cr = tx.query_one(
                    "SELECT id FROM custom_roles WHERE id = ? AND workspace_id = ?",
                    (custom_role_id, workspace_id),
                )
                if not cr:
                    raise DomainError(404, "NOT_FOUND", "Custom role not found in this workspace.")

            target_user = tx.query_one(
                "SELECT id, email, display_name FROM users WHERE LOWER(email) = LOWER(?)",
                (norm_email,),
            )
            now = utc_now_iso()
            if not target_user:
                if not initial_password or len(initial_password) < MIN_PASSWORD_LENGTH:
                    raise DomainError(
                        400,
                        "PASSWORD_REQUIRED",
                        f"User does not exist yet; provide an initial password (min {MIN_PASSWORD_LENGTH} characters) to create the account.",
                    )
                if len(initial_password) > MAX_PASSWORD_LENGTH:
                    raise DomainError(
                        400,
                        "PASSWORD_TOO_LONG",
                        f"Initial password must be at most {MAX_PASSWORD_LENGTH} characters long.",
                    )
                new_uid = generate_id("usr")
                tx.execute(
                    """
                    INSERT INTO users (id, email, display_name, password_hash, is_active, created_at, updated_at)
                    VALUES (?, ?, ?, ?, 1, ?, ?)
                    """,
                    (
                        new_uid,
                        norm_email,
                        (display_name or norm_email.split("@")[0]).strip(),
                        hash_password(initial_password),
                        now,
                        now,
                    ),
                )
                target_user = {"id": new_uid, "email": norm_email}

            existing_active = tx.query_one(
                """
                SELECT id FROM workspace_memberships
                WHERE workspace_id = ? AND user_id = ? AND status = 'ACTIVE'
                """,
                (workspace_id, target_user["id"]),
            )
            if existing_active:
                raise DomainError(409, "ALREADY_MEMBER", "User is already an active workspace member.")

            mem_id = generate_id("mem")
            tx.execute(
                """
                INSERT INTO workspace_memberships
                  (id, workspace_id, user_id, role, custom_role_id, status, invited_by_user_id, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, 'ACTIVE', ?, ?, ?)
                """,
                (
                    mem_id,
                    workspace_id,
                    target_user["id"],
                    clean_role,
                    custom_role_id or None,
                    actor.user_id,
                    now,
                    now,
                ),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="MEMBER_INVITED",
                entity_type="WORKSPACE_MEMBERSHIP",
                entity_id=mem_id,
                summary=f"Added {norm_email} with role {clean_role}",
            )
            return tx.query_one("SELECT * FROM workspace_memberships WHERE id = ?", (mem_id,)) or {}

    def update_member(
        self,
        user_id: str,
        workspace_id: str,
        membership_id: str,
        *,
        role: str | None = None,
        status: str | None = None,
        custom_role_id: str | None = None,
    ) -> dict[str, Any]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(actor.role, "member:manage", actor.custom_permissions_json)
            target = tx.query_one(
                "SELECT * FROM workspace_memberships WHERE id = ? AND workspace_id = ?",
                (membership_id, workspace_id),
            )
            if not target:
                raise DomainError(404, "NOT_FOUND", "Workspace membership not found.")

            new_role = (role or target["role"]).strip().upper()
            new_status = (status or target["status"]).strip().upper()
            if new_role not in ("OWNER", "ADMIN", "MANAGER", "STAFF"):
                raise DomainError(400, "INVALID_ROLE", "Invalid role.")
            if new_status not in ("ACTIVE", "REVOKED"):
                raise DomainError(400, "INVALID_STATUS", "Status must be ACTIVE or REVOKED.")

            if (target["role"] == "OWNER" or new_role == "OWNER") and actor.role != "OWNER":
                raise DomainError(
                    403, "OWNER_ONLY", "Only an existing workspace OWNER can modify OWNER memberships."
                )

            # OPEN-WS-08: Sole active OWNER protection
            if target["role"] == "OWNER" and target["status"] == "ACTIVE":
                if new_role != "OWNER" or new_status != "ACTIVE":
                    owner_cnt = tx.query_one(
                        """
                        SELECT COUNT(*) AS cnt FROM workspace_memberships
                        WHERE workspace_id = ? AND role = 'OWNER' AND status = 'ACTIVE'
                        """,
                        (workspace_id,),
                    )
                    if int((owner_cnt or {}).get("cnt") or 0) <= 1:
                        raise DomainError(
                            409,
                            "SOLE_OWNER_PROTECTED",
                            "Cannot demote or revoke the sole active OWNER of a workspace (OPEN-WS-08).",
                        )

            resolved_custom_role_id = (
                (custom_role_id or None)
                if custom_role_id is not None
                else target["custom_role_id"]
            )
            if resolved_custom_role_id:
                cr = tx.query_one(
                    "SELECT id FROM custom_roles WHERE id = ? AND workspace_id = ?",
                    (resolved_custom_role_id, workspace_id),
                )
                if not cr:
                    raise DomainError(
                        404, "NOT_FOUND", "Custom role not found in this workspace."
                    )

            now = utc_now_iso()
            tx.execute(
                """
                UPDATE workspace_memberships
                SET role = ?, status = ?, custom_role_id = ?, updated_at = ?
                WHERE id = ? AND workspace_id = ?
                """,
                (
                    new_role,
                    new_status,
                    resolved_custom_role_id,
                    now,
                    membership_id,
                    workspace_id,
                ),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="MEMBER_UPDATED",
                entity_type="WORKSPACE_MEMBERSHIP",
                entity_id=membership_id,
                summary=f"Updated membership {membership_id}: role={new_role}, status={new_status}",
            )
            return tx.query_one("SELECT * FROM workspace_memberships WHERE id = ?", (membership_id,)) or {}

    # ── Custom Roles (OWNER-only RBAC-01 / OPEN-WS-07) ───────────────────────
    def list_custom_roles(self, user_id: str, workspace_id: str) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id)
            require_permission(actor.role, "workspace:read", actor.custom_permissions_json)
            return tx.query_all(
                """
                SELECT id, workspace_id, name, description, permissions_json, created_at
                FROM custom_roles
                WHERE workspace_id = ?
                ORDER BY name ASC
                """,
                (workspace_id,),
            )

    def create_custom_role(
        self,
        user_id: str,
        workspace_id: str,
        *,
        name: str,
        permissions: list[str],
        description: str = "",
    ) -> dict[str, Any]:
        clean_name = (name or "").strip()
        if not clean_name:
            raise DomainError(400, "VALIDATION_ERROR", "Custom role name is required.")
        valid_perms = validate_custom_permission_list(permissions)

        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id, require_active_workspace=True)
            require_permission(
                actor.role,
                "role:manage",
                actor.custom_permissions_json,
                action_label="create custom roles (OWNER only)",
            )
            role_id = generate_id("role")
            now = utc_now_iso()
            tx.execute(
                """
                INSERT INTO custom_roles (id, workspace_id, name, description, permissions_json, created_at)
                VALUES (?, ?, ?, ?, ?, ?)
                """,
                (role_id, workspace_id, clean_name, (description or "").strip(), json.dumps(valid_perms), now),
            )
            self.auth.write_audit_log(
                tx,
                actor,
                action="CUSTOM_ROLE_CREATED",
                entity_type="CUSTOM_ROLE",
                entity_id=role_id,
                summary=f"Created custom role '{clean_name}' ({len(valid_perms)} permissions)",
            )
            return tx.query_one("SELECT * FROM custom_roles WHERE id = ?", (role_id,)) or {}

    # ── Audit Logs (D02) ─────────────────────────────────────────────────────
    def list_audit_logs(
        self,
        user_id: str,
        workspace_id: str,
        *,
        search: str = "",
        action: str | None = None,
        entity_type: str | None = None,
        limit: int = 250,
    ) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id)
            require_permission(actor.role, "audit:read", actor.custom_permissions_json)
            clauses = ["a.workspace_id = ?"]
            params: list[Any] = [workspace_id]
            if action and action != "ALL":
                clauses.append("a.action = ?")
                params.append(action)
            if entity_type and entity_type != "ALL":
                clauses.append("a.entity_type = ?")
                params.append(entity_type)
            if search and search.strip():
                like = f"%{search.strip().lower()}%"
                clauses.append(
                    "(LOWER(a.action) LIKE ? OR LOWER(a.summary) LIKE ? OR LOWER(a.entity_id) LIKE ? OR LOWER(u.email) LIKE ?)"
                )
                params.extend([like, like, like, like])
            params.append(max(1, min(1000, int(limit))))

            return tx.query_all(
                f"""
                SELECT a.id, a.workspace_id, a.actor_user_id, u.email AS actor_email,
                       u.display_name AS actor_name, a.actor_role, a.action,
                       a.entity_type, a.entity_id, a.summary, a.metadata_json, a.created_at
                FROM audit_logs a
                JOIN users u ON u.id = a.actor_user_id
                WHERE {' AND '.join(clauses)}
                ORDER BY a.created_at DESC
                LIMIT ?
                """,
                params,
            )

    # ── Notifications (D03) ──────────────────────────────────────────────────
    def list_notifications(
        self, user_id: str, workspace_id: str, *, limit: int = 50
    ) -> list[dict[str, Any]]:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id, read_only=True) as tx:
            actor = self.auth.resolve_actor(tx, user_id, workspace_id)
            require_permission(actor.role, "notification:read", actor.custom_permissions_json)
            return tx.query_all(
                """
                SELECT n.id, n.workspace_id, n.type, n.severity, n.title, n.body,
                       n.entity_type, n.entity_id, n.created_at,
                       CASE WHEN nr.read_at IS NOT NULL THEN 1 ELSE 0 END AS is_read,
                       nr.read_at
                FROM notifications n
                LEFT JOIN notification_reads nr
                  ON nr.notification_id = n.id AND nr.user_id = ?
                WHERE n.workspace_id = ?
                ORDER BY n.created_at DESC
                LIMIT ?
                """,
                (user_id, workspace_id, max(1, min(200, int(limit)))),
            )

    def mark_notification_read(
        self, user_id: str, workspace_id: str, notification_id: str
    ) -> None:
        with self.db.transaction(workspace_id=workspace_id, user_id=user_id) as tx:
            self.auth.resolve_actor(tx, user_id, workspace_id)
            exists = tx.query_one(
                "SELECT id FROM notifications WHERE id = ? AND workspace_id = ?",
                (notification_id, workspace_id),
            )
            if not exists:
                raise DomainError(404, "NOT_FOUND", "Notification not found.")
            existing_read = tx.query_one(
                "SELECT read_at FROM notification_reads WHERE notification_id = ? AND user_id = ?",
                (notification_id, user_id),
            )
            if not existing_read:
                tx.execute(
                    "INSERT INTO notification_reads (notification_id, user_id, read_at) VALUES (?, ?, ?)",
                    (notification_id, user_id, utc_now_iso()),
                )
