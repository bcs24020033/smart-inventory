import { DomainError } from '../domain/quantityMath.js';
import { CONFIRMED_POLICY, PROVISIONAL_TIER2_POLICY } from '../config/policy.js';
import { generateId, generateOpaqueToken, hashPassword } from '../security/crypto.js';
import {
  authenticateRequest,
  assertNotGuest,
  resolveWorkspaceContext,
  recordAudit,
  VALID_CUSTOM_PERMISSIONS,
} from '../security/rbac.js';
import { cloneRow, cloneRows, withTransaction } from '../db/connection.js';

export function registerUserWorkspaceRoutes(app, { db, env }) {
  app.get('/api/v1/workspaces', async (request, reply) => {
    const user = authenticateRequest(request, db, env);
    const rows = cloneRows(
      db
        .prepare(`
          SELECT w.*, m.role, m.custom_role_id, m.status AS membership_status
          FROM workspace_memberships m
          JOIN workspaces w ON w.id = m.workspace_id
          WHERE m.user_id = ? AND m.status = 'ACTIVE' AND w.status != 'DELETED'
          ORDER BY w.created_at ASC
        `)
        .all(user.id),
    );
    return reply.send({ workspaces: rows });
  });

  app.post('/api/v1/workspaces', async (request, reply) => {
    const user = authenticateRequest(request, db, env);
    assertNotGuest(user);
    const name = String(request.body?.name || '').trim();
    const description = String(request.body?.description || '').trim();
    if (!name) {
      throw new DomainError(400, 'INVALID_INPUT', 'Workspace name is required.');
    }
    const now = new Date().toISOString();
    const wsId = generateId('ws');
    const memId = generateId('mem');

    withTransaction(db, () => {
      db.prepare(`
        INSERT INTO workspaces (id, name, description, status, version, created_by_user_id, created_at, updated_at)
        VALUES (?, ?, ?, 'ACTIVE', 1, ?, ?, ?)
      `).run(wsId, name, description, user.id, now, now);

      db.prepare(`
        INSERT INTO workspace_memberships (id, workspace_id, user_id, role, custom_role_id, status, invited_by_user_id, created_at, updated_at)
        VALUES (?, ?, ?, 'OWNER', NULL, 'ACTIVE', ?, ?, ?)
      `).run(memId, wsId, user.id, user.id, now, now);

      recordAudit(db, {
        workspaceId: wsId,
        actorUserId: user.id,
        actorRole: 'OWNER',
        action: 'WORKSPACE_CREATED',
        entityType: 'workspace',
        entityId: wsId,
        summary: `Created workspace "${name}".`,
      });
    });

    const workspace = cloneRow(db.prepare('SELECT * FROM workspaces WHERE id = ?').get(wsId));
    return reply.code(201).send({ workspace });
  });

  // Notifications + per-user read receipt (D03) — available on both User and Admin Backends
  app.get('/api/v1/notifications', async (request, reply) => {
    const ctx = resolveWorkspaceContext(request, db, env, { requireActive: false });
    const rows = cloneRows(
      db
        .prepare(`
          SELECT n.*,
                 CASE WHEN nr.user_id IS NOT NULL THEN 1 ELSE 0 END AS is_read,
                 nr.read_at
          FROM notifications n
          LEFT JOIN notification_reads nr
            ON nr.notification_id = n.id AND nr.user_id = ?
          WHERE n.workspace_id = ?
          ORDER BY n.created_at DESC
          LIMIT 100
        `)
        .all(ctx.user.id, ctx.workspace.id),
    ).map((n) => ({ ...n, isRead: Boolean(n.is_read) }));
    return reply.send({ notifications: rows });
  });

  app.post('/api/v1/notifications/:notificationId/read', async (request, reply) => {
    const ctx = resolveWorkspaceContext(request, db, env, { requireActive: false });
    const notif = cloneRow(
      db
        .prepare('SELECT id FROM notifications WHERE id = ? AND workspace_id = ?')
        .get(request.params.notificationId, ctx.workspace.id),
    );
    if (!notif) {
      throw new DomainError(404, 'NOTIFICATION_NOT_FOUND', 'Notification not found in this workspace.');
    }
    db.prepare(`
      INSERT OR IGNORE INTO notification_reads (notification_id, user_id, read_at)
      VALUES (?, ?, ?)
    `).run(notif.id, ctx.user.id, new Date().toISOString());
    return reply.send({ ok: true, notificationId: notif.id });
  });
}

