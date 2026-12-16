import { generateOpaqueToken, hashPassword } from '../security/crypto.js';
import { GUEST_USER_ID, GUEST_WORKSPACE_ID } from '../security/rbac.js';
import { withTransaction } from './connection.js';

export const DEMO_PASSWORD = 'SmartInv2026!';

export function ensureUnitsOfMeasureSeeded(db) {
  const nowIso = new Date().toISOString();
  const insertUom = db.prepare(`
    INSERT OR IGNORE INTO units_of_measure (id, code, name, dimension) VALUES (?, ?, ?, ?)
  `);
  const uoms = [
    ['uom_ea', 'EA', 'Each', 'COUNT'],
    ['uom_kg', 'KG', 'Kilogram', 'MASS'],
    ['uom_g', 'G', 'Gram', 'MASS'],
    ['uom_l', 'L', 'Liter', 'VOLUME'],
    ['uom_ml', 'ML', 'Milliliter', 'VOLUME'],
    ['uom_m', 'M', 'Meter', 'LENGTH'],
    ['uom_box', 'BOX', 'Box', 'PACKAGING'],
    ['uom_case', 'CASE', 'Master Case', 'PACKAGING'],
  ];
  for (const u of uoms) insertUom.run(...u);

  const insertConv = db.prepare(`
    INSERT OR IGNORE INTO unit_conversions (id, source_unit_id, target_unit_id, ratio_numerator, ratio_denominator, created_at)
    VALUES (?, ?, ?, ?, ?, ?)
  `);
  insertConv.run('conv_kg_g', 'uom_kg', 'uom_g', 1000, 1, nowIso);
  insertConv.run('conv_g_kg', 'uom_g', 'uom_kg', 1, 1000, nowIso);
  insertConv.run('conv_l_ml', 'uom_l', 'uom_ml', 1000, 1, nowIso);
  insertConv.run('conv_ml_l', 'uom_ml', 'uom_l', 1, 1000, nowIso);
}

/**
 * Idempotently provisions the dedicated, isolated read-only Guest Demo Workspace
 * (`ws_guest_demo`) and sample inventory data without touching any real users' workspaces.
 */
