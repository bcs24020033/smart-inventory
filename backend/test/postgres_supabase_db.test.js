import test from 'node:test';
import assert from 'node:assert/strict';
import { PGlite } from '@electric-sql/pglite';
import { PostgresDatabaseAdapter } from '../src/db/databaseAdapter.js';
import { runPostgresMigrations } from '../src/db/migrationRunner.js';
import { GATE2_POLICY_REGISTER } from '../src/config/policy.js';
import { loadEnv } from '../src/config/env.js';
import { buildApp } from '../src/app.js';
import { DEMO_PASSWORD } from '../src/db/seed.js';

async function createRealPostgresAdapter() {
  const pg = new PGlite();
  const adapter = new PostgresDatabaseAdapter(pg, { isPglite: true });
  const mig = await runPostgresMigrations(adapter);
  return { adapter, mig };
}

test('PostgreSQL 17: Supabase migrations 001-003 apply cleanly, are idempotent, and create all 24+ tables + seed UOMs', async () => {
  const { adapter, mig } = await createRealPostgresAdapter();
  try {
    assert.equal(mig.totalMigrations, 3);
    assert.equal(mig.newlyApplied.length, 3);

    // Re-running migrations is strictly idempotent
    const secondRun = await runPostgresMigrations(adapter);
    assert.equal(secondRun.newlyApplied.length, 0);
    assert.equal(secondRun.alreadyApplied, 3);

    const health = await adapter.healthCheck();
    assert.equal(health.ok, true);
    assert.equal(health.dialect, 'postgres');

    const tables = await adapter.queryAll(`
      SELECT tablename FROM pg_tables
      WHERE schemaname = 'public'
      ORDER BY tablename ASC
    `);
    const names = new Set(tables.map((t) => t.tablename));
    for (const required of [
      'schema_migrations',
      'users',
      'refresh_tokens',
      'workspaces',
      'custom_roles',
      'workspace_memberships',
      'units_of_measure',
      'unit_conversions',
      'warehouses',
      'storage_locations',
      'categories',
      'products',
      'product_packaging_configurations',
      'physical_batches',
      'inventory_balances',
      'inventory_reservations',
      'stock_transactions',
      'transaction_unit_snapshots',
      'transaction_reversals',
      'stock_transfers',
      'audit_logs',
      'notifications',
      'notification_reads',
      'uploaded_files',
      'sync_idempotency_keys',
      'sync_cursors',
    ]) {
      assert.ok(names.has(required), `Missing PostgreSQL table: ${required}`);
    }

    const uoms = await adapter.queryAll('SELECT * FROM units_of_measure ORDER BY code ASC');
    assert.equal(uoms.length, 7);
    assert.equal(uoms.find((u) => u.code === 'EA')?.unit_category, 'PHYSICAL');
    assert.equal(uoms.find((u) => u.code === 'BOX')?.unit_category, 'PACKAGING');
  } finally {
    await adapter.close();
  }
});

