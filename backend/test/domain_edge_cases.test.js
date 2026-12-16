import test from 'node:test';
import assert from 'node:assert/strict';
import os from 'node:os';
import path from 'node:path';
import fs from 'node:fs';
import { buildApp } from '../src/app.js';
import { DEMO_PASSWORD } from '../src/db/seed.js';
import { resetLoginRateLimits } from '../src/security/rbac.js';

async function createTestApp() {
  resetLoginRateLimits();
  const tmpUploads = fs.mkdtempSync(path.join(os.tmpdir(), 'smart-inv-edge-'));
  const app = await buildApp({ dbPath: ':memory:', uploadDir: tmpUploads, logger: false });
  return app;
}

async function login(app, email) {
  const res = await app.inject({
    method: 'POST',
    url: '/api/v1/auth/login',
    payload: { email, password: DEMO_PASSWORD },
  });
  return res.json();
}

test('SQLite Triggers: audit_logs and POSTED stock_transactions are strictly immutable', async () => {
  const app = await createTestApp();
  try {
    assert.throws(() => {
      app.db.prepare(`UPDATE audit_logs SET summary = 'tampered' WHERE id = 'aud_seed_01'`).run();
    }, /audit_logs are append-only/);

    assert.throws(() => {
      app.db.prepare(`DELETE FROM audit_logs WHERE id = 'aud_seed_01'`).run();
    }, /audit_logs cannot be deleted/);

    assert.throws(() => {
      app.db.prepare(`UPDATE stock_transactions SET notes = 'tampered' WHERE id = 'tx_seed_in_1'`).run();
    }, /POSTED stock_transactions are immutable/);

    assert.throws(() => {
      app.db.prepare(`DELETE FROM stock_transactions WHERE id = 'tx_seed_in_1'`).run();
    }, /stock_transactions cannot be deleted/);
  } finally {
    await app.close();
  }
});

test('Schema Groups A+B+C: Packaging version history (Group B), Revoke+Re-invite (Group C), and If-Match 409', async () => {
  const app = await createTestApp();
  try {
    const owner = await login(app, 'owner@smartinventory.app');
    const headers = { authorization: `Bearer ${owner.accessToken}`, 'x-workspace-id': 'ws_apex' };

    // Group B: Adding a new BOX packaging config for prod_vial supersedes v1 -> v2 while keeping v1 inactive
    const pkgV2 = await app.inject({
      method: 'POST',
      url: '/api/v1/products/prod_vial/packaging',
      headers,
      payload: { packagingUnitId: 'uom_box', conversionNumerator: 24, conversionDenominator: 1 },
    });
    assert.equal(pkgV2.statusCode, 201);
    assert.equal(pkgV2.json().packaging.version, 2);

    const activePkgs = app.db
      .prepare(`SELECT COUNT(*) AS cnt FROM product_packaging_configurations WHERE product_id = 'prod_vial' AND packaging_unit_id = 'uom_box' AND is_active = 1`)
      .get();
    const totalPkgs = app.db
      .prepare(`SELECT COUNT(*) AS cnt FROM product_packaging_configurations WHERE product_id = 'prod_vial' AND packaging_unit_id = 'uom_box'`)
      .get();
    assert.equal(Number(activePkgs.cnt), 1);
    assert.equal(Number(totalPkgs.cnt), 2);

    // Group C: Revoke staff and re-invite same user -> creates new ACTIVE row alongside REVOKED history
    await app.inject({
      method: 'PATCH',
      url: '/api/v1/workspaces/ws_apex/members/mem_apex_staff',
      headers,
      payload: { status: 'REVOKED' },
    });
    const reinvite = await app.inject({
      method: 'POST',
      url: '/api/v1/workspaces/ws_apex/members',
      headers,
      payload: { email: 'staff@smartinventory.app', role: 'MANAGER' },
    });
    assert.equal(reinvite.statusCode, 201);
    assert.equal(reinvite.json().member.role, 'MANAGER');

    // Optimistic locking If-Match 409
    const staleUpdate = await app.inject({
      method: 'PATCH',
      url: '/api/v1/products/prod_vial',
      headers: { ...headers, 'if-match': '99' },
      payload: { name: 'Stale Name' },
    });
    assert.equal(staleUpdate.statusCode, 409);
  } finally {
    await app.close();
  }
});

