import test from 'node:test';
import assert from 'node:assert/strict';
import { PGlite } from '@electric-sql/pglite';
import { PostgresDatabaseAdapter } from '../src/db/databaseAdapter.js';
import { runPostgresMigrations } from '../src/db/migrationRunner.js';

const ALL_19_WS_TABLES = [
  'custom_roles',
  'workspace_memberships',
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
  'uploaded_files',
  'sync_idempotency_keys',
  'sync_cursors',
];

/**
 * Seeds a clean isolated PostgreSQL instance with migrations 001-003 and two
 * completely separate tenant workspaces (`ws_a` owned by `u_a` + second owner `u_a2`
 * + revoked/expired user `u_revoked`; `ws_b` owned by `u_b`), populating rows across
 * ALL 21 RLS-protected tables so every single policy is exercised.
 */
async function createIsolatedRlsFixture() {
  const pg = new PGlite();
  const adapter = new PostgresDatabaseAdapter(pg, { isPglite: true });
  await runPostgresMigrations(adapter);

  // Users
  await adapter.execute(
    `INSERT INTO users (id, email, display_name, password_hash, is_active) VALUES
     ('u_a', 'alice@alpha.test', 'Alice Owner', 'scrypt$16384$8$1$a$b', 1),
     ('u_a2', 'alex@alpha.test', 'Alex Second Owner', 'scrypt$16384$8$1$a$b', 1),
     ('u_revoked', 'revoked@alpha.test', 'Revoked Member', 'scrypt$16384$8$1$a$b', 1),
     ('u_b', 'bob@beta.test', 'Bob Owner', 'scrypt$16384$8$1$a$b', 1)`,
  );

  // Workspaces (RLS table #20)
  await adapter.execute(
    `INSERT INTO workspaces (id, name, status, created_by_user_id) VALUES
     ('ws_a', 'Alpha Clinic', 'ACTIVE', 'u_a'),
     ('ws_b', 'Beta Depot', 'ACTIVE', 'u_b')`,
  );

  // Custom roles (#1)
  await adapter.execute(
    `INSERT INTO custom_roles (id, workspace_id, name, permissions_json) VALUES
     ('cr_a', 'ws_a', 'Alpha Auditor', '["audit:read"]'),
     ('cr_b', 'ws_b', 'Beta Auditor', '["audit:read"]')`,
  );

  // Workspace memberships (#2) — includes active owners and revoked/non-active member
  await adapter.execute(
    `INSERT INTO workspace_memberships (id, workspace_id, user_id, role, status) VALUES
     ('mem_a', 'ws_a', 'u_a', 'OWNER', 'ACTIVE'),
     ('mem_a2', 'ws_a', 'u_a2', 'OWNER', 'ACTIVE'),
     ('mem_revoked', 'ws_a', 'u_revoked', 'ADMIN', 'REVOKED'),
     ('mem_b', 'ws_b', 'u_b', 'OWNER', 'ACTIVE')`,
  );

  // Warehouses (#3)
  await adapter.execute(
    `INSERT INTO warehouses (id, workspace_id, code, name) VALUES
     ('wh_a', 'ws_a', 'WHA', 'Alpha Warehouse'),
     ('wh_b', 'ws_b', 'WHB', 'Beta Warehouse')`,
  );

  // Storage locations (#4)
  await adapter.execute(
    `INSERT INTO storage_locations (id, workspace_id, warehouse_id, code, name) VALUES
     ('loc_a1', 'ws_a', 'wh_a', 'A1', 'Alpha Vault 1'),
     ('loc_a2', 'ws_a', 'wh_a', 'A2', 'Alpha Vault 2'),
     ('loc_b1', 'ws_b', 'wh_b', 'B1', 'Beta Vault 1'),
     ('loc_b2', 'ws_b', 'wh_b', 'B2', 'Beta Vault 2')`,
  );

  // Categories (#5)
  await adapter.execute(
    `INSERT INTO categories (id, workspace_id, name) VALUES
     ('cat_a', 'ws_a', 'Alpha Reagents'),
     ('cat_b', 'ws_b', 'Beta Reagents')`,
  );

  // Products (#6)
  await adapter.execute(
    `INSERT INTO products (id, workspace_id, category_id, sku, name, base_unit_id, batch_tracking_enabled) VALUES
     ('prod_a', 'ws_a', 'cat_a', 'SKU-A1', 'Alpha Vial', 'uom_ea', 1),
     ('prod_b', 'ws_b', 'cat_b', 'SKU-B1', 'Beta Vial', 'uom_ea', 1)`,
  );

  // Product packaging configurations (#7)
  await adapter.execute(
    `INSERT INTO product_packaging_configurations
       (id, workspace_id, product_id, packaging_unit_id, conversion_numerator, conversion_denominator, version)
     VALUES
       ('pkg_a', 'ws_a', 'prod_a', 'uom_box', 10, 1, 1),
       ('pkg_b', 'ws_b', 'prod_b', 'uom_box', 10, 1, 1)`,
  );

  // Physical batches (#8)
  await adapter.execute(
    `INSERT INTO physical_batches (id, workspace_id, product_id, batch_number, expiry_date) VALUES
     ('bat_a', 'ws_a', 'prod_a', 'LOT-A-01', '2027-06-01'),
     ('bat_b', 'ws_b', 'prod_b', 'LOT-B-01', '2027-06-01')`,
  );

  // Inventory balances (#9)
  await adapter.execute(
    `INSERT INTO inventory_balances
       (id, workspace_id, location_id, product_id, physical_batch_id, on_hand_quantity_scaled, reserved_quantity_scaled)
     VALUES
       ('bal_a', 'ws_a', 'loc_a1', 'prod_a', 'bat_a', 100000000, 10000000),
       ('bal_b', 'ws_b', 'loc_b1', 'prod_b', 'bat_b', 200000000, 20000000)`,
  );

  // Inventory reservations (#10)
  await adapter.execute(
    `INSERT INTO inventory_reservations
       (id, workspace_id, balance_id, location_id, product_id, physical_batch_id, quantity_scaled, status, expires_at, created_by_user_id)
     VALUES
       ('res_a', 'ws_a', 'bal_a', 'loc_a1', 'prod_a', 'bat_a', 10000000, 'ACTIVE', '2027-01-01T00:00:00Z', 'u_a'),
       ('res_b', 'ws_b', 'bal_b', 'loc_b1', 'prod_b', 'bat_b', 20000000, 'ACTIVE', '2027-01-01T00:00:00Z', 'u_b')`,
  );

  // Stock transactions (#11)
  await adapter.execute(
    `INSERT INTO stock_transactions
       (id, workspace_id, transaction_type, status, location_id, product_id, physical_batch_id,
        quantity_delta_scaled, original_quantity_scaled, unit_id, reason_code, created_by_user_id)
     VALUES
       ('tx_a1', 'ws_a', 'STOCK_IN', 'POSTED', 'loc_a1', 'prod_a', 'bat_a', 100000000, 100000000, 'uom_ea', 'INIT', 'u_a'),
       ('tx_a2', 'ws_a', 'REVERSAL', 'POSTED', 'loc_a1', 'prod_a', 'bat_a', -1000000, 1000000, 'uom_ea', 'REV', 'u_a'),
       ('tx_b1', 'ws_b', 'STOCK_IN', 'POSTED', 'loc_b1', 'prod_b', 'bat_b', 200000000, 200000000, 'uom_ea', 'INIT', 'u_b'),
       ('tx_b2', 'ws_b', 'REVERSAL', 'POSTED', 'loc_b1', 'prod_b', 'bat_b', -1000000, 1000000, 'uom_ea', 'REV', 'u_b')`,
  );

  // Transaction unit snapshots (#12)
  await adapter.execute(
    `INSERT INTO transaction_unit_snapshots
       (id, workspace_id, transaction_id, entered_unit_id, base_unit_id, packaging_config_id,
        conversion_numerator, conversion_denominator, entered_quantity_scaled, canonical_quantity_scaled)
     VALUES
       ('snap_a', 'ws_a', 'tx_a1', 'uom_ea', 'uom_ea', NULL, 1, 1, 100000000, 100000000),
       ('snap_b', 'ws_b', 'tx_b1', 'uom_ea', 'uom_ea', NULL, 1, 1, 200000000, 200000000)`,
  );

  // Transaction reversals (#13)
  await adapter.execute(
    `INSERT INTO transaction_reversals
       (id, workspace_id, original_transaction_id, reversal_transaction_id, reversed_quantity_scaled, reason, created_by_user_id)
     VALUES
       ('rev_a', 'ws_a', 'tx_a1', 'tx_a2', 1000000, 'CORRECTION', 'u_a'),
       ('rev_b', 'ws_b', 'tx_b1', 'tx_b2', 1000000, 'CORRECTION', 'u_b')`,
  );

  // Stock transfers (#14)
  await adapter.execute(
    `INSERT INTO stock_transfers
       (id, workspace_id, source_location_id, destination_location_id, product_id, physical_batch_id, requested_quantity_scaled, status, created_by_user_id)
     VALUES
       ('tr_a', 'ws_a', 'loc_a1', 'loc_a2', 'prod_a', 'bat_a', 5000000, 'REQUESTED', 'u_a'),
       ('tr_b', 'ws_b', 'loc_b1', 'loc_b2', 'prod_b', 'bat_b', 5000000, 'REQUESTED', 'u_b')`,
  );

  // Audit logs (#15)
  await adapter.execute(
    `INSERT INTO audit_logs
       (id, workspace_id, actor_user_id, actor_role, action, entity_type, entity_id, summary)
     VALUES
       ('aud_a', 'ws_a', 'u_a', 'OWNER', 'CREATED', 'PRODUCT', 'prod_a', 'Alpha audit'),
       ('aud_b', 'ws_b', 'u_b', 'OWNER', 'CREATED', 'PRODUCT', 'prod_b', 'Beta audit')`,
  );

  // Notifications (#16)
  await adapter.execute(
    `INSERT INTO notifications (id, workspace_id, type, severity, title, body) VALUES
     ('not_a', 'ws_a', 'LOW_STOCK', 'WARNING', 'Alpha Alert', 'Alpha body'),
     ('not_b', 'ws_b', 'LOW_STOCK', 'WARNING', 'Beta Alert', 'Beta body')`,
  );

  // Notification reads (RLS table #21)
  await adapter.execute(
    `INSERT INTO notification_reads (notification_id, user_id) VALUES
     ('not_a', 'u_a'),
     ('not_b', 'u_b')`,
  );

  // Uploaded files (#17)
  await adapter.execute(
    `INSERT INTO uploaded_files (id, workspace_id, uploaded_by_user_id, mime_type, byte_size, storage_filename, original_name) VALUES
     ('up_a', 'ws_a', 'u_a', 'image/png', 128, 'a.png', 'alpha.png'),
     ('up_b', 'ws_b', 'u_b', 'image/png', 128, 'b.png', 'beta.png')`,
  );

  // Sync idempotency keys (#18)
  await adapter.execute(
    `INSERT INTO sync_idempotency_keys (idempotency_key, workspace_id, user_id, operation_type, payload_hash, state, status_code, response_json) VALUES
     ('key_a', 'ws_a', 'u_a', 'STOCK_IN', 'hash_a', 'COMPLETED', 200, '{}'),
     ('key_b', 'ws_b', 'u_b', 'STOCK_IN', 'hash_b', 'COMPLETED', 200, '{}')`,
  );

  // Sync cursors (#19)
  await adapter.execute(
    `INSERT INTO sync_cursors (id, workspace_id, user_id, device_id, last_server_seq) VALUES
     ('cur_a', 'ws_a', 'u_a', 'dev_a', 1),
     ('cur_b', 'ws_b', 'u_b', 'dev_b', 1)`,
  );

  return { pg, adapter };
}

