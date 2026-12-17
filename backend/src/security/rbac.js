import { DomainError } from '../domain/quantityMath.js';
import { verifyJwt, generateId } from './crypto.js';
import { cloneRow } from '../db/connection.js';

export const BUILT_IN_PERMISSIONS = Object.freeze({
  OWNER: new Set(['*']),
  ADMIN: new Set([
    'workspace:read',
    'member:manage',
    'catalog:read',
    'catalog:write',
    'warehouse:write',
    'inventory:read',
    'inventory:move',
    'inventory:reserve',
    'disposal:request',
    'disposal:approve',
    'reversal:post',
    'batch:quarantine',
    'transfer:manage',
    'transfer:variance_approve',
    'audit:read',
    'reports:read',
    'upload:write',
  ]),
  MANAGER: new Set([
    'workspace:read',
    'catalog:read',
    'catalog:write',
    'warehouse:write',
    'inventory:read',
    'inventory:move',
    'inventory:reserve',
    'disposal:request',
    'disposal:approve',
    'reversal:post',
    'batch:quarantine',
    'transfer:manage',
    'transfer:variance_approve',
    'reports:read',
    'upload:write',
  ]),
  STAFF: new Set([
    'workspace:read',
    'catalog:read',
    'inventory:read',
    'inventory:move',
    'inventory:reserve',
    'disposal:request',
    'transfer:manage',
    'reports:read',
    'upload:write',
  ]),
});

// Explicit allowlist of assignable custom-role permissions (excludes OWNER-exclusive *, workspace:archive, role:manage)
export const VALID_CUSTOM_PERMISSIONS = Object.freeze(
  new Set([
    'workspace:read',
    'member:manage',
    'catalog:read',
    'catalog:write',
    'warehouse:write',
    'inventory:read',
    'inventory:move',
    'inventory:reserve',
    'disposal:request',
    'disposal:approve',
    'reversal:post',
    'batch:quarantine',
    'transfer:manage',
    'transfer:variance_approve',
    'audit:read',
    'reports:read',
    'upload:write',
  ]),
);

export function roleHasPermission(role, permission, customPermissions = []) {
  const builtIn = BUILT_IN_PERMISSIONS[role];
  if (builtIn && (builtIn.has('*') || builtIn.has(permission))) {
    return true;
  }
  return Array.isArray(customPermissions) && customPermissions.includes(permission);
}

// SEC-04: Bounded sliding-window in-memory rate limiter with automatic expiry pruning
const MAX_RATE_LIMIT_BUCKETS = 10_000;
const PRUNE_CHECK_INTERVAL = 64;
const loginAttempts = new Map();
let rateLimitChecksSincePrune = 0;

export function pruneLoginRateLimits(now = Date.now()) {
  let removed = 0;
  for (const [key, entry] of loginAttempts.entries()) {
    const active = entry.timestamps.filter((ts) => now - ts < entry.windowMs);
    if (active.length === 0) {
      loginAttempts.delete(key);
      removed += 1;
    } else if (active.length !== entry.timestamps.length) {
      entry.timestamps = active;
    }
  }
  return removed;
}

export function getLoginRateLimitBucketCount() {
  return loginAttempts.size;
}

export function checkLoginRateLimit(key, maxAttempts = 20, windowMs = 60_000, now = Date.now()) {
  rateLimitChecksSincePrune += 1;
  if (
    rateLimitChecksSincePrune >= PRUNE_CHECK_INTERVAL ||
    loginAttempts.size >= MAX_RATE_LIMIT_BUCKETS
  ) {
    rateLimitChecksSincePrune = 0;
    pruneLoginRateLimits(now);
  }

  const existing = loginAttempts.get(key);
  const list = existing
    ? existing.timestamps.filter((ts) => now - ts < windowMs)
    : [];

  if (list.length >= maxAttempts) {
    loginAttempts.set(key, { timestamps: list, windowMs });
    throw new DomainError(429, 'RATE_LIMITED', 'Too many authentication attempts. Retry later.');
  }

  // Enforce strict upper bound on map cardinality to prevent unbounded memory growth
  if (!existing && loginAttempts.size >= MAX_RATE_LIMIT_BUCKETS) {
    const oldestKey = loginAttempts.keys().next().value;
    if (oldestKey !== undefined) {
      loginAttempts.delete(oldestKey);
    }
  }

  list.push(now);
  // Refresh insertion order for LRU-like eviction when at capacity
  if (existing) {
    loginAttempts.delete(key);
  }
  loginAttempts.set(key, { timestamps: list, windowMs });
}