test('Unit Conversion D12, Reservation Release D06, Custom Roles D04, and Per-User Notifications D03', async () => {
  const app = await createTestApp();
  try {
    const owner = await login(app, 'owner@smartinventory.app');
    const manager = await login(app, 'manager@smartinventory.app');
    const ownerHeaders = { authorization: `Bearer ${owner.accessToken}`, 'x-workspace-id': 'ws_apex' };
    const mgrHeaders = { authorization: `Bearer ${manager.accessToken}`, 'x-workspace-id': 'ws_apex' };

    // Cross-dimension physical unit conversion blocked (KG -> L)
    const badConv = await app.inject({
      method: 'POST',
      url: '/api/v1/unit-conversions',
      headers: ownerHeaders,
      payload: { sourceUnitId: 'uom_kg', targetUnitId: 'uom_l', ratioNumerator: 1, ratioDenominator: 1 },
    });
    assert.equal(badConv.statusCode, 422);

    // Physical unit conversion in movement: 500 ML -> 0.500 L on prod_solvent (base L)
    const mlMove = await app.inject({
      method: 'POST',
      url: '/api/v1/inventory/movements',
      headers: mgrHeaders,
      payload: {
        transactionType: 'STOCK_IN',
        productId: 'prod_solvent',
        locationId: 'loc_dry_b',
        physicalBatchId: 'batch_solv_01',
        unitId: 'uom_ml',
        quantityScaled: 500_000_000, // 500 ML = 0.5 L = 500_000 scaled L
      },
    });
    assert.equal(mlMove.statusCode, 201);
    assert.equal(mlMove.json().transaction.quantity_delta_scaled, 500_000);

    // Reservation create + release
    const resCreate = await app.inject({
      method: 'POST',
      url: '/api/v1/inventory/reservations',
      headers: mgrHeaders,
      payload: {
        productId: 'prod_gloves',
        locationId: 'loc_dry_b',
        quantityScaled: 5_000_000,
        reason: 'Ward pickup',
      },
    });
    assert.equal(resCreate.statusCode, 201);
    assert.equal(resCreate.json().balance.reserved_quantity_scaled, 5_000_000);

    const resRelease = await app.inject({
      method: 'POST',
      url: `/api/v1/inventory/reservations/${resCreate.json().reservation.id}/release`,
      headers: mgrHeaders,
    });
    assert.equal(resRelease.statusCode, 200);
    assert.equal(resRelease.json().balance.reserved_quantity_scaled, 0);

    // Custom role D04: Manager initially denied audit:read (403); after assigning Quality Auditor custom role -> allowed (200)
    const deniedAudit = await app.inject({ method: 'GET', url: '/api/v1/audit-logs', headers: mgrHeaders });
    assert.equal(deniedAudit.statusCode, 403);

    await app.inject({
      method: 'PATCH',
      url: '/api/v1/workspaces/ws_apex/members/mem_apex_mgr',
      headers: ownerHeaders,
      payload: { customRoleId: 'crole_qa_auditor' },
    });
    const allowedAudit = await app.inject({ method: 'GET', url: '/api/v1/audit-logs', headers: mgrHeaders });
    assert.equal(allowedAudit.statusCode, 200);

    // D03 Per-user notification read receipt: Owner marks notif_low_gloves read; Manager still sees isRead = false
    await app.inject({ method: 'POST', url: '/api/v1/notifications/notif_low_gloves/read', headers: ownerHeaders });
    const ownerNotifs = (await app.inject({ method: 'GET', url: '/api/v1/notifications', headers: ownerHeaders })).json().notifications;
    const mgrNotifs = (await app.inject({ method: 'GET', url: '/api/v1/notifications', headers: mgrHeaders })).json().notifications;
    assert.equal(ownerNotifs.find((n) => n.id === 'notif_low_gloves').isRead, true);
    assert.equal(mgrNotifs.find((n) => n.id === 'notif_low_gloves').isRead, false);
  } finally {
    await app.close();
  }
});