test('SEC-ST-003: All 21 RLS policies enforce strict Workspace A vs Workspace B read and write isolation under smart_inventory_app', async () => {
  const { adapter } = await createIsolatedRlsFixture();
  try {
    // Verify exact 21 RLS-enabled & forced tables and 21 policies targeting smart_inventory_app
    const rlsTables = await adapter.queryAll(`
      SELECT c.relname, c.relrowsecurity, c.relforcerowsecurity
      FROM pg_class c
      JOIN pg_namespace n ON n.oid = c.relnamespace
      WHERE n.nspname = 'public' AND c.relkind = 'r' AND c.relrowsecurity = true
      ORDER BY c.relname
    `);
    assert.equal(rlsTables.length, 21);
    assert.ok(rlsTables.every((t) => t.relforcerowsecurity === true));

    const policies = await adapter.queryAll(`
      SELECT tablename, policyname, roles::text AS roles
      FROM pg_policies
      WHERE schemaname = 'public'
    `);
    assert.equal(policies.length, 21);
    assert.ok(policies.every((p) => p.roles === '{smart_inventory_app}'));

    // 1. Workspace A (Alice) reads EVERY ONE of the 19 workspace-scoped tables:
    //    MUST see >= 1 row from ws_a and ZERO rows from ws_b!
    await adapter.withWorkspaceContext(
      { workspaceId: 'ws_a', userId: 'u_a', asAppRole: true },
      async (tx) => {
        const who = await tx.queryOne('SELECT current_user AS u');
        assert.equal(who.u, 'smart_inventory_app');

        for (const tbl of ALL_19_WS_TABLES) {
          const rows = await tx.queryAll(`SELECT workspace_id FROM ${tbl}`);
          assert.ok(rows.length >= 1, `Expected >= 1 ws_a row in ${tbl}`);
          assert.ok(
            rows.every((r) => r.workspace_id === 'ws_a'),
            `Cross-workspace read leak detected in table ${tbl}`,
          );
        }

        // Table #20: workspaces -> only ws_a visible
        const wsRows = await tx.queryAll('SELECT id FROM workspaces');
        assert.deepEqual(
          wsRows.map((r) => r.id),
          ['ws_a'],
        );

        // Table #21: notification_reads -> only u_a visible
        const nrRows = await tx.queryAll('SELECT notification_id, user_id FROM notification_reads');
        assert.deepEqual(nrRows, [{ notification_id: 'not_a', user_id: 'u_a' }]);
      },
    );

    // 2. Workspace A CANNOT INSERT into Workspace B (42501 RLS_POLICY_DENIED)
    await assert.rejects(
      () =>
        adapter.withWorkspaceContext(
          { workspaceId: 'ws_a', userId: 'u_a', asAppRole: true },
          (tx) =>
            tx.execute(
              `INSERT INTO categories (id, workspace_id, name) VALUES ('cat_evil', 'ws_b', 'Evil')`,
            ),
        ),
      (err) => err.statusCode === 403 && err.code === 'RLS_POLICY_DENIED',
    );

    // 3. Workspace A CANNOT UPDATE or DELETE Workspace B rows (0 rows visible/affected)
    const crossModify = await adapter.withWorkspaceContext(
      { workspaceId: 'ws_a', userId: 'u_a', asAppRole: true },
      async (tx) => {
        const upd = await tx.execute(
          `UPDATE categories SET name = 'Tampered' WHERE id = 'cat_b'`,
        );
        const del = await tx.execute(`DELETE FROM categories WHERE id = 'cat_b'`);
        return { upd: upd.rowCount, del: del.rowCount };
      },
    );
    assert.equal(crossModify.upd, 0);
    assert.equal(crossModify.del, 0);

    // Verify Beta's row is completely untouched
    const betaCat = await adapter.queryOne(`SELECT name FROM categories WHERE id = 'cat_b'`);
    assert.equal(betaCat.name, 'Beta Reagents');

    // 4. Workspace A CANNOT move its own row into Workspace B via UPDATE (WITH CHECK denies)
    await assert.rejects(
      () =>
        adapter.withWorkspaceContext(
          { workspaceId: 'ws_a', userId: 'u_a', asAppRole: true },
          (tx) =>
            tx.execute(`UPDATE categories SET workspace_id = 'ws_b' WHERE id = 'cat_a'`),
        ),
      (err) => err.statusCode === 403 && err.code === 'RLS_POLICY_DENIED',
    );
  } finally {
    await adapter.close();
  }
});

