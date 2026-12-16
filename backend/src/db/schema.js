export function initSchema(db) {
  db.exec(`
    CREATE TABLE IF NOT EXISTS schema_migrations (
      version TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      checksum_sha256 TEXT NOT NULL,
      applied_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS users (
      id TEXT PRIMARY KEY,
      email TEXT NOT NULL UNIQUE COLLATE NOCASE,
      display_name TEXT NOT NULL,
      password_hash TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS refresh_tokens (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      token_hash TEXT NOT NULL UNIQUE,
      expires_at TEXT NOT NULL,
      revoked_at TEXT,
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS workspaces (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL CHECK (status IN ('ACTIVE','ARCHIVED','DELETED')),
      version INTEGER NOT NULL DEFAULT 1,
      created_by_user_id TEXT NOT NULL REFERENCES users(id),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS custom_roles (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      permissions_json TEXT NOT NULL,
      created_at TEXT NOT NULL,
      UNIQUE(workspace_id, name)
    );

    CREATE TABLE IF NOT EXISTS workspace_memberships (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      role TEXT NOT NULL CHECK (role IN ('OWNER','ADMIN','MANAGER','STAFF')),
      custom_role_id TEXT REFERENCES custom_roles(id),
      status TEXT NOT NULL CHECK (status IN ('ACTIVE','REVOKED')),
      invited_by_user_id TEXT REFERENCES users(id),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );

    -- Group C (OPEN-WS-03 Option A): One active membership per user per workspace
    CREATE UNIQUE INDEX IF NOT EXISTS idx_ws_memberships_active
      ON workspace_memberships(workspace_id, user_id)
      WHERE status = 'ACTIVE';

    CREATE TABLE IF NOT EXISTS units_of_measure (
      id TEXT PRIMARY KEY,
      code TEXT NOT NULL UNIQUE,
      name TEXT NOT NULL,
      dimension TEXT NOT NULL CHECK (dimension IN ('COUNT','MASS','VOLUME','LENGTH','PACKAGING')),
      unit_category TEXT NOT NULL DEFAULT 'PHYSICAL' CHECK (unit_category IN ('PHYSICAL','PACKAGING'))
    );

    CREATE TABLE IF NOT EXISTS unit_conversions (
      id TEXT PRIMARY KEY,
      source_unit_id TEXT NOT NULL REFERENCES units_of_measure(id),
      target_unit_id TEXT NOT NULL REFERENCES units_of_measure(id),
      ratio_numerator INTEGER NOT NULL CHECK (ratio_numerator > 0),
      ratio_denominator INTEGER NOT NULL CHECK (ratio_denominator > 0),
      created_at TEXT NOT NULL,
      UNIQUE(source_unit_id, target_unit_id)
    );

    CREATE TABLE IF NOT EXISTS warehouses (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      code TEXT NOT NULL,
      name TEXT NOT NULL,
      address TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','ARCHIVED')),
      version INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(workspace_id, code)
    );

    CREATE TABLE IF NOT EXISTS storage_locations (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      warehouse_id TEXT NOT NULL REFERENCES warehouses(id) ON DELETE CASCADE,
      code TEXT NOT NULL,
      name TEXT NOT NULL,
      zone TEXT NOT NULL DEFAULT 'GENERAL',
      latitude REAL,
      longitude REAL,
      status TEXT NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','ARCHIVED')),
      version INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(workspace_id, code)
    );

    CREATE TABLE IF NOT EXISTS categories (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','ARCHIVED')),
      version INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(workspace_id, name)
    );

    CREATE TABLE IF NOT EXISTS products (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      category_id TEXT NOT NULL REFERENCES categories(id),
      sku TEXT NOT NULL,
      name TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      barcode TEXT,
      base_unit_id TEXT NOT NULL REFERENCES units_of_measure(id),
      allow_fractional INTEGER NOT NULL DEFAULT 0 CHECK (allow_fractional IN (0,1)),
      max_decimal_places INTEGER NOT NULL DEFAULT 0 CHECK (max_decimal_places BETWEEN 0 AND 6),
      batch_tracking_enabled INTEGER NOT NULL DEFAULT 0 CHECK (batch_tracking_enabled IN (0,1)),
      low_stock_threshold_scaled INTEGER NOT NULL DEFAULT 10000000 CHECK (low_stock_threshold_scaled >= 0),
      image_url TEXT,
      status TEXT NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','ARCHIVED')),
      version INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(workspace_id, sku)
    );

    CREATE UNIQUE INDEX IF NOT EXISTS idx_products_barcode_ws
      ON products(workspace_id, barcode)
      WHERE barcode IS NOT NULL AND barcode != '';

    CREATE TABLE IF NOT EXISTS product_packaging_configurations (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
      packaging_unit_id TEXT NOT NULL REFERENCES units_of_measure(id),
      conversion_numerator INTEGER NOT NULL CHECK (conversion_numerator > 0),
      conversion_denominator INTEGER NOT NULL CHECK (conversion_denominator > 0),
      version INTEGER NOT NULL DEFAULT 1,
      is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0,1)),
      effective_from TEXT NOT NULL,
      effective_to TEXT
    );

    -- Group B (OPEN-UOM-06 Option B): One active packaging config per product & unit
    CREATE UNIQUE INDEX IF NOT EXISTS idx_packaging_active
      ON product_packaging_configurations(workspace_id, product_id, packaging_unit_id)
      WHERE is_active = 1;

    CREATE TABLE IF NOT EXISTS physical_batches (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
      batch_number TEXT NOT NULL,
      manufactured_date TEXT,
      expiry_date TEXT,
      is_quarantined INTEGER NOT NULL DEFAULT 0 CHECK (is_quarantined IN (0,1)),
      quarantine_reason TEXT,
      version INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(workspace_id, product_id, batch_number)
    );

    CREATE TABLE IF NOT EXISTS inventory_balances (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      location_id TEXT NOT NULL REFERENCES storage_locations(id),
      product_id TEXT NOT NULL REFERENCES products(id),
      physical_batch_id TEXT REFERENCES physical_batches(id),
      on_hand_quantity_scaled INTEGER NOT NULL DEFAULT 0 CHECK (on_hand_quantity_scaled >= 0),
      reserved_quantity_scaled INTEGER NOT NULL DEFAULT 0 CHECK (reserved_quantity_scaled >= 0),
      version INTEGER NOT NULL DEFAULT 1,
      updated_at TEXT NOT NULL,
      CHECK (reserved_quantity_scaled <= on_hand_quantity_scaled)
    );

    -- Group A (OPEN-INV-05/06 Option A): Unified InventoryBalance partial unique indexes
    CREATE UNIQUE INDEX IF NOT EXISTS idx_inv_bal_batched
      ON inventory_balances(workspace_id, location_id, product_id, physical_batch_id)
      WHERE physical_batch_id IS NOT NULL;

    CREATE UNIQUE INDEX IF NOT EXISTS idx_inv_bal_non_batched
      ON inventory_balances(workspace_id, location_id, product_id)
      WHERE physical_batch_id IS NULL;

    CREATE TABLE IF NOT EXISTS inventory_reservations (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      balance_id TEXT NOT NULL REFERENCES inventory_balances(id),
      product_id TEXT NOT NULL REFERENCES products(id),
      location_id TEXT NOT NULL REFERENCES storage_locations(id),
      physical_batch_id TEXT REFERENCES physical_batches(id),
      quantity_scaled INTEGER NOT NULL CHECK (quantity_scaled > 0),
      status TEXT NOT NULL CHECK (status IN ('ACTIVE','COMMITTED','RELEASED','EXPIRED')),
      created_by_user_id TEXT NOT NULL REFERENCES users(id),
      reason TEXT NOT NULL DEFAULT '',
      expires_at TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS stock_transactions (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      transaction_type TEXT NOT NULL CHECK (transaction_type IN (
        'STOCK_IN','STOCK_OUT','ADJUSTMENT','DISPOSAL','REVERSAL','TRANSFER_OUT','TRANSFER_IN','TRANSFER_VARIANCE'
      )),
      status TEXT NOT NULL CHECK (status IN ('POSTED','PENDING_APPROVAL','REJECTED')),
      location_id TEXT NOT NULL REFERENCES storage_locations(id),
      product_id TEXT NOT NULL REFERENCES products(id),
      physical_batch_id TEXT REFERENCES physical_batches(id),
      quantity_delta_scaled INTEGER NOT NULL,
      original_quantity_scaled INTEGER NOT NULL CHECK (original_quantity_scaled > 0),
      unit_id TEXT NOT NULL REFERENCES units_of_measure(id),
      packaging_config_id TEXT REFERENCES product_packaging_configurations(id),
      reason_code TEXT NOT NULL,
      notes TEXT NOT NULL DEFAULT '',
      reference_id TEXT,
      created_by_user_id TEXT NOT NULL REFERENCES users(id),
      approved_by_user_id TEXT REFERENCES users(id),
      created_at TEXT NOT NULL,
      posted_at TEXT
    );

    CREATE TRIGGER IF NOT EXISTS trg_stock_tx_immutable_update
      BEFORE UPDATE ON stock_transactions
      WHEN OLD.status = 'POSTED'
      BEGIN
        SELECT RAISE(ABORT, 'POSTED stock_transactions are immutable (D07).');
      END;

    CREATE TRIGGER IF NOT EXISTS trg_stock_tx_immutable_delete
      BEFORE DELETE ON stock_transactions
      BEGIN
        SELECT RAISE(ABORT, 'stock_transactions cannot be deleted (D07).');
      END;

    CREATE TABLE IF NOT EXISTS transaction_reversals (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      original_transaction_id TEXT NOT NULL REFERENCES stock_transactions(id),
      reversal_transaction_id TEXT NOT NULL REFERENCES stock_transactions(id),
      reversed_quantity_scaled INTEGER NOT NULL CHECK (reversed_quantity_scaled > 0),
      reason TEXT NOT NULL,
      created_by_user_id TEXT NOT NULL REFERENCES users(id),
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS stock_transfers (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      product_id TEXT NOT NULL REFERENCES products(id),
      physical_batch_id TEXT REFERENCES physical_batches(id),
      source_location_id TEXT NOT NULL REFERENCES storage_locations(id),
      destination_location_id TEXT NOT NULL REFERENCES storage_locations(id),
      requested_quantity_scaled INTEGER NOT NULL CHECK (requested_quantity_scaled > 0),
      shipped_quantity_scaled INTEGER NOT NULL DEFAULT 0 CHECK (shipped_quantity_scaled >= 0),
      received_quantity_scaled INTEGER NOT NULL DEFAULT 0 CHECK (received_quantity_scaled >= 0),
      variance_quantity_scaled INTEGER NOT NULL DEFAULT 0,
      status TEXT NOT NULL CHECK (status IN (
        'REQUESTED','PARTIALLY_SHIPPED','IN_TRANSIT','PARTIALLY_RECEIVED','VARIANCE_PENDING_APPROVAL','COMPLETED','CANCELLED'
      )),
      notes TEXT NOT NULL DEFAULT '',
      variance_reason TEXT,
      created_by_user_id TEXT NOT NULL REFERENCES users(id),
      approved_by_user_id TEXT REFERENCES users(id),
      version INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      CHECK (source_location_id != destination_location_id)
    );

    CREATE TABLE IF NOT EXISTS audit_logs (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      actor_user_id TEXT NOT NULL REFERENCES users(id),
      actor_role TEXT NOT NULL,
      action TEXT NOT NULL,
      entity_type TEXT NOT NULL,
      entity_id TEXT NOT NULL,
      summary TEXT NOT NULL,
      metadata_json TEXT NOT NULL DEFAULT '{}',
      created_at TEXT NOT NULL
    );

    CREATE TRIGGER IF NOT EXISTS trg_audit_logs_no_update
      BEFORE UPDATE ON audit_logs
      BEGIN
        SELECT RAISE(ABORT, 'audit_logs are append-only.');
      END;

    CREATE TRIGGER IF NOT EXISTS trg_audit_logs_no_delete
      BEFORE DELETE ON audit_logs
      BEGIN
        SELECT RAISE(ABORT, 'audit_logs cannot be deleted.');
      END;

    CREATE TABLE IF NOT EXISTS notifications (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      type TEXT NOT NULL,
      severity TEXT NOT NULL CHECK (severity IN ('INFO','WARNING','CRITICAL')),
      title TEXT NOT NULL,
      body TEXT NOT NULL,
      entity_type TEXT,
      entity_id TEXT,
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS notification_reads (
      notification_id TEXT NOT NULL REFERENCES notifications(id) ON DELETE CASCADE,
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      read_at TEXT NOT NULL,
      PRIMARY KEY (notification_id, user_id)
    );

    CREATE TABLE IF NOT EXISTS uploaded_files (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      uploaded_by_user_id TEXT NOT NULL REFERENCES users(id),
      mime_type TEXT NOT NULL,
      byte_size INTEGER NOT NULL,
      storage_filename TEXT NOT NULL,
      original_name TEXT NOT NULL,
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS sync_idempotency_keys (
      idempotency_key TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      user_id TEXT NOT NULL REFERENCES users(id),
      operation_type TEXT NOT NULL,
      payload_hash TEXT NOT NULL,
      state TEXT NOT NULL CHECK (state IN ('PROCESSING','COMPLETED','FAILED')),
      status_code INTEGER,
      response_json TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );

    -- Gate 3 Alignment: Immutable Transaction Unit Snapshots (D11, OPEN-LED-04)
    CREATE TABLE IF NOT EXISTS transaction_unit_snapshots (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      transaction_id TEXT NOT NULL UNIQUE REFERENCES stock_transactions(id),
      entered_unit_id TEXT NOT NULL REFERENCES units_of_measure(id),
      base_unit_id TEXT NOT NULL REFERENCES units_of_measure(id),
      packaging_config_id TEXT REFERENCES product_packaging_configurations(id),
      conversion_numerator INTEGER NOT NULL CHECK (conversion_numerator > 0),
      conversion_denominator INTEGER NOT NULL CHECK (conversion_denominator > 0),
      entered_quantity_scaled INTEGER NOT NULL CHECK (entered_quantity_scaled > 0),
      canonical_quantity_scaled INTEGER NOT NULL CHECK (canonical_quantity_scaled > 0),
      created_at TEXT NOT NULL
    );

    -- Gate 3 Alignment: Per-Device Incremental Sync Cursors
    CREATE TABLE IF NOT EXISTS sync_cursors (
      id TEXT PRIMARY KEY,
      workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      device_id TEXT NOT NULL,
      last_pulled_at TEXT NOT NULL,
      last_server_seq INTEGER NOT NULL DEFAULT 0,
      updated_at TEXT NOT NULL,
      UNIQUE(workspace_id, user_id, device_id)
    );

    -- Composite performance indexes matching Supabase PostgreSQL 001_initial_schema.sql
    CREATE INDEX IF NOT EXISTS idx_refresh_tokens_user_active ON refresh_tokens(user_id, revoked_at);
    CREATE INDEX IF NOT EXISTS idx_ws_memberships_user_status ON workspace_memberships(user_id, status);
    CREATE INDEX IF NOT EXISTS idx_warehouses_ws_updated ON warehouses(workspace_id, updated_at);
    CREATE INDEX IF NOT EXISTS idx_storage_locations_ws_wh ON storage_locations(workspace_id, warehouse_id);
    CREATE INDEX IF NOT EXISTS idx_storage_locations_ws_updated ON storage_locations(workspace_id, updated_at);
    CREATE INDEX IF NOT EXISTS idx_categories_ws_updated ON categories(workspace_id, updated_at);
    CREATE INDEX IF NOT EXISTS idx_products_ws_category ON products(workspace_id, category_id);
    CREATE INDEX IF NOT EXISTS idx_products_ws_updated ON products(workspace_id, updated_at);
    CREATE INDEX IF NOT EXISTS idx_packaging_ws_product ON product_packaging_configurations(workspace_id, product_id);
    CREATE INDEX IF NOT EXISTS idx_physical_batches_ws_expiry ON physical_batches(workspace_id, expiry_date);
    CREATE INDEX IF NOT EXISTS idx_physical_batches_ws_product ON physical_batches(workspace_id, product_id);
    CREATE INDEX IF NOT EXISTS idx_inv_bal_ws_product ON inventory_balances(workspace_id, product_id);
    CREATE INDEX IF NOT EXISTS idx_inv_bal_ws_updated ON inventory_balances(workspace_id, updated_at);
    CREATE INDEX IF NOT EXISTS idx_reservations_ws_status_exp ON inventory_reservations(workspace_id, status, expires_at);
    CREATE INDEX IF NOT EXISTS idx_stock_tx_ws_created ON stock_transactions(workspace_id, created_at);
    CREATE INDEX IF NOT EXISTS idx_stock_tx_ws_product ON stock_transactions(workspace_id, product_id);
    CREATE INDEX IF NOT EXISTS idx_tx_unit_snap_ws ON transaction_unit_snapshots(workspace_id, transaction_id);
    CREATE INDEX IF NOT EXISTS idx_tx_reversals_ws_orig ON transaction_reversals(workspace_id, original_transaction_id);
    CREATE INDEX IF NOT EXISTS idx_stock_transfers_ws_status ON stock_transfers(workspace_id, status, updated_at);
    CREATE INDEX IF NOT EXISTS idx_audit_logs_ws_created ON audit_logs(workspace_id, created_at);
    CREATE INDEX IF NOT EXISTS idx_notifications_ws_created ON notifications(workspace_id, created_at);
    CREATE INDEX IF NOT EXISTS idx_uploaded_files_ws ON uploaded_files(workspace_id, created_at);
    CREATE INDEX IF NOT EXISTS idx_sync_idem_ws_created ON sync_idempotency_keys(workspace_id, created_at);
    CREATE INDEX IF NOT EXISTS idx_sync_cursors_ws_user ON sync_cursors(workspace_id, user_id);
  `);

  // Safe idempotent column upgrade for pre-existing local SQLite databases
  const uomCols = db.prepare('PRAGMA table_info(units_of_measure)').all();
  if (!uomCols.some((c) => c.name === 'unit_category')) {
    db.exec(
      "ALTER TABLE units_of_measure ADD COLUMN unit_category TEXT NOT NULL DEFAULT 'PHYSICAL';",
    );
  }
  db.exec(
    "UPDATE units_of_measure SET unit_category = 'PACKAGING' WHERE dimension = 'PACKAGING' AND unit_category = 'PHYSICAL';",
  );

  // Record aligned Gate 3 schema version in schema_migrations
  const now = new Date().toISOString();
  db.prepare(
    `INSERT OR IGNORE INTO schema_migrations (version, name, checksum_sha256, applied_at)
     VALUES (?, ?, ?, ?)`,
  ).run('001', '001_initial_schema_gate3_aligned', 'gate3-sqlite-pg-parity-v1', now);
}
