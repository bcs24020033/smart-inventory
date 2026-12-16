import { DomainError } from '../domain/quantityMath.js';
import {
  hashPassword,
  verifyPassword,
  signJwt,
  verifyJwt,
  generateOpaqueToken,
  sha256Hex,
  generateId,
} from '../security/crypto.js';
import {
  authenticateRequest,
  assertNotGuest,
  checkLoginRateLimit,
  createNotification,
  GUEST_USER_ID,
  GUEST_WORKSPACE_ID,
  recordAudit,
} from '../security/rbac.js';
import { ensureGuestDemoSeeded, ensureUnitsOfMeasureSeeded } from '../db/seed.js';

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const ADMIN_ELIGIBLE_ROLES = new Set(['OWNER', 'ADMIN', 'MANAGER']);

async function hasAdminBackendAccess(db, userId) {
  const rows = (await db.queryAll(`
        SELECT m.role, cr.permissions_json
        FROM workspace_memberships m
        JOIN workspaces w ON w.id = m.workspace_id
        LEFT JOIN custom_roles cr ON cr.id = m.custom_role_id
        WHERE m.user_id = ? AND m.status = 'ACTIVE' AND w.status != 'DELETED'
      `, [userId]));
  return rows.some((row) => {
    if (ADMIN_ELIGIBLE_ROLES.has(row.role)) return true;
    if (row.permissions_json) {
      try {
        const perms = JSON.parse(row.permissions_json);
        return (
          Array.isArray(perms) &&
          (perms.includes('audit:read') || perms.includes('member:manage'))
        );
      } catch {
        return false;
      }
    }
    return false;
  });
}

async function issueSessionTokens(db, env, user, { isGuest = false } = {}) {
  const guestFlag = Boolean(isGuest || user.id === GUEST_USER_ID);
  const sessionPrefix = env.sessionPrefix || 'rt';
  const refreshPrefix = env.refreshTokenPrefix || 'rft';
  const sessionId = generateId(sessionPrefix);
  const refreshToken = generateOpaqueToken(refreshPrefix);
  const now = new Date();
  const expiresAt = new Date(now.getTime() + env.refreshTokenTtlSeconds * 1000).toISOString();
  (await db.execute(`
    INSERT INTO refresh_tokens (id, user_id, token_hash, expires_at, revoked_at, created_at)
    VALUES (?, ?, ?, ?, NULL, ?)
  `, [sessionId, user.id, sha256Hex(refreshToken), expiresAt, now.toISOString()]));

  // SEC-01 + Architecture A: Bind JWT sid to persisted refresh_tokens.id and scope aud to service realm
  const accessToken = signJwt(
    {
      sub: user.id,
      sid: sessionId,
      aud: env.jwtAudience || 'smart-inventory-combined',
      realm: env.serviceRole || 'combined',
      jti: generateId('jti'),
      email: user.email,
      name: user.display_name,
      isGuest: guestFlag,
    },
    env.jwtSecret,
    env.accessTokenTtlSeconds,
  );

  return {
    accessToken,
    refreshToken,
    tokenType: 'Bearer',
    expiresIn: env.accessTokenTtlSeconds,
    expiresAt: new Date(now.getTime() + env.accessTokenTtlSeconds * 1000).toISOString(),
  };
}

async function getUserWorkspaces(db, userId) {
  return (await db.queryAll(`
        SELECT w.id, w.name, w.description, w.status, w.version,
               m.role, m.custom_role_id, m.status AS membership_status
        FROM workspace_memberships m
        JOIN workspaces w ON w.id = m.workspace_id
        WHERE m.user_id = ? AND m.status = 'ACTIVE' AND w.status != 'DELETED'
        ORDER BY w.created_at ASC
      `, [userId]));
}