export function resetLoginRateLimits() {
  loginAttempts.clear();
  rateLimitChecksSincePrune = 0;
}

export const GUEST_USER_ID = 'usr_guest_demo';
export const GUEST_WORKSPACE_ID = 'ws_guest_demo';
export const GUEST_READ_ONLY_PERMISSIONS = Object.freeze(
  new Set([
    'workspace:read',
    'catalog:read',
    'inventory:read',
    'reports:read',
  ]),
);

export function assertNotGuest(user) {
  if (user?.isGuest || user?.id === GUEST_USER_ID) {
    throw new DomainError(
      403,
      'GUEST_READ_ONLY',
      'Guest Demo Mode is read-only. Create a free account or sign in to modify data.',
    );
  }
}

export async function authenticateRequest(request, db, env) {
  const authHeader = request.headers.authorization || '';
  if (!authHeader.startsWith('Bearer ')) {
    throw new DomainError(401, 'UNAUTHORIZED', 'Missing or malformed Bearer access token.');
  }
  const token = authHeader.slice(7).trim();
  const payload = verifyJwt(token, env.jwtSecret);
  if (!payload || !payload.sub || typeof payload.sid !== 'string' || !payload.sid.trim()) {
    throw new DomainError(401, 'INVALID_TOKEN', 'Access token is invalid or expired.');
  }
  // Architecture A: Enforce cryptographic realm/audience and session-prefix isolation
  if (env.jwtAudience && payload.aud && payload.aud !== env.jwtAudience) {
    throw new DomainError(
      401,
      'INVALID_TOKEN_AUDIENCE',
      'Access token was issued for a different backend service.',
    );
  }
  if (
    env.sessionPrefix &&
    env.sessionPrefix !== 'rt' &&
    !payload.sid.startsWith(`${env.sessionPrefix}_`)
  ) {
    throw new DomainError(
      401,
      'INVALID_TOKEN_REALM',
      'Access token session does not belong to this backend realm.',
    );
  }
  const user = await db.queryOne(
    'SELECT id, email, display_name, is_active FROM users WHERE id = ?',
    [payload.sub],
  );
  if (!user || !user.is_active) {
    throw new DomainError(401, 'USER_DISABLED', 'User account is disabled or missing.');
  }
  // SEC-01: Verify live DB session binding (refresh_tokens.id).
  // Immediately rejects access tokens revoked via /auth/logout, /auth/change-password, or /auth/refresh rotation.
  const sessionRow = await db.queryOne(
    'SELECT id, revoked_at, expires_at FROM refresh_tokens WHERE id = ? AND user_id = ?',
    [payload.sid, user.id],
  );
  if (
    !sessionRow ||
    sessionRow.revoked_at !== null ||
    new Date(sessionRow.expires_at).getTime() <= Date.now()
  ) {
    throw new DomainError(
      401,
      'TOKEN_REVOKED',
      'Access token session has been revoked or expired. Please sign in again.',
    );
  }
  return {
    ...user,
    sessionId: payload.sid,
    isGuest: Boolean(payload.isGuest || user.id === GUEST_USER_ID),
  };
}