test('PostgreSQL 17: Constraints, Partial Unique Indexes (Groups A/B/C), Triggers, and Transactions enforce strict data integrity', async () => {
  const { adapter } = await createRealPostgresAdapter();
  try {
    await adapter.execute(
      `INSERT INTO users (id, email, display_name, password_hash) VALUES (?, ?, ?, ?)`,
      ['u1', 'owner@example.com', 'Owner One', 'hash_1'],
    );
    await adapter.execute(
      `INSERT INTO workspaces (id, name, status, created_by_user_id) VALUES (?, ?, 'ACTIVE', ?)`,
      ['ws1', 'BioLab HQ', 'u1'],
    );
    await adapter.execute(
      `INSERT INTO workspace_memberships (id, workspace_id, user_id, role, status) VALUES (?, ?, ?, 'OWNER', 'ACTIVE')`,
      ['m1', 'ws1', 'u1'],
    );

    // Group C partial unique index: duplicate ACTIVE membership blocked (409)
    await assert.rejects(
      () =>
        adapter.execute(
          `INSERT INTO workspace_memberships (id, workspace_id, user_id, role, status) VALUES (?, ?, ?, 'ADMIN', 'ACTIVE')`,
          ['m2', 'ws1', 'u1'],
        ),
      (err) => err.statusCode === 409 && err.code === 'DUPLICATE_RECORD',
    );

    // Setup warehouse, locations, category, product
    await adapter.execute(
      `INSERT INTO warehouses (id, workspace_id, code, name) VALUES ('wh1', 'ws1', 'WH1', 'Main Hub')`,
    );
    await adapter.execute(
      `INSERT INTO storage_locations (id, workspace_id, warehouse_id, code, name, latitude, longitude)
       VALUES ('loc1', 'ws1', 'wh1', 'A1', 'Cold Vault', 37.7749, -122.4194)`,
    );
    await adapter.execute(
      `INSERT INTO categories (id, workspace_id, name) VALUES ('cat1', 'ws1', 'Reagents')`,
    );
    await adapter.execute(
      `INSERT INTO products (id, workspace_id, category_id, sku, name, base_unit_id, batch_tracking_enabled)
       VALUES ('prod1', 'ws1', 'cat1', 'SKU-01', 'Thermal Sensor', 'uom_ea', 0)`,
    );

    // Group A partial unique index for non-batched balance (physical_batch_id IS NULL)
    await adapter.execute(
      `INSERT INTO inventory_balances (id, workspace_id, location_id, product_id, physical_batch_id, on_hand_quantity_scaled, reserved_quantity_scaled)
       VALUES ('bal1', 'ws1', 'loc1', 'prod1', NULL, 50000000, 10000000)`,
    );
    await assert.rejects(
      () =>
        adapter.execute(
          `INSERT INTO inventory_balances (id, workspace_id, location_id, product_id, physical_batch_id, on_hand_quantity_scaled, reserved_quantity_scaled)
           VALUES ('bal2', 'ws1', 'loc1', 'prod1', NULL, 1000000, 0)`,
        ),
      (err) => err.statusCode === 409 && err.code === 'DUPLICATE_RECORD',
    );

    // CHECK constraint: reserved_quantity_scaled <= on_hand_quantity_scaled
    await assert.rejects(
      () =>
        adapter.execute(
          `UPDATE inventory_balances SET reserved_quantity_scaled = 60000000 WHERE id = 'bal1'`,
        ),
      (err) => err.statusCode === 422 && err.code === 'CONSTRAINT_VIOLATION',
    );

    // PL/pgSQL immutability trigger on POSTED stock_transactions
    await adapter.execute(
      `INSERT INTO stock_transactions (
         id, workspace_id, transaction_type, status, location_id, product_id,
         quantity_delta_scaled, original_quantity_scaled, unit_id, reason_code, created_by_user_id
       ) VALUES ('tx1', 'ws1', 'STOCK_IN', 'POSTED', 'loc1', 'prod1', 50000000, 50000000, 'uom_ea', 'RECEIPT', 'u1')`,
    );
    await assert.rejects(
      () => adapter.execute(`UPDATE stock_transactions SET notes = 'tampered' WHERE id = 'tx1'`),
      (err) => err.statusCode === 422 && err.code === 'IMMUTABILITY_VIOLATION',
    );
    await assert.rejects(
      () => adapter.execute(`DELETE FROM stock_transactions WHERE id = 'tx1'`),
      (err) => err.statusCode === 422 && err.code === 'IMMUTABILITY_VIOLATION',
    );

    // PL/pgSQL immutability trigger on audit_logs
    await adapter.execute(
      `INSERT INTO audit_logs (id, workspace_id, actor_user_id, actor_role, action, entity_type, entity_id, summary)
       VALUES ('aud1', 'ws1', 'u1', 'OWNER', 'CREATED', 'product', 'prod1', 'Created SKU-01')`,
    );
    await assert.rejects(
      () => adapter.execute(`DELETE FROM audit_logs WHERE id = 'aud1'`),
      (err) => err.statusCode === 422 && err.code === 'IMMUTABILITY_VIOLATION',
    );

    // Atomic transaction rollback test
    await assert.rejects(() =>
      adapter.transaction(async (tx) => {
        await tx.execute(
          `INSERT INTO categories (id, workspace_id, name) VALUES ('cat_rollback', 'ws1', 'Temporary')`,
        );
        throw new Error('SIMULATED_TX_FAILURE');
      }),
    );
    const rolledBack = await adapter.queryOne(
      `SELECT id FROM categories WHERE id = 'cat_rollback'`,
    );
    assert.equal(rolledBack, null);
  } finally {
    await adapter.close();
  }
});

