import test from 'node:test';
import assert from 'node:assert/strict';
import os from 'node:os';
import path from 'node:path';
import fs from 'node:fs';
import { buildAdminApp, buildUserApp } from '../src/app.js';
import { DEMO_PASSWORD } from '../src/db/seed.js';
import { canonicalPayloadHash } from '../src/security/crypto.js';
import { resetLoginRateLimits } from '../src/security/rbac.js';

async function createArchitectureAPair() {
  resetLoginRateLimits();
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'smart-inv-arch-a-'));
  const dbPath = path.join(tmpDir, 'shared_business.db');
  const uploadDir = path.join(tmpDir, 'uploads');

  const userApp = await buildUserApp({ dbPath, uploadDir, logger: false });
  const adminApp = await buildAdminApp({
    dbPath,
    uploadDir,
    seed: false,
    logger: false,
  });

  return {
    userApp,
    adminApp,
    cleanup: async () => {
      await Promise.allSettled([userApp.close(), adminApp.close()]);
      fs.rmSync(tmpDir, { recursive: true, force: true });
    },
  };
}

test('Architecture A: Health endpoints clearly identify USER_BACKEND vs ADMIN_BACKEND and isolated audiences', async () => {
  const { userApp, adminApp, cleanup } = await createArchitectureAPair();
  try {
    const userHealth = (await userApp.inject({ method: 'GET', url: '/api/v1/health' })).json();
    const adminHealth = (await adminApp.inject({ method: 'GET', url: '/api/v1/health' })).json();

    assert.equal(userHealth.service, 'smart-inventory-user-backend');
    assert.equal(userHealth.architecture, 'ARCHITECTURE_A');
    assert.equal(userHealth.architectureRole, 'USER_BACKEND');
    assert.equal(userHealth.authAudience, 'smart-inventory-user');

    assert.equal(adminHealth.service, 'smart-inventory-admin-backend');
    assert.equal(adminHealth.architecture, 'ARCHITECTURE_A');
    assert.equal(adminHealth.architectureRole, 'ADMIN_BACKEND');
    assert.equal(adminHealth.authAudience, 'smart-inventory-admin');
  } finally {
    await cleanup();
  }
});

test('Architecture A: User Backend excludes Admin-only REST APIs & Admin Backend excludes Mobile Sync APIs', async () => {
  const { userApp, adminApp, cleanup } = await createArchitectureAPair();
  try {
    const userOwner = (
      await userApp.inject({
        method: 'POST',
        url: '/api/v1/auth/login',
        payload: { email: 'owner@smartinventory.app', password: DEMO_PASSWORD },
      })
    ).json();

    const adminOwner = (
      await adminApp.inject({
        method: 'POST',
        url: '/api/v1/auth/login',
        payload: { email: 'owner@smartinventory.app', password: DEMO_PASSWORD },
      })
    ).json();

    const userHeaders = {
      authorization: `Bearer ${userOwner.accessToken}`,
      'x-workspace-id': 'ws_apex',
    };
    const adminHeaders = {
      authorization: `Bearer ${adminOwner.accessToken}`,
      'x-workspace-id': 'ws_apex',
    };

    // User Backend MUST NOT expose Admin-only REST governance endpoints
    const excludedAdminRoutes = [
      { method: 'GET', url: '/api/v1/admin/overview' },
      { method: 'GET', url: '/api/v1/audit-logs' },
      { method: 'GET', url: '/api/v1/workspaces/ws_apex/members' },
      { method: 'GET', url: '/api/v1/workspaces/ws_apex/custom-roles' },
      { method: 'PATCH', url: '/api/v1/workspaces/ws_apex/status', payload: { status: 'ARCHIVED' } },
    ];
    for (const route of excludedAdminRoutes) {
      const res = await userApp.inject({ ...route, headers: userHeaders });
      assert.equal(res.statusCode, 404, `Expected 404 on User Backend for ${route.method} ${route.url}`);
    }

    // User Backend MUST block audit CSV export (Admin Backend exclusive)
    const userAuditCsv = await userApp.inject({
      method: 'GET',
      url: '/api/v1/reports/export?type=audit',
      headers: userHeaders,
    });
    assert.equal(userAuditCsv.statusCode, 403);
    assert.equal(userAuditCsv.json().error, 'ADMIN_BACKEND_REQUIRED');

    // Admin Backend MUST serve Admin governance endpoints and audit CSV export
    const overviewRes = await adminApp.inject({
      method: 'GET',
      url: '/api/v1/admin/overview',
      headers: adminHeaders,
    });
    assert.equal(overviewRes.statusCode, 200);
    assert.equal(overviewRes.json().architecture, 'ARCHITECTURE_A');
    assert.ok(overviewRes.json().governance.activeMembers >= 1);

    const adminAuditCsv = await adminApp.inject({
      method: 'GET',
      url: '/api/v1/reports/export?type=audit',
      headers: adminHeaders,
    });
    assert.equal(adminAuditCsv.statusCode, 200);

    // Admin Backend MUST NOT expose mobile offline-sync routes
    const adminSyncPull = await adminApp.inject({
      method: 'GET',
      url: '/api/v1/sync/pull',
      headers: adminHeaders,
    });
    assert.equal(adminSyncPull.statusCode, 404);
  } finally {
    await cleanup();
  }
});

