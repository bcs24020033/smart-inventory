import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { PGlite } from '@electric-sql/pglite';
import { PostgresDatabaseAdapter } from '../src/db/databaseAdapter.js';
import { runPostgresMigrations } from '../src/db/migrationRunner.js';
import { buildUserApp, buildAdminApp } from '../src/app.js';
import { DEMO_PASSWORD } from '../src/db/seed.js';
import { canonicalPayloadHash } from '../src/security/crypto.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, '..', '..');
const proposed005Path = path.join(
  repoRoot,
  'docs',
  'final_security',
  'proposed_005_workspaces_owner_rls_policy.sql',
);

const TINY_PNG_BASE64 =
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

async function setupIsolatedPgWithProposed005() {
  const pg = new PGlite();
  const db = new PostgresDatabaseAdapter(pg, { isPglite: true });
  await runPostgresMigrations(db);
  const proposed005Sql = fs.readFileSync(proposed005Path, 'utf8');
  await db.execRaw(proposed005Sql);
  return { pg, db };
}

/**
 * Wraps a PostgresDatabaseAdapter so every `withWorkspaceContext` call asserts
 * that PostgreSQL actually switched to `smart_inventory_app` and set both
 * transaction-local GUCs, and records every invocation for test assertions.
 */
function instrumentRlsAdapter(db) {
  const calls = [];
  const original = db.withWorkspaceContext.bind(db);
  db.withWorkspaceContext = async (ctx, fn) => {
    return await original(ctx, async (tx) => {
      const probe = await tx.queryOne(`
        SELECT current_user AS active_role,
               current_setting('app.current_workspace_id', true) AS ws_ctx,
               current_setting('app.current_user_id', true) AS user_ctx
      `);
      calls.push({
        requestedWorkspaceId: ctx.workspaceId,
        requestedUserId: ctx.userId,
        asAppRole: Boolean(ctx.asAppRole),
        activeRole: probe.active_role,
        wsCtx: probe.ws_ctx,
        userCtx: probe.user_ctx,
      });
      return await fn(tx);
    });
  };
  return calls;
}

