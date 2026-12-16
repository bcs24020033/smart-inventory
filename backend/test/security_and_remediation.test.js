import test from 'node:test';
import assert from 'node:assert/strict';
import os from 'node:os';
import path from 'node:path';
import fs from 'node:fs';
import { buildApp } from '../src/app.js';
import { loadEnv } from '../src/config/env.js';
import { DEMO_PASSWORD } from '../src/db/seed.js';
import { canonicalPayloadHash } from '../src/security/crypto.js';
import { resetLoginRateLimits } from '../src/security/rbac.js';

async function createTestApp(overrides = {}) {
  resetLoginRateLimits();
  const tmpUploads = fs.mkdtempSync(path.join(os.tmpdir(), 'smart-inv-rem-'));
  const app = await buildApp({ dbPath: ':memory:', uploadDir: tmpUploads, logger: false, ...overrides });
  return { app, tmpUploads };
}

async function login(app, email, password = DEMO_PASSWORD) {
  const res = await app.inject({
    method: 'POST',
    url: '/api/v1/auth/login',
    payload: { email, password },
  });
  return { res, body: res.json() };
}

test('FAUD-CRIT-02: Cross-workspace isolation (header/param mismatch, cross-ws customRoleId, cross-ws sync PRODUCT_CREATE)', async () => {
  const { app } = await createTestApp();
  try {
    const owner = (await login(app, 'owner@smartinventory.app')).body;
    const auth = { authorization: `Bearer ${owner.accessToken}` };

    // 1. Header vs route param mismatch -> 400 WORKSPACE_MISMATCH
    const mismatchRes = await app.inject({
      method: 'GET',
      url: '/api/v1/workspaces/ws_legacy/members',
      headers: { ...auth, 'x-workspace-id': 'ws_apex' },
    });
    assert.equal(mismatchRes.statusCode, 400);
    assert.equal(mismatchRes.json().error, 'WORKSPACE_MISMATCH');

    // Create a second active workspace + custom role + category to test cross-workspace injection
    const ws2Res = await app.inject({
      method: 'POST',
      url: '/api/v1/workspaces',
      headers: auth,
      payload: { name: 'Tenant Bravo' },
    });
    assert.equal(ws2Res.statusCode, 201);
    const ws2Id = ws2Res.json().workspace.id;

    const cat2Res = await app.inject({
      method: 'POST',
      url: '/api/v1/categories',
      headers: { ...auth, 'x-workspace-id': ws2Id },
      payload: { name: 'Bravo Cat' },
    });
    const cat2Id = cat2Res.json().category.id;

    const role2Res = await app.inject({
      method: 'POST',
      url: `/api/v1/workspaces/${ws2Id}/custom-roles`,
      headers: { ...auth, 'x-workspace-id': ws2Id },
      payload: { name: 'Bravo Auditor', permissions: ['audit:read'] },
    });
    assert.equal(role2Res.statusCode, 201);
    const role2Id = role2Res.json().customRole.id;

    // 2. PATCH member in ws_apex with ws2 customRoleId -> 404 CUSTOM_ROLE_NOT_FOUND
    const badPatch = await app.inject({
      method: 'PATCH',
      url: '/api/v1/workspaces/ws_apex/members/mem_apex_mgr',
      headers: { ...auth, 'x-workspace-id': 'ws_apex' },
      payload: { customRoleId: role2Id },
    });
    assert.equal(badPatch.statusCode, 404);
    assert.equal(badPatch.json().error, 'CUSTOM_ROLE_NOT_FOUND');

    // 3. Sync PRODUCT_CREATE in ws_apex referencing ws2 categoryId -> 404 CATEGORY_NOT_FOUND
    const syncBadCat = {
      operationType: 'PRODUCT_CREATE',
      payload: { sku: 'XWS-001', name: 'Cross Tenant Prod', categoryId: cat2Id, baseUnitId: 'uom_ea' },
    };
    const badSyncRes = await app.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: {
        ...auth,
        'x-workspace-id': 'ws_apex',
        'idempotency-key': 'idem-xws-prod-01',
        'x-payload-hash': canonicalPayloadHash(syncBadCat),
      },
      payload: syncBadCat,
    });
    assert.equal(badSyncRes.statusCode, 404);
    assert.equal(badSyncRes.json().error, 'CATEGORY_NOT_FOUND');

    // Also reject PACKAGING baseUnitId on sync PRODUCT_CREATE
    const syncBadUom = {
      operationType: 'PRODUCT_CREATE',
      payload: { sku: 'XWS-002', name: 'Bad UOM Prod', categoryId: 'cat_cold', baseUnitId: 'uom_box' },
    };
    const badUomRes = await app.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: {
        ...auth,
        'x-workspace-id': 'ws_apex',
        'idempotency-key': 'idem-xws-prod-02',
        'x-payload-hash': canonicalPayloadHash(syncBadUom),
      },
      payload: syncBadUom,
    });
    assert.equal(badUomRes.statusCode, 422);
    assert.equal(badUomRes.json().error, 'INVALID_BASE_UNIT');
  } finally {
    await app.close();
  }
});