export function registerAdminWorkspaceRoutes(app, { db, env }) {
  // Architecture A: Dedicated Admin Governance Overview endpoint (OWNER / ADMIN / audit:read)
  app.get('/api/v1/admin/overview', async (request, reply) => {
    const ctx = resolveWorkspaceContext(request, db, env, {
      requireActive: false,
      permission: 'audit:read',
    });
    const wsId = ctx.workspace.id;
    const activeMembers = Number(
      db
        .prepare(`SELECT COUNT(*) AS cnt FROM workspace_memberships WHERE workspace_id = ? AND status = 'ACTIVE'`)
        .get(wsId).cnt,
    );
    const revokedMembers = Number(
      db
        .prepare(`SELECT COUNT(*) AS cnt FROM workspace_memberships WHERE workspace_id = ? AND status = 'REVOKED'`)
        .get(wsId).cnt,
    );
    const customRoleCount = Number(
      db
        .prepare('SELECT COUNT(*) AS cnt FROM custom_roles WHERE workspace_id = ?')
        .get(wsId).cnt,
    );
    const auditLogCount = Number(
      db
        .prepare('SELECT COUNT(*) AS cnt FROM audit_logs WHERE workspace_id = ?')
        .get(wsId).cnt,
    );
    return reply.send({
      serviceRole: env.serviceRole,
      architecture: 'ARCHITECTURE_A',
      workspace: {
        id: ctx.workspace.id,
        name: ctx.workspace.name,
        status: ctx.workspace.status,
        version: ctx.workspace.version,
      },
      governance: {
        activeMembers,
        revokedMembers,
        customRoleCount,
        auditLogCount,
      },
      provisionalTier2Governance: PROVISIONAL_TIER2_POLICY.GOVERNANCE_STATUS,
    });
  });

  app.patch('/api/v1/workspaces/:workspaceId/status', async (request, reply) => {
    const ctx = resolveWorkspaceContext(request, db, env, { requireActive: false });
    const targetStatus = String(request.body?.status || '').toUpperCase();
    if (!['ACTIVE', 'ARCHIVED', 'DELETED'].includes(targetStatus)) {
      throw new DomainError(400, 'INVALID_STATUS', 'Status must be ACTIVE, ARCHIVED, or DELETED.');
    }
    if (ctx.workspace.status === 'DELETED') {
      throw new DomainError(410, 'WORKSPACE_DELETED', 'DELETED workspace is terminal and cannot transition (D09).');
    }
    // RBAC-01: Workspace lifecycle status transitions (ACTIVE / ARCHIVED / DELETED) are OWNER-only
    if (ctx.role !== 'OWNER') {
      throw new DomainError(
        403,
        'OWNER_REQUIRED',
        'Only OWNER may archive, reactivate, or delete a workspace (RBAC-01).',
      );
    }

    const now = new Date().toISOString();
    withTransaction(db, () => {
      db.prepare('UPDATE workspaces SET status = ?, version = version + 1, updated_at = ? WHERE id = ?').run(
        targetStatus,
        now,
        ctx.workspace.id,
      );
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: 'WORKSPACE_STATUS_CHANGED',
        entityType: 'workspace',
        entityId: ctx.workspace.id,
        summary: `Changed workspace status from ${ctx.workspace.status} to ${targetStatus}.`,
      });
    });

    const updated = cloneRow(db.prepare('SELECT * FROM workspaces WHERE id = ?').get(ctx.workspace.id));
    return reply.send({ workspace: updated });
  });

  // Memberships (Group C: soft revoke + partial unique active)
  app.get('/api/v1/workspaces/:workspaceId/members', async (request, reply) => {
    const ctx = resolveWorkspaceContext(request, db, env, { requireActive: false });
    const members = cloneRows(
      db
        .prepare(`
          SELECT m.id, m.workspace_id, m.user_id, m.role, m.custom_role_id, m.status,
                 m.created_at, m.updated_at, u.email, u.display_name, cr.name AS custom_role_name
          FROM workspace_memberships m
          JOIN users u ON u.id = m.user_id
          LEFT JOIN custom_roles cr ON cr.id = m.custom_role_id
          WHERE m.workspace_id = ?
          ORDER BY m.created_at ASC
        `)
        .all(ctx.workspace.id),
    );
    return reply.send({ members });
  });

  app.post('/api/v1/workspaces/:workspaceId/members', async (request, reply) => {
    const ctx = resolveWorkspaceContext(request, db, env, { requireActive: true, permission: 'member:manage' });
    const email = String(request.body?.email || '').trim().toLowerCase();
    const displayName = String(request.body?.displayName || email.split('@')[0] || 'Member').trim();
    const role = String(request.body?.role || 'STAFF').toUpperCase();
    const customRoleId = request.body?.customRoleId || null;

    if (!email || !CONFIRMED_POLICY.BUILT_IN_ROLES.includes(role)) {
      throw new DomainError(400, 'INVALID_INPUT', 'Valid email and role (OWNER, ADMIN, MANAGER, STAFF) are required.');
    }
    if (role === 'OWNER' && ctx.role !== 'OWNER') {
      throw new DomainError(403, 'OWNER_REQUIRED', 'Only OWNER may assign the OWNER role.');
    }

    const now = new Date().toISOString();
    let memberId;
    let onboardingRequired = false;
    withTransaction(db, () => {
      let targetUser = cloneRow(
        db.prepare('SELECT * FROM users WHERE LOWER(email) = LOWER(?)').get(email),
      );
      if (!targetUser) {
        const uid = generateId('usr');
        const suppliedPassword =
          typeof request.body?.password === 'string' && request.body.password.length >= 8
            ? request.body.password
            : null;
        const tempPassword = suppliedPassword || generateOpaqueToken('onboard');
        onboardingRequired = !suppliedPassword;
        db.prepare(`
          INSERT INTO users (id, email, display_name, password_hash, is_active, created_at, updated_at)
          VALUES (?, ?, ?, ?, 1, ?, ?)
        `).run(uid, email, displayName, hashPassword(tempPassword), now, now);
        targetUser = cloneRow(db.prepare('SELECT * FROM users WHERE id = ?').get(uid));
      }

      const activeExisting = cloneRow(
        db
          .prepare(`SELECT id FROM workspace_memberships WHERE workspace_id = ? AND user_id = ? AND status = 'ACTIVE'`)
          .get(ctx.workspace.id, targetUser.id),
      );
      if (activeExisting) {
        throw new DomainError(409, 'MEMBER_ALREADY_ACTIVE', 'User already has an active membership in this workspace.');
      }

      if (customRoleId) {
        const cr = cloneRow(
          db.prepare('SELECT id FROM custom_roles WHERE id = ? AND workspace_id = ?').get(customRoleId, ctx.workspace.id),
        );
        if (!cr) {
          throw new DomainError(404, 'CUSTOM_ROLE_NOT_FOUND', 'Custom role not found in this workspace.');
        }
      }

      memberId = generateId('mem');
      db.prepare(`
        INSERT INTO workspace_memberships (id, workspace_id, user_id, role, custom_role_id, status, invited_by_user_id, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, 'ACTIVE', ?, ?, ?)
      `).run(memberId, ctx.workspace.id, targetUser.id, role, customRoleId, ctx.user.id, now, now);

      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: 'MEMBER_INVITED',
        entityType: 'workspace_membership',
        entityId: memberId,
        summary: `Invited ${email} as ${role}.`,
      });
    });

    const member = cloneRow(
      db
        .prepare(`
          SELECT m.*, u.email, u.display_name
          FROM workspace_memberships m JOIN users u ON u.id = m.user_id
          WHERE m.id = ?
        `)
        .get(memberId),
    );
    return reply.code(201).send({ member, onboardingRequired });
  });

  app.patch('/api/v1/workspaces/:workspaceId/members/:memberId', async (request, reply) => {
    const ctx = resolveWorkspaceContext(request, db, env, { requireActive: true, permission: 'member:manage' });
    const target = cloneRow(
      db
        .prepare('SELECT * FROM workspace_memberships WHERE id = ? AND workspace_id = ?')
        .get(request.params.memberId, ctx.workspace.id),
    );
    if (!target) {
      throw new DomainError(404, 'MEMBER_NOT_FOUND', 'Membership not found in this workspace.');
    }
    const nextRole = request.body?.role ? String(request.body.role).toUpperCase() : target.role;
    const nextStatus = request.body?.status ? String(request.body.status).toUpperCase() : target.status;
    const rawCustomRoleId =
      request.body?.customRoleId !== undefined ? request.body.customRoleId : target.custom_role_id;
    const nextCustomRoleId =
      rawCustomRoleId && String(rawCustomRoleId).trim() !== '' ? String(rawCustomRoleId).trim() : null;

    if (!CONFIRMED_POLICY.BUILT_IN_ROLES.includes(nextRole) || !['ACTIVE', 'REVOKED'].includes(nextStatus)) {
      throw new DomainError(400, 'INVALID_INPUT', 'Invalid role or status.');
    }
    if ((target.role === 'OWNER' || nextRole === 'OWNER') && ctx.role !== 'OWNER') {
      throw new DomainError(403, 'OWNER_REQUIRED', 'Only OWNER may modify OWNER memberships.');
    }
    // FAUD-CRIT-02 / OPEN-WS-04: Verify customRoleId belongs to this workspace
    if (nextCustomRoleId) {
      const cr = cloneRow(
        db.prepare('SELECT id FROM custom_roles WHERE id = ? AND workspace_id = ?').get(nextCustomRoleId, ctx.workspace.id),
      );
      if (!cr) {
        throw new DomainError(404, 'CUSTOM_ROLE_NOT_FOUND', 'Custom role not found in this workspace.');
      }
    }

    // OPEN-WS-08 (Provisional Tier-2): Prevent demoting or revoking the sole active OWNER
    if (
      PROVISIONAL_TIER2_POLICY.OPEN_WS_08_PROTECT_SOLE_OWNER &&
      target.role === 'OWNER' &&
      target.status === 'ACTIVE' &&
      (nextRole !== 'OWNER' || nextStatus === 'REVOKED')
    ) {
      const owners = db
        .prepare(`SELECT COUNT(*) AS cnt FROM workspace_memberships WHERE workspace_id = ? AND role = 'OWNER' AND status = 'ACTIVE'`)
        .get(ctx.workspace.id);
      if (Number(owners.cnt) <= 1) {
        throw new DomainError(
          409,
          'SOLE_OWNER_PROTECTED',
          'Cannot demote or revoke the sole active OWNER of a workspace (OPEN-WS-08).',
        );
      }
    }

    const now = new Date().toISOString();
    withTransaction(db, () => {
      db.prepare(`
        UPDATE workspace_memberships
        SET role = ?, custom_role_id = ?, status = ?, updated_at = ?
        WHERE id = ?
      `).run(nextRole, nextCustomRoleId, nextStatus, now, target.id);

      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: nextStatus === 'REVOKED' ? 'MEMBER_REVOKED' : 'MEMBER_UPDATED',
        entityType: 'workspace_membership',
        entityId: target.id,
        summary: `Updated membership ${target.id} to role=${nextRole}, status=${nextStatus}.`,
      });
    });

    const updated = cloneRow(
      db
        .prepare(`SELECT m.*, u.email, u.display_name FROM workspace_memberships m JOIN users u ON u.id = m.user_id WHERE m.id = ?`)
        .get(target.id),
    );
    return reply.send({ member: updated });
  });

  // Custom Roles (D04 / D18 / OPEN-WS-07: OWNER-only)
  app.get('/api/v1/workspaces/:workspaceId/custom-roles', async (request, reply) => {
    const ctx = resolveWorkspaceContext(request, db, env, { requireActive: false });
    const roles = cloneRows(
      db.prepare('SELECT * FROM custom_roles WHERE workspace_id = ? ORDER BY created_at ASC').all(ctx.workspace.id),
    ).map((r) => ({ ...r, permissions: JSON.parse(r.permissions_json) }));
    return reply.send({ customRoles: roles });
  });

  app.post('/api/v1/workspaces/:workspaceId/custom-roles', async (request, reply) => {
    const ctx = resolveWorkspaceContext(request, db, env, { requireActive: true, permission: 'role:manage' });
    const name = String(request.body?.name || '').trim();
    const description = String(request.body?.description || '').trim();
    const rawPerms = Array.isArray(request.body?.permissions) ? request.body.permissions : [];
    const permissions = [...new Set(rawPerms.map((p) => String(p || '').trim()).filter(Boolean))];
    if (!name || permissions.length === 0) {
      throw new DomainError(400, 'INVALID_INPUT', 'Custom role name and non-empty permissions array are required.');
    }
    const invalidPerms = permissions.filter((p) => !VALID_CUSTOM_PERMISSIONS.has(p));
    if (invalidPerms.length > 0) {
      throw new DomainError(
        422,
        'INVALID_PERMISSION',
        `Unsupported or privileged custom-role permissions: ${invalidPerms.join(', ')}.`,
      );
    }
    const id = generateId('crole');
    const now = new Date().toISOString();
    withTransaction(db, () => {
      db.prepare(`
        INSERT INTO custom_roles (id, workspace_id, name, description, permissions_json, created_at)
        VALUES (?, ?, ?, ?, ?, ?)
      `).run(id, ctx.workspace.id, name, description, JSON.stringify(permissions), now);
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: 'CUSTOM_ROLE_CREATED',
        entityType: 'custom_role',
        entityId: id,
        summary: `Created custom role "${name}".`,
      });
    });
    const role = cloneRow(db.prepare('SELECT * FROM custom_roles WHERE id = ?').get(id));
    return reply.code(201).send({ customRole: { ...role, permissions } });
  });

  // Audit Logs (OWNER / ADMIN / custom audit:read only)
  app.get('/api/v1/audit-logs', async (request, reply) => {
    const ctx = resolveWorkspaceContext(request, db, env, { requireActive: false, permission: 'audit:read' });
    const limit = Math.min(Math.max(Number(request.query?.limit || 100), 1), 500);
    const actionFilter = String(request.query?.action || '').trim().toUpperCase();
    const search = String(request.query?.q || '').trim().toLowerCase();

    const clauses = ['a.workspace_id = ?'];
    const params = [ctx.workspace.id];
    if (actionFilter) {
      clauses.push('a.action = ?');
      params.push(actionFilter);
    }
    if (search) {
      clauses.push('(LOWER(a.action) LIKE ? OR LOWER(a.summary) LIKE ? OR LOWER(COALESCE(u.email, \'\')) LIKE ?)');
      const like = `%${search}%`;
      params.push(like, like, like);
    }
    params.push(limit);

    const logs = cloneRows(
      db
        .prepare(`
          SELECT a.*, u.email AS actor_email, u.display_name AS actor_name
          FROM audit_logs a
          LEFT JOIN users u ON u.id = a.actor_user_id
          WHERE ${clauses.join(' AND ')}
          ORDER BY a.created_at DESC
          LIMIT ?
        `)
        .all(...params),
    );
    return reply.send({ auditLogs: logs });
  });
}

export function registerWorkspaceRoutes(app, deps) {
  registerUserWorkspaceRoutes(app, deps);
  registerAdminWorkspaceRoutes(app, deps);
}