export async function resolveWorkspaceContext(request, db, env, { requireActive = true, permission = null } = {}) {
  const user = await authenticateRequest(request, db, env);
  const headerWs = request.headers['x-workspace-id'] ? String(request.headers['x-workspace-id']).trim() : null;
  const paramWs = request.params?.workspaceId ? String(request.params.workspaceId).trim() : null;
  const queryWs = request.query?.workspaceId ? String(request.query.workspaceId).trim() : null;

  if (headerWs && paramWs && headerWs !== paramWs) {
    throw new DomainError(
      400,
      'WORKSPACE_MISMATCH',
      'X-Workspace-Id header does not match route workspaceId parameter.',
    );
  }
  if (headerWs && queryWs && headerWs !== queryWs) {
    throw new DomainError(
      400,
      'WORKSPACE_MISMATCH',
      'X-Workspace-Id header does not match query workspaceId parameter.',
    );
  }
  const workspaceId = headerWs || paramWs || queryWs;

  if (!workspaceId || typeof workspaceId !== 'string') {
    throw new DomainError(400, 'MISSING_WORKSPACE_ID', 'X-Workspace-Id header or workspaceId parameter is required.');
  }

  // Server-side Guest Demo isolation & read-only enforcement
  if (user.isGuest) {
    if (workspaceId !== GUEST_WORKSPACE_ID) {
      throw new DomainError(
        403,
        'GUEST_WORKSPACE_ISOLATED',
        'Guest sessions are strictly isolated to the Demo Workspace.',
      );
    }
    const method = String(request.method || 'GET').toUpperCase();
    if (method !== 'GET' && method !== 'HEAD' && method !== 'OPTIONS') {
      throw new DomainError(
        403,
        'GUEST_READ_ONLY',
        'Guest Demo Mode is read-only. Create a free account or sign in to modify inventory.',
      );
    }
    if (permission && !GUEST_READ_ONLY_PERMISSIONS.has(permission)) {
      throw new DomainError(
        403,
        'GUEST_READ_ONLY',
        `Guest Demo Mode does not grant permission: ${permission}.`,
      );
    }
  }

  const workspace = await db.queryOne(
    'SELECT * FROM workspaces WHERE id = ?',
    [workspaceId],
  );
  if (!workspace) {
    throw new DomainError(404, 'WORKSPACE_NOT_FOUND', 'Workspace does not exist.');
  }

  // Enforce LIVE database ACTIVE membership (prevents revoked users using unexpired JWTs)
  const membership = await db.queryOne(
    `SELECT m.*, cr.permissions_json AS custom_permissions_json
     FROM workspace_memberships m
     LEFT JOIN custom_roles cr ON cr.id = m.custom_role_id
     WHERE m.workspace_id = ? AND m.user_id = ? AND m.status = 'ACTIVE'`,
    [workspaceId, user.id],
  );
  if (!membership) {
    throw new DomainError(403, 'MEMBERSHIP_REQUIRED', 'User is not an active member of this workspace.');
  }

  if (workspace.status === 'DELETED') {
    throw new DomainError(410, 'WORKSPACE_DELETED', 'Workspace has been permanently deleted (D27).');
  }
  if (requireActive && workspace.status === 'ARCHIVED') {
    throw new DomainError(423, 'WORKSPACE_ARCHIVED', 'Archived workspace is read-only (D27).');
  }

  let customPermissions = [];
  if (membership.custom_permissions_json) {
    try {
      customPermissions = JSON.parse(membership.custom_permissions_json);
    } catch {
      customPermissions = [];
    }
  }

  if (!user.isGuest && permission && !roleHasPermission(membership.role, permission, customPermissions)) {
    throw new DomainError(
      403,
      'FORBIDDEN',
      `Role ${membership.role} lacks required permission: ${permission}.`,
    );
  }

  return {
    user,
    workspace,
    membership,
    role: membership.role,
    customPermissions,
    isGuest: Boolean(user.isGuest),
  };
}

/**
 * Resolves and authorizes the caller's workspace membership (JWT + live DB session +
 * workspace existence/status + active membership + RBAC + Guest isolation), then runs
 * `handler(ctx, tx)` inside a single transaction-scoped RLS context using ONLY the
 * server-validated `ctx.workspace.id` and `ctx.user.id`.
 *
 * When `env.dbUseAppRole` is true on PostgreSQL, `withWorkspaceContext` executes
 * `SET LOCAL ROLE smart_inventory_app` and transaction-local `set_config(..., true)`
 * for `app.current_workspace_id` and `app.current_user_id` before any route SQL runs.
 */
export async function withAuthorizedWorkspace(
  request,
  db,
  env,
  options,
  handler,
) {
  const ctx = await resolveWorkspaceContext(request, db, env, options);
  return await db.withWorkspaceContext(
    {
      workspaceId: ctx.workspace.id,
      userId: ctx.user.id,
      asAppRole: Boolean(env.dbUseAppRole),
    },
    async (tx) => await handler(ctx, tx),
  );
}

export async function recordAudit(db, { workspaceId, actorUserId, actorRole, action, entityType, entityId, summary, metadata = {} }) {
  const id = generateId('aud');
  await db.execute(
    `INSERT INTO audit_logs (id, workspace_id, actor_user_id, actor_role, action, entity_type, entity_id, summary, metadata_json, created_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [
      id,
      workspaceId,
      actorUserId,
      actorRole,
      action,
      entityType,
      entityId,
      summary,
      JSON.stringify(metadata),
      new Date().toISOString(),
    ],
  );
  return id;
}

export async function createNotification(db, { workspaceId, type, severity = 'INFO', title, body, entityType = null, entityId = null }) {
  const id = generateId('notif');
  await db.execute(
    `INSERT INTO notifications (id, workspace_id, type, severity, title, body, entity_type, entity_id, created_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [id, workspaceId, type, severity, title, body, entityType, entityId, new Date().toISOString()],
  );
  return id;
}
