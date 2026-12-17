import { DomainError } from '../domain/quantityMath.js';
import { CONFIRMED_POLICY, PROVISIONAL_TIER2_POLICY } from '../config/policy.js';
import { generateId, generateOpaqueToken, hashPassword } from '../security/crypto.js';
import {
  authenticateRequest,
  assertNotGuest,
  withAuthorizedWorkspace,
  recordAudit,
  VALID_CUSTOM_PERMISSIONS,
} from '../security/rbac.js';

export function registerUserWorkspaceRoutes(app, { db, env }) {
  // Pre-workspace cross-tenant discovery: lists all active workspaces for authenticated user.
  app.get('/api/v1/workspaces', async (request, reply) => {
    const user = await authenticateRequest(request, db, env);
    const rows = (await db.queryAll(`
          SELECT w.*, m.role, m.custom_role_id, m.status AS membership_status
          FROM workspace_memberships m
          JOIN workspaces w ON w.id = m.workspace_id
          WHERE m.user_id = ? AND m.status = 'ACTIVE' AND w.status != 'DELETED'
          ORDER BY w.created_at ASC
        `, [user.id]));
    return reply.send({ workspaces: rows });
  });

  // Pre-workspace bootstrap: creates a new workspace + initial OWNER membership + audit log.
  app.post('/api/v1/workspaces', async (request, reply) => {
    const user = await authenticateRequest(request, db, env);
    assertNotGuest(user);
    const name = String(request.body?.name || '').trim();
    const description = String(request.body?.description || '').trim();
    if (!name) {
      throw new DomainError(400, 'INVALID_INPUT', 'Workspace name is required.');
    }
    const now = new Date().toISOString();
    const wsId = generateId('ws');
    const memId = generateId('mem');

    const workspace = await db.transaction(async (tx) => {
      await tx.execute(`
        INSERT INTO workspaces (id, name, description, status, version, created_by_user_id, created_at, updated_at)
        VALUES (?, ?, ?, 'ACTIVE', 1, ?, ?, ?)
      `, [wsId, name, description, user.id, now, now]);

      await tx.execute(`
        INSERT INTO workspace_memberships (id, workspace_id, user_id, role, custom_role_id, status, invited_by_user_id, created_at, updated_at)
        VALUES (?, ?, ?, 'OWNER', NULL, 'ACTIVE', ?, ?, ?)
      `, [memId, wsId, user.id, user.id, now, now]);

      await recordAudit(tx, {
        workspaceId: wsId,
        actorUserId: user.id,
        actorRole: 'OWNER',
        action: 'WORKSPACE_CREATED',
        entityType: 'workspace',
        entityId: wsId,
        summary: `Created workspace "${name}".`,
      });

      return await tx.queryOne('SELECT * FROM workspaces WHERE id = ?', [wsId]);
    });

    return reply.code(201).send({ workspace });
  });

  // Notifications + per-user read receipt (D03) — available on both User and Admin Backends
  app.get('/api/v1/notifications', async (request, reply) => {
    const rows = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false },
      async (ctx, tx) =>
        (
          await tx.queryAll(`
            SELECT n.*,
                   CASE WHEN nr.user_id IS NOT NULL THEN 1 ELSE 0 END AS is_read,
                   nr.read_at
            FROM notifications n
            LEFT JOIN notification_reads nr
              ON nr.notification_id = n.id AND nr.user_id = ?
            WHERE n.workspace_id = ?
            ORDER BY n.created_at DESC
            LIMIT 100
          `, [ctx.user.id, ctx.workspace.id])
        ).map((n) => ({ ...n, isRead: Boolean(n.is_read) })),
    );
    return reply.send({ notifications: rows });
  });

  app.post('/api/v1/notifications/:notificationId/read', async (request, reply) => {
    const notificationId = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false },
      async (ctx, tx) => {
        const notif = await tx.queryOne(
          'SELECT id FROM notifications WHERE id = ? AND workspace_id = ?',
          [request.params.notificationId, ctx.workspace.id],
        );
        if (!notif) {
          throw new DomainError(404, 'NOTIFICATION_NOT_FOUND', 'Notification not found in this workspace.');
        }
        await tx.execute(`
          INSERT OR IGNORE INTO notification_reads (notification_id, user_id, read_at)
          VALUES (?, ?, ?)
        `, [notif.id, ctx.user.id, new Date().toISOString()]);
        return notif.id;
      },
    );
    return reply.send({ ok: true, notificationId });
  });
}

