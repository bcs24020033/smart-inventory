import test from 'node:test';
import assert from 'node:assert/strict';
import os from 'node:os';
import path from 'node:path';
import fs from 'node:fs';
import { buildApp } from '../src/app.js';
import { DEMO_PASSWORD } from '../src/db/seed.js';

async function createTestApp() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'smartinv-cont-'));
  const app = await buildApp({
    dbPath: path.join(dir, 'test.db'),
    uploadDir: path.join(dir, 'uploads'),
    logger: false,
  });
  return {
    app,
    cleanup: async () => {
      await app.close();
      fs.rmSync(dir, { recursive: true, force: true });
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

test('Continuation B-01: CSV report export supports balances, transactions, audit RBAC, and formula-injection neutralization', async () => {
  const { app, cleanup } = await createTestApp();
  try {
    const owner = await loginAs(app, 'owner@smartinventory.app');
    const staff = await loginAs(app, 'staff@smartinventory.app');

    // Post a movement containing a formula-injection payload in notes
    const mv = await app.inject({
      method: 'POST',
      url: '/api/v1/inventory/movements',
      headers: {
        authorization: `Bearer ${owner.accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
      payload: {
        transactionType: 'STOCK_IN',
        productId: 'prod_gloves',
        locationId: 'loc_dry_b',
        quantityScaled: 2_000_000,
        reasonCode: 'STOCK_IN',
        notes: '=CMD()|formula-test',
      },
    });
    assert.equal(mv.statusCode, 201);

    // Export balances CSV
    const balCsv = await app.inject({
      method: 'GET',
      url: '/api/v1/reports/export?type=balances',
      headers: {
        authorization: `Bearer ${owner.accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
    });
    assert.equal(balCsv.statusCode, 200);
    assert.match(balCsv.headers['content-type'], /text\/csv/);
    assert.match(balCsv.body, /^"SKU","Product"/);
    assert.match(balCsv.body, /"SKU-GLV-003"/);

    // Export transactions CSV and verify formula payload is neutralized with leading apostrophe
    const txCsv = await app.inject({
      method: 'GET',
      url: '/api/v1/reports/export?type=transactions',
      headers: {
        authorization: `Bearer ${owner.accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
    });
    assert.equal(txCsv.statusCode, 200);
    assert.match(txCsv.body, /"'=CMD\(\)\|formula-test"/);

    // STAFF is blocked from exporting audit logs (403)
    const staffAudit = await app.inject({
      method: 'GET',
      url: '/api/v1/reports/export?type=audit',
      headers: {
        authorization: `Bearer ${staff.accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
    });
    assert.equal(staffAudit.statusCode, 403);

    // OWNER can export audit logs
    const ownerAudit = await app.inject({
      method: 'GET',
      url: '/api/v1/reports/export?type=audit',
      headers: {
        authorization: `Bearer ${owner.accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
    });
    assert.equal(ownerAudit.statusCode, 200);
    assert.match(ownerAudit.body, /^"Audit ID","Timestamp"/);

    // Invalid export type returns 400
    const bad = await app.inject({
      method: 'GET',
      url: '/api/v1/reports/export?type=invalid',
      headers: {
        authorization: `Bearer ${owner.accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
    });
    assert.equal(bad.statusCode, 400);
  } finally {
    await cleanup();
  }
});

test('Continuation B-02: POST /auth/change-password validates strength, revokes old refresh tokens, and rotates credentials', async () => {
  const { app, cleanup } = await createTestApp();
  try {
    const initial = await loginAs(app, 'manager@smartinventory.app');

    // Reject weak password
    const weak = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/change-password',
      headers: { authorization: `Bearer ${initial.accessToken}` },
      payload: { currentPassword: DEMO_PASSWORD, newPassword: 'short' },
    });
    assert.equal(weak.statusCode, 400);

    // Reject wrong current password
    const wrong = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/change-password',
      headers: { authorization: `Bearer ${initial.accessToken}` },
      payload: { currentPassword: 'WrongPassword123!', newPassword: 'NewStrongPassword99!' },
    });
    assert.equal(wrong.statusCode, 401);

    // Valid password change succeeds and issues fresh tokens
    const changed = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/change-password',
      headers: { authorization: `Bearer ${initial.accessToken}` },
      payload: { currentPassword: DEMO_PASSWORD, newPassword: 'NewStrongPassword99!' },
    });
    assert.equal(changed.statusCode, 200);
    assert.ok(changed.json().refreshToken);

    // Old refresh token MUST be revoked immediately
    const oldRefresh = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: initial.refreshToken },
    });
    assert.equal(oldRefresh.statusCode, 401);

    // Login with new password succeeds
    const relogin = await loginAs(app, 'manager@smartinventory.app', 'NewStrongPassword99!');
    assert.equal(relogin.user.email, 'manager@smartinventory.app');
  } finally {
    await cleanup();
  }
});

test('Continuation B-03: Query filtering on /inventory/transactions and /audit-logs narrows results accurately', async () => {
  const { app, cleanup } = await createTestApp();
  try {
    const owner = await loginAs(app, 'owner@smartinventory.app');

    const txFiltered = await app.inject({
      method: 'GET',
      url: '/api/v1/inventory/transactions?type=DISPOSAL&status=PENDING_APPROVAL',
      headers: {
        authorization: `Bearer ${owner.accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
    });
    assert.equal(txFiltered.statusCode, 200);
    const txs = txFiltered.json().transactions;
    assert.ok(txs.length >= 1);
    assert.ok(txs.every((t) => t.transaction_type === 'DISPOSAL' && t.status === 'PENDING_APPROVAL'));

    const auditFiltered = await app.inject({
      method: 'GET',
      url: '/api/v1/audit-logs?q=batch',
      headers: {
        authorization: `Bearer ${owner.accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
    });
    assert.equal(auditFiltered.statusCode, 200);
    assert.ok(Array.isArray(auditFiltered.json().auditLogs));
  } finally {
    await cleanup();
  }
});