export function ensureGuestDemoSeeded(db) {
  const existingWs = db
    .prepare('SELECT id FROM workspaces WHERE id = ?')
    .get(GUEST_WORKSPACE_ID);
  if (existingWs) {
    return;
  }

  ensureUnitsOfMeasureSeeded(db);

  const now = new Date();
  const iso = (offsetMinutes = 0) =>
    new Date(now.getTime() + offsetMinutes * 60_000).toISOString();
  const dayIso = (offsetDays) =>
    new Date(now.getTime() + offsetDays * 86_400_000).toISOString().slice(0, 10);

  // Unguessable password hash: guest account can ONLY be entered via POST /api/v1/auth/guest
  const guestPwHash = hashPassword(generateOpaqueToken('guest_disabled_pw'));

  withTransaction(db, () => {
    db.prepare(`
      INSERT OR IGNORE INTO users (id, email, display_name, password_hash, is_active, created_at, updated_at)
      VALUES (?, ?, ?, ?, 1, ?, ?)
    `).run(
      GUEST_USER_ID,
      'guest@demo.smartinventory.app',
      'Guest Explorer',
      guestPwHash,
      iso(-1000),
      iso(-10),
    );

    db.prepare(`
      INSERT OR IGNORE INTO workspaces (id, name, description, status, version, created_by_user_id, created_at, updated_at)
      VALUES (?, ?, ?, 'ACTIVE', 1, ?, ?, ?)
    `).run(
      GUEST_WORKSPACE_ID,
      'Demo Logistics Sandbox',
      'Isolated read-only public demo workspace with sample inventory data',
      GUEST_USER_ID,
      iso(-1000),
      iso(-10),
    );

    db.prepare(`
      INSERT OR IGNORE INTO custom_roles (id, workspace_id, name, description, permissions_json, created_at)
      VALUES (?, ?, ?, ?, ?, ?)
    `).run(
      'crole_guest_readonly',
      GUEST_WORKSPACE_ID,
      'Guest Read-Only',
      'Read-only access scoped strictly to the public Demo Workspace',
      JSON.stringify(['workspace:read', 'catalog:read', 'inventory:read', 'reports:read']),
      iso(-990),
    );

    db.prepare(`
      INSERT OR IGNORE INTO workspace_memberships (id, workspace_id, user_id, role, custom_role_id, status, invited_by_user_id, created_at, updated_at)
      VALUES (?, ?, ?, 'STAFF', ?, 'ACTIVE', ?, ?, ?)
    `).run(
      'mem_guest_demo',
      GUEST_WORKSPACE_ID,
      GUEST_USER_ID,
      'crole_guest_readonly',
      GUEST_USER_ID,
      iso(-990),
      iso(-990),
    );

    // Sample Warehouses & Locations (isolated to ws_guest_demo)
    const insertWh = db.prepare(`
      INSERT OR IGNORE INTO warehouses (id, workspace_id, code, name, address, status, version, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
    `);
    insertWh.run('wh_demo_central', GUEST_WORKSPACE_ID, 'DEMO-W1', 'Demo Central Hub', '100 Sandbox Ave, Demo City', iso(-900), iso(-900));
    insertWh.run('wh_demo_east', GUEST_WORKSPACE_ID, 'DEMO-W2', 'Demo East Depot', '250 Sample Blvd, Demo City', iso(-880), iso(-880));

    const insertLoc = db.prepare(`
      INSERT OR IGNORE INTO storage_locations (id, workspace_id, warehouse_id, code, name, zone, latitude, longitude, status, version, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
    `);
    insertLoc.run('loc_demo_cold', GUEST_WORKSPACE_ID, 'wh_demo_central', 'DEMO-COLD-1', 'Demo Cold Vault', 'COLD_STORAGE', 37.7749, -122.4194, iso(-860), iso(-860));
    insertLoc.run('loc_demo_shelf', GUEST_WORKSPACE_ID, 'wh_demo_central', 'DEMO-SHF-2', 'Demo Ambient Shelf B', 'AMBIENT', 37.7751, -122.4188, iso(-860), iso(-860));
    insertLoc.run('loc_demo_dock', GUEST_WORKSPACE_ID, 'wh_demo_east', 'DEMO-DCK-1', 'Demo East Dispatch Dock', 'DISPATCH', 37.7810, -122.4050, iso(-850), iso(-850));

    // Sample Categories
    const insertCat = db.prepare(`
      INSERT OR IGNORE INTO categories (id, workspace_id, name, description, status, version, created_at, updated_at)
      VALUES (?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
    `);
    insertCat.run('cat_demo_med', GUEST_WORKSPACE_ID, 'Demo Diagnostics', 'Sample temperature-monitored diagnostic kits', iso(-840), iso(-840));
    insertCat.run('cat_demo_equip', GUEST_WORKSPACE_ID, 'Demo Lab Consumables', 'Sample general consumables and buffers', iso(-840), iso(-840));

    // Sample Products
    const insertProd = db.prepare(`
      INSERT OR IGNORE INTO products (
        id, workspace_id, category_id, sku, name, description, barcode,
        base_unit_id, allow_fractional, max_decimal_places, batch_tracking_enabled,
        low_stock_threshold_scaled, image_url, status, version, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, 'ACTIVE', 1, ?, ?)
    `);
    insertProd.run(
      'prod_demo_kit', GUEST_WORKSPACE_ID, 'cat_demo_med', 'DEMO-KIT-01', 'Thermal Sensor Kit (Demo)',
      'Sample batch-tracked diagnostic thermal sensor kit', '990100000101',
      'uom_ea', 0, 0, 1, 20_000_000, iso(-820), iso(-820),
    );
    insertProd.run(
      'prod_demo_buf', GUEST_WORKSPACE_ID, 'cat_demo_equip', 'DEMO-BUF-02', 'Calibration Buffer 1L (Demo)',
      'Sample fractional liquid reagent (up to 3 decimal places)', '990100000202',
      'uom_l', 1, 3, 1, 10_000_000, iso(-820), iso(-820),
    );
    insertProd.run(
      'prod_demo_pack', GUEST_WORKSPACE_ID, 'cat_demo_equip', 'DEMO-PCK-03', 'Sterile Sample Packs (Demo)',
      'Sample consumable pack currently below low-stock threshold', '990100000303',
      'uom_ea', 0, 0, 0, 40_000_000, iso(-820), iso(-820),
    );

    // Sample Batches
    const insertBatch = db.prepare(`
      INSERT OR IGNORE INTO physical_batches (
        id, workspace_id, product_id, batch_number, manufactured_date, expiry_date,
        is_quarantined, quarantine_reason, version, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?)
    `);
    insertBatch.run('batch_demo_01', GUEST_WORKSPACE_ID, 'prod_demo_kit', 'DEMO-LOT-A1', dayIso(-20), dayIso(210), 0, null, iso(-800), iso(-800));
    insertBatch.run('batch_demo_exp', GUEST_WORKSPACE_ID, 'prod_demo_kit', 'DEMO-LOT-EXP', dayIso(-120), dayIso(10), 0, null, iso(-790), iso(-790));
    insertBatch.run('batch_demo_buf', GUEST_WORKSPACE_ID, 'prod_demo_buf', 'DEMO-BUF-09', dayIso(-10), dayIso(300), 0, null, iso(-780), iso(-780));

    // Sample Inventory Balances
    const insertBal = db.prepare(`
      INSERT OR IGNORE INTO inventory_balances (
        id, workspace_id, location_id, product_id, physical_batch_id,
        on_hand_quantity_scaled, reserved_quantity_scaled, version, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, 1, ?)
    `);
    insertBal.run('bal_demo_kit_1', GUEST_WORKSPACE_ID, 'loc_demo_cold', 'prod_demo_kit', 'batch_demo_01', 85_000_000, 0, iso(-40));
    insertBal.run('bal_demo_kit_exp', GUEST_WORKSPACE_ID, 'loc_demo_cold', 'prod_demo_kit', 'batch_demo_exp', 12_000_000, 0, iso(-40));
    insertBal.run('bal_demo_buf', GUEST_WORKSPACE_ID, 'loc_demo_shelf', 'prod_demo_buf', 'batch_demo_buf', 28_750_000, 0, iso(-40));
    insertBal.run('bal_demo_pack', GUEST_WORKSPACE_ID, 'loc_demo_shelf', 'prod_demo_pack', null, 18_000_000, 0, iso(-40)); // Low stock (< 40)

    // Sample Ledger Transactions
    const insertTx = db.prepare(`
      INSERT OR IGNORE INTO stock_transactions (
        id, workspace_id, transaction_type, status, location_id, product_id, physical_batch_id,
        quantity_delta_scaled, original_quantity_scaled, unit_id, packaging_config_id,
        reason_code, notes, reference_id, created_by_user_id, approved_by_user_id, created_at, posted_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `);
    insertTx.run(
      'tx_demo_in_1', GUEST_WORKSPACE_ID, 'STOCK_IN', 'POSTED', 'loc_demo_cold', 'prod_demo_kit', 'batch_demo_01',
      85_000_000, 85_000_000, 'uom_ea', null,
      'DEMO_SEED', 'Sample opening stock for Thermal Sensor Kit', 'DEMO-PO-001',
      GUEST_USER_ID, null, iso(-600), iso(-600),
    );
    insertTx.run(
      'tx_demo_in_2', GUEST_WORKSPACE_ID, 'STOCK_IN', 'POSTED', 'loc_demo_shelf', 'prod_demo_buf', 'batch_demo_buf',
      28_750_000, 28_750_000, 'uom_l', null,
      'DEMO_SEED', 'Sample fractional 28.750 L buffer intake', 'DEMO-PO-002',
      GUEST_USER_ID, null, iso(-500), iso(-500),
    );

    // Sample Transfer
    db.prepare(`
      INSERT OR IGNORE INTO stock_transfers (
        id, workspace_id, product_id, physical_batch_id,
        source_location_id, destination_location_id,
        requested_quantity_scaled, shipped_quantity_scaled, received_quantity_scaled,
        variance_quantity_scaled, status, notes, variance_reason,
        created_by_user_id, approved_by_user_id, version, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, ?, NULL, 1, ?, ?)
    `).run(
      'tr_demo_01', GUEST_WORKSPACE_ID, 'prod_demo_pack', null,
      'loc_demo_shelf', 'loc_demo_dock',
      10_000_000, 10_000_000, 0, 0, 'IN_TRANSIT',
      'Sample transfer to Demo East Dispatch Dock', GUEST_USER_ID,
      iso(-120), iso(-90),
    );

    // Sample Notifications
    const insertNotif = db.prepare(`
      INSERT OR IGNORE INTO notifications (id, workspace_id, type, severity, title, body, entity_type, entity_id, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `);
    insertNotif.run(
      'notif_demo_welcome', GUEST_WORKSPACE_ID, 'SYSTEM_INFO', 'INFO',
      'Welcome to Guest Demo Mode (Read-Only)',
      'Explore sample products, batches, warehouses, and reports. Create an account to manage your own workspace.',
      'workspace', GUEST_WORKSPACE_ID, iso(-30),
    );
    insertNotif.run(
      'notif_demo_low', GUEST_WORKSPACE_ID, 'LOW_STOCK', 'WARNING',
      'Low Stock: Sterile Sample Packs (Demo)',
      'Demo Ambient Shelf B has 18 EA on hand (threshold: 40 EA).',
      'product', 'prod_demo_pack', iso(-20),
    );

    db.prepare(`
      INSERT OR IGNORE INTO audit_logs (id, workspace_id, actor_user_id, actor_role, action, entity_type, entity_id, summary, metadata_json, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `).run(
      'aud_demo_init', GUEST_WORKSPACE_ID, GUEST_USER_ID, 'STAFF', 'DEMO_WORKSPACE_INITIALIZED',
      'workspace', GUEST_WORKSPACE_ID, 'Initialized isolated Guest Demo Logistics Sandbox.',
      JSON.stringify({ isolated: true, readOnly: true }), iso(-990),
    );
  });
}