test('SEC-ST-003: User A cannot impersonate User B, missing RLS context denies access, and revoked/expired membership denies access', async () => {
  const { adapter } = await createIsolatedRlsFixture();
  try {
    // 1. User A attempting to target Workspace B (even if setting workspaceId='ws_b') sees 0 rows & cannot write
    const impersonateRead = await adapter.withWorkspaceContext(
      { workspaceId: 'ws_b', userId: 'u_a', asAppRole: true },
      async (tx) => {
        const cats = await tx.queryAll('SELECT id FROM categories');
        const prods = await tx.queryAll('SELECT id FROM products');
        const ws = await tx.queryAll('SELECT id FROM workspaces');
        return { cats, prods, ws };
      },
    );
    assert.equal(impersonateRead.cats.length, 0);
    assert.equal(impersonateRead.prods.length, 0);
    // workspaces returns ws_a (where u_a is active), NEVER ws_b
    assert.deepEqual(
      impersonateRead.ws.map((r) => r.id),
      ['ws_a'],
    );

    // User A cannot insert a notification_reads receipt for User B
    await assert.rejects(
      () =>
        adapter.withWorkspaceContext(
          { workspaceId: 'ws_a', userId: 'u_a', asAppRole: true },
          (tx) =>
            tx.execute(
              `INSERT INTO notification_reads (notification_id, user_id) VALUES ('not_a', 'u_b')`,
            ),
        ),
      (err) => err.statusCode === 403 && err.code === 'RLS_POLICY_DENIED',
    );

    // User A cannot create a workspace impersonating User B as created_by_user_id
    await assert.rejects(
      () =>
        adapter.withWorkspaceContext(
          { workspaceId: 'ws_a', userId: 'u_a', asAppRole: true },
          (tx) =>
            tx.execute(
              `INSERT INTO workspaces (id, name, status, created_by_user_id) VALUES ('ws_spoof', 'Spoofed', 'ACTIVE', 'u_b')`,
            ),
        ),
      (err) => err.statusCode === 403 && err.code === 'RLS_POLICY_DENIED',
    );

    // 2. Missing RLS context (both unset, only workspace set, only user set) denies ALL access
    for (const ctx of [
      { workspaceId: undefined, userId: undefined, asAppRole: true },
      { workspaceId: 'ws_a', userId: undefined, asAppRole: true },
      { workspaceId: undefined, userId: 'u_a', asAppRole: true },
    ]) {
      await adapter.withWorkspaceContext(ctx, async (tx) => {
        for (const tbl of ALL_19_WS_TABLES) {
          const rows = await tx.queryAll(`SELECT workspace_id FROM ${tbl}`);
          assert.equal(
            rows.length,
            0,
            `Expected 0 rows in ${tbl} with incomplete context ${JSON.stringify(ctx)}`,
          );
        }
      });

      await assert.rejects(
        () =>
          adapter.withWorkspaceContext(ctx, (tx) =>
            tx.execute(
              `INSERT INTO categories (id, workspace_id, name) VALUES ('cat_noctx', 'ws_a', 'No Context')`,
            ),
          ),
        (err) => err.statusCode === 403 && err.code === 'RLS_POLICY_DENIED',
      );
    }

    // 3. Revoked / expired membership (`status != 'ACTIVE'`) denies ALL reads & writes
    await adapter.withWorkspaceContext(
      { workspaceId: 'ws_a', userId: 'u_revoked', asAppRole: true },
      async (tx) => {
        for (const tbl of ALL_19_WS_TABLES) {
          const rows = await tx.queryAll(`SELECT workspace_id FROM ${tbl}`);
          assert.equal(rows.length, 0, `Revoked member must see 0 rows in ${tbl}`);
        }
        const ws = await tx.queryAll('SELECT id FROM workspaces');
        assert.equal(ws.length, 0);
      },
    );

    await assert.rejects(
      () =>
        adapter.withWorkspaceContext(
          { workspaceId: 'ws_a', userId: 'u_revoked', asAppRole: true },
          (tx) =>
            tx.execute(
              `INSERT INTO categories (id, workspace_id, name) VALUES ('cat_revoked', 'ws_a', 'Denied')`,
            ),
        ),
      (err) => err.statusCode === 403 && err.code === 'RLS_POLICY_DENIED',
    );
  } finally {
    await adapter.close();
  }
});

