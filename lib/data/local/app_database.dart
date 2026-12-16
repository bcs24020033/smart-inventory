import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'daos/smart_inventory_daos.dart';
import 'tables/smart_inventory_tables.dart';

part 'app_database.g.dart';

/// Gate 4 — Production SQLite + Drift Local Database for Smart Inventory.
/// Aligned with Revision 12A.6 & Supabase PostgreSQL (21 Drift tables, 3 DAOs,
/// Group A/B/C partial unique indexes, WAL mode, FK enforcement, v1->v2 migration).
@DriftDatabase(
  tables: [
    UnitsOfMeasureTable,
    WorkspacesTable,
    WarehousesTable,
    StorageLocationsTable,
    CustomRolesTable,
    WorkspaceMembershipsTable,
    CategoriesTable,
    ProductsTable,
    ProductPackagingConfigsTable,
    PhysicalBatchesTable,
    InventoryBalancesTable,
    InventoryReservationsTable,
    StockTransactionsTable,
    TransactionUnitSnapshotsTable,
    TransactionReversalsTable,
    StockTransfersTable,
    AuditLogsTable,
    NotificationsTable,
    SyncQueueItemsTable,
    SyncCheckpointsTable,
    LocalAppMetadataTable,
  ],
  daos: [
    CatalogAndWorkspaceDao,
    InventoryLedgerDao,
    SyncQueueDao,
  ],
)
class SmartInventoryDatabase extends _$SmartInventoryDatabase {
  final bool _isFileBacked;

  SmartInventoryDatabase(super.executor, {bool isFileBacked = false})
      : _isFileBacked = isFileBacked;

  /// Opens a persistent file-backed SQLite database in WAL mode.
  factory SmartInventoryDatabase.openFile(File file) {
    return SmartInventoryDatabase(
      NativeDatabase(file),
      isFileBacked: true,
    );
  }

  /// Opens an isolated in-memory SQLite database for deterministic tests.
  factory SmartInventoryDatabase.inMemory() {
    return SmartInventoryDatabase(
      NativeDatabase.memory(),
      isFileBacked: false,
    );
  }

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _createIndexesAndConstraints();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            // Preserve all v1 rows while adding v2 sync checkpoint & conflict telemetry
            await m.createTable(syncCheckpointsTable);
            final cols = await customSelect(
              'PRAGMA table_info(sync_queue_items)',
            ).get();
            final hasConflictCol = cols.any(
              (r) => r.read<String>('name') == 'conflict_server_payload_json',
            );
            if (!hasConflictCol) {
              await customStatement(
                'ALTER TABLE sync_queue_items ADD COLUMN conflict_server_payload_json TEXT;',
              );
            }
          }
          await _createIndexesAndConstraints();
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
          await customStatement('PRAGMA busy_timeout = 5000;');
          if (_isFileBacked) {
            await customStatement('PRAGMA journal_mode = WAL;');
            await customStatement('PRAGMA synchronous = NORMAL;');
          }
        },
      );

  Future<void> _createIndexesAndConstraints() async {
    // Group C (OPEN-WS-03 Option A): One active membership per user per workspace
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_ws_memberships_active
        ON workspace_memberships(workspace_id, user_id)
        WHERE status = 'ACTIVE';
    ''');

    // OPEN-PC-03: Partial unique barcode per workspace when non-empty
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_products_barcode_ws
        ON products(workspace_id, primary_barcode)
        WHERE primary_barcode IS NOT NULL AND primary_barcode != '';
    ''');

    // Group B (OPEN-UOM-06 Option B): One active packaging config per product & package code
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_packaging_active
        ON product_packaging_configurations(workspace_id, product_id, package_code)
        WHERE is_active = 1;
    ''');

    // Group A (OPEN-INV-05/06 Option A): Unified InventoryBalance partial unique indexes
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_inv_bal_batched
        ON inventory_balances(workspace_id, location_id, product_id, physical_batch_id)
        WHERE physical_batch_id IS NOT NULL;
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_inv_bal_non_batched
        ON inventory_balances(workspace_id, location_id, product_id)
        WHERE physical_batch_id IS NULL;
    ''');

    // Composite performance indexes aligned with Supabase PostgreSQL
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_products_ws_updated ON products(workspace_id, updated_at);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_batches_ws_expiry ON physical_batches(workspace_id, expiry_date);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_balances_ws_product ON inventory_balances(workspace_id, product_id);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_ws_created ON stock_transactions(workspace_id, created_at);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sync_queue_ws_status ON sync_queue_items(workspace_id, status, created_at);',
    );
  }

  /// Runs SQLite PRAGMA quick_check for startup corruption detection & recovery.
  Future<bool> verifyIntegrity() async {
    final rows = await customSelect('PRAGMA quick_check;').get();
    if (rows.isEmpty) return false;
    final status = rows.first.data.values.first?.toString().toLowerCase();
    return status == 'ok';
  }
}
