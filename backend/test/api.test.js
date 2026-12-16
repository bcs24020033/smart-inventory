import test from 'node:test';
import assert from 'node:assert/strict';
import os from 'node:os';
import path from 'node:path';
import fs from 'node:fs';
import { buildApp } from '../src/app.js';
import { DEMO_PASSWORD } from '../src/db/seed.js';
import { canonicalPayloadHash } from '../src/security/crypto.js';
import { resetLoginRateLimits } from '../src/security/rbac.js';

async function createTestApp() {
  resetLoginRateLimits();
  const tmpUploads = fs.mkdtempSync(path.join(os.tmpdir(), 'smart-inv-up-'));
  const app = await buildApp({ dbPath: ':memory:', uploadDir: tmpUploads, logger: false });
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

test('Auth: login, invalid credentials 401, refresh rotation, and logout', async () => {
  const { app } = await createTestApp();
  try {
    const bad = await login(app, 'owner@smartinventory.app', 'WrongPassword!');
    assert.equal(bad.res.statusCode, 401);

    const ok = await login(app, 'owner@smartinventory.app');
    assert.equal(ok.res.statusCode, 200);
    assert.ok(ok.body.accessToken);
    assert.ok(ok.body.refreshToken);
    assert.equal(ok.body.workspaces.length, 2);

    // Refresh rotates token
    const refreshed = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: ok.body.refreshToken },
    });
    assert.equal(refreshed.statusCode, 200);
    const nextRefresh = refreshed.json().refreshToken;
    assert.notEqual(nextRefresh, ok.body.refreshToken);

    // Reusing rotated refresh token fails with 401
    const replay = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: ok.body.refreshToken },
    });
    assert.equal(replay.statusCode, 401);
  } finally {
    await app.close();
  }
});

test('Security & RBAC: BOLA cross-workspace isolation, BFLA role escalation, revoked member live block, ARCHIVED 423 & DELETED 410', async () => {
  const { app } = await createTestApp();
  try {
    const owner = (await login(app, 'owner@smartinventory.app')).body;
    const staff = (await login(app, 'staff@smartinventory.app')).body;
    const admin = (await login(app, 'admin@smartinventory.app')).body;

    // BOLA: Staff is NOT a member of ws_legacy
    const bola = await app.inject({
      method: 'GET',
      url: '/api/v1/inventory/balances',
      headers: { authorization: `Bearer ${staff.accessToken}`, 'x-workspace-id': 'ws_legacy' },
    });
    assert.equal(bola.statusCode, 403);

    // BFLA: Staff cannot read audit logs or delete workspace
    const bflaAudit = await app.inject({
      method: 'GET',
      url: '/api/v1/audit-logs',
      headers: { authorization: `Bearer ${staff.accessToken}`, 'x-workspace-id': 'ws_apex' },
    });
    assert.equal(bflaAudit.statusCode, 403);

    // RBAC-01: Admin cannot DELETE workspace (OWNER only)
    const bflaDel = await app.inject({
      method: 'PATCH',
      url: '/api/v1/workspaces/ws_apex/status',
      headers: { authorization: `Bearer ${admin.accessToken}`, 'x-workspace-id': 'ws_apex' },
      payload: { status: 'DELETED' },
    });
    assert.equal(bflaDel.statusCode, 403);

    // ARCHIVED workspace returns 423 on writes
    const archivedWrite = await app.inject({
      method: 'POST',
      url: '/api/v1/categories',
      headers: { authorization: `Bearer ${owner.accessToken}`, 'x-workspace-id': 'ws_legacy' },
      payload: { name: 'Blocked Category' },
    });
    assert.equal(archivedWrite.statusCode, 423);

    // Revoking staff membership immediately blocks staff even with valid unexpired JWT
    const revoke = await app.inject({
      method: 'PATCH',
      url: '/api/v1/workspaces/ws_apex/members/mem_apex_staff',
      headers: { authorization: `Bearer ${owner.accessToken}`, 'x-workspace-id': 'ws_apex' },
      payload: { status: 'REVOKED' },
    });
    assert.equal(revoke.statusCode, 200);

    const revokedAccess = await app.inject({
      method: 'GET',
      url: '/api/v1/inventory/balances',
      headers: { authorization: `Bearer ${staff.accessToken}`, 'x-workspace-id': 'ws_apex' },
    });
    assert.equal(revokedAccess.statusCode, 403);

    // OPEN-WS-08: Sole OWNER cannot be demoted
    const soleOwner = await app.inject({
      method: 'PATCH',
      url: '/api/v1/workspaces/ws_apex/members/mem_apex_owner',
      headers: { authorization: `Bearer ${owner.accessToken}`, 'x-workspace-id': 'ws_apex' },
      payload: { role: 'ADMIN' },
    });
    assert.equal(soleOwner.statusCode, 409);

    // DELETED workspace returns 410 and cannot transition back
    const delWs = await app.inject({
      method: 'PATCH',
      url: '/api/v1/workspaces/ws_legacy/status',
      headers: { authorization: `Bearer ${owner.accessToken}`, 'x-workspace-id': 'ws_legacy' },
      payload: { status: 'DELETED' },
    });
    assert.equal(delWs.statusCode, 200);

    const resurrect = await app.inject({
      method: 'PATCH',
      url: '/api/v1/workspaces/ws_legacy/status',
      headers: { authorization: `Bearer ${owner.accessToken}`, 'x-workspace-id': 'ws_legacy' },
      payload: { status: 'ACTIVE' },
    });
    assert.equal(resurrect.statusCode, 410);
  } finally {
    await app.close();
  }
});