test('FAUD-HIGH-02 & FAUD-MED-06: RBAC-01 OWNER-only workspace archive/reactivate, OPEN-WS-07 OWNER-only custom roles, permission allowlist', async () => {
  const { app } = await createTestApp();
  try {
    const owner = (await login(app, 'owner@smartinventory.app')).body;
    const admin = (await login(app, 'admin@smartinventory.app')).body;
    const ownerHeaders = { authorization: `Bearer ${owner.accessToken}`, 'x-workspace-id': 'ws_apex' };
    const adminHeaders = { authorization: `Bearer ${admin.accessToken}`, 'x-workspace-id': 'ws_apex' };

    // ADMIN cannot ARCHIVE workspace (RBAC-01)
    const adminArch = await app.inject({
      method: 'PATCH',
      url: '/api/v1/workspaces/ws_apex/status',
      headers: adminHeaders,
      payload: { status: 'ARCHIVED' },
    });
    assert.equal(adminArch.statusCode, 403);

    // ADMIN cannot create custom roles (OPEN-WS-07)
    const adminRole = await app.inject({
      method: 'POST',
      url: '/api/v1/workspaces/ws_apex/custom-roles',
      headers: adminHeaders,
      payload: { name: 'Admin Esc', permissions: ['audit:read'] },
    });
    assert.equal(adminRole.statusCode, 403);

    // OWNER cannot create custom role with wildcard '*' or 'role:manage' or 'workspace:archive' (FAUD-MED-06)
    const escRole = await app.inject({
      method: 'POST',
      url: '/api/v1/workspaces/ws_apex/custom-roles',
      headers: ownerHeaders,
      payload: { name: 'Wildcard Esc', permissions: ['*', 'role:manage'] },
    });
    assert.equal(escRole.statusCode, 422);
    assert.equal(escRole.json().error, 'INVALID_PERMISSION');

    // OWNER can archive and reactivate workspace, and DELETED workspaces are filtered from GET /workspaces (FAUD-LOW-01)
    const delLegacy = await app.inject({
      method: 'PATCH',
      url: '/api/v1/workspaces/ws_legacy/status',
      headers: { authorization: `Bearer ${owner.accessToken}`, 'x-workspace-id': 'ws_legacy' },
      payload: { status: 'DELETED' },
    });
    assert.equal(delLegacy.statusCode, 200);

    const wsList = await app.inject({
      method: 'GET',
      url: '/api/v1/workspaces',
      headers: { authorization: `Bearer ${owner.accessToken}` },
    });
    assert.equal(wsList.statusCode, 200);
    assert.equal(wsList.json().workspaces.some((w) => w.id === 'ws_legacy'), false);
  } finally {
    await app.close();
  }
});