export function registerAuthRoutes(app, { db, env }) {
  app.post('/api/v1/auth/login', async (request, reply) => {
    const body = request.body || {};
    const email = String(body.email || '').trim().toLowerCase();
    const password = String(body.password || '');

    checkLoginRateLimit(`${request.ip}:${email}`);

    if (!email || !password) {
      throw new DomainError(400, 'INVALID_INPUT', 'Email and password are required.');
    }
    if (password.length > 128) {
      throw new DomainError(401, 'INVALID_CREDENTIALS', 'Invalid email or password.');
    }

    const user = (await db.queryOne('SELECT * FROM users WHERE LOWER(email) = LOWER(?)', [email]));
    if (!user || !user.is_active || user.id === GUEST_USER_ID || !verifyPassword(password, user.password_hash)) {
      throw new DomainError(401, 'INVALID_CREDENTIALS', 'Invalid email or password.');
    }

    // Architecture A: Independent Admin Backend enforces admin/management membership eligibility at login
    if (env.serviceRole === 'admin' && !await hasAdminBackendAccess(db, user.id)) {
      throw new DomainError(
        403,
        'ADMIN_ACCESS_REQUIRED',
        'Admin Backend login requires an active OWNER, ADMIN, or MANAGER workspace membership. Use the Mobile/User Backend for STAFF operations.',
      );
    }

    const tokens = await issueSessionTokens(db, env, user);
    const workspaces = await getUserWorkspaces(db, user.id);

    return reply.code(200).send({
      user: {
        id: user.id,
        email: user.email,
        displayName: user.display_name,
        isGuest: false,
      },
      ...tokens,
      workspaces,
    });
  });

  app.post('/api/v1/auth/register', async (request, reply) => {
    if (env.serviceRole === 'admin') {
      throw new DomainError(
        403,
        'ADMIN_REGISTER_FORBIDDEN',
        'Self-registration is not permitted on the Independent Admin Backend. Register via the User Backend (port 4000).',
      );
    }
    const body = request.body || {};
    const fullName = String(body.fullName ?? body.displayName ?? '').trim();
    const email = String(body.email || '').trim().toLowerCase();
    const password = String(body.password || '');
    const confirmPassword = body.confirmPassword !== undefined ? String(body.confirmPassword) : password;

    checkLoginRateLimit(`register:${request.ip}`, 20, 60_000);

    if (fullName.length < 2 || fullName.length > 120) {
      throw new DomainError(400, 'INVALID_NAME', 'Full name must be between 2 and 120 characters.');
    }
    if (!email || !EMAIL_REGEX.test(email) || email.length > 254) {
      throw new DomainError(400, 'INVALID_EMAIL', 'Please provide a valid email address.');
    }
    if (password.length < 8 || password.length > 128) {
      throw new DomainError(400, 'WEAK_PASSWORD', 'Password must be between 8 and 128 characters.');
    }
    if (password !== confirmPassword) {
      throw new DomainError(400, 'PASSWORD_MISMATCH', 'Password and Confirm Password must match.');
    }

    const existing = (await db.queryOne('SELECT id FROM users WHERE LOWER(email) = LOWER(?)', [email]));
    if (existing) {
      throw new DomainError(409, 'EMAIL_EXISTS', 'An account with this email address already exists.');
    }

    await ensureUnitsOfMeasureSeeded(db);

    const now = new Date().toISOString();
    const userId = generateId('usr');
    const wsId = generateId('ws');
    const memId = generateId('mem');
    const whId = generateId('wh');
    const locId = generateId('loc');
    const catId = generateId('cat');
    const pwHash = hashPassword(password);
    const workspaceName = `${fullName}'s Workspace`;

    await db.transaction(async (db) => {
      (await db.execute(`
        INSERT INTO users (id, email, display_name, password_hash, is_active, created_at, updated_at)
        VALUES (?, ?, ?, ?, 1, ?, ?)
      `, [userId, email, fullName, pwHash, now, now]));

      (await db.execute(`
        INSERT INTO workspaces (id, name, description, status, version, created_by_user_id, created_at, updated_at)
        VALUES (?, ?, ?, 'ACTIVE', 1, ?, ?, ?)
      `, [wsId, workspaceName, 'Personal Smart Inventory workspace', userId, now, now]));

      (await db.execute(`
        INSERT INTO workspace_memberships (id, workspace_id, user_id, role, custom_role_id, status, invited_by_user_id, created_at, updated_at)
        VALUES (?, ?, ?, 'OWNER', NULL, 'ACTIVE', ?, ?, ?)
      `, [memId, wsId, userId, userId, now, now]));

      // Provision starter warehouse, location, and category so user can transact immediately
      (await db.execute(`
        INSERT INTO warehouses (id, workspace_id, code, name, address, status, version, created_at, updated_at)
        VALUES (?, ?, 'WH-01', 'Main Warehouse', 'Primary Storage Facility', 'ACTIVE', 1, ?, ?)
      `, [whId, wsId, now, now]));

      (await db.execute(`
        INSERT INTO storage_locations (id, workspace_id, warehouse_id, code, name, zone, status, version, created_at, updated_at)
        VALUES (?, ?, ?, 'LOC-01', 'Primary Shelf', 'GENERAL', 'ACTIVE', 1, ?, ?)
      `, [locId, wsId, whId, now, now]));

      (await db.execute(`
        INSERT INTO categories (id, workspace_id, name, description, status, version, created_at, updated_at)
        VALUES (?, ?, 'General Inventory', 'Default starter category', 'ACTIVE', 1, ?, ?)
      `, [catId, wsId, now, now]));

      await recordAudit(db, {
        workspaceId: wsId,
        actorUserId: userId,
        actorRole: 'OWNER',
        action: 'USER_REGISTERED',
        entityType: 'user',
        entityId: userId,
        summary: `Registered user ${email} and provisioned starter workspace "${workspaceName}".`,
      });

      await createNotification(db, {
        workspaceId: wsId,
        type: 'SYSTEM_INFO',
        severity: 'INFO',
        title: 'Welcome to Smart Inventory',
        body: 'Your workspace, Main Warehouse (WH-01), and Primary Shelf (LOC-01) are ready.',
        entityType: 'workspace',
        entityId: wsId,
      });
    });

    const user = (await db.queryOne('SELECT id, email, display_name, is_active FROM users WHERE id = ?', [userId]));
    const tokens = await issueSessionTokens(db, env, user);
    const workspaces = await getUserWorkspaces(db, user.id);

    return reply.code(201).send({
      user: {
        id: user.id,
        email: user.email,
        displayName: user.display_name,
        isGuest: false,
      },
      ...tokens,
      workspaces,
    });
  });

  app.post('/api/v1/auth/guest', async (request, reply) => {
    checkLoginRateLimit(`guest:${request.ip}`, 60, 60_000);
    if (env.serviceRole === 'admin') {
      throw new DomainError(
        403,
        'ADMIN_GUEST_FORBIDDEN',
        'GUEST accounts are strictly prohibited from accessing the Independent Admin Backend.',
      );
    }
    // SEC-03: Block Guest Demo access and auto-seeding when disabled (default in production)
    if (!env.enableGuestDemo) {
      throw new DomainError(
        403,
        'GUEST_DISABLED',
        'Guest Demo Mode is disabled in this environment.',
      );
    }
    await ensureGuestDemoSeeded(db);

    const guestUser = (await db.queryOne('SELECT id, email, display_name, is_active FROM users WHERE id = ?', [GUEST_USER_ID]));
    if (!guestUser || !guestUser.is_active) {
      throw new DomainError(503, 'GUEST_UNAVAILABLE', 'Guest demo environment is currently unavailable.');
    }

    const tokens = await issueSessionTokens(db, env, guestUser, { isGuest: true });
    const workspaces = (await getUserWorkspaces(db, guestUser.id)).filter(
      (ws) => ws.id === GUEST_WORKSPACE_ID,
    );

    return reply.code(200).send({
      user: {
        id: guestUser.id,
        email: guestUser.email,
        displayName: guestUser.display_name,
        isGuest: true,
      },
      ...tokens,
      workspaces,
      guestMode: {
        readOnly: true,
        demoWorkspaceId: GUEST_WORKSPACE_ID,
      },
    });
  });

  app.post('/api/v1/auth/refresh', async (request, reply) => {
    // SEC-04: Throttle refresh endpoint against token-guessing storms
    checkLoginRateLimit(`refresh:${request.ip}`, 30, 60_000);
    const refreshToken = String(request.body?.refreshToken || '').trim();
    if (!refreshToken) {
      throw new DomainError(400, 'MISSING_REFRESH_TOKEN', 'refreshToken is required.');
    }
    const tokenHash = sha256Hex(refreshToken);
    const stored = (await db.queryOne('SELECT * FROM refresh_tokens WHERE token_hash = ?', [tokenHash]));
    if (!stored || stored.revoked_at || new Date(stored.expires_at).getTime() <= Date.now()) {
      throw new DomainError(401, 'INVALID_REFRESH_TOKEN', 'Refresh token is expired or revoked.');
    }
    // Architecture A: Reject cross-realm refresh tokens (User <-> Admin isolation)
    if (
      env.sessionPrefix &&
      env.sessionPrefix !== 'rt' &&
      !String(stored.id).startsWith(`${env.sessionPrefix}_`)
    ) {
      throw new DomainError(
        401,
        'INVALID_REFRESH_TOKEN_REALM',
        'Refresh token was issued for a different backend service.',
      );
    }
    const user = (await db.queryOne('SELECT id, email, display_name, is_active FROM users WHERE id = ?', [stored.user_id]));
    if (!user || !user.is_active) {
      throw new DomainError(401, 'USER_DISABLED', 'User account is disabled.');
    }
    if (env.serviceRole === 'admin' && !await hasAdminBackendAccess(db, user.id)) {
      throw new DomainError(
        403,
        'ADMIN_ACCESS_REQUIRED',
        'Administrator access was revoked or downgraded. Re-authenticate with an authorized account.',
      );
    }

    // Rotate refresh token (revoke old session & paired access token, issue new)
    (await db.execute('UPDATE refresh_tokens SET revoked_at = ? WHERE id = ?', [new Date().toISOString(),
      stored.id,]));

    const isGuest = user.id === GUEST_USER_ID;
    const tokens = await issueSessionTokens(db, env, user, { isGuest });
    return reply.code(200).send({
      user: {
        id: user.id,
        email: user.email,
        displayName: user.display_name,
        isGuest,
      },
      ...tokens,
    });
  });

  app.post('/api/v1/auth/logout', async (request, reply) => {
    const now = new Date().toISOString();
    const refreshToken = String(request.body?.refreshToken || '').trim();
    if (refreshToken) {
      if (env.sessionPrefix && env.sessionPrefix !== 'rt') {
        await db.execute(
          'UPDATE refresh_tokens SET revoked_at = ? WHERE token_hash = ? AND id LIKE ? AND revoked_at IS NULL',
          [now, sha256Hex(refreshToken), `${env.sessionPrefix}_%`],
        );
      } else {
        await db.execute(
          'UPDATE refresh_tokens SET revoked_at = ? WHERE token_hash = ? AND revoked_at IS NULL',
          [now, sha256Hex(refreshToken)],
        );
      }
    }
    // SEC-01: Also revoke by Bearer access token sid even when refreshToken is omitted
    const authHeader = request.headers.authorization || '';
    if (authHeader.startsWith('Bearer ')) {
      const token = authHeader.slice(7).trim();
      const payload = verifyJwt(token, env.jwtSecret);
      const audienceOk = !env.jwtAudience || !payload?.aud || payload.aud === env.jwtAudience;
      if (audienceOk && payload?.sub && typeof payload?.sid === 'string' && payload.sid.trim()) {
        await db.execute(
          'UPDATE refresh_tokens SET revoked_at = ? WHERE id = ? AND user_id = ? AND revoked_at IS NULL',
          [now, payload.sid, payload.sub],
        );
      }
    }
    return reply.code(200).send({ ok: true });
  });

  app.get('/api/v1/auth/me', async (request, reply) => {
    const user = await authenticateRequest(request, db, env);
    const workspaces = await getUserWorkspaces(db, user.id);
    return reply.code(200).send({
      user: {
        id: user.id,
        email: user.email,
        displayName: user.display_name,
        isGuest: Boolean(user.isGuest),
      },
      workspaces,
    });
  });

  app.post('/api/v1/auth/change-password', async (request, reply) => {
    const authUser = await authenticateRequest(request, db, env);
    assertNotGuest(authUser);
    // SEC-04: Throttle password change attempts per user & IP
    checkLoginRateLimit(`change-pw:${authUser.id}:${request.ip}`, 10, 60_000);

    const currentPassword = String(request.body?.currentPassword || '');
    const newPassword = String(request.body?.newPassword || '');

    if (!currentPassword || !newPassword) {
      throw new DomainError(400, 'INVALID_INPUT', 'currentPassword and newPassword are required.');
    }
    if (newPassword.length < 8) {
      throw new DomainError(400, 'WEAK_PASSWORD', 'New password must be at least 8 characters long.');
    }
    if (newPassword.length > 128) {
      throw new DomainError(400, 'PASSWORD_TOO_LONG', 'New password must be at most 128 characters.');
    }
    if (currentPassword === newPassword) {
      throw new DomainError(400, 'PASSWORD_UNCHANGED', 'New password must differ from current password.');
    }
    if (currentPassword.length > 128) {
      throw new DomainError(401, 'INVALID_CREDENTIALS', 'Current password is incorrect.');
    }

    const userRow = (await db.queryOne('SELECT * FROM users WHERE id = ?', [authUser.id]));
    if (!userRow || !verifyPassword(currentPassword, userRow.password_hash)) {
      throw new DomainError(401, 'INVALID_CREDENTIALS', 'Current password is incorrect.');
    }

    const now = new Date().toISOString();
    const newHash = hashPassword(newPassword);
    await db.transaction(async (db) => {
      (await db.execute('UPDATE users SET password_hash = ?, updated_at = ? WHERE id = ?', [newHash,
        now,
        userRow.id,]));
      // Revoke all existing refresh tokens so prior sessions cannot silently refresh
      (await db.execute('UPDATE refresh_tokens SET revoked_at = ? WHERE user_id = ? AND revoked_at IS NULL', [now,
        userRow.id,]));
    });

    const tokens = await issueSessionTokens(db, env, userRow);
    return reply.code(200).send({
      ok: true,
      user: {
        id: userRow.id,
        email: userRow.email,
        displayName: userRow.display_name,
        isGuest: false,
      },
      ...tokens,
    });
  });
}