test('SEC-ST-003 (RLS-DEF-002): User Backend enforces smart_inventory_app RLS across catalog, inventory, reports, uploads, offline sync idempotency, client-context tampering, and GUEST isolation', async () => {
  const tmpUploadDir = fs.mkdtempSync(path.join(os.tmpdir(), 'smart-inv-rls-user-'));
  const { db } = await setupIsolatedPgWithProposed005();
  const rlsCalls = instrumentRlsAdapter(db);

  const userApp = await buildUserApp({
    dbDriver: 'postgres',
    dbAdapter: db,
    dbUseAppRole: true,
    seed: true,
    enableGuestDemo: true,
    uploadDir: tmpUploadDir,
    userJwtSecret: 'rls-test-user-secret-at-least-32-chars-0001',
    adminJwtSecret: 'rls-test-admin-secret-at-least-32-chars-0002',
  });

  try {
    // 1. Authenticate Workspace A owner (ws_alpha) & create isolated Workspace B (ws_beta)
    const loginA = await userApp.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'owner@smartinventory.app', password: DEMO_PASSWORD },
    });
    assert.equal(loginA.statusCode, 200);
    const tokenA = loginA.json().accessToken;
    const userAId = loginA.json().user.id;
    const wsAId = loginA.json().workspaces.find((w) => w.id === 'ws_apex').id;

    const regB = await userApp.inject({
      method: 'POST',
      url: '/api/v1/auth/register',
      payload: {
        email: 'tenant-b@smartinventory.dev',
        displayName: 'Tenant B Owner',
        password: 'Password123!',
        workspaceName: 'Tenant B Warehouse',
      },
    });
    assert.equal(regB.statusCode, 201);
    const tokenB = regB.json().accessToken;
    const wsBId = regB.json().workspaces[0].id;

    // Seed a category & product in Workspace B under RLS
    const catBRes = await userApp.inject({
      method: 'POST',
      url: '/api/v1/categories',
      headers: { authorization: `Bearer ${tokenB}`, 'x-workspace-id': wsBId },
      payload: { name: 'Secret Tenant B Category' },
    });
    assert.equal(catBRes.statusCode, 201);
    const catBId = catBRes.json().category.id;

    const prodBRes = await userApp.inject({
      method: 'POST',
      url: '/api/v1/products',
      headers: { authorization: `Bearer ${tokenB}`, 'x-workspace-id': wsBId },
      payload: {
        sku: 'TB-SECRET-01',
        name: 'Tenant B Confidential Item',
        categoryId: catBId,
        baseUnitId: 'uom_ea',
      },
    });
    assert.equal(prodBRes.statusCode, 201);
    const prodBId = prodBRes.json().product.id;

    // 2. Verify every workspace-scoped User Backend route executes under `smart_inventory_app`
    rlsCalls.length = 0;

    const productsARes = await userApp.inject({
      method: 'GET',
      url: '/api/v1/products',
      headers: { authorization: `Bearer ${tokenA}`, 'x-workspace-id': wsAId },
    });
    assert.equal(productsARes.statusCode, 200);
    assert.equal(
      productsARes.json().products.some((p) => p.id === prodBId),
      false,
      'Workspace A must never see Workspace B products',
    );

    const whARes = await userApp.inject({
      method: 'GET',
      url: '/api/v1/warehouses',
      headers: { authorization: `Bearer ${tokenA}`, 'x-workspace-id': wsAId },
    });
    assert.equal(whARes.statusCode, 200);
    const locAId = whARes.json().locations[0].id;
    const nonBatchProdA = productsARes
      .json()
      .products.find((p) => !p.batch_tracking_enabled);
    assert.ok(nonBatchProdA, 'Seeded non-batch product should exist in wsA');

    const balancesARes = await userApp.inject({
      method: 'GET',
      url: '/api/v1/inventory/balances',
      headers: { authorization: `Bearer ${tokenA}`, 'x-workspace-id': wsAId },
    });
    assert.equal(balancesARes.statusCode, 200);

    const dashARes = await userApp.inject({
      method: 'GET',
      url: '/api/v1/reports/dashboard',
      headers: { authorization: `Bearer ${tokenA}`, 'x-workspace-id': wsAId },
    });
    assert.equal(dashARes.statusCode, 200);

    const notifARes = await userApp.inject({
      method: 'GET',
      url: '/api/v1/notifications',
      headers: { authorization: `Bearer ${tokenA}`, 'x-workspace-id': wsAId },
    });
    assert.equal(notifARes.statusCode, 200);

    // Upload image + authenticated Bearer fetch under RLS
    const uploadRes = await userApp.inject({
      method: 'POST',
      url: '/api/v1/uploads/images',
      headers: { authorization: `Bearer ${tokenA}`, 'x-workspace-id': wsAId },
      payload: { base64: TINY_PNG_BASE64, filename: 'rls-test.png' },
    });
    assert.equal(uploadRes.statusCode, 201);
    const uploadId = uploadRes.json().file.id;

    const fetchImgA = await userApp.inject({
      method: 'GET',
      url: `/api/v1/uploads/${uploadId}`,
      headers: { authorization: `Bearer ${tokenA}`, 'x-workspace-id': wsAId },
    });
    assert.equal(fetchImgA.statusCode, 200);

    // Tenant B trying to fetch Tenant A's upload via Bearer token -> 404
    const fetchImgCross = await userApp.inject({
      method: 'GET',
      url: `/api/v1/uploads/${uploadId}`,
      headers: { authorization: `Bearer ${tokenB}`, 'x-workspace-id': wsBId },
    });
    assert.equal(fetchImgCross.statusCode, 404);

    // Verify all captured calls ran as smart_inventory_app with matching context
    assert.ok(rlsCalls.length >= 7, `Expected >= 7 RLS calls, saw ${rlsCalls.length}`);
    for (const c of rlsCalls) {
      assert.equal(c.asAppRole, true);
      assert.equal(c.activeRole, 'smart_inventory_app');
      assert.equal(c.wsCtx, c.requestedWorkspaceId);
      assert.equal(c.userCtx, c.requestedUserId);
    }

    // 3. Test 6: Client-supplied workspace ID tampering cannot override authenticated context
    const mismatchQuery = await userApp.inject({
      method: 'GET',
      url: `/api/v1/products?workspaceId=${wsBId}`,
      headers: { authorization: `Bearer ${tokenA}`, 'x-workspace-id': wsAId },
    });
    assert.equal(mismatchQuery.statusCode, 400);
    assert.equal(mismatchQuery.json().error, 'WORKSPACE_MISMATCH');

    const crossTenantHeader = await userApp.inject({
      method: 'GET',
      url: '/api/v1/products',
      headers: { authorization: `Bearer ${tokenA}`, 'x-workspace-id': wsBId },
    });
    assert.equal(crossTenantHeader.statusCode, 403);
    assert.equal(crossTenantHeader.json().error, 'MEMBERSHIP_REQUIRED');

    const crossTenantBody = await userApp.inject({
      method: 'POST',
      url: '/api/v1/products',
      headers: { authorization: `Bearer ${tokenA}`, 'x-workspace-id': wsAId },
      payload: {
        sku: 'CROSS-CAT-ATTEMPT',
        name: 'Tamper Attempt',
        categoryId: catBId,
        baseUnitId: 'uom_ea',
      },
    });
    assert.equal(crossTenantBody.statusCode, 404);

    // 4. Test 12: Offline Sync idempotency, replay, failed-4xx savepoint rollback, cross-ws key scope, and pull under RLS
    const beforeBalRow = balancesARes
      .json()
      .balances.find((b) => b.product_id === nonBatchProdA.id && b.location_id === locAId);
    const beforeQty = Number(beforeBalRow?.on_hand_quantity_scaled || 0);

    const syncOp = 'STOCK_IN';
    const syncPayload = {
      productId: nonBatchProdA.id,
      locationId: locAId,
      quantityScaled: 5_000_000,
      reasonCode: 'RLS_SYNC_TEST',
      notes: 'Offline sync under smart_inventory_app',
    };
    const syncHash = canonicalPayloadHash({ operationType: syncOp, payload: syncPayload });
    const idemKey = 'idem-rls-sync-0001';

    const sync1 = await userApp.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: {
        authorization: `Bearer ${tokenA}`,
        'x-workspace-id': wsAId,
        'idempotency-key': idemKey,
        'x-payload-hash': syncHash,
      },
      payload: { operationType: syncOp, payload: syncPayload },
    });
    assert.equal(sync1.statusCode, 200);
    assert.equal(sync1.json().syncAck.replayed, false);
    assert.equal(sync1.json().data.balance.on_hand_quantity_scaled, beforeQty + 5_000_000);

    // Replay identical mutation -> idempotent (no double credit!)
    const syncReplay = await userApp.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: {
        authorization: `Bearer ${tokenA}`,
        'x-workspace-id': wsAId,
        'idempotency-key': idemKey,
        'x-payload-hash': syncHash,
      },
      payload: { operationType: syncOp, payload: syncPayload },
    });
    assert.equal(syncReplay.statusCode, 200);
    assert.equal(syncReplay.json().syncAck.replayed, true);
    assert.equal(syncReplay.json().data.balance.on_hand_quantity_scaled, beforeQty + 5_000_000);

    // Same key with tampered payload -> 409 IDEMPOTENCY_PAYLOAD_MISMATCH
    const tamperedPayload = { ...syncPayload, quantityScaled: 9_000_000 };
    const syncMismatch = await userApp.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: {
        authorization: `Bearer ${tokenA}`,
        'x-workspace-id': wsAId,
        'idempotency-key': idemKey,
        'x-payload-hash': canonicalPayloadHash({ operationType: syncOp, payload: tamperedPayload }),
      },
      payload: { operationType: syncOp, payload: tamperedPayload },
    });
    assert.equal(syncMismatch.statusCode, 409);
    assert.equal(syncMismatch.json().error, 'IDEMPOTENCY_PAYLOAD_MISMATCH');

    // Cross-workspace reuse of Tenant A's Idempotency-Key by Tenant B -> 403 IDEMPOTENCY_KEY_SCOPE_MISMATCH
    const syncCrossWs = await userApp.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: {
        authorization: `Bearer ${tokenB}`,
        'x-workspace-id': wsBId,
        'idempotency-key': idemKey,
        'x-payload-hash': syncHash,
      },
      payload: { operationType: syncOp, payload: syncPayload },
    });
    assert.equal(syncCrossWs.statusCode, 403);
    assert.equal(syncCrossWs.json().error, 'IDEMPOTENCY_KEY_SCOPE_MISMATCH');

    // Failing 4xx sync mutation rolls back via SAVEPOINT and persists FAILED idempotency response
    const failOp = 'STOCK_OUT';
    const failPayload = {
      productId: nonBatchProdA.id,
      locationId: locAId,
      quantityScaled: 999_999_000_000,
      reasonCode: 'OVERSHOOT',
    };
    const failHash = canonicalPayloadHash({ operationType: failOp, payload: failPayload });
    const failKey = 'idem-rls-fail-0001';

    const syncFail1 = await userApp.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: {
        authorization: `Bearer ${tokenA}`,
        'x-workspace-id': wsAId,
        'idempotency-key': failKey,
        'x-payload-hash': failHash,
      },
      payload: { operationType: failOp, payload: failPayload },
    });
    assert.equal(syncFail1.statusCode, 409);
    assert.equal(syncFail1.json().error, 'INSUFFICIENT_AVAILABLE_STOCK');

    // Replaying failed key replays cached 409 cleanly
    const syncFailReplay = await userApp.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: {
        authorization: `Bearer ${tokenA}`,
        'x-workspace-id': wsAId,
        'idempotency-key': failKey,
        'x-payload-hash': failHash,
      },
      payload: { operationType: failOp, payload: failPayload },
    });
    assert.equal(syncFailReplay.statusCode, 409);
    assert.equal(syncFailReplay.json().syncAck.replayed, true);

    // Sync pull updates sync_cursors under smart_inventory_app and isolates Tenant B
    const pullA = await userApp.inject({
      method: 'GET',
      url: '/api/v1/sync/pull?deviceId=device_rls_verify',
      headers: { authorization: `Bearer ${tokenA}`, 'x-workspace-id': wsAId },
    });
    assert.equal(pullA.statusCode, 200);
    assert.equal(pullA.json().products.some((p) => p.id === prodBId), false);
    const pulledBal = pullA
      .json()
      .balances.find((b) => b.product_id === nonBatchProdA.id && b.location_id === locAId);
    assert.equal(pulledBal.on_hand_quantity_scaled, beforeQty + 5_000_000);

    // 5. Test 16: GUEST remains strictly read-only and isolated under dbUseAppRole=true
    const guestLogin = await userApp.inject({ method: 'POST', url: '/api/v1/auth/guest' });
    assert.equal(guestLogin.statusCode, 200);
    const guestToken = guestLogin.json().accessToken;
    const guestWsId = guestLogin.json().workspaces[0].id;
    assert.equal(guestWsId, 'ws_guest_demo');

    const guestReadOk = await userApp.inject({
      method: 'GET',
      url: '/api/v1/products',
      headers: { authorization: `Bearer ${guestToken}`, 'x-workspace-id': guestWsId },
    });
    assert.equal(guestReadOk.statusCode, 200);
    assert.equal(guestReadOk.json().products.some((p) => p.id === prodBId), false);

    const guestCrossTenant = await userApp.inject({
      method: 'GET',
      url: '/api/v1/products',
      headers: { authorization: `Bearer ${guestToken}`, 'x-workspace-id': wsAId },
    });
    assert.equal(guestCrossTenant.statusCode, 403);
    assert.equal(guestCrossTenant.json().error, 'GUEST_WORKSPACE_ISOLATED');

    const guestWriteBlocked = await userApp.inject({
      method: 'POST',
      url: '/api/v1/categories',
      headers: { authorization: `Bearer ${guestToken}`, 'x-workspace-id': guestWsId },
      payload: { name: 'Guest Should Fail' },
    });
    assert.equal(guestWriteBlocked.statusCode, 403);
    assert.equal(guestWriteBlocked.json().error, 'GUEST_READ_ONLY');

    // Confirm last RLS call was Guest on ws_guest_demo under smart_inventory_app
    const guestRlsCall = rlsCalls.find((c) => c.requestedWorkspaceId === 'ws_guest_demo');
    assert.ok(guestRlsCall);
    assert.equal(guestRlsCall.activeRole, 'smart_inventory_app');
    assert.equal(guestRlsCall.userCtx, 'usr_guest_demo');

    // Sanity check userAId used in assertions
    assert.ok(userAId);
  } finally {
    await userApp.close();
    fs.rmSync(tmpUploadDir, { recursive: true, force: true });
  }
});