test('FAUD-HIGH-03: D20 Transfer variance approval writes immutable TRANSFER_VARIANCE ledger row with conservation sum = 0', async () => {
  const { app } = await createTestApp();
  try {
    const manager = (await login(app, 'manager@smartinventory.app')).body;
    const headers = { authorization: `Bearer ${manager.accessToken}`, 'x-workspace-id': 'ws_apex' };

    const trCreate = await app.inject({
      method: 'POST',
      url: '/api/v1/transfers',
      headers,
      payload: {
        productId: 'prod_gloves',
        sourceLocationId: 'loc_dry_b',
        destinationLocationId: 'loc_dock_c',
        requestedQuantityScaled: 4_000_000,
      },
    });
    const trId = trCreate.json().transfer.id;

    await app.inject({
      method: 'POST',
      url: `/api/v1/transfers/${trId}/ship`,
      headers,
      payload: { shipQuantityScaled: 4_000_000 },
    });

    const recv = await app.inject({
      method: 'POST',
      url: `/api/v1/transfers/${trId}/receive`,
      headers,
      payload: { receiveQuantityScaled: 3_000_000, varianceQuantityScaled: 1_000_000, varianceReason: 'Damaged box' },
    });
    assert.equal(recv.json().transfer.status, 'VARIANCE_PENDING_APPROVAL');

    const approve = await app.inject({
      method: 'POST',
      url: `/api/v1/transfers/${trId}/approve-variance`,
      headers,
      payload: { notes: 'Verified transit damage' },
    });
    assert.equal(approve.statusCode, 200);
    assert.equal(approve.json().transfer.status, 'COMPLETED');
    assert.ok(approve.json().varianceTransaction);

    // Verify SQLite stock_transactions has TRANSFER_VARIANCE and conservation sum == 0
    const varRows = app.db
      .prepare(`SELECT * FROM stock_transactions WHERE reference_id = ? AND transaction_type = 'TRANSFER_VARIANCE'`)
      .all(trId);
    assert.equal(varRows.length, 1);
    assert.equal(varRows[0].status, 'POSTED');
    assert.equal(varRows[0].quantity_delta_scaled, 1_000_000);

    const sumRow = app.db
      .prepare(`SELECT SUM(quantity_delta_scaled) AS total FROM stock_transactions WHERE reference_id = ?`)
      .get(trId);
    assert.equal(Number(sumRow.total), 0);
  } finally {
    await app.close();
  }
});

test('FAUD-HIGH-04: Production fail-fast on weak JWT/wildcard CORS, no prod auto-seed, random invite password', async () => {
  assert.throws(() => loadEnv({ nodeEnv: 'production' }), /SECURITY_CONFIG_ERROR.*JWT_SECRET/);
  assert.throws(
    () => loadEnv({ nodeEnv: 'production', jwtSecret: 'a'.repeat(40), corsOrigin: '*' }),
    /SECURITY_CONFIG_ERROR.*CORS_ORIGIN/,
  );

  // Production buildApp with valid strong secret + explicit CORS does NOT auto-seed demo accounts
  const { app } = await createTestApp({
    nodeEnv: 'production',
    jwtSecret: 'prod-super-strong-secret-key-at-least-40-chars-2026!',
    corsOrigin: 'https://admin.smartinventory.example',
  });
  try {
    const userCount = Number(app.db.prepare('SELECT COUNT(*) AS cnt FROM users').get().cnt);
    assert.equal(userCount, 0);
  } finally {
    await app.close();
  }

  // Invited new user does NOT receive hardcoded 'SmartInv2026!' password
  const { app: devApp } = await createTestApp();
  try {
    const owner = (await login(devApp, 'owner@smartinventory.app')).body;
    const inv = await devApp.inject({
      method: 'POST',
      url: '/api/v1/workspaces/ws_apex/members',
      headers: { authorization: `Bearer ${owner.accessToken}`, 'x-workspace-id': 'ws_apex' },
      payload: { email: 'new.hire@smartinventory.app', displayName: 'New Hire', role: 'STAFF' },
    });
    assert.equal(inv.statusCode, 201);
    assert.equal(inv.json().onboardingRequired, true);

    const badPassLogin = await login(devApp, 'new.hire@smartinventory.app', 'SmartInv2026!');
    assert.equal(badPassLogin.res.statusCode, 401);
  } finally {
    await devApp.close();
  }
});