export function registerAdminWorkspaceRoutes(app, { db, env }) {
  // Architecture A: Dedicated Admin Governance Overview endpoint (OWNER / ADMIN / audit:read)
  app.get('/api/v1/admin/overview', async (request, reply) => {
    const payload = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false, permission: 'audit:read' },
      async (ctx, tx) => {
        const wsId = ctx.workspace.id;
        const activeMembers = Number(
          (await tx.queryOne(`SELECT COUNT(*) AS cnt FROM workspace_memberships WHERE workspace_id = ? AND status = 'ACTIVE'`, [wsId])).cnt,
        );
        const revokedMembers = Number(
          (await tx.queryOne(`SELECT COUNT(*) AS cnt FROM workspace_memberships WHERE workspace_id = ? AND status = 'REVOKED'`, [wsId])).cnt,
        );
        const customRoleCount = Number(
          (await tx.queryOne('SELECT COUNT(*) AS cnt FROM custom_roles WHERE workspace_id = ?', [wsId])).cnt,
        );
        const auditLogCount = Number(
          (await tx.queryOne('SELECT COUNT(*) AS cnt FROM audit_logs WHERE workspace_id = ?', [wsId])).cnt,
        );
        return {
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
        };
      },
    );
    return reply.send(payload);
  });

  app.patch('/api/v1/workspaces/:workspaceId/status', async (request, reply) => {
    const updated = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false },
      async (ctx, tx) => {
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
        const updateRes = await tx.execute(
          'UPDATE workspaces SET status = ?, version = version + 1, updated_at = ? WHERE id = ?',
          [targetStatus, now, ctx.workspace.id],
        );
        if (updateRes.rowCount === 0) {
          throw new DomainError(
            403,
            'WORKSPACE_UPDATE_DENIED',
            'Workspace status update was denied by database security policy.',
          );
        }
        await recordAudit(tx, {
          workspaceId: ctx.workspace.id,
          actorUserId: ctx.user.id,
          actorRole: ctx.role,
          action: 'WORKSPACE_STATUS_CHANGED',
          entityType: 'workspace',
          entityId: ctx.workspace.id,
          summary: `Changed workspace status from ${ctx.workspace.status} to ${targetStatus}.`,
        });

        return await tx.queryOne('SELECT * FROM workspaces WHERE id = ?', [ctx.workspace.id]);
      },
    );

    return reply.send({ workspace: updated });
  });

  // Memberships (Group C: soft revoke + partial unique active)
  app.get('/api/v1/workspaces/:workspaceId/members', async (request, reply) => {
    const members = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false },
      async (ctx, tx) =>
        await tx.queryAll(`
          SELECT m.id, m.workspace_id, m.user_id, m.role, m.custom_role_id, m.status,
                 m.created_at, m.updated_at, u.email, u.display_name, cr.name AS custom_role_name
          FROM workspace_memberships m
          JOIN users u ON u.id = m.user_id
          LEFT JOIN custom_roles cr ON cr.id = m.custom_role_id
          WHERE m.workspace_id = ?
          ORDER BY m.created_at ASC
        `, [ctx.workspace.id]),
    );
    return reply.send({ members });
  });

  app.post('/api/v1/workspaces/:workspaceId/members', async (request, reply) => {
    const result = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'member:manage' },
      async (ctx, tx) => {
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
        let onboardingRequired = false;
        let targetUser = await tx.queryOne('SELECT * FROM users WHERE LOWER(email) = LOWER(?)', [email]);
        if (!targetUser) {
          const uid = generateId('usr');
          const suppliedPassword =
            typeof request.body?.password === 'string' && request.body.password.length >= 8
              ? request.body.password
              : null;
          const tempPassword = suppliedPassword || generateOpaqueToken('onboard');
          onboardingRequired = !suppliedPassword;
          await tx.execute(`
            INSERT INTO users (id, email, display_name, password_hash, is_active, created_at, updated_at)
            VALUES (?, ?, ?, ?, 1, ?, ?)
          `, [uid, email, displayName, hashPassword(tempPassword), now, now]);
          targetUser = await tx.queryOne('SELECT * FROM users WHERE id = ?', [uid]);
        }

        const activeExisting = await tx.queryOne(
          `SELECT id FROM workspace_memberships WHERE workspace_id = ? AND user_id = ? AND status = 'ACTIVE'`,
          [ctx.workspace.id, targetUser.id],
        );
        if (activeExisting) {
          throw new DomainError(409, 'MEMBER_ALREADY_ACTIVE', 'User already has an active membership in this workspace.');
        }

        if (customRoleId) {
          const cr = await tx.queryOne(
            'SELECT id FROM custom_roles WHERE id = ? AND workspace_id = ?',
            [customRoleId, ctx.workspace.id],
          );
          if (!cr) {
            throw new DomainError(404, 'CUSTOM_ROLE_NOT_FOUND', 'Custom role not found in this workspace.');
          }
        }

        const memberId = generateId('mem');
        await tx.execute(`
          INSERT INTO workspace_memberships (id, workspace_id, user_id, role, custom_role_id, status, invited_by_user_id, created_at, updated_at)
          VALUES (?, ?, ?, ?, ?, 'ACTIVE', ?, ?, ?)
        `, [memberId, ctx.workspace.id, targetUser.id, role, customRoleId, ctx.user.id, now, now]);

        await recordAudit(tx, {
          workspaceId: ctx.workspace.id,
          actorUserId: ctx.user.id,
          actorRole: ctx.role,
          action: 'MEMBER_INVITED',
          entityType: 'workspace_membership',
          entityId: memberId,
          summary: `Invited ${email} as ${role}.`,
        });

        const member = await tx.queryOne(`
          SELECT m.*, u.email, u.display_name
          FROM workspace_memberships m JOIN users u ON u.id = m.user_id
          WHERE m.id = ?
        `, [memberId]);
        return { member, onboardingRequired };
      },
    );

    return reply.code(201).send(result);
  });

  app.patch('/api/v1/workspaces/:workspaceId/members/:memberId', async (request, reply) => {
    const updated = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'member:manage' },
      async (ctx, tx) => {
        const target = await tx.queryOne(
          'SELECT * FROM workspace_memberships WHERE id = ? AND workspace_id = ?',
          [request.params.memberId, ctx.workspace.id],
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
          const cr = await tx.queryOne(
            'SELECT id FROM custom_roles WHERE id = ? AND workspace_id = ?',
            [nextCustomRoleId, ctx.workspace.id],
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
          const owners = await tx.queryOne(
            `SELECT COUNT(*) AS cnt FROM workspace_memberships WHERE workspace_id = ? AND role = 'OWNER' AND status = 'ACTIVE'`,
            [ctx.workspace.id],
          );
          if (Number(owners.cnt) <= 1) {
            throw new DomainError(
              409,
              'SOLE_OWNER_PROTECTED',
              'Cannot demote or revoke the sole active OWNER of a workspace (OPEN-WS-08).',
            );
          }
        }

        const now = new Date().toISOString();
        await tx.execute(`
          UPDATE workspace_memberships
          SET role = ?, custom_role_id = ?, status = ?, updated_at = ?
          WHERE id = ?
        `, [nextRole, nextCustomRoleId, nextStatus, now, target.id]);

        await recordAudit(tx, {
          workspaceId: ctx.workspace.id,
          actorUserId: ctx.user.id,
          actorRole: ctx.role,
          action: nextStatus === 'REVOKED' ? 'MEMBER_REVOKED' : 'MEMBER_UPDATED',
          entityType: 'workspace_membership',
          entityId: target.id,
          summary: `Updated membership ${target.id} to role=${nextRole}, status=${nextStatus}.`,
        });

        return await tx.queryOne(
          `SELECT m.*, u.email, u.display_name FROM workspace_memberships m JOIN users u ON u.id = m.user_id WHERE m.id = ?`,
          [target.id],
        );
      },
    );

    return reply.send({ member: updated });
  });

  // Custom Roles (D04 / D18 / OPEN-WS-07: OWNER-only)
  app.get('/api/v1/workspaces/:workspaceId/custom-roles', async (request, reply) => {
    const roles = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false },
      async (ctx, tx) =>
        (
          await tx.queryAll(
            'SELECT * FROM custom_roles WHERE workspace_id = ? ORDER BY created_at ASC',
            [ctx.workspace.id],
          )
        ).map((r) => ({ ...r, permissions: JSON.parse(r.permissions_json) })),
    );
    return reply.send({ customRoles: roles });
  });

  app.post('/api/v1/workspaces/:workspaceId/custom-roles', async (request, reply) => {
    const customRole = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'role:manage' },
      async (ctx, tx) => {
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
        await tx.execute(`
          INSERT INTO custom_roles (id, workspace_id, name, description, permissions_json, created_at)
          VALUES (?, ?, ?, ?, ?, ?)
        `, [id, ctx.workspace.id, name, description, JSON.stringify(permissions), now]);
        await recordAudit(tx, {
          workspaceId: ctx.workspace.id,
          actorUserId: ctx.user.id,
          actorRole: ctx.role,
          action: 'CUSTOM_ROLE_CREATED',
          entityType: 'custom_role',
          entityId: id,
          summary: `Created custom role "${name}".`,
        });
        const role = await tx.queryOne('SELECT * FROM custom_roles WHERE id = ?', [id]);
        return { ...role, permissions };
      },
    );
    return reply.code(201).send({ customRole });
  });

  // Audit Logs (OWNER / ADMIN / custom audit:read only)
  app.get('/api/v1/audit-logs', async (request, reply) => {
    const logs = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false, permission: 'audit:read' },
      async (ctx, tx) => {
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

        return await tx.queryAll(`
          SELECT a.*, u.email AS actor_email, u.display_name AS actor_name
          FROM audit_logs a
          LEFT JOIN users u ON u.id = a.actor_user_id
          WHERE ${clauses.join(' AND ')}
          ORDER BY a.created_at DESC
          LIMIT ?
        `, params);
      },
    );
    return reply.send({ auditLogs: logs });
  });
}

export function registerWorkspaceRoutes(app, deps) {
  registerUserWorkspaceRoutes(app, deps);
  registerAdminWorkspaceRoutes(app, deps);
}