export function seedDatabase(db) {
  const existing = db.prepare('SELECT COUNT(*) AS cnt FROM users').get();
  if (existing && Number(existing.cnt) > 0) {
    return;
  }

  const now = new Date();
  const iso = (offsetMinutes = 0) =>
    new Date(now.getTime() + offsetMinutes * 60_000).toISOString();
  const dayIso = (offsetDays) =>
    new Date(now.getTime() + offsetDays * 86_400_000).toISOString().slice(0, 10);

  const pwHash = hashPassword(DEMO_PASSWORD);

  withTransaction(db, () => {
    // 1. Real scrypt-hashed demo users (4 distinct RBAC tiers)
    const insertUser = db.prepare(`
      INSERT INTO users (id, email, display_name, password_hash, is_active, created_at, updated_at)
      VALUES (?, ?, ?, ?, 1, ?, ?)
    `);
    insertUser.run('usr_owner', 'owner@smartinventory.app', 'Elena Vance', pwHash, iso(-4320), iso(-60));
    insertUser.run('usr_admin', 'admin@smartinventory.app', 'Marcus Chen', pwHash, iso(-4300), iso(-60));
    insertUser.run('usr_manager', 'manager@smartinventory.app', 'Priya Nair', pwHash, iso(-4200), iso(-60));
    insertUser.run('usr_staff', 'staff@smartinventory.app', 'Liam OConnor', pwHash, iso(-4100), iso(-60));

    // 2. Workspaces (Active + Archived for governance testing)
    const insertWs = db.prepare(`
      INSERT INTO workspaces (id, name, description, status, version, created_by_user_id, created_at, updated_at)
      VALUES (?, ?, ?, ?, 1, ?, ?, ?)
    `);
    insertWs.run(
      'ws_apex',
      'Apex BioLogistics Hub',
      'Primary pharmaceutical & cold-chain distribution hub',
      'ACTIVE',
      'usr_owner',
      iso(-4000),
      iso(-30),
    );
    insertWs.run(
      'ws_legacy',
      'Legacy 2025 Audit Vault',
      'Archived FY2025 read-only inventory workspace',
      'ARCHIVED',
      'usr_owner',
      iso(-5000),
      iso(-500),
    );

    // 3. Custom role sample (D04/D18)
    db.prepare(`
      INSERT INTO custom_roles (id, workspace_id, name, description, permissions_json, created_at)
      VALUES (?, ?, ?, ?, ?, ?)
    `).run(
      'crole_qa_auditor',
      'ws_apex',
      'Quality Auditor',
      'Can inspect inventory, audit logs, and quarantine suspect batches',
      JSON.stringify(['catalog:read', 'inventory:read', 'batch:quarantine', 'audit:read', 'reports:read']),
      iso(-2000),
    );

    // 4. Workspace Memberships
    const insertMem = db.prepare(`
      INSERT INTO workspace_memberships (id, workspace_id, user_id, role, custom_role_id, status, invited_by_user_id, created_at, updated_at)
      VALUES (?, ?, ?, ?, NULL, 'ACTIVE', ?, ?, ?)
    `);
    insertMem.run('mem_apex_owner', 'ws_apex', 'usr_owner', 'OWNER', 'usr_owner', iso(-4000), iso(-4000));
    insertMem.run('mem_apex_admin', 'ws_apex', 'usr_admin', 'ADMIN', 'usr_owner', iso(-3900), iso(-3900));
    insertMem.run('mem_apex_mgr', 'ws_apex', 'usr_manager', 'MANAGER', 'usr_owner', iso(-3800), iso(-3800));
    insertMem.run('mem_apex_staff', 'ws_apex', 'usr_staff', 'STAFF', 'usr_admin', iso(-3700), iso(-3700));
    insertMem.run('mem_legacy_owner', 'ws_legacy', 'usr_owner', 'OWNER', 'usr_owner', iso(-5000), iso(-5000));
    insertMem.run('mem_legacy_admin', 'ws_legacy', 'usr_admin', 'ADMIN', 'usr_owner', iso(-4900), iso(-4900));

    // 5. Global Units of Measure (D12) + Physical Unit Conversions (D13/D14)
    const insertUom = db.prepare(`
      INSERT INTO units_of_measure (id, code, name, dimension) VALUES (?, ?, ?, ?)
    `);
    const uoms = [
      ['uom_ea', 'EA', 'Each', 'COUNT'],
      ['uom_kg', 'KG', 'Kilogram', 'MASS'],
      ['uom_g', 'G', 'Gram', 'MASS'],
      ['uom_l', 'L', 'Liter', 'VOLUME'],
      ['uom_ml', 'ML', 'Milliliter', 'VOLUME'],
      ['uom_m', 'M', 'Meter', 'LENGTH'],
      ['uom_box', 'BOX', 'Box', 'PACKAGING'],
      ['uom_case', 'CASE', 'Master Case', 'PACKAGING'],
    ];
    for (const u of uoms) insertUom.run(...u);

    const insertConv = db.prepare(`
      INSERT INTO unit_conversions (id, source_unit_id, target_unit_id, ratio_numerator, ratio_denominator, created_at)
      VALUES (?, ?, ?, ?, ?, ?)
    `);
    insertConv.run('conv_kg_g', 'uom_kg', 'uom_g', 1000, 1, iso(-4000));
    insertConv.run('conv_g_kg', 'uom_g', 'uom_kg', 1, 1000, iso(-4000));
    insertConv.run('conv_l_ml', 'uom_l', 'uom_ml', 1000, 1, iso(-4000));
    insertConv.run('conv_ml_l', 'uom_ml', 'uom_l', 1, 1000, iso(-4000));

    // 6. Warehouses & Storage Locations (with real GPS coordinates)
    const insertWh = db.prepare(`
      INSERT INTO warehouses (id, workspace_id, code, name, address, status, version, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
    `);
    insertWh.run('wh_north', 'ws_apex', 'WH-N1', 'North Cold-Chain Facility', '420 Innovation Pkwy, Austin, TX', iso(-3500), iso(-3500));
    insertWh.run('wh_south', 'ws_apex', 'WH-S2', 'South Dispatch Depot', '880 Harbor Blvd, Houston, TX', iso(-3400), iso(-3400));
    insertWh.run('wh_leg', 'ws_legacy', 'WH-L1', 'Legacy Archive Warehouse', '10 Old Depot Rd, Austin, TX', iso(-4800), iso(-4800));

    const insertLoc = db.prepare(`
      INSERT INTO storage_locations (id, workspace_id, warehouse_id, code, name, zone, latitude, longitude, status, version, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
    `);
    insertLoc.run('loc_cold_a', 'ws_apex', 'wh_north', 'COLD-A1', 'Cold Vault A1', 'COLD_STORAGE', 30.2672, -97.7431, iso(-3400), iso(-3400));
    insertLoc.run('loc_dry_b', 'ws_apex', 'wh_north', 'DRY-B2', 'Dry Racking B2', 'AMBIENT', 30.2685, -97.7419, iso(-3400), iso(-3400));
    insertLoc.run('loc_dock_c', 'ws_apex', 'wh_south', 'DOCK-C1', 'South Dispatch Dock C1', 'DISPATCH', 29.7604, -95.3698, iso(-3300), iso(-3300));
    insertLoc.run('loc_leg_1', 'ws_legacy', 'wh_leg', 'LEG-01', 'Archived Shelf 01', 'ARCHIVE', 30.2500, -97.7500, iso(-4800), iso(-4800));

    // 7. Categories
    const insertCat = db.prepare(`
      INSERT INTO categories (id, workspace_id, name, description, status, version, created_at, updated_at)
      VALUES (?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
    `);
    insertCat.run('cat_cold', 'ws_apex', 'Cold-Chain Reagents', 'Temperature-controlled laboratory vials and vaccines', iso(-3300), iso(-3300));
    insertCat.run('cat_chem', 'ws_apex', 'Bulk Solvents', 'Precision liquid chemicals measured in liters', iso(-3300), iso(-3300));
    insertCat.run('cat_pack', 'ws_apex', 'Sterile Consumables', 'High-velocity clinical packaging and PPE', iso(-3300), iso(-3300));
    insertCat.run('cat_leg', 'ws_legacy', 'Legacy Supplies', 'Read-only archived category', iso(-4700), iso(-4700));

    // 8. Products (Mix of Batch-tracked & Non-batch-tracked, Fractional & Integer)
    const insertProd = db.prepare(`
      INSERT INTO products (
        id, workspace_id, category_id, sku, name, description, barcode,
        base_unit_id, allow_fractional, max_decimal_places, batch_tracking_enabled,
        low_stock_threshold_scaled, image_url, status, version, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, 'ACTIVE', 1, ?, ?)
    `);
    insertProd.run(
      'prod_vial', 'ws_apex', 'cat_cold', 'SKU-VIAL-001', 'CryoVax Cold Vial 10mL',
      'Batch-tracked sterile cold-chain reagent vial', '890100000101',
      'uom_ea', 0, 0, 1, 25_000_000, iso(-3200), iso(-3200),
    );
    insertProd.run(
      'prod_solvent', 'ws_apex', 'cat_chem', 'SKU-SOLV-002', 'UltraPure Ethanol 99.9%',
      'Fractional bulk solvent allowing up to 3 decimal places', '890100000202',
      'uom_l', 1, 3, 1, 15_000_000, iso(-3200), iso(-3200),
    );
    insertProd.run(
      'prod_gloves', 'ws_apex', 'cat_pack', 'SKU-GLV-003', 'Nitrile Exam Gloves (Medium)',
      'Non-batch-tracked clinical PPE unit', '890100000303',
      'uom_ea', 0, 0, 0, 50_000_000, iso(-3200), iso(-3200),
    );
    insertProd.run(
      'prod_leg', 'ws_legacy', 'cat_leg', 'SKU-LEG-999', 'Archived Calibration Kit',
      'Historical audit item', '890199999999',
      'uom_ea', 0, 0, 0, 5_000_000, iso(-4600), iso(-4600),
    );

    // 9. Versioned Packaging Configurations (D11 / Group B)
    const insertPkg = db.prepare(`
      INSERT INTO product_packaging_configurations (
        id, workspace_id, product_id, packaging_unit_id,
        conversion_numerator, conversion_denominator, version, is_active, effective_from, effective_to
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `);
    insertPkg.run('pkg_vial_box_v1', 'ws_apex', 'prod_vial', 'uom_box', 12, 1, 1, 1, iso(-3100), null);
    insertPkg.run('pkg_gloves_box_v1', 'ws_apex', 'prod_gloves', 'uom_box', 100, 1, 1, 1, iso(-3100), null);
    insertPkg.run('pkg_gloves_case_v1', 'ws_apex', 'prod_gloves', 'uom_case', 1000, 1, 1, 1, iso(-3100), null);

    // 10. Physical Batches (Healthy, Expiring Soon, and Quarantined D05)
    const insertBatch = db.prepare(`
      INSERT INTO physical_batches (
        id, workspace_id, product_id, batch_number, manufactured_date, expiry_date,
        is_quarantined, quarantine_reason, version, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?)
    `);
    insertBatch.run('batch_vial_01', 'ws_apex', 'prod_vial', 'LOT-2026-A1', dayIso(-30), dayIso(180), 0, null, iso(-3000), iso(-3000));
    insertBatch.run('batch_vial_exp', 'ws_apex', 'prod_vial', 'LOT-2026-EXP', dayIso(-150), dayIso(12), 0, null, iso(-2900), iso(-2900));
    insertBatch.run('batch_vial_quar', 'ws_apex', 'prod_vial', 'LOT-2026-Q9', dayIso(-20), dayIso(200), 1, 'Cold-chain temp excursion > 8C', iso(-2800), iso(-2800));
    insertBatch.run('batch_solv_01', 'ws_apex', 'prod_solvent', 'ETH-2026-07', dayIso(-15), dayIso(365), 0, null, iso(-2800), iso(-2800));

    // 11. Unified Inventory Balances (Group A: both batched & non-batched)
    const insertBal = db.prepare(`
      INSERT INTO inventory_balances (
        id, workspace_id, location_id, product_id, physical_batch_id,
        on_hand_quantity_scaled, reserved_quantity_scaled, version, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, 1, ?)
    `);
    insertBal.run('bal_vial_a1', 'ws_apex', 'loc_cold_a', 'prod_vial', 'batch_vial_01', 120_000_000, 10_000_000, iso(-60));
    insertBal.run('bal_vial_exp', 'ws_apex', 'loc_cold_a', 'prod_vial', 'batch_vial_exp', 18_000_000, 0, iso(-60));
    insertBal.run('bal_vial_quar', 'ws_apex', 'loc_cold_a', 'prod_vial', 'batch_vial_quar', 24_000_000, 0, iso(-60));
    insertBal.run('bal_solv_b2', 'ws_apex', 'loc_dry_b', 'prod_solvent', 'batch_solv_01', 42_500_000, 0, iso(-60));
    insertBal.run('bal_gloves_b2', 'ws_apex', 'loc_dry_b', 'prod_gloves', null, 35_000_000, 0, iso(-60)); // Low stock (< 50)
    insertBal.run('bal_leg_1', 'ws_legacy', 'loc_leg_1', 'prod_leg', null, 12_000_000, 0, iso(-4500));

    // 12. Active 5-minute Reservation (D06)
    db.prepare(`
      INSERT INTO inventory_reservations (
        id, workspace_id, balance_id, product_id, location_id, physical_batch_id,
        quantity_scaled, status, created_by_user_id, reason, expires_at, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, 'ACTIVE', ?, ?, ?, ?, ?)
    `).run(
      'res_demo_01', 'ws_apex', 'bal_vial_a1', 'prod_vial', 'loc_cold_a', 'batch_vial_01',
      10_000_000, 'usr_manager', 'Outbound clinic order #ORD-4401', iso(5), iso(-1), iso(-1),
    );

    // 13. Initial Stock Ledger Transactions + Pending Disposal (RBAC-02)
    const insertTx = db.prepare(`
      INSERT INTO stock_transactions (
        id, workspace_id, transaction_type, status, location_id, product_id, physical_batch_id,
        quantity_delta_scaled, original_quantity_scaled, unit_id, packaging_config_id,
        reason_code, notes, reference_id, created_by_user_id, approved_by_user_id, created_at, posted_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `);
    insertTx.run(
      'tx_seed_in_1', 'ws_apex', 'STOCK_IN', 'POSTED', 'loc_cold_a', 'prod_vial', 'batch_vial_01',
      120_000_000, 120_000_000, 'uom_box', 'pkg_vial_box_v1',
      'PURCHASE_RECEIPT', 'Initial cold-chain delivery (10 boxes)', 'PO-2026-101',
      'usr_manager', 'usr_manager', iso(-1440), iso(-1440),
    );
    insertTx.run(
      'tx_seed_in_2', 'ws_apex', 'STOCK_IN', 'POSTED', 'loc_dry_b', 'prod_solvent', 'batch_solv_01',
      42_500_000, 42_500_000, 'uom_l', null,
      'PURCHASE_RECEIPT', '42.500 L Ethanol drum intake', 'PO-2026-102',
      'usr_staff', null, iso(-1200), iso(-1200),
    );
    insertTx.run(
      'tx_seed_disp_pending', 'ws_apex', 'DISPOSAL', 'PENDING_APPROVAL', 'loc_cold_a', 'prod_vial', 'batch_vial_quar',
      -6_000_000, 6_000_000, 'uom_ea', null,
      'EXCURSION_DAMAGE', 'Staff disposal request awaiting Manager/Admin/Owner approval', null,
      'usr_staff', null, iso(-45), null,
    );

    // 14. Multi-Event Transfer (In-Transit demo)
    db.prepare(`
      INSERT INTO stock_transfers (
        id, workspace_id, product_id, physical_batch_id,
        source_location_id, destination_location_id,
        requested_quantity_scaled, shipped_quantity_scaled, received_quantity_scaled,
        variance_quantity_scaled, status, notes, variance_reason,
        created_by_user_id, approved_by_user_id, version, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, ?, NULL, 1, ?, ?)
    `).run(
      'tr_seed_01', 'ws_apex', 'prod_gloves', null,
      'loc_dry_b', 'loc_dock_c',
      20_000_000, 20_000_000, 0, 0, 'IN_TRANSIT',
      'Replenishment shipment to South Dispatch Dock', 'usr_manager',
      iso(-180), iso(-120),
    );

    // 15. Notifications
    const insertNotif = db.prepare(`
      INSERT INTO notifications (id, workspace_id, type, severity, title, body, entity_type, entity_id, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `);
    insertNotif.run(
      'notif_low_gloves', 'ws_apex', 'LOW_STOCK', 'WARNING',
      'Low Stock: Nitrile Exam Gloves (Medium)',
      'Dry Racking B2 has 35 EA on hand (threshold: 50 EA).',
      'product', 'prod_gloves', iso(-55),
    );
    insertNotif.run(
      'notif_exp_vial', 'ws_apex', 'EXPIRY_WARNING', 'WARNING',
      'Batch Expiring Soon: LOT-2026-EXP',
      'CryoVax Cold Vial batch LOT-2026-EXP expires in 12 days.',
      'batch', 'batch_vial_exp', iso(-50),
    );
    insertNotif.run(
      'notif_disp_wait', 'ws_apex', 'APPROVAL_REQUIRED', 'CRITICAL',
      'Pending Disposal Approval',
      'Staff requested disposal of 6 EA from quarantined batch LOT-2026-Q9.',
      'transaction', 'tx_seed_disp_pending', iso(-45),
    );

    // 16. Append-Only Audit Log seed
    db.prepare(`
      INSERT INTO audit_logs (id, workspace_id, actor_user_id, actor_role, action, entity_type, entity_id, summary, metadata_json, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `).run(
      'aud_seed_01', 'ws_apex', 'usr_owner', 'OWNER', 'WORKSPACE_INITIALIZED',
      'workspace', 'ws_apex', 'Initialized Apex BioLogistics Hub with compliant seed dataset.',
      JSON.stringify({ seedVersion: '2026.1' }), iso(-4000),
    );
  });

  // Also provision isolated Guest Demo Workspace on seeded dev/demo databases
  ensureGuestDemoSeeded(db);
}