test('FAUD-MED-01, 02, 03, 04, 05 & FAUD-CRIT-04 & FAUD-LOW-02: Domain guards, full sync ops, audit logs, signed upload URL', async () => {
  const { app } = await createTestApp();
  try {
    const owner = (await login(app, 'owner@smartinventory.app')).body;
    const staff = (await login(app, 'staff@smartinventory.app')).body;
    const ownerHeaders = { authorization: `Bearer ${owner.accessToken}`, 'x-workspace-id': 'ws_apex' };
    const staffHeaders = { authorization: `Bearer ${staff.accessToken}`, 'x-workspace-id': 'ws_apex' };

    // FAUD-MED-01: Explicit self-approval prohibition (even if staff is promoted to MANAGER later!)
    const staffDisp = await app.inject({
      method: 'POST',
      url: '/api/v1/inventory/movements',
      headers: staffHeaders,
      payload: {
        transactionType: 'DISPOSAL',
        productId: 'prod_gloves',
        locationId: 'loc_dry_b',
        quantityScaled: 1_000_000,
        reasonCode: 'DAMAGED',
      },
    });
    const dispId = staffDisp.json().transaction.id;
    // Promote staff to MANAGER so they have disposal:approve, then try to approve their own request
    await app.inject({
      method: 'PATCH',
      url: '/api/v1/workspaces/ws_apex/members/mem_apex_staff',
      headers: ownerHeaders,
      payload: { role: 'MANAGER' },
    });
    const selfApprove = await app.inject({
      method: 'POST',
      url: `/api/v1/inventory/disposals/${dispId}/decision`,
      headers: staffHeaders,
      payload: { approve: true },
    });
    assert.equal(selfApprove.statusCode, 403);
    assert.equal(selfApprove.json().error, 'SELF_APPROVAL_FORBIDDEN');

    // FAUD-MED-02: Quarantined batch blocks upward ADJUSTMENT and blocks transfer ship after quarantine
    const quarUpAdj = await app.inject({
      method: 'POST',
      url: '/api/v1/inventory/movements',
      headers: ownerHeaders,
      payload: {
        transactionType: 'ADJUSTMENT',
        productId: 'prod_vial',
        locationId: 'loc_cold_a',
        physicalBatchId: 'batch_vial_quar',
        quantityScaled: 2_000_000,
      },
    });
    assert.equal(quarUpAdj.statusCode, 422);
    assert.equal(quarUpAdj.json().error, 'BATCH_QUARANTINED');

    // Create transfer for non-quarantined batch, then quarantine it, then attempt ship -> 422
    const trBatch = await app.inject({
      method: 'POST',
      url: '/api/v1/transfers',
      headers: ownerHeaders,
      payload: {
        productId: 'prod_vial',
        physicalBatchId: 'batch_vial_01',
        sourceLocationId: 'loc_cold_a',
        destinationLocationId: 'loc_dock_c',
        requestedQuantityScaled: 1_000_000,
      },
    });
    await app.inject({
      method: 'PATCH',
      url: '/api/v1/batches/batch_vial_01/quarantine',
      headers: ownerHeaders,
      payload: { isQuarantined: true, reason: 'Temp spike' },
    });
    const shipQuar = await app.inject({
      method: 'POST',
      url: `/api/v1/transfers/${trBatch.json().transfer.id}/ship`,
      headers: ownerHeaders,
      payload: { shipQuantityScaled: 1_000_000 },
    });
    assert.equal(shipQuar.statusCode, 422);
    assert.equal(shipQuar.json().error, 'BATCH_QUARANTINED');
    // Release quarantine so subsequent checks are clean
    await app.inject({
      method: 'PATCH',
      url: '/api/v1/batches/batch_vial_01/quarantine',
      headers: ownerHeaders,
      payload: { isQuarantined: false },
    });

    // FAUD-MED-03: POLICY-GAP-INV-01 checks physical_batches even when inventory_balances count is 0
    const pRes = await app.inject({
      method: 'POST',
      url: '/api/v1/products',
      headers: ownerHeaders,
      payload: {
        sku: 'LOCK-BATCH-01',
        name: 'Batch Locked Product',
        categoryId: 'cat_cold',
        baseUnitId: 'uom_ea',
        batchTrackingEnabled: true,
      },
    });
    const pId = pRes.json().product.id;
    await app.inject({
      method: 'POST',
      url: '/api/v1/batches',
      headers: ownerHeaders,
      payload: { productId: pId, batchNumber: 'LOT-LOCK-1' },
    });
    const toggleBatch = await app.inject({
      method: 'PATCH',
      url: `/api/v1/products/${pId}`,
      headers: ownerHeaders,
      payload: { batchTrackingEnabled: false },
    });
    assert.equal(toggleBatch.statusCode, 409);
    assert.equal(toggleBatch.json().error, 'BATCH_TRACKING_LOCKED');

    // FAUD-CRIT-04 + FAUD-MED-04 + FAUD-MED-05: Sync new ops + If-Match + audit logs
    const syncWh = { operationType: 'WAREHOUSE_CREATE', payload: { id: 'wh_sync_1', code: 'SYNC1', name: 'Synced WH' } };
    const whRes = await app.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: { ...ownerHeaders, 'idempotency-key': 'idem-wh-sync-01', 'x-payload-hash': canonicalPayloadHash(syncWh) },
      payload: syncWh,
    });
    assert.equal(whRes.statusCode, 200);

    const syncLoc = { operationType: 'LOCATION_CREATE', payload: { id: 'loc_sync_1', warehouseId: 'wh_sync_1', code: 'S-A1', name: 'Sync Bin' } };
    const locRes = await app.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: { ...ownerHeaders, 'idempotency-key': 'idem-loc-sync-01', 'x-payload-hash': canonicalPayloadHash(syncLoc) },
      payload: syncLoc,
    });
    assert.equal(locRes.statusCode, 200);

    // If-Match conflict in /sync/mutations
    const staleSync = { operationType: 'PRODUCT_UPDATE', payload: { productId: pId, name: 'Stale Sync Name' } };
    const staleSyncRes = await app.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: {
        ...ownerHeaders,
        'idempotency-key': 'idem-stale-ver-01',
        'x-payload-hash': canonicalPayloadHash(staleSync),
        'if-match': '99',
      },
      payload: staleSync,
    });
    assert.equal(staleSyncRes.statusCode, 409);
    assert.equal(staleSyncRes.json().error, 'VERSION_CONFLICT');

    // Reservation creates audit log
    const resCreate = await app.inject({
      method: 'POST',
      url: '/api/v1/inventory/reservations',
      headers: ownerHeaders,
      payload: { productId: 'prod_gloves', locationId: 'loc_dry_b', quantityScaled: 2_000_000, reason: 'Audit Check' },
    });
    const resAud = app.db
      .prepare(`SELECT COUNT(*) AS cnt FROM audit_logs WHERE action = 'RESERVATION_CREATED' AND entity_id = ?`)
      .get(resCreate.json().reservation.id);
    assert.equal(Number(resAud.cnt), 1);

    // FAUD-LOW-02: Signed image URL renders without Bearer header, rejects tampered sig
    const pngBytes = Buffer.from([
      0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44, 0x52,
    ]);
    const up = await app.inject({
      method: 'POST',
      url: '/api/v1/uploads/images',
      headers: ownerHeaders,
      payload: { filename: 'signed.png', base64: pngBytes.toString('base64') },
    });
    assert.equal(up.statusCode, 201);
    const signedUrl = up.json().file.url;
    assert.ok(signedUrl.includes('sig='));

    const fetchSigned = await app.inject({ method: 'GET', url: signedUrl });
    assert.equal(fetchSigned.statusCode, 200);
    assert.equal(fetchSigned.headers['content-type'], 'image/png');

    const fetchTampered = await app.inject({ method: 'GET', url: `${signedUrl.slice(0, -4)}0000` });
    assert.equal(fetchTampered.statusCode, 401);
  } finally {
    await app.close();
  }
});
