import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { buildApp } from '../src/app.js';
import { DEMO_PASSWORD } from '../src/db/seed.js';
import {
  checkLoginRateLimit,
  getLoginRateLimitBucketCount,
  GUEST_USER_ID,
  GUEST_WORKSPACE_ID,
  pruneLoginRateLimits,
  resetLoginRateLimits,
} from '../src/security/rbac.js';

async function createTempApp(envOverrides = {}) {
  resetLoginRateLimits();
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'smart-inv-remed-'));
  const dbPath = path.join(tmpDir, 'test.db');
  const uploadDir = path.join(tmpDir, 'uploads');
  const app = await buildApp({
    dbPath,
    uploadDir,
    ...envOverrides,
  });
  return {
    app,
    cleanup: async () => {
      await app.close();
      fs.rmSync(tmpDir, { recursive: true, force: true });
    },
  };
}

async function loginAs(app, email, password = DEMO_PASSWORD) {
  const res = await app.inject({
    method: 'POST',
    url: '/api/v1/auth/login',
    payload: { email, password },
  });
  assert.equal(res.statusCode, 200);
  return res.json();
}

test('SEC-01: logout immediately revokes access token (by refreshToken or Bearer header alone)', async () => {
  const { app, cleanup } = await createTempApp();
  try {
    // 1. Logout with refreshToken in body revokes paired JWT access token immediately
    const sessionA = await loginAs(app, 'owner@smartinventory.app');
    const meBefore = await app.inject({
      method: 'GET',
      url: '/api/v1/auth/me',
      headers: { authorization: `Bearer ${sessionA.accessToken}` },
    });
    assert.equal(meBefore.statusCode, 200);

    const logoutA = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/logout',
      payload: { refreshToken: sessionA.refreshToken },
    });
    assert.equal(logoutA.statusCode, 200);

    const meAfterLogoutA = await app.inject({
      method: 'GET',
      url: '/api/v1/auth/me',
      headers: { authorization: `Bearer ${sessionA.accessToken}` },
    });
    assert.equal(meAfterLogoutA.statusCode, 401);
    assert.equal(meAfterLogoutA.json().error, 'TOKEN_REVOKED');

    // 2. Logout with Bearer header ONLY (no refreshToken in body) revokes BOTH access & refresh tokens
    const sessionB = await loginAs(app, 'owner@smartinventory.app');
    const logoutB = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/logout',
      headers: { authorization: `Bearer ${sessionB.accessToken}` },
      payload: {},
    });
    assert.equal(logoutB.statusCode, 200);

    const meAfterLogoutB = await app.inject({
      method: 'GET',
      url: '/api/v1/auth/me',
      headers: { authorization: `Bearer ${sessionB.accessToken}` },
    });
    assert.equal(meAfterLogoutB.statusCode, 401);
    assert.equal(meAfterLogoutB.json().error, 'TOKEN_REVOKED');

    const refreshAfterLogoutB = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: sessionB.refreshToken },
    });
    assert.equal(refreshAfterLogoutB.statusCode, 401);
  } finally {
    await cleanup();
  }
});

test('SEC-01: password change immediately revokes all prior access tokens across sessions while new token works', async () => {
  const { app, cleanup } = await createTempApp();
  try {
    const device1 = await loginAs(app, 'manager@smartinventory.app');
    const device2 = await loginAs(app, 'manager@smartinventory.app');

    const changeRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/change-password',
      headers: { authorization: `Bearer ${device1.accessToken}` },
      payload: {
        currentPassword: DEMO_PASSWORD,
        newPassword: 'RotatedStrongPassword99!',
      },
    });
    assert.equal(changeRes.statusCode, 200);
    const fresh = changeRes.json();
    assert.ok(fresh.accessToken);

    // Both pre-change access tokens must be rejected immediately
    const oldDevice1Me = await app.inject({
      method: 'GET',
      url: '/api/v1/auth/me',
      headers: { authorization: `Bearer ${device1.accessToken}` },
    });
    assert.equal(oldDevice1Me.statusCode, 401);
    assert.equal(oldDevice1Me.json().error, 'TOKEN_REVOKED');

    const oldDevice2Me = await app.inject({
      method: 'GET',
      url: '/api/v1/auth/me',
      headers: { authorization: `Bearer ${device2.accessToken}` },
    });
    assert.equal(oldDevice2Me.statusCode, 401);
    assert.equal(oldDevice2Me.json().error, 'TOKEN_REVOKED');

    // Newly issued token works immediately
    const newMe = await app.inject({
      method: 'GET',
      url: '/api/v1/auth/me',
      headers: { authorization: `Bearer ${fresh.accessToken}` },
    });
    assert.equal(newMe.statusCode, 200);
  } finally {
    await cleanup();
  }
});