test('PostgreSQL 17 RLS: Workspace Isolation Policy blocks cross-workspace reads and writes under least-privilege smart_inventory_app role', async () => {
  const { adapter } = await createRealPostgresAdapter();
  try {
    // Seed 2 completely isolated workspaces & 2 users
    await adapter.execute(
      `INSERT INTO users (id, email, display_name, password_hash) VALUES
       ('u_a', 'alice@ws-a.com', 'Alice', 'h1'),
       ('u_b', 'bob@ws-b.com', 'Bob', 'h2')`,
    );
    await adapter.execute(
      `INSERT INTO workspaces (id, name, status, created_by_user_id) VALUES
       ('ws_a', 'Alpha Clinic', 'ACTIVE', 'u_a'),
       ('ws_b', 'Beta Depot', 'ACTIVE', 'u_b')`,
    );
    await adapter.execute(
      `INSERT INTO workspace_memberships (id, workspace_id, user_id, role, status) VALUES
       ('mem_a', 'ws_a', 'u_a', 'OWNER', 'ACTIVE'),
       ('mem_b', 'ws_b', 'u_b', 'OWNER', 'ACTIVE')`,
    );
    await adapter.execute(
      `INSERT INTO categories (id, workspace_id, name) VALUES
       ('cat_a', 'ws_a', 'Alpha Cat'),
       ('cat_b', 'ws_b', 'Beta Cat')`,
    );

    // Alice scoped to ws_a via RLS sees ONLY Alpha Cat (0 rows from ws_b)
    const aliceCats = await adapter.withWorkspaceContext(
      { workspaceId: 'ws_a', userId: 'u_a', asAppRole: true },
      (tx) => tx.queryAll('SELECT id, workspace_id, name FROM categories'),
    );
    assert.equal(aliceCats.length, 1);
    assert.equal(aliceCats[0].id, 'cat_a');

    // Alice attempting to read ws_b while setting ws_b context still sees 0 rows (not an active member!)
    const crossRead = await adapter.withWorkspaceContext(
      { workspaceId: 'ws_b', userId: 'u_a', asAppRole: true },
      (tx) => tx.queryAll('SELECT id FROM categories'),
    );
    assert.equal(crossRead.length, 0);

    // Alice attempting to insert into ws_b is explicitly rejected by PostgreSQL RLS WITH CHECK
    await assert.rejects(
      () =>
        adapter.withWorkspaceContext(
          { workspaceId: 'ws_a', userId: 'u_a', asAppRole: true },
          (tx) =>
            tx.execute(
              `INSERT INTO categories (id, workspace_id, name) VALUES ('cat_evil', 'ws_b', 'Injected')`,
            ),
        ),
      (err) => err.statusCode === 403 && err.code === 'RLS_POLICY_DENIED',
    );
  } finally {
    await adapter.close();
  }
});

test('Gate 2 Policy Register (43 items), Gate 5 Production PostgreSQL TLS Guard & Incremental Sync Pull', async () => {
  // Verify exact 43-item Gate 2 coverage (35 Tier-2 + 8 Tier-3)
  assert.equal(GATE2_POLICY_REGISTER.length, 43);
  assert.equal(
    GATE2_POLICY_REGISTER.filter((i) => i.tier === 'TIER_2').length,
    35,
  );
  assert.equal(
    GATE2_POLICY_REGISTER.filter((i) => i.tier === 'TIER_3').length,
    8,
  );

  // Verify Gate 5 production fail-fast refuses disabled TLS on PostgreSQL
  assert.throws(
    () =>
      loadEnv({
        nodeEnv: 'production',
        serviceRole: 'user',
        dbDriver: 'postgres',
        databaseUrl: 'postgresql://user:pass@db.example.supabase.co:5432/postgres',
        supabaseDbSsl: 'disable',
        userJwtSecret: 'a-very-strong-production-user-secret-min-32-chars',
        corsOrigin: 'https://admin.smartinventory.app',
      }),
    /SECURITY_CONFIG_ERROR/,
  );

  // Verify incremental ?since= pull + sync_cursors tracking on live backend app
  const app = await buildApp({ dbPath: ':memory:', seed: true });
  try {
    const loginRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'owner@smartinventory.app', password: DEMO_PASSWORD },
    });
    assert.equal(loginRes.statusCode, 200);
    const { accessToken } = loginRes.json();

    const fullPull = await app.inject({
      method: 'GET',
      url: '/api/v1/sync/pull?deviceId=dev_tablet_01',
      headers: {
        authorization: `Bearer ${accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
    });
    assert.equal(fullPull.statusCode, 200);
    const fullBody = fullPull.json();
    assert.equal(fullBody.syncMode, 'FULL');
    assert.ok(fullBody.products.length > 0);
    assert.ok(fullBody.cursor);

    // Incremental pull right after full cursor returns 0 modified products
    const incEmpty = await app.inject({
      method: 'GET',
      url: `/api/v1/sync/pull?since=${encodeURIComponent(fullBody.cursor)}&deviceId=dev_tablet_01`,
      headers: {
        authorization: `Bearer ${accessToken}`,
        'x-workspace-id': 'ws_apex',
      },
    });
    assert.equal(incEmpty.statusCode, 200);
    const incEmptyBody = incEmpty.json();
    assert.equal(incEmptyBody.syncMode, 'INCREMENTAL');
    assert.equal(incEmptyBody.products.length, 0);

    // Verify sync_cursors persisted incremented sequence for device
    const cursorRow = app.db
      .prepare('SELECT * FROM sync_cursors WHERE workspace_id = ? AND device_id = ?')
      .get('ws_apex', 'dev_tablet_01');
    assert.ok(cursorRow);
    assert.equal(Number(cursorRow.last_server_seq), 2);
  } finally {
    await app.close();
  }
});