test('Inventory Domain: exact math D12/D16/D21, reservation D06, quarantine D05, disposal RBAC-02, reversal D07, and partial-ship transfer', async () => {
  const { app } = await createTestApp();
  try {
    const manager = (await login(app, 'manager@smartinventory.app')).body;
    const staff = (await login(app, 'staff@smartinventory.app')).body;
    const mgrHeaders = { authorization: `Bearer ${manager.accessToken}`, 'x-workspace-id': 'ws_apex' };
    const staffHeaders = { authorization: `Bearer ${staff.accessToken}`, 'x-workspace-id': 'ws_apex' };

    // D21: Fractional rejected on integer product prod_vial
    const badFrac = await app.inject({
      method: 'POST',
      url: '/api/v1/inventory/movements',
      headers: mgrHeaders,
      payload: {
        transactionType: 'STOCK_IN',
        productId: 'prod_vial',
        locationId: 'loc_cold_a',
        physicalBatchId: 'batch_vial_01',
        quantityScaled: 1_500_000,
      },
    });
    assert.equal(badFrac.statusCode, 422);

    // D05: Quarantined batch cannot be issued via STOCK_OUT
    const quarOut = await app.inject({
      method: 'POST',
      url: '/api/v1/inventory/movements',
      headers: mgrHeaders,
      payload: {
        transactionType: 'STOCK_OUT',
        productId: 'prod_vial',
        locationId: 'loc_cold_a',
        physicalBatchId: 'batch_vial_quar',
        quantityScaled: 1_000_000,
      },
    });
    assert.equal(quarOut.statusCode, 422);

    // D06: bal_vial_a1 has 120 on hand, 10 reserved -> available is 110; issuing 115 must fail 409
    const overAvail = await app.inject({
      method: 'POST',
      url: '/api/v1/inventory/movements',
      headers: mgrHeaders,
      payload: {
        transactionType: 'STOCK_OUT',
        productId: 'prod_vial',
        locationId: 'loc_cold_a',
        physicalBatchId: 'batch_vial_01',
        quantityScaled: 115_000_000,
      },
    });
    assert.equal(overAvail.statusCode, 409);

    // RBAC-02: Staff disposal enters PENDING_APPROVAL; Manager approves
    const staffDisp = await app.inject({
      method: 'POST',
      url: '/api/v1/inventory/movements',
      headers: staffHeaders,
      payload: {
        transactionType: 'DISPOSAL',
        productId: 'prod_vial',
        locationId: 'loc_cold_a',
        physicalBatchId: 'batch_vial_quar',
        quantityScaled: 2_000_000,
        reasonCode: 'DAMAGED',
      },
    });
    assert.equal(staffDisp.statusCode, 201);
    assert.equal(staffDisp.json().transaction.status, 'PENDING_APPROVAL');

    const staffApproveFail = await app.inject({
      method: 'POST',
      url: `/api/v1/inventory/disposals/${staffDisp.json().transaction.id}/decision`,
      headers: staffHeaders,
      payload: { approve: true },
    });
    assert.equal(staffApproveFail.statusCode, 403);

    const mgrApprove = await app.inject({
      method: 'POST',
      url: `/api/v1/inventory/disposals/${staffDisp.json().transaction.id}/decision`,
      headers: mgrHeaders,
      payload: { approve: true },
    });
    assert.equal(mgrApprove.statusCode, 200);
    assert.equal(mgrApprove.json().transaction.status, 'POSTED');

    // D07 Reversal: Staff cannot reverse (403); Manager reverses partial; cannot reverse reversal (409)
    const revStaff = await app.inject({
      method: 'POST',
      url: '/api/v1/inventory/reversals',
      headers: staffHeaders,
      payload: { originalTransactionId: 'tx_seed_in_1', reversalQuantityScaled: 10_000_000, reason: 'Oops' },
    });
    assert.equal(revStaff.statusCode, 403);

    const revOk = await app.inject({
      method: 'POST',
      url: '/api/v1/inventory/reversals',
      headers: mgrHeaders,
      payload: { originalTransactionId: 'tx_seed_in_1', reversalQuantityScaled: 10_000_000, reason: 'Count fix' },
    });
    assert.equal(revOk.statusCode, 201);

    const chainedRev = await app.inject({
      method: 'POST',
      url: '/api/v1/inventory/reversals',
      headers: mgrHeaders,
      payload: { originalTransactionId: revOk.json().reversalTransaction.id, reversalQuantityScaled: 5_000_000, reason: 'Chain' },
    });
    assert.equal(chainedRev.statusCode, 409);

    // Partial-ship transfer bug regression check (AUD-HIGH-03):
    // Request 10 -> ship 4 -> receive 4 MUST be PARTIALLY_RECEIVED (NOT COMPLETED!)
    const trCreate = await app.inject({
      method: 'POST',
      url: '/api/v1/transfers',
      headers: mgrHeaders,
      payload: {
        productId: 'prod_gloves',
        sourceLocationId: 'loc_dry_b',
        destinationLocationId: 'loc_dock_c',
        requestedQuantityScaled: 10_000_000,
      },
    });
    assert.equal(trCreate.statusCode, 201);
    const trId = trCreate.json().transfer.id;

    const ship1 = await app.inject({
      method: 'POST',
      url: `/api/v1/transfers/${trId}/ship`,
      headers: mgrHeaders,
      payload: { shipQuantityScaled: 4_000_000 },
    });
    assert.equal(ship1.statusCode, 200);
    assert.equal(ship1.json().transfer.status, 'PARTIALLY_SHIPPED');

    const recv1 = await app.inject({
      method: 'POST',
      url: `/api/v1/transfers/${trId}/receive`,
      headers: mgrHeaders,
      payload: { receiveQuantityScaled: 4_000_000 },
    });
    assert.equal(recv1.statusCode, 200);
    assert.equal(recv1.json().transfer.status, 'PARTIALLY_RECEIVED');
  } finally {
    await app.close();
  }
});