test('SEC-03: /auth/guest is disabled in production and does not auto-seed guest demo data', async () => {
  const { app, cleanup } = await createTempApp({
    nodeEnv: 'production',
    jwtSecret: 'prod-test-strong-random-jwt-secret-key-minimum-32-chars-2026',
    corsOrigin: 'https://admin.example.com',
  });
  try {
    const res = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/guest',
    });
    assert.equal(res.statusCode, 403);
    assert.equal(res.json().error, 'GUEST_DISABLED');

    const guestUser = app.db.prepare('SELECT id FROM users WHERE id = ?').get(GUEST_USER_ID);
    const guestWs = app.db.prepare('SELECT id FROM workspaces WHERE id = ?').get(GUEST_WORKSPACE_ID);
    assert.equal(guestUser, undefined);
    assert.equal(guestWs, undefined);
  } finally {
    await cleanup();
  }
});

test('SEC-04: rate limiter prunes expired entries and throttles /auth/refresh and /auth/change-password', async () => {
  resetLoginRateLimits();
  const t0 = 1_700_000_000_000;
  for (let i = 0; i < 40; i += 1) {
    checkLoginRateLimit(`ip-${i}`, 20, 60_000, t0);
  }
  assert.equal(getLoginRateLimitBucketCount(), 40);

  // Advance past sliding window and verify expired keys are pruned
  const removed = pruneLoginRateLimits(t0 + 61_000);
  assert.equal(removed, 40);
  assert.equal(getLoginRateLimitBucketCount(), 0);

  const { app, cleanup } = await createTempApp();
  try {
    // /auth/refresh allows legitimate requests and throttles brute-force storms (30/min)
    const session = await loginAs(app, 'staff@smartinventory.app');
    const validRefresh = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: session.refreshToken },
    });
    assert.equal(validRefresh.statusCode, 200);
    const activeToken = validRefresh.json().accessToken;

    let refresh429 = false;
    for (let i = 0; i < 35; i += 1) {
      const r = await app.inject({
        method: 'POST',
        url: '/api/v1/auth/refresh',
        payload: { refreshToken: `rft_invalid_${i}` },
      });
      if (r.statusCode === 429) {
        refresh429 = true;
        break;
      }
    }
    assert.equal(refresh429, true, 'Expected /auth/refresh to return 429 after limit');

    // /auth/change-password throttles repeated failed attempts (10/min)
    let changePw429 = false;
    for (let i = 0; i < 12; i += 1) {
      const r = await app.inject({
        method: 'POST',
        url: '/api/v1/auth/change-password',
        headers: { authorization: `Bearer ${activeToken}` },
        payload: {
          currentPassword: 'WrongPassword123!',
          newPassword: 'AnotherStrongPassword99!',
        },
      });
      if (r.statusCode === 429) {
        changePw429 = true;
        break;
      }
    }
    assert.equal(changePw429, true, 'Expected /auth/change-password to return 429 after limit');
  } finally {
    await cleanup();
  }
});

test('Password max-length (128 chars) enforced on /auth/login and /auth/change-password', async () => {
  const { app, cleanup } = await createTempApp();
  try {
    const overlong = 'A'.repeat(129);

    // /auth/login fast-fails with 401 INVALID_CREDENTIALS for >128 char passwords
    const loginRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'owner@smartinventory.app', password: overlong },
    });
    assert.equal(loginRes.statusCode, 401);
    assert.equal(loginRes.json().error, 'INVALID_CREDENTIALS');

    // Register a fresh user to test /auth/change-password bounds
    const reg = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/register',
      payload: {
        fullName: 'Bounds Tester',
        email: 'bounds.tester@smartinventory.app',
        password: 'ValidPassword123!',
        confirmPassword: 'ValidPassword123!',
      },
    });
    assert.equal(reg.statusCode, 201);
    const token = reg.json().accessToken;

    const tooLongNew = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/change-password',
      headers: { authorization: `Bearer ${token}` },
      payload: { currentPassword: 'ValidPassword123!', newPassword: overlong },
    });
    assert.equal(tooLongNew.statusCode, 400);
    assert.equal(tooLongNew.json().error, 'PASSWORD_TOO_LONG');

    const tooLongCurrent = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/change-password',
      headers: { authorization: `Bearer ${token}` },
      payload: { currentPassword: overlong, newPassword: 'AnotherValidPassword123!' },
    });
    assert.equal(tooLongCurrent.statusCode, 401);
    assert.equal(tooLongCurrent.json().error, 'INVALID_CREDENTIALS');
  } finally {
    await cleanup();
  }
});
