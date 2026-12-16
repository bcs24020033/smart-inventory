import { DomainError } from '../domain/quantityMath.js';
import {
  verifyPassword,
  signJwt,
  generateOpaqueToken,
  sha256Hex,
  generateId,
} from '../security/crypto.js';
import { authenticateRequest, checkLoginRateLimit } from '../security/rbac.js';
import { cloneRow, cloneRows } from '../db/connection.js';

function issueSessionTokens(db, env, user) {
  const accessToken = signJwt(
    { sub: user.id, email: user.email, name: user.display_name },
    env.jwtSecret,
    env.accessTokenTtlSeconds,
  );
  const refreshToken = generateOpaqueToken('rft');
  const now = new Date();
  const expiresAt = new Date(now.getTime() + env.refreshTokenTtlSeconds * 1000).toISOString();
  db.prepare(`
    INSERT INTO refresh_tokens (id, user_id, token_hash, expires_at, revoked_at, created_at)
    VALUES (?, ?, ?, ?, NULL, ?)
  `).run(generateId('rt'), user.id, sha256Hex(refreshToken), expiresAt, now.toISOString());

  return {
    accessToken,
    refreshToken,
    tokenType: 'Bearer',
    expiresIn: env.accessTokenTtlSeconds,
    expiresAt: new Date(now.getTime() + env.accessTokenTtlSeconds * 1000).toISOString(),
  };
}

function getUserWorkspaces(db, userId) {
  return cloneRows(
    db
      .prepare(`
        SELECT w.id, w.name, w.description, w.status, w.version,
               m.role, m.custom_role_id, m.status AS membership_status
        FROM workspace_memberships m
        JOIN workspaces w ON w.id = m.workspace_id
        WHERE m.user_id = ? AND m.status = 'ACTIVE' AND w.status != 'DELETED'
        ORDER BY w.created_at ASC
      `)
      .all(userId),
  );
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

    const user = cloneRow(
      db.prepare('SELECT * FROM users WHERE LOWER(email) = LOWER(?)').get(email),
    );
    if (!user || !user.is_active || !verifyPassword(password, user.password_hash)) {
      throw new DomainError(401, 'INVALID_CREDENTIALS', 'Invalid email or password.');
    }

    const tokens = issueSessionTokens(db, env, user);
    const workspaces = getUserWorkspaces(db, user.id);

    return reply.code(200).send({
      user: {
        id: user.id,
        email: user.email,
        displayName: user.display_name,
      },
      ...tokens,
      workspaces,
    });
  });

  app.post('/api/v1/auth/refresh', async (request, reply) => {
    const refreshToken = String(request.body?.refreshToken || '').trim();
    if (!refreshToken) {
      throw new DomainError(400, 'MISSING_REFRESH_TOKEN', 'refreshToken is required.');
    }
    const tokenHash = sha256Hex(refreshToken);
    const stored = cloneRow(
      db.prepare('SELECT * FROM refresh_tokens WHERE token_hash = ?').get(tokenHash),
    );
    if (!stored || stored.revoked_at || new Date(stored.expires_at).getTime() <= Date.now()) {
      throw new DomainError(401, 'INVALID_REFRESH_TOKEN', 'Refresh token is expired or revoked.');
    }
    const user = cloneRow(
      db.prepare('SELECT id, email, display_name, is_active FROM users WHERE id = ?').get(stored.user_id),
    );
    if (!user || !user.is_active) {
      throw new DomainError(401, 'USER_DISABLED', 'User account is disabled.');
    }

    // Rotate refresh token (revoke old, issue new)
    db.prepare('UPDATE refresh_tokens SET revoked_at = ? WHERE id = ?').run(
      new Date().toISOString(),
      stored.id,
    );

    const tokens = issueSessionTokens(db, env, user);
    return reply.code(200).send({
      user: {
        id: user.id,
        email: user.email,
        displayName: user.display_name,
      },
      ...tokens,
    });
  });

  app.post('/api/v1/auth/logout', async (request, reply) => {
    const refreshToken = String(request.body?.refreshToken || '').trim();
    if (refreshToken) {
      db.prepare('UPDATE refresh_tokens SET revoked_at = ? WHERE token_hash = ?').run(
        new Date().toISOString(),
        sha256Hex(refreshToken),
      );
    }
    return reply.code(200).send({ ok: true });
  });

  app.get('/api/v1/auth/me', async (request, reply) => {
    const user = authenticateRequest(request, db, env);
    const workspaces = getUserWorkspaces(db, user.id);
    return reply.code(200).send({
      user: {
        id: user.id,
        email: user.email,
        displayName: user.display_name,
      },
      workspaces,
    });
  });
}