test('Architecture A: Independent Auth & Token Realm Isolation (User JWT/Refresh rejected on Admin Backend and vice versa)', async () => {
  const { userApp, adminApp, cleanup } = await createArchitectureAPair();
  try {
    const userLogin = (
      await userApp.inject({
        method: 'POST',
        url: '/api/v1/auth/login',
        payload: { email: 'owner@smartinventory.app', password: DEMO_PASSWORD },
      })
    ).json();

    const adminLogin = (
      await adminApp.inject({
        method: 'POST',
        url: '/api/v1/auth/login',
        payload: { email: 'owner@smartinventory.app', password: DEMO_PASSWORD },
      })
    ).json();

    // User JWT rejected by Admin Backend
    const userOnAdmin = await adminApp.inject({
      method: 'GET',
      url: '/api/v1/admin/overview',
      headers: {
        authorization: `Bearer ${userLogin.accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
    });
    assert.equal(userOnAdmin.statusCode, 401);

    // Admin JWT rejected by User Backend
    const adminOnUser = await userApp.inject({
      method: 'GET',
      url: '/api/v1/sync/pull',
      headers: {
        authorization: `Bearer ${adminLogin.accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
    });
    assert.equal(adminOnUser.statusCode, 401);

    // User Refresh Token rejected by Admin Backend
    const userRefreshOnAdmin = await adminApp.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: userLogin.refreshToken },
    });
    assert.equal(userRefreshOnAdmin.statusCode, 401);
    assert.equal(userRefreshOnAdmin.json().error, 'INVALID_REFRESH_TOKEN_REALM');

    // Admin Refresh Token rejected by User Backend
    const adminRefreshOnUser = await userApp.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: adminLogin.refreshToken },
    });
    assert.equal(adminRefreshOnUser.statusCode, 401);
    assert.equal(adminRefreshOnUser.json().error, 'INVALID_REFRESH_TOKEN_REALM');

    // Cross-realm logout does not revoke the other backend's session
    await adminApp.inject({
      method: 'POST',
      url: '/api/v1/auth/logout',
      payload: { refreshToken: userLogin.refreshToken },
    });
    const userStillValid = await userApp.inject({
      method: 'GET',
      url: '/api/v1/auth/me',
      headers: { authorization: `Bearer ${userLogin.accessToken}` },
    });
    assert.equal(userStillValid.statusCode, 200);
  } finally {
    await cleanup();
  }
});

test('Architecture A: Admin Backend enforces Admin/Management login gate (STAFF rejected at Admin login, allowed on User Backend)', async () => {
  const { userApp, adminApp, cleanup } = await createArchitectureAPair();
  try {
    // STAFF succeeds on User Backend
    const staffUserLogin = await userApp.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'staff@smartinventory.app', password: DEMO_PASSWORD },
    });
    assert.equal(staffUserLogin.statusCode, 200);

    // STAFF rejected on Independent Admin Backend
    const staffAdminLogin = await adminApp.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'staff@smartinventory.app', password: DEMO_PASSWORD },
    });
    assert.equal(staffAdminLogin.statusCode, 403);
    assert.equal(staffAdminLogin.json().error, 'ADMIN_ACCESS_REQUIRED');

    // MANAGER, ADMIN, OWNER succeed on Admin Backend
    for (const email of ['manager@smartinventory.app', 'admin@smartinventory.app', 'owner@smartinventory.app']) {
      const res = await adminApp.inject({
        method: 'POST',
        url: '/api/v1/auth/login',
        payload: { email, password: DEMO_PASSWORD },
      });
      assert.equal(res.statusCode, 200, `Expected ${email} to log into Admin Backend`);
    }
  } finally {
    await cleanup();
  }
});