test('Offline Sync Idempotency D24/D26, Upload Magic-Byte Validation, and Dashboard Reports', async () => {
  const { app } = await createTestApp();
  try {
    const manager = (await login(app, 'manager@smartinventory.app')).body;
    const headers = { authorization: `Bearer ${manager.accessToken}`, 'x-workspace-id': 'ws_apex' };

    const syncBody = {
      operationType: 'STOCK_IN',
      payload: {
        productId: 'prod_gloves',
        locationId: 'loc_dry_b',
        quantityScaled: 5_000_000,
        reasonCode: 'OFFLINE_SYNC_TEST',
      },
    };
    const hash = canonicalPayloadHash(syncBody);

    const first = await app.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: { ...headers, 'idempotency-key': 'idem-key-sync-0001', 'x-payload-hash': hash },
      payload: syncBody,
    });
    assert.equal(first.statusCode, 200);
    assert.equal(first.json().syncAck.replayed, false);
    const balAfterFirst = first.json().data.balance.on_hand_quantity_scaled;

    // Duplicate retry with identical key + payload replays safely (zero double addition!)
    const replay = await app.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: { ...headers, 'idempotency-key': 'idem-key-sync-0001', 'x-payload-hash': hash },
      payload: syncBody,
    });
    assert.equal(replay.statusCode, 200);
    assert.equal(replay.json().syncAck.replayed, true);
    assert.equal(replay.json().data.balance.on_hand_quantity_scaled, balAfterFirst);

    // Missing X-Payload-Hash returns 400 (FAUD-MED-04 / D24)
    const missingHash = await app.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: { ...headers, 'idempotency-key': 'idem-key-sync-missing-hash' },
      payload: syncBody,
    });
    assert.equal(missingHash.statusCode, 400);

    // Same key with DIFFERENT payload (and valid hash) returns 409 (D24/D27)
    const diffPayload = {
      ...syncBody,
      payload: { ...syncBody.payload, quantityScaled: 99_000_000 },
    };
    const mismatch = await app.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: {
        ...headers,
        'idempotency-key': 'idem-key-sync-0001',
        'x-payload-hash': canonicalPayloadHash(diffPayload),
      },
      payload: diffPayload,
    });
    assert.equal(mismatch.statusCode, 409);

    // Upload rejects disguised script (invalid magic bytes -> 415)
    const badUpload = await app.inject({
      method: 'POST',
      url: '/api/v1/uploads/images',
      headers,
      payload: { filename: 'evil.png', base64: Buffer.from('<script>alert(1)</script>').toString('base64') },
    });
    assert.equal(badUpload.statusCode, 415);

    // Upload accepts valid PNG header
    const pngBytes = Buffer.from([
      0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44, 0x52,
    ]);
    const okUpload = await app.inject({
      method: 'POST',
      url: '/api/v1/uploads/images',
      headers,
      payload: { filename: 'vial.png', base64: pngBytes.toString('base64') },
    });
    assert.equal(okUpload.statusCode, 201);

    // Pull & Dashboard Report work
    const pull = await app.inject({ method: 'GET', url: '/api/v1/sync/pull', headers });
    assert.equal(pull.statusCode, 200);
    assert.ok(pull.json().products.length >= 3);

    const report = await app.inject({ method: 'GET', url: '/api/v1/reports/dashboard', headers });
    assert.equal(report.statusCode, 200);
    assert.ok(report.json().kpis.totalProducts >= 3);
  } finally {
    await app.close();
  }
});