test('SEC-ST-003 (RLS-DEF-002 + RLS-DEF-003): Admin Backend enforces smart_inventory_app RLS; original & promoted second OWNER succeed; ADMIN/MANAGER/STAFF/GUEST/demoted-creator/DELETE are denied at both HTTP RBAC and PostgreSQL RLS layers', async () => {
  const { db } = await setupIsolatedPgWithProposed005();
  const rlsCalls = instrumentRlsAdapter(db);

  const userApp = await buildUserApp({
    dbDriver: 'postgres',
    dbAdapter: db,
    dbUseAppRole: true,
    seed: true,
    enableGuestDemo: true,
    userJwtSecret: 'rls-admin-test-user-secret-32-chars-001',
    adminJwtSecret: 'rls-admin-test-admin-secret-32-chars-002',
  });
  const adminApp = await buildAdminApp({
    dbDriver: 'postgres',
    dbAdapter: db,
    dbUseAppRole: true,
    seed: false,
    userJwtSecret: 'rls-admin-test-user-secret-32-chars-001',
    adminJwtSecret: 'rls-admin-test-admin-secret-32-chars-002',
  });

  try {
    // Login original OWNER on Admin Backend
    const ownerLogin = await adminApp.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'owner@smartinventory.app', password: DEMO_PASSWORD },
    });
    assert.equal(ownerLogin.statusCode, 200);
    const ownerToken = ownerLogin.json().accessToken;
    const ownerUserId = ownerLogin.json().user.id;
    const wsId = ownerLogin.json().workspaces.find((w) => w.id === 'ws_apex').id;

    // Create a second workspace owned by the same original OWNER to test cross-workspace UPDATE scoping
    const ws2Res = await userApp.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'owner@smartinventory.app', password: DEMO_PASSWORD },
    });
    const ownerUserToken = ws2Res.json().accessToken;
    const createWs2 = await userApp.inject({
      method: 'POST',
      url: '/api/v1/workspaces',
      headers: { authorization: `Bearer ${ownerUserToken}` },
      payload: { name: 'Second Owner Workspace' },
    });
    assert.equal(createWs2.statusCode, 201);
    const ws2Id = createWs2.json().workspace.id;

    // 1. Admin Backend governance endpoints run under smart_inventory_app
    rlsCalls.length = 0;

    const overviewRes = await adminApp.inject({
      method: 'GET',
      url: '/api/v1/admin/overview',
      headers: { authorization: `Bearer ${ownerToken}`, 'x-workspace-id': wsId },
    });
    assert.equal(overviewRes.statusCode, 200);

    const auditRes = await adminApp.inject({
      method: 'GET',
      url: '/api/v1/audit-logs',
      headers: { authorization: `Bearer ${ownerToken}`, 'x-workspace-id': wsId },
    });
    assert.equal(auditRes.statusCode, 200);

    const auditCsvRes = await adminApp.inject({
      method: 'GET',
      url: '/api/v1/reports/export?type=audit',
      headers: { authorization: `Bearer ${ownerToken}`, 'x-workspace-id': wsId },
    });
    assert.equal(auditCsvRes.statusCode, 200);

    const membersRes = await adminApp.inject({
      method: 'GET',
      url: `/api/v1/workspaces/${wsId}/members`,
      headers: { authorization: `Bearer ${ownerToken}`, 'x-workspace-id': wsId },
    });
    assert.equal(membersRes.statusCode, 200);
    const members = membersRes.json().members;
    const ownerMem = members.find((m) => m.email === 'owner@smartinventory.app');
    const adminMem = members.find((m) => m.email === 'admin@smartinventory.app');
    const managerMem = members.find((m) => m.email === 'manager@smartinventory.app');
    const staffMem = members.find((m) => m.email === 'staff@smartinventory.app');
    assert.ok(ownerMem && adminMem && managerMem && staffMem);

    // 2. Test 13: Original OWNER performs lifecycle transition (ACTIVE -> ARCHIVED -> ACTIVE) under RLS
    const origArchive = await adminApp.inject({
      method: 'PATCH',
      url: `/api/v1/workspaces/${wsId}/status`,
      headers: { authorization: `Bearer ${ownerToken}`, 'x-workspace-id': wsId },
      payload: { status: 'ARCHIVED' },
    });
    assert.equal(origArchive.statusCode, 200);
    assert.equal(origArchive.json().workspace.status, 'ARCHIVED');

    const origReactivate = await adminApp.inject({
      method: 'PATCH',
      url: `/api/v1/workspaces/${wsId}/status`,
      headers: { authorization: `Bearer ${ownerToken}`, 'x-workspace-id': wsId },
      payload: { status: 'ACTIVE' },
    });
    assert.equal(origReactivate.statusCode, 200);
    assert.equal(origReactivate.json().workspace.status, 'ACTIVE');

    // 3. Test 15 (HTTP RBAC): Non-OWNER ADMIN & MANAGER cannot update workspace status
    const adminLogin = await adminApp.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'admin@smartinventory.app', password: DEMO_PASSWORD },
    });
    assert.equal(adminLogin.statusCode, 200);
    const adminToken = adminLogin.json().accessToken;

    const adminArchiveDenied = await adminApp.inject({
      method: 'PATCH',
      url: `/api/v1/workspaces/${wsId}/status`,
      headers: { authorization: `Bearer ${adminToken}`, 'x-workspace-id': wsId },
      payload: { status: 'ARCHIVED' },
    });
    assert.equal(adminArchiveDenied.statusCode, 403);
    assert.equal(adminArchiveDenied.json().error, 'OWNER_REQUIRED');

    const managerLogin = await adminApp.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'manager@smartinventory.app', password: DEMO_PASSWORD },
    });
    assert.equal(managerLogin.statusCode, 200);
    const managerToken = managerLogin.json().accessToken;

    const managerArchiveDenied = await adminApp.inject({
      method: 'PATCH',
      url: `/api/v1/workspaces/${wsId}/status`,
      headers: { authorization: `Bearer ${managerToken}`, 'x-workspace-id': wsId },
      payload: { status: 'ARCHIVED' },
    });
    assert.equal(managerArchiveDenied.statusCode, 403);
    assert.equal(managerArchiveDenied.json().error, 'OWNER_REQUIRED');

    // 4. Test 15 (Direct PostgreSQL RLS layer): ADMIN, MANAGER, STAFF, GUEST are denied UPDATE on workspaces
    for (const [label, userId] of [
      ['ADMIN', adminMem.user_id],
      ['MANAGER', managerMem.user_id],
      ['STAFF', staffMem.user_id],
      ['GUEST', 'usr_guest_demo'],
    ]) {
      const res = await db.withWorkspaceContext(
        { workspaceId: wsId, userId, asAppRole: true },
        async (tx) =>
          await tx.execute(
            "UPDATE workspaces SET status = 'ARCHIVED' WHERE id = ?",
            [wsId],
          ),
      );
      assert.equal(
        res.rowCount,
        0,
        `PostgreSQL RLS must deny workspaces UPDATE for ${label}`,
      );
    }

    // 5. Test 14: Promote a second user to OWNER and verify promoted OWNER CAN perform lifecycle updates under RLS!
    const inviteCoOwner = await adminApp.inject({
      method: 'POST',
      url: `/api/v1/workspaces/${wsId}/members`,
      headers: { authorization: `Bearer ${ownerToken}`, 'x-workspace-id': wsId },
      payload: {
        email: 'coowner@smartinventory.dev',
        displayName: 'Promoted Co-Owner',
        role: 'ADMIN',
        password: 'Password123!',
      },
    });
    assert.equal(inviteCoOwner.statusCode, 201);
    const coOwnerMemId = inviteCoOwner.json().member.id;
    const coOwnerUserId = inviteCoOwner.json().member.user_id;

    // Promote co-owner from ADMIN -> OWNER
    const promoteRes = await adminApp.inject({
      method: 'PATCH',
      url: `/api/v1/workspaces/${wsId}/members/${coOwnerMemId}`,
      headers: { authorization: `Bearer ${ownerToken}`, 'x-workspace-id': wsId },
      payload: { role: 'OWNER' },
    });
    assert.equal(promoteRes.statusCode, 200);
    assert.equal(promoteRes.json().member.role, 'OWNER');

    // Login as promoted second OWNER and execute workspace status lifecycle transitions
    const coOwnerLogin = await adminApp.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'coowner@smartinventory.dev', password: 'Password123!' },
    });
    assert.equal(coOwnerLogin.statusCode, 200);
    const coOwnerToken = coOwnerLogin.json().accessToken;

    const secondOwnerArchive = await adminApp.inject({
      method: 'PATCH',
      url: `/api/v1/workspaces/${wsId}/status`,
      headers: { authorization: `Bearer ${coOwnerToken}`, 'x-workspace-id': wsId },
      payload: { status: 'ARCHIVED' },
    });
    assert.equal(secondOwnerArchive.statusCode, 200);
    assert.equal(secondOwnerArchive.json().workspace.status, 'ARCHIVED');

    const secondOwnerReactivate = await adminApp.inject({
      method: 'PATCH',
      url: `/api/v1/workspaces/${wsId}/status`,
      headers: { authorization: `Bearer ${coOwnerToken}`, 'x-workspace-id': wsId },
      payload: { status: 'ACTIVE' },
    });
    assert.equal(secondOwnerReactivate.statusCode, 200);
    assert.equal(secondOwnerReactivate.json().workspace.status, 'ACTIVE');

    // 6. Verify RLS hardening edge cases on workspaces under proposed_005:
    // (a) Physical DELETE FROM workspaces is default-denied even for active OWNER
    const deleteRes = await db.withWorkspaceContext(
      { workspaceId: wsId, userId: ownerUserId, asAppRole: true },
      async (tx) => await tx.execute('DELETE FROM workspaces WHERE id = ?', [wsId]),
    );
    assert.equal(deleteRes.rowCount, 0, 'Physical DELETE on workspaces must be denied by RLS');

    // (b) Cross-workspace UPDATE while scoped to wsId cannot modify ws2Id even if same user owns both
    const crossWsUpdateRes = await db.withWorkspaceContext(
      { workspaceId: wsId, userId: ownerUserId, asAppRole: true },
      async (tx) =>
        await tx.execute("UPDATE workspaces SET status = 'ARCHIVED' WHERE id = ?", [ws2Id]),
    );
    assert.equal(
      crossWsUpdateRes.rowCount,
      0,
      'Transaction scoped to ws1 must not UPDATE ws2 even for shared OWNER',
    );

    // (c) Mutating created_by_user_id is blocked by trg_workspaces_immutable_creator
    await assert.rejects(
      async () =>
        await db.withWorkspaceContext(
          { workspaceId: wsId, userId: coOwnerUserId, asAppRole: true },
          async (tx) =>
            await tx.execute(
              'UPDATE workspaces SET created_by_user_id = ? WHERE id = ?',
              [coOwnerUserId, wsId],
            ),
        ),
      (err) => err.statusCode === 403 || /immutable|42501/i.test(String(err.message)),
    );

    // (d) Demoted original creator is DENIED UPDATE on workspaces by PostgreSQL RLS!
    const demoteOrigOwner = await adminApp.inject({
      method: 'PATCH',
      url: `/api/v1/workspaces/${wsId}/members/${ownerMem.id}`,
      headers: { authorization: `Bearer ${coOwnerToken}`, 'x-workspace-id': wsId },
      payload: { role: 'ADMIN' },
    });
    assert.equal(demoteOrigOwner.statusCode, 200);

    const demotedCreatorUpdate = await db.withWorkspaceContext(
      { workspaceId: wsId, userId: ownerUserId, asAppRole: true },
      async (tx) =>
        await tx.execute("UPDATE workspaces SET status = 'ARCHIVED' WHERE id = ?", [wsId]),
    );
    assert.equal(
      demotedCreatorUpdate.rowCount,
      0,
      'Demoted original creator must be denied workspaces UPDATE under RLS',
    );

    // Verify all Admin Backend calls ran as smart_inventory_app
    assert.ok(rlsCalls.length >= 10, `Expected >= 10 Admin RLS calls, saw ${rlsCalls.length}`);
    for (const c of rlsCalls) {
      assert.equal(c.asAppRole, true);
      assert.equal(c.activeRole, 'smart_inventory_app');
    }
  } finally {
    await adminApp.close();
    await userApp.close();
  }
});

