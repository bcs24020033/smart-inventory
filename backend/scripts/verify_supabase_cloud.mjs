import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import { buildAdminApp, buildUserApp } from '../src/app.js';
import { loadEnv } from '../src/config/env.js';
import {
  PostgresDatabaseAdapter,
  createDatabaseAdapter,
} from '../src/db/databaseAdapter.js';
import { runPostgresMigrations } from '../src/db/migrationRunner.js';
import { canonicalPayloadHash } from '../src/security/crypto.js';

function maskConnectionUrl(urlStr) {
  if (!urlStr) return '<unset>';
  try {
    const u = new URL(urlStr);
    const port = u.port || '5432';
    return `${u.protocol}//${u.username ? `${u.username}:***@` : ''}${u.hostname}:${port}${u.pathname}`;
  } catch {
    return '<unparseable-url>';
  }
}

async function main() {
  const args = new Set(process.argv.slice(2));
  const usePgliteSelftest = args.has('--pglite-selftest');
  const readOnly = args.has('--read-only');

  const env = loadEnv({ loadDotEnv: !usePgliteSelftest });
  const modeLabel = usePgliteSelftest
    ? 'LOCAL_PGLITE_SELFTEST (NOT LIVE SUPABASE CLOUD)'
    : 'LIVE_SUPABASE_CLOUD';

  if (!usePgliteSelftest && !env.databaseUrl) {
    console.error('==============================================================');
    console.error('STATUS: BLOCKED — DATABASE_URL is not configured.');
    console.error('==============================================================');
    console.error('To verify a real Supabase PostgreSQL project:');
    console.error('  1. Copy backend/.env.example -> backend/.env');
    console.error('  2. Set DB_DRIVER=postgres and DATABASE_URL=<Supavisor Session Pooler :5432 URI>');
    console.error('  3. Run: npm run db:migrate && npm run verify:supabase');
    console.error('');
    console.error('To self-test this harness offline against embedded PostgreSQL 17:');
    console.error('  node scripts/verify_supabase_cloud.mjs --pglite-selftest');
    process.exit(2);
  }

  let adapter;
  if (usePgliteSelftest) {
    const { PGlite } = await import('@electric-sql/pglite');
    adapter = new PostgresDatabaseAdapter(new PGlite(), { isPglite: true });
  } else {
    adapter = createDatabaseAdapter({
      ...env,
      dbDriver: 'postgres',
    });
  }

  const report = {
    mode: modeLabel,
    target: usePgliteSelftest ? 'in-memory://pglite-pg17' : maskConnectionUrl(env.databaseUrl),
    sslMode: usePgliteSelftest ? 'n/a (local WASM)' : env.supabaseDbSsl,
    checks: [],
  };

  let userApp = null;
  let adminApp = null;

  try {
    // 1. Connectivity & Server Health Check
    const health = await adapter.healthCheck();
    assert.equal(health.ok, true, 'PostgreSQL health check failed');
    let tlsUsed = null;
    try {
      const sslRow = await adapter.queryOne(
        'SELECT ssl FROM pg_stat_ssl WHERE pid = pg_backend_pid()',
      );
      tlsUsed = sslRow?.ssl ?? null;
    } catch {
      tlsUsed = null;
    }
    report.checks.push({
      name: 'connectivity_and_tls',
      status: 'PASS',
      details: {
        database: health.database,
        serverVersion: String(health.serverVersion).split(' on ')[0],
        tlsActive: tlsUsed,
      },
    });

    // 2. Ordered Idempotent Migrations (001, 002, 003)
    const migRes = await runPostgresMigrations(adapter);
    const migRows = await adapter.queryAll(
      'SELECT version, name FROM schema_migrations ORDER BY version ASC',
    );
    const versions = migRows.map((r) => r.version);
    assert.ok(versions.includes('001'), 'Migration 001 missing');
    assert.ok(versions.includes('002'), 'Migration 002 missing');
    assert.ok(versions.includes('003'), 'Migration 003 missing');
    report.checks.push({
      name: 'migrations_001_003',
      status: 'PASS',
      details: {
        totalMigrations: migRes.totalMigrations,
        newlyApplied: migRes.newlyApplied,
        appliedVersions: versions,
      },
    });

    // 3. Reference Seed Data Check (canonical units)
    const uoms = await adapter.queryAll(
      'SELECT code FROM units_of_measure ORDER BY code ASC',
    );
    assert.ok(uoms.length >= 7, 'Expected >= 7 seeded units_of_measure');
    report.checks.push({
      name: 'reference_units_seed',
      status: 'PASS',
      details: { unitCodes: uoms.map((u) => u.code) },
    });

    // 4. PostgreSQL RLS & Least-Privilege Role Configuration Check
    const rlsTables = await adapter.queryAll(
      `SELECT relname, relrowsecurity, relforcerowsecurity
       FROM pg_class c
       JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'public'
         AND relname IN ('products', 'inventory_balances', 'stock_transactions', 'workspaces')
       ORDER BY relname ASC`,
    );
    assert.equal(rlsTables.length, 4);
    for (const t of rlsTables) {
      assert.equal(t.relrowsecurity, true, `RLS not enabled on ${t.relname}`);
      assert.equal(t.relforcerowsecurity, true, `FORCE RLS not enabled on ${t.relname}`);
    }
    report.checks.push({
      name: 'rls_policies_forced',
      status: 'PASS',
      details: { verifiedTables: rlsTables.map((t) => t.relname) },
    });

    if (readOnly) {
      report.checks.push({
        name: 'write_e2e_suite',
        status: 'SKIPPED (--read-only)',
      });
      console.log(JSON.stringify(report, null, 2));
      return;
    }

    // 5. Full HTTP E2E against isolated probe tenant (Auth, Workspace Isolation, Inventory, Offline Sync)
    const userSecret = crypto.randomBytes(32).toString('hex');
    const adminSecret = crypto.randomBytes(32).toString('hex');
    userApp = await buildUserApp({
      dbAdapter: adapter,
      dbDriver: 'postgres',
      autoMigrate: false,
      seed: false,
      enableGuestDemo: false,
      userJwtSecret: userSecret,
      adminJwtSecret: adminSecret,
      loadDotEnv: false,
    });
    adminApp = await buildAdminApp({
      dbAdapter: adapter,
      dbDriver: 'postgres',
      autoMigrate: false,
      seed: false,
      enableGuestDemo: false,
      userJwtSecret: userSecret,
      adminJwtSecret: adminSecret,
      loadDotEnv: false,
    });

    const probeSuffix = `${Date.now().toString(36)}_${crypto.randomBytes(3).toString('hex')}`;
    const emailA = `cloud_probe_a_${probeSuffix}@example.com`;
    const emailB = `cloud_probe_b_${probeSuffix}@example.com`;
    const password = `ProbeStrong!${probeSuffix}`;

    // 5a. Auth: Register User A & User B, Login, Refresh Rotation, Cross-Realm Rejection
    const regA = await userApp.inject({
      method: 'POST',
      url: '/api/v1/auth/register',
      payload: {
        email: emailA,
        password,
        displayName: 'Cloud Probe Owner A',
        workspaceName: `Cloud Probe WS A ${probeSuffix}`,
      },
    });
    assert.equal(regA.statusCode, 201, `Register A failed: ${regA.body}`);
    const wsA = regA.json().workspaces?.[0]?.id;
    assert.ok(wsA, 'Registered user A must have an active workspace ID');
    const tokenA = regA.json().accessToken;
    const refreshA = regA.json().refreshToken;

    const regB = await userApp.inject({
      method: 'POST',
      url: '/api/v1/auth/register',
      payload: {
        email: emailB,
        password,
        displayName: 'Cloud Probe Owner B',
        workspaceName: `Cloud Probe WS B ${probeSuffix}`,
      },
    });
    assert.equal(regB.statusCode, 201, `Register B failed: ${regB.body}`);
    const tokenB = regB.json().accessToken;

    const refreshed = await userApp.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: refreshA },
    });
    assert.equal(refreshed.statusCode, 200, 'Refresh rotation failed');
    const activeTokenA = refreshed.json().accessToken;

    const crossRealm = await adminApp.inject({
      method: 'GET',
      url: '/api/v1/admin/overview',
      headers: { authorization: `Bearer ${activeTokenA}`, 'x-workspace-id': wsA },
    });
    assert.equal(crossRealm.statusCode, 401, 'User token must be rejected by Admin realm');

    report.checks.push({
      name: 'auth_and_realm_isolation',
      status: 'PASS',
      details: { probeWorkspaceA: wsA },
    });

    // 5b. Workspace Isolation: User B gets 403 on Workspace A + PostgreSQL RLS role enforces 0 rows
    const crossWs = await userApp.inject({
      method: 'GET',
      url: '/api/v1/products',
      headers: { authorization: `Bearer ${tokenB}`, 'x-workspace-id': wsA },
    });
    assert.equal(crossWs.statusCode, 403, 'Cross-workspace access must return 403');

    const rlsProbeRows = await adapter.withWorkspaceContext(
      { workspaceId: wsA, userId: regB.json().user.id, asAppRole: true },
      async (tx) => tx.queryAll('SELECT id FROM workspaces WHERE id = ?', [wsA]),
    );
    assert.equal(rlsProbeRows.length, 0, 'RLS must hide Workspace A from non-member User B');

    report.checks.push({
      name: 'workspace_isolation_http_and_rls',
      status: 'PASS',
    });

    // 5c. Inventory Operations: Catalog + Exact Scaled Math (12.500 - 2.500 = 10.000 EA)
    const whRes = await userApp.inject({
      method: 'POST',
      url: '/api/v1/warehouses',
      headers: { authorization: `Bearer ${activeTokenA}`, 'x-workspace-id': wsA },
      payload: { code: `WH-${probeSuffix.slice(0, 6).toUpperCase()}`, name: 'Probe Main Hub' },
    });
    assert.equal(whRes.statusCode, 201, `Create warehouse failed: ${whRes.body}`);
    const warehouseId = whRes.json().warehouse.id;

    const locRes = await userApp.inject({
      method: 'POST',
      url: '/api/v1/locations',
      headers: { authorization: `Bearer ${activeTokenA}`, 'x-workspace-id': wsA },
      payload: { warehouseId, code: 'BIN-01', name: 'Cold Shelf 01', locationType: 'SHELF' },
    });
    assert.equal(locRes.statusCode, 201, `Create location failed: ${locRes.body}`);
    const locationId = locRes.json().location.id;

    const catRes = await userApp.inject({
      method: 'POST',
      url: '/api/v1/categories',
      headers: { authorization: `Bearer ${activeTokenA}`, 'x-workspace-id': wsA },
      payload: { name: 'Cloud Probe Reagents' },
    });
    assert.equal(catRes.statusCode, 201, `Create category failed: ${catRes.body}`);
    const categoryId = catRes.json().category.id;

    const prodRes = await userApp.inject({
      method: 'POST',
      url: '/api/v1/products',
      headers: { authorization: `Bearer ${activeTokenA}`, 'x-workspace-id': wsA },
      payload: {
        sku: `PROBE-${probeSuffix.slice(0, 8).toUpperCase()}`,
        name: 'Probe Sterile Buffer 500ml',
        barcode: '0012345678905',
        categoryId,
        baseUnitId: 'uom_l',
        allowFractional: true,
        lowStockThreshold: 5,
      },
    });
    assert.equal(prodRes.statusCode, 201, `Create product failed: ${prodRes.body}`);
    const product = prodRes.json().product;
    assert.equal(product.barcode, '0012345678905', 'Leading zeros in TEXT barcode must persist');

    const stockIn = await userApp.inject({
      method: 'POST',
      url: '/api/v1/inventory/movements',
      headers: { authorization: `Bearer ${activeTokenA}`, 'x-workspace-id': wsA },
      payload: {
        transactionType: 'STOCK_IN',
        productId: product.id,
        locationId,
        quantityScaled: 12_500_000,
        unitId: 'uom_l',
        reasonCode: 'PURCHASE_RECEIPT',
        notes: 'Cloud verification stock-in',
      },
    });
    assert.equal(stockIn.statusCode, 201, `Stock-in failed: ${stockIn.body}`);

    // 5d. Offline Sync: Push Idempotent Mutation + Replay Deduplication + Pull Delta
    const mutBody = {
      operationType: 'STOCK_OUT',
      payload: {
        productId: product.id,
        locationId,
        quantityScaled: 2_500_000,
        unitId: 'uom_l',
        reasonCode: 'CUSTOMER_DISPATCH',
        notes: 'Cloud verification offline stock-out',
      },
    };
    const payloadHash = canonicalPayloadHash(mutBody);
    const idemKey = `cloud-probe-idem-${probeSuffix}`;

    const mut1 = await userApp.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: {
        authorization: `Bearer ${activeTokenA}`,
        'x-workspace-id': wsA,
        'idempotency-key': idemKey,
        'x-payload-hash': payloadHash,
      },
      payload: mutBody,
    });
    assert.equal(mut1.statusCode, 200, `Sync mutation failed: ${mut1.body}`);

    const mut2 = await userApp.inject({
      method: 'POST',
      url: '/api/v1/sync/mutations',
      headers: {
        authorization: `Bearer ${activeTokenA}`,
        'x-workspace-id': wsA,
        'idempotency-key': idemKey,
        'x-payload-hash': payloadHash,
      },
      payload: mutBody,
    });
    assert.equal(mut2.statusCode, 200, `Idempotent replay failed: ${mut2.body}`);
    assert.equal(mut2.json().syncAck.replayed, true, 'Replay must return replayed=true');

    const fullPull = await userApp.inject({
      method: 'GET',
      url: `/api/v1/sync/pull?deviceId=dev_probe_${probeSuffix}`,
      headers: { authorization: `Bearer ${activeTokenA}`, 'x-workspace-id': wsA },
    });
    assert.equal(fullPull.statusCode, 200);
    assert.equal(fullPull.json().syncMode, 'FULL');
    const syncedBal = fullPull
      .json()
      .balances.find((b) => b.product_id === product.id);
    assert.ok(syncedBal, 'Synced balance missing');
    assert.equal(Number(syncedBal.on_hand_quantity_scaled), 10_000_000);

    const incPull = await userApp.inject({
      method: 'GET',
      url: `/api/v1/sync/pull?since=${encodeURIComponent(fullPull.json().cursor)}&deviceId=dev_probe_${probeSuffix}`,
      headers: { authorization: `Bearer ${activeTokenA}`, 'x-workspace-id': wsA },
    });
    assert.equal(incPull.statusCode, 200);
    assert.equal(incPull.json().syncMode, 'INCREMENTAL');

    report.checks.push({
      name: 'inventory_and_offline_sync_e2e',
      status: 'PASS',
      details: {
        finalOnHandScaled: Number(syncedBal.on_hand_quantity_scaled),
        idempotentReplayVerified: true,
        syncModesVerified: ['FULL', 'INCREMENTAL'],
      },
    });

    console.log(JSON.stringify(report, null, 2));
  } finally {
    if (userApp) await userApp.close();
    if (adminApp) await adminApp.close();
    await adapter.close();
  }
}

main().catch((err) => {
  console.error('SUPABASE_VERIFICATION_FAILED:', err?.message || err);
  process.exit(1);
});