test('SEC-ST-003: Pooled connection reuse, workspace switching, and transaction rollback never leak role or workspace/user context', async () => {
  const { adapter } = await createIsolatedRlsFixture();
  try {
    // Simulate a 1-connection pool by reusing the exact same underlying PG session across sequential transactions:

    // Tx 1: Workspace A as Alice under smart_inventory_app -> COMMIT
    const tx1 = await adapter.withWorkspaceContext(
      { workspaceId: 'ws_a', userId: 'u_a', asAppRole: true },
      async (tx) => {
        const cur = await tx.queryOne(
          `SELECT current_user AS role, app_current_workspace_id() AS ws, app_current_user_id() AS uid`,
        );
        const cats = await tx.queryAll('SELECT id FROM categories');
        return { cur, cats };
      },
    );
    assert.deepEqual(tx1.cur, { role: 'smart_inventory_app', ws: 'ws_a', uid: 'u_a' });
    assert.deepEqual(
      tx1.cats.map((r) => r.id),
      ['cat_a'],
    );

    // Between pooled checkouts (outside tx): role & transaction-local GUCs MUST have reset completely!
    const idleAfterCommit = await adapter.queryOne(
      `SELECT current_user AS role, app_current_workspace_id() AS ws, app_current_user_id() AS uid`,
    );
    assert.notEqual(idleAfterCommit.role, 'smart_inventory_app');
    assert.equal(idleAfterCommit.ws, null);
    assert.equal(idleAfterCommit.uid, null);

    // Tx 2: Switch to Workspace B as Bob on the SAME pooled connection -> ZERO Alpha rows visible
    const tx2 = await adapter.withWorkspaceContext(
      { workspaceId: 'ws_b', userId: 'u_b', asAppRole: true },
      async (tx) => {
        const cur = await tx.queryOne(
          `SELECT current_user AS role, app_current_workspace_id() AS ws, app_current_user_id() AS uid`,
        );
        const cats = await tx.queryAll('SELECT id FROM categories');
        return { cur, cats };
      },
    );
    assert.deepEqual(tx2.cur, { role: 'smart_inventory_app', ws: 'ws_b', uid: 'u_b' });
    assert.deepEqual(
      tx2.cats.map((r) => r.id),
      ['cat_b'],
    );

    // Tx 3: Abort / ROLLBACK mid-transaction after setting ws_a + u_a + smart_inventory_app
    await assert.rejects(
      () =>
        adapter.withWorkspaceContext(
          { workspaceId: 'ws_a', userId: 'u_a', asAppRole: true },
          async (tx) => {
            await tx.execute(
              `INSERT INTO categories (id, workspace_id, name) VALUES ('cat_rolled_back', 'ws_a', 'Temp')`,
            );
            throw new Error('SIMULATED_MID_TX_ABORT');
          },
        ),
      /SIMULATED_MID_TX_ABORT/,
    );

    // Immediately after rollback on the SAME pooled connection:
    // (a) Context & role are completely cleared
    const idleAfterRollback = await adapter.queryOne(
      `SELECT current_user AS role, app_current_workspace_id() AS ws, app_current_user_id() AS uid`,
    );
    assert.notEqual(idleAfterRollback.role, 'smart_inventory_app');
    assert.equal(idleAfterRollback.ws, null);
    assert.equal(idleAfterRollback.uid, null);

    // (b) Subsequent checkout with NO context under smart_inventory_app sees ZERO leaked ws_a rows
    const postRollbackNoCtx = await adapter.withWorkspaceContext(
      { workspaceId: undefined, userId: undefined, asAppRole: true },
      (tx) => tx.queryAll('SELECT id FROM categories'),
    );
    assert.equal(postRollbackNoCtx.length, 0);

    // (c) Rolled-back row does not exist
    const ghostRow = await adapter.queryOne(
      `SELECT id FROM categories WHERE id = 'cat_rolled_back'`,
    );
    assert.equal(ghostRow, null);
  } finally {
    await adapter.close();
  }
});

