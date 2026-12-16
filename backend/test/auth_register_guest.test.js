import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { buildApp } from '../src/app.js';
import { DEMO_PASSWORD } from '../src/db/seed.js';
import { resetLoginRateLimits, GUEST_WORKSPACE_ID } from '../src/security/rbac.js';

async function createTestApp() {
  resetLoginRateLimits();
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'smart-inv-auth-guest-'));
  const app = await buildApp({
    dbPath: path.join(tmpDir, 'test.db'),
    uploadDir: path.join(tmpDir, 'uploads'),
    jwtSecret: 'test-auth-guest-secret-32-chars-minimum-key',
    seedDemo: true,
    logger: false,
  });
  return {
    app,
    cleanup: async () => {
      await app.close();
      fs.rmSync(tmpDir, { recursive: true, force: true });
    },
  };
}

async function req(app, method, url, { token, workspaceId, body, headers = {} } = {}) {
  const res = await app.inject({
    method,
    url,
    headers: {
      ...(token ? { authorization: `Bearer ${token}` } : {}),
      ...(workspaceId ? { 'x-workspace-id': workspaceId } : {}),
      ...headers,
    },
    payload: body,
  });
  let parsed = null;
  try {
    parsed = res.json();
  } catch {
    parsed = res.body;
  }
  return { status: res.statusCode, body: parsed };
}

test('Registration: creates user + personal workspace, validates input, prevents duplicate emails, and isolates tenant data', async () => {
  const { app, cleanup } = await createTestApp();
  try {
    // 1. Validation failures
    const badName = await req(app, 'POST', '/api/v1/auth/register', {
      body: { fullName: 'A', email: 'new@example.com', password: 'Password123!', confirmPassword: 'Password123!' },
    });
    assert.equal(badName.status, 400);
    assert.equal(badName.body.error, 'INVALID_NAME');

    const badEmail = await req(app, 'POST', '/api/v1/auth/register', {
      body: { fullName: 'Jordan Lee', email: 'not-an-email', password: 'Password123!', confirmPassword: 'Password123!' },
    });
    assert.equal(badEmail.status, 400);
    assert.equal(badEmail.body.error, 'INVALID_EMAIL');

    const weakPw = await req(app, 'POST', '/api/v1/auth/register', {
      body: { fullName: 'Jordan Lee', email: 'jordan@example.com', password: 'short', confirmPassword: 'short' },
    });
    assert.equal(weakPw.status, 400);
    assert.equal(weakPw.body.error, 'WEAK_PASSWORD');

    const mismatch = await req(app, 'POST', '/api/v1/auth/register', {
      body: { fullName: 'Jordan Lee', email: 'jordan@example.com', password: 'Password123!', confirmPassword: 'DifferentPassword!' },
    });
    assert.equal(mismatch.status, 400);
    assert.equal(mismatch.body.error, 'PASSWORD_MISMATCH');

    // 2. Successful registration
    const reg = await req(app, 'POST', '/api/v1/auth/register', {
      body: {
        fullName: 'Jordan Lee',
        email: 'Jordan.Lee@Example.com',
        password: 'RegisterPass2026!',
        confirmPassword: 'RegisterPass2026!',
      },
    });
    assert.equal(reg.status, 201);
    assert.equal(reg.body.user.email, 'jordan.lee@example.com');
    assert.equal(reg.body.user.displayName, 'Jordan Lee');
    assert.equal(reg.body.user.isGuest, false);
    assert.ok(reg.body.accessToken);
    assert.ok(reg.body.refreshToken);
    assert.equal(reg.body.workspaces.length, 1);
    const personalWsId = reg.body.workspaces[0].id;
    assert.equal(reg.body.workspaces[0].role, 'OWNER');

    // 3. Duplicate email prevention (case-insensitive)
    const dup = await req(app, 'POST', '/api/v1/auth/register', {
      body: {
        fullName: 'Duplicate User',
        email: 'JORDAN.LEE@example.com',
        password: 'AnotherPass2026!',
        confirmPassword: 'AnotherPass2026!',
      },
    });
    assert.equal(dup.status, 409);
    assert.equal(dup.body.error, 'EMAIL_EXISTS');

    // 4. Newly registered user has starter warehouse/location/category and can transact immediately
    const whRes = await req(app, 'GET', '/api/v1/warehouses', {
      token: reg.body.accessToken,
      workspaceId: personalWsId,
    });
    assert.equal(whRes.status, 200);
    assert.equal(whRes.body.warehouses.length, 1);
    assert.equal(whRes.body.locations.length, 1);

    // 5. Strict tenant isolation: newly registered user cannot access ws_apex or ws_guest_demo
    const crossApex = await req(app, 'GET', '/api/v1/products', {
      token: reg.body.accessToken,
      workspaceId: 'ws_apex',
    });
    assert.equal(crossApex.status, 403);

    const crossGuest = await req(app, 'GET', '/api/v1/products', {
      token: reg.body.accessToken,
      workspaceId: GUEST_WORKSPACE_ID,
    });
    assert.equal(crossGuest.status, 403);

    // 6. Newly registered user can sign in with their credentials via /auth/login
    const loginRes = await req(app, 'POST', '/api/v1/auth/login', {
      body: { email: 'jordan.lee@example.com', password: 'RegisterPass2026!' },
    });
    assert.equal(loginRes.status, 200);
    assert.equal(loginRes.body.workspaces.length, 1);
    assert.equal(loginRes.body.workspaces[0].id, personalWsId);
  } finally {
    await cleanup();
  }
});