test('SEC-ST-003 (Tests 4, 5, 10, 11): Missing context, revoked/disabled membership, rollback cleanup, and pg.Pool connection reuse/poisoned-socket destruction', async () => {
  const { db } = await setupIsolatedPgWithProposed005();

  const userApp = await buildUserApp({
    dbDriver: 'postgres',
    dbAdapter: db,
    dbUseAppRole: true,
    seed: true,
    enableGuestDemo: false,
    userJwtSecret: 'rls-pool-test-user-secret-32-chars-0001',
    adminJwtSecret: 'rls-pool-test-admin-secret-32-chars-0002',
  });
  const adminApp = await buildAdminApp({
    dbDriver: 'postgres',
    dbAdapter: db,
    dbUseAppRole: true,
    seed: false,
    userJwtSecret: 'rls-pool-test-user-secret-32-chars-0001',
    adminJwtSecret: 'rls-pool-test-admin-secret-32-chars-0002',
  });

  try {
    // 1. Test 4: Missing workspace/user context fails closed under smart_inventory_app
    const missingRead = await db.withWorkspaceContext(
      { workspaceId: '', userId: '', asAppRole: true },
      async (tx) => await tx.queryAll('SELECT id FROM products'),
    );
    assert.equal(missingRead.length, 0);

    await assert.rejects(
      async () =>
        await db.withWorkspaceContext(
          { workspaceId: '', userId: '', asAppRole: true },
          async (tx) =>
            await tx.execute(
              `INSERT INTO categories (id, workspace_id, name, description, status, version, created_at, updated_at)
               VALUES ('cat_fail', 'ws_alpha', 'Should Fail', '', 'ACTIVE', 1, '2026-01-01', '2026-01-01')`,
            ),
        ),
    );

    // 2. Test 5: Revoked membership & disabled user denied at both HTTP and PostgreSQL RLS layers
    const ownerAdminLogin = await adminApp.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'owner@smartinventory.app', password: DEMO_PASSWORD },
    });
    assert.equal(ownerAdminLogin.statusCode, 200);
    const ownerAdminToken = ownerAdminLogin.json().accessToken;
    const wsId = ownerAdminLogin.json().workspaces.find((w) => w.id === 'ws_apex').id;

    const staffLogin = await userApp.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'staff@smartinventory.app', password: DEMO_PASSWORD },
    });
    assert.equal(staffLogin.statusCode, 200);
    const staffToken = staffLogin.json().accessToken;
    const staffUserId = staffLogin.json().user.id;

    const membersRes = await adminApp.inject({
      method: 'GET',
      url: `/api/v1/workspaces/${wsId}/members`,
      headers: { authorization: `Bearer ${ownerAdminToken}`, 'x-workspace-id': wsId },
    });
    const staffMem = membersRes.json().members.find((m) => m.user_id === staffUserId);

    // Revoke staff membership live via Admin Backend
    const revokeRes = await adminApp.inject({
      method: 'PATCH',
      url: `/api/v1/workspaces/${wsId}/members/${staffMem.id}`,
      headers: { authorization: `Bearer ${ownerAdminToken}`, 'x-workspace-id': wsId },
      payload: { status: 'REVOKED' },
    });
    assert.equal(revokeRes.statusCode, 200);

    // Unexpired staff JWT immediately blocked on User Backend
    const staffAfterRevoke = await userApp.inject({
      method: 'GET',
      url: '/api/v1/products',
      headers: { authorization: `Bearer ${staffToken}`, 'x-workspace-id': wsId },
    });
    assert.equal(staffAfterRevoke.statusCode, 403);
    assert.equal(staffAfterRevoke.json().error, 'MEMBERSHIP_REQUIRED');

    // Direct PostgreSQL RLS also denies revoked staff
    const staffDirectRls = await db.withWorkspaceContext(
      { workspaceId: wsId, userId: staffUserId, asAppRole: true },
      async (tx) => await tx.queryAll('SELECT id FROM products'),
    );
    assert.equal(staffDirectRls.length, 0);

    // Disabled user (is_active = 0) denied by hardened app_is_active_workspace_member in proposed_005
    const managerMem = membersRes.json().members.find((m) => m.email === 'manager@smartinventory.app');
    await db.execute('UPDATE users SET is_active = 0 WHERE id = ?', [managerMem.user_id]);
    const disabledDirectRls = await db.withWorkspaceContext(
      { workspaceId: wsId, userId: managerMem.user_id, asAppRole: true },
      async (tx) => await tx.queryAll('SELECT id FROM products'),
    );
    assert.equal(disabledDirectRls.length, 0);
    await db.execute('UPDATE users SET is_active = 1 WHERE id = ?', [managerMem.user_id]);

    // 3. Test 10 & 11: Rollback clears SET LOCAL role & GUCs, and pg.Pool adapter destroys client if ROLLBACK fails
    await assert.rejects(
      async () =>
        await db.withWorkspaceContext(
          { workspaceId: wsId, userId: ownerAdminLogin.json().user.id, asAppRole: true },
          async (tx) => {
            const inside = await tx.queryOne(
              "SELECT current_user AS r, current_setting('app.current_workspace_id', true) AS ws",
            );
            assert.equal(inside.r, 'smart_inventory_app');
            assert.equal(inside.ws, wsId);
            throw new Error('SIMULATED_TX_FAILURE');
          },
        ),
      /SIMULATED_TX_FAILURE/,
    );

    const afterRollback = await db.queryOne(`
      SELECT current_user AS r,
             NULLIF(current_setting('app.current_workspace_id', true), '') AS ws,
             NULLIF(current_setting('app.current_user_id', true), '') AS uid
    `);
    assert.notEqual(afterRollback.r, 'smart_inventory_app');
    assert.equal(afterRollback.ws, null);
    assert.equal(afterRollback.uid, null);

    // Simulated pg.Pool client: verify client.release(rbErr) is called when ROLLBACK fails
    const releaseArgs = [];
    const fakeBrokenPool = {
      connect: async () => ({
        query: async (sql) => {
          if (sql === 'BEGIN') return { rows: [] };
          if (sql === 'ROLLBACK') throw new Error('BROKEN_SOCKET_ON_ROLLBACK');
          throw new Error('QUERY_FAIL');
        },
        release: (arg) => releaseArgs.push(arg),
      }),
    };
    const poolAdapter = new PostgresDatabaseAdapter(fakeBrokenPool, { isPglite: false });
    await assert.rejects(
      async () =>
        await poolAdapter.transaction(async (tx) => {
          await tx.queryOne('SELECT 1');
        }),
      /QUERY_FAIL/,
    );
    assert.equal(releaseArgs.length, 1);
    assert.ok(
      releaseArgs[0] instanceof Error && releaseArgs[0].message === 'BROKEN_SOCKET_ON_ROLLBACK',
      'pg.Pool client must be released with rollback error so the broken socket is destroyed',
    );
  } finally {
    await adminApp.close();
    await userApp.close();
  }
});