test('SEC-ST-003: Reproduces Supabase BYPASSRLS bypass, PG17 SET FALSE failure, WITH INHERIT FALSE SET TRUE fix, Streamlit bootstrap deadlock (RLS-DEF-001), and second-OWNER limitation (RLS-DEF-003)', async () => {
  const { adapter } = await createIsolatedRlsFixture();
  try {
    // 1. Simulate Supabase non-superuser `postgres` role (BYPASSRLS, ADMIN TRUE, INHERIT FALSE, SET FALSE)
    await adapter.execRaw(`
      CREATE ROLE sim_supabase_postgres NOSUPERUSER CREATEROLE BYPASSRLS LOGIN;
      GRANT USAGE ON SCHEMA public TO sim_supabase_postgres;
      GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO sim_supabase_postgres;
      GRANT smart_inventory_app TO sim_supabase_postgres WITH ADMIN TRUE, INHERIT FALSE, SET FALSE;
    `);

    // Verify exact live Supabase pg_has_role state: MEMBER=true, USAGE=false, SET=false
    const preGrantFlags = await adapter.queryOne(`
      SELECT
        pg_has_role('sim_supabase_postgres', 'smart_inventory_app', 'MEMBER') AS has_member,
        pg_has_role('sim_supabase_postgres', 'smart_inventory_app', 'USAGE') AS has_usage,
        pg_has_role('sim_supabase_postgres', 'smart_inventory_app', 'SET') AS has_set
    `);
    assert.deepEqual(preGrantFlags, { has_member: true, has_usage: false, has_set: false });

    // Under sim_supabase_postgres WITHOUT role switch: BYPASSRLS reads BOTH workspaces even with ws_a context!
    const bypassRows = await adapter.transaction(async (tx) => {
      await tx.execute('SET LOCAL SESSION AUTHORIZATION sim_supabase_postgres');
      await tx.queryOne("SELECT set_config('app.current_workspace_id', 'ws_a', true)");
      await tx.queryOne("SELECT set_config('app.current_user_id', 'u_a', true)");
      return tx.queryAll('SELECT id, workspace_id FROM categories ORDER BY id');
    });
    assert.equal(bypassRows.length, 2, 'BYPASSRLS role bypasses RLS when SET LOCAL ROLE is not active');

    // Attempting SET LOCAL ROLE smart_inventory_app while set_option = FALSE fails with 42501!
    await assert.rejects(
      () =>
        adapter.transaction(async (tx) => {
          await tx.execute('SET LOCAL SESSION AUTHORIZATION sim_supabase_postgres');
          await tx.execute('SET LOCAL ROLE smart_inventory_app');
        }),
      (err) => err.statusCode === 403 && err.code === 'RLS_POLICY_DENIED',
    );

    // 2. Apply exact proposed_004 grant (`WITH INHERIT FALSE, SET TRUE`) inside ISOLATED test DB
    await adapter.execRaw(
      `GRANT smart_inventory_app TO sim_supabase_postgres WITH INHERIT FALSE, SET TRUE;`,
    );

    const postGrantFlags = await adapter.queryOne(`
      SELECT
        pg_has_role('sim_supabase_postgres', 'smart_inventory_app', 'MEMBER') AS has_member,
        pg_has_role('sim_supabase_postgres', 'smart_inventory_app', 'USAGE') AS has_usage,
        pg_has_role('sim_supabase_postgres', 'smart_inventory_app', 'SET') AS has_set
    `);
    assert.deepEqual(postGrantFlags, { has_member: true, has_usage: false, has_set: true });

    // Now sim_supabase_postgres CAN switch via SET LOCAL ROLE smart_inventory_app -> RLS strictly enforced!
    const enforcedRows = await adapter.transaction(async (tx) => {
      await tx.execute('SET LOCAL SESSION AUTHORIZATION sim_supabase_postgres');
      await tx.execute('SET LOCAL ROLE smart_inventory_app');
      await tx.queryOne("SELECT set_config('app.current_workspace_id', 'ws_a', true)");
      await tx.queryOne("SELECT set_config('app.current_user_id', 'u_a', true)");
      return tx.queryAll('SELECT id, workspace_id FROM categories ORDER BY id');
    });
    assert.deepEqual(enforcedRows, [{ id: 'cat_a', workspace_id: 'ws_a' }]);

    // 3. Reproduce RLS-DEF-001: Running pre-workspace login discovery (`_fetch_admin_workspaces`)
    //    or `create_workspace` initial OWNER membership bootstrap under `smart_inventory_app`
    //    with NULL workspace_id returns 0 workspaces / fails with 42501 RLS_POLICY_DENIED!
    const preWorkspaceDiscoveryUnderAppRole = await adapter.withWorkspaceContext(
      { workspaceId: undefined, userId: 'u_a', asAppRole: true },
      (tx) =>
        tx.queryAll(
          `SELECT wm.workspace_id, w.name
           FROM workspace_memberships wm
           JOIN workspaces w ON w.id = wm.workspace_id
           WHERE wm.user_id = 'u_a' AND wm.status = 'ACTIVE'`,
        ),
    );
    assert.equal(
      preWorkspaceDiscoveryUnderAppRole.length,
      0,
      'Pre-workspace discovery under smart_inventory_app returns 0 rows without force_app_role=False',
    );

    await assert.rejects(
      () =>
        adapter.withWorkspaceContext(
          { workspaceId: undefined, userId: 'u_a', asAppRole: true },
          async (tx) => {
            await tx.execute(
              `INSERT INTO workspaces (id, name, status, created_by_user_id) VALUES ('ws_new', 'New Hub', 'ACTIVE', 'u_a')`,
            );
            await tx.execute(
              `INSERT INTO workspace_memberships (id, workspace_id, user_id, role, status) VALUES ('mem_new', 'ws_new', 'u_a', 'OWNER', 'ACTIVE')`,
            );
          },
        ),
      (err) => err.statusCode === 403 && err.code === 'RLS_POLICY_DENIED',
    );

    // 4. Reproduce RLS-DEF-003: Second OWNER (`u_a2`, not created_by_user_id) updating `workspaces`
    //    is denied by current `workspaces_member_access` WITH CHECK (created_by_user_id = app_current_user_id()).
    await assert.rejects(
      () =>
        adapter.withWorkspaceContext(
          { workspaceId: 'ws_a', userId: 'u_a2', asAppRole: true },
          (tx) => tx.execute(`UPDATE workspaces SET status = 'ARCHIVED' WHERE id = 'ws_a'`),
        ),
      (err) => err.statusCode === 403 && err.code === 'RLS_POLICY_DENIED',
    );
  } finally {
    await adapter.close();
  }
});