test('Guest Access: isolated Demo Workspace with sample data, read-only enforcement across all mutations, and zero access to real tenants', async () => {
  const { app, cleanup } = await createTestApp();
  try {
    // 1. Continue as Guest (no credentials required)
    const guestRes = await req(app, 'POST', '/api/v1/auth/guest');
    assert.equal(guestRes.status, 200);
    assert.equal(guestRes.body.user.isGuest, true);
    assert.equal(guestRes.body.guestMode.readOnly, true);
    assert.equal(guestRes.body.guestMode.demoWorkspaceId, GUEST_WORKSPACE_ID);
    assert.equal(guestRes.body.workspaces.length, 1);
    assert.equal(guestRes.body.workspaces[0].id, GUEST_WORKSPACE_ID);

    const guestToken = guestRes.body.accessToken;

    // 2. Guest can read populated demo inventory, dashboard, sync/pull, and balances CSV
    const prodRes = await req(app, 'GET', '/api/v1/products', {
      token: guestToken,
      workspaceId: GUEST_WORKSPACE_ID,
    });
    assert.equal(prodRes.status, 200);
    assert.ok(prodRes.body.products.length >= 3);

    const dashRes = await req(app, 'GET', '/api/v1/reports/dashboard', {
      token: guestToken,
      workspaceId: GUEST_WORKSPACE_ID,
    });
    assert.equal(dashRes.status, 200);
    assert.ok(dashRes.body.kpis.totalProducts >= 3);

    const pullRes = await req(app, 'GET', '/api/v1/sync/pull', {
      token: guestToken,
      workspaceId: GUEST_WORKSPACE_ID,
    });
    assert.equal(pullRes.status, 200);
    assert.ok(pullRes.body.products.length >= 3);
    assert.ok(pullRes.body.balances.length >= 3);

    // 3. Guest CANNOT access real users' workspaces (ws_apex, ws_legacy)
    const leakApex = await req(app, 'GET', '/api/v1/products', {
      token: guestToken,
      workspaceId: 'ws_apex',
    });
    assert.equal(leakApex.status, 403);
    assert.equal(leakApex.body.error, 'GUEST_WORKSPACE_ISOLATED');

    const leakLegacy = await req(app, 'GET', '/api/v1/inventory/balances', {
      token: guestToken,
      workspaceId: 'ws_legacy',
    });
    assert.equal(leakLegacy.status, 403);
    assert.equal(leakLegacy.body.error, 'GUEST_WORKSPACE_ISOLATED');

    // 4. Guest CANNOT mutate anything (server-side read-only enforcement)
    const createProd = await req(app, 'POST', '/api/v1/products', {
      token: guestToken,
      workspaceId: GUEST_WORKSPACE_ID,
      body: { sku: 'HACK-1', name: 'Injected', categoryId: 'cat_demo_med', baseUnitId: 'uom_ea' },
    });
    assert.equal(createProd.status, 403);
    assert.equal(createProd.body.error, 'GUEST_READ_ONLY');

    const moveStock = await req(app, 'POST', '/api/v1/inventory/movements', {
      token: guestToken,
      workspaceId: GUEST_WORKSPACE_ID,
      body: { transactionType: 'STOCK_IN', productId: 'prod_demo_pack', locationId: 'loc_demo_shelf', quantity: '5', unitId: 'uom_ea' },
    });
    assert.equal(moveStock.status, 403);
    assert.equal(moveStock.body.error, 'GUEST_READ_ONLY');

    const syncPush = await req(app, 'POST', '/api/v1/sync/mutations', {
      token: guestToken,
      workspaceId: GUEST_WORKSPACE_ID,
      headers: { 'idempotency-key': 'idem_guest_1', 'x-payload-hash': 'a'.repeat(64) },
      body: { operationType: 'STOCK_IN', payload: {} },
    });
    assert.equal(syncPush.status, 403);
    assert.equal(syncPush.body.error, 'GUEST_READ_ONLY');

    const createWs = await req(app, 'POST', '/api/v1/workspaces', {
      token: guestToken,
      body: { name: 'Guest Rogue Workspace' },
    });
    assert.equal(createWs.status, 403);
    assert.equal(createWs.body.error, 'GUEST_READ_ONLY');

    const changePw = await req(app, 'POST', '/api/v1/auth/change-password', {
      token: guestToken,
      body: { currentPassword: DEMO_PASSWORD, newPassword: 'NewPassword123!' },
    });
    assert.equal(changePw.status, 403);
    assert.equal(changePw.body.error, 'GUEST_READ_ONLY');

    const auditBlocked = await req(app, 'GET', '/api/v1/audit-logs', {
      token: guestToken,
      workspaceId: GUEST_WORKSPACE_ID,
    });
    assert.equal(auditBlocked.status, 403);
    assert.equal(auditBlocked.body.error, 'GUEST_READ_ONLY');

    // 5. Direct password login into guest account is blocked
    const directGuestLogin = await req(app, 'POST', '/api/v1/auth/login', {
      body: { email: 'guest@demo.smartinventory.app', password: DEMO_PASSWORD },
    });
    assert.equal(directGuestLogin.status, 401);

    // 6. Refresh preserves isGuest flag and logout revokes refresh token
    const refreshed = await req(app, 'POST', '/api/v1/auth/refresh', {
      body: { refreshToken: guestRes.body.refreshToken },
    });
    assert.equal(refreshed.status, 200);
    assert.equal(refreshed.body.user.isGuest, true);

    const logout = await req(app, 'POST', '/api/v1/auth/logout', {
      body: { refreshToken: refreshed.body.refreshToken },
    });
    assert.equal(logout.status, 200);

    const replayRefresh = await req(app, 'POST', '/api/v1/auth/refresh', {
      body: { refreshToken: refreshed.body.refreshToken },
    });
    assert.equal(replayRefresh.status, 401);
  } finally {
    await cleanup();
  }
});