test('Architecture A: Shared Business Database propagates User sync mutations to Admin Backend & live Admin revocations to User Backend', async () => {
  const { userApp, adminApp, cleanup } = await createArchitectureAPair();
  try {
    const staffOnUser = (
      await userApp.inject({
        method: 'POST',
        url: '/api/v1/auth/login',
        payload: { email: 'staff@smartinventory.app', password: DEMO_PASSWORD },
      })
    ).json();

    const ownerOnAdmin = (
      await adminApp.inject({
        method: 'POST',
        url: '/api/v1/auth/login',
        payload: { email: 'owner@smartinventory.app', password: DEMO_PASSWORD },
      })
    ).json();

    // 1. Mobile/User Backend submits an offline sync stock-in mutation
    const syncBody = {
      operationType: 'STOCK_IN',
      payload: {
        transactionType: 'STOCK_IN',
        productId: 'prod_gloves',
        locationId: 'loc_dry_b',
        quantityScaled: 7_000_000,
        reasonCode: 'SYNC_REPLENISHMENT',
        notes: 'Architecture A shared DB propagation test',
      },
    };
    const syncRes = await userApp.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: {
        authorization: `Bearer ${staffOnUser.accessToken}`,
        'x-workspace-id': 'ws_apex',
        'idempotency-key': 'idem-arch-a-0001',
        'x-payload-hash': canonicalPayloadHash(syncBody),
      },
      payload: syncBody,
    });
    assert.equal(syncRes.statusCode, 200);

    // 2. Independent Admin Backend immediately sees the new transaction in shared DB
    const adminTxRes = await adminApp.inject({
      method: 'GET',
      url: '/api/v1/inventory/transactions',
      headers: {
        authorization: `Bearer ${ownerOnAdmin.accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
    });
    assert.equal(adminTxRes.statusCode, 200);
    assert.ok(
      adminTxRes.json().transactions.some((t) =>
        String(t.notes || '').includes('Architecture A shared DB propagation test'),
      ),
    );

    // 3. Admin Backend revokes STAFF membership -> User Backend immediately blocks STAFF's unexpired JWT!
    const revokeRes = await adminApp.inject({
      method: 'PATCH',
      url: '/api/v1/workspaces/ws_apex/members/mem_apex_staff',
      headers: {
        authorization: `Bearer ${ownerOnAdmin.accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
      payload: { status: 'REVOKED' },
    });
    assert.equal(revokeRes.statusCode, 200);

    const blockedOnUser = await userApp.inject({
      method: 'GET',
      url: '/api/v1/sync/pull',
      headers: {
        authorization: `Bearer ${staffOnUser.accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
    });
    assert.equal(blockedOnUser.statusCode, 403);
    assert.equal(blockedOnUser.json().error, 'MEMBERSHIP_REQUIRED');
  } finally {
    await cleanup();
  }
});

test('Architecture A: Production fail-fast rejects identical USER_JWT_SECRET and ADMIN_JWT_SECRET', async () => {
  const sharedSecret = 'a-very-long-production-secret-that-is-reused-illegally-2026';
  await assert.rejects(
    async () =>
      buildAdminApp({
        nodeEnv: 'production',
        dbPath: ':memory:',
        userJwtSecret: sharedSecret,
        adminJwtSecret: sharedSecret,
        corsOrigin: 'https://admin.smartinventory.app',
      }),
    /SECURITY_CONFIG_ERROR.*distinct ADMIN_JWT_SECRET and USER_JWT_SECRET/,
  );
});

test('Architecture A: Admin Backend blocks GUEST login, blocks self-register, and blocks refresh after demotion to STAFF', async () => {
  const { adminApp, cleanup } = await createArchitectureAPair();
  try {
    // 1. GUEST must NEVER receive admin tokens on Admin Backend (even when guest demo is enabled)
    const guestRes = await adminApp.inject({
      method: 'POST',
      url: '/api/v1/auth/guest',
    });
    assert.equal(guestRes.statusCode, 403);
    assert.equal(guestRes.json().error, 'ADMIN_GUEST_FORBIDDEN');

    // 2. Self-registration is forbidden on Admin Backend (must use User Backend port 4000)
    const regRes = await adminApp.inject({
      method: 'POST',
      url: '/api/v1/auth/register',
      payload: {
        fullName: 'Unauthorized Admin Registrant',
        email: 'evil.admin.reg@example.com',
        password: 'StrongPassword123!',
        confirmPassword: 'StrongPassword123!',
      },
    });
    assert.equal(regRes.statusCode, 403);
    assert.equal(regRes.json().error, 'ADMIN_REGISTER_FORBIDDEN');

    // 3. Manager logs into Admin Backend, Owner demotes Manager to STAFF, Manager refresh is rejected 403
    const ownerOnAdmin = (
      await adminApp.inject({
        method: 'POST',
        url: '/api/v1/auth/login',
        payload: { email: 'owner@smartinventory.app', password: DEMO_PASSWORD },
      })
    ).json();
    const mgrOnAdmin = (
      await adminApp.inject({
        method: 'POST',
        url: '/api/v1/auth/login',
        payload: { email: 'manager@smartinventory.app', password: DEMO_PASSWORD },
      })
    ).json();

    const demoteRes = await adminApp.inject({
      method: 'PATCH',
      url: '/api/v1/workspaces/ws_apex/members/mem_apex_mgr',
      headers: {
        authorization: `Bearer ${ownerOnAdmin.accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
      payload: { role: 'STAFF' },
    });
    assert.equal(demoteRes.statusCode, 200);

    const refreshRes = await adminApp.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: mgrOnAdmin.refreshToken },
    });
    assert.equal(refreshRes.statusCode, 403);
    assert.equal(refreshRes.json().error, 'ADMIN_ACCESS_REQUIRED');
  } finally {
    await cleanup();
  }
});

