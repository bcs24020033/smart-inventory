import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;

import 'package:smart_inventory/core/domain/lifecycle_models.dart';
import 'package:smart_inventory/core/domain/quantity_math.dart';
import 'package:smart_inventory/data/local/app_database.dart';
import 'package:smart_inventory/data/repositories/drift_inventory_repository.dart';
import 'package:smart_inventory/services/database_service.dart';

void main() {
  late Directory tempDir;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('smart_inv_drift_gate4_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Gate 4 — SQLite + Drift Local Database', () {
    test(
      '1. Creates real file-backed SQLite DB with WAL mode, FK enforcement, integrity check, and all 21 Drift tables',
      () async {
        final dbFile = File(p.join(tempDir.path, 'smart_inv_wal.sqlite'));
        final service = DatabaseService(databaseFile: dbFile);
        await service.initialize();

        expect(service.isInitialized, isTrue);
        expect(service.recoveredFromCorruption, isFalse);
        expect(await dbFile.exists(), isTrue);

        final db = service.database;
        expect(await db.verifyIntegrity(), isTrue);

        final fkRows = await db.customSelect('PRAGMA foreign_keys;').get();
        expect(fkRows.first.data.values.first, 1);

        final journalRows = await db.customSelect('PRAGMA journal_mode;').get();
        expect(
          journalRows.first.data.values.first.toString().toLowerCase(),
          'wal',
        );

        final tables = await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%';",
            )
            .get();
        final tableNames =
            tables.map((r) => r.read<String>('name')).toSet();

        for (final expected in const [
          'units_of_measure',
          'workspaces',
          'warehouses',
          'storage_locations',
          'custom_roles',
          'workspace_memberships',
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
          'sync_queue_items',
          'sync_checkpoints',
          'local_app_metadata',
        ]) {
          expect(
            tableNames,
            contains(expected),
            reason: 'Expected Drift table $expected to exist',
          );
        }

        await service.close();
      },
    );

    test(
      '2. Full DAO CRUD & ACID persistence survive cold app restart on disk',
      () async {
        final dbFile = File(p.join(tempDir.path, 'cold_restart.sqlite'));

        // Session 1: Create product, batch, stock transaction, offline sync item & checkpoint
        final service1 = DatabaseService(databaseFile: dbFile);
        addTearDown(() async => service1.close());
        await service1.initialize();
        final repo1 = DriftInventoryRepository(database: service1.database);
        await repo1.initializeFromDatabase();

        const wsId = 'ws_apex';
        final categories = await repo1.getCategories(wsId);
        final createdProduct = await repo1.createProduct(
          workspaceId: wsId,
          sku: 'DRIFT-TEST-001',
          name: 'Drift Persisted Cold Pack',
          categoryId: categories.isNotEmpty ? categories.first.id : null,
          primaryBarcode: '8800123456789',
          baseUomId: 'uom_ea',
          isBatchTracked: true,
          fractionalPolicy: const ProductFractionalPolicy(
            allowFractional: false,
            maxDecimalPlaces: 0,
          ),
          lowStockThresholdScaled: 150000,
        );

        final batch = await repo1.createBatch(
          workspaceId: wsId,
          productId: createdProduct.id,
          batchNumber: 'LOT-DRIFT-99',
          expiryDate: DateTime.utc(2027, 8, 15),
        );

        final queuedOp = await repo1.enqueueSyncOperation(
          workspaceId: wsId,
          aggregateType: 'product',
          aggregateId: createdProduct.id,
          payloadSummary: 'CREATE_PRODUCT ${createdProduct.sku}',
          operationType: 'CREATE_PRODUCT',
          payload: {
            'sku': createdProduct.sku,
            'name': createdProduct.name,
          },
        );
        final opId = queuedOp.operationId;

        await repo1.saveSyncCheckpoint(
          workspaceId: wsId,
          deviceId: 'dev_pixel_test',
          cursor: '2026-12-16T10:00:00.000Z',
          serverSequence: 42,
        );

        // Verify normalized Drift tables directly via DAOs before closing
        final daoProducts =
            await repo1.catalogDao.getProductsForWorkspace(wsId);
        expect(
          daoProducts.any((p) => p.sku == 'DRIFT-TEST-001'),
          isTrue,
        );
        final daoBatches =
            await repo1.catalogDao.getBatchesForWorkspace(wsId);
        expect(
          daoBatches.any((b) => b.batchNumber == 'LOT-DRIFT-99'),
          isTrue,
        );

        await service1.close();

        // Session 2: Cold restart — brand new DatabaseService + DriftInventoryRepository on same file
        final service2 = DatabaseService(databaseFile: dbFile);
        await service2.initialize();
        final repo2 = DriftInventoryRepository(database: service2.database);
        await repo2.initializeFromDatabase();

        final reloadedProducts = await repo2.getProducts(wsId);
        expect(
          reloadedProducts.any(
            (p) =>
                p.id == createdProduct.id &&
                p.sku == 'DRIFT-TEST-001' &&
                p.name == 'Drift Persisted Cold Pack',
          ),
          isTrue,
        );

        final reloadedBatches = await repo2.getBatches(wsId);
        expect(
          reloadedBatches.any(
            (b) => b.id == batch.id && b.batchNumber == 'LOT-DRIFT-99',
          ),
          isTrue,
        );

        final reloadedQueue = await repo2.getSyncQueue();
        expect(
          reloadedQueue.any(
            (q) =>
                q.operationId == opId &&
                q.idempotencyKey == queuedOp.idempotencyKey &&
                q.status == SyncOperationStatus.pending,
          ),
          isTrue,
        );

        final checkpoint = await repo2.getSyncCheckpoint(wsId);
        expect(checkpoint, isNotNull);
        expect(checkpoint!.lastCursor, '2026-12-16T10:00:00.000Z');
        expect(checkpoint.serverSequence, 42);
        expect(checkpoint.deviceId, 'dev_pixel_test');

        await service2.close();
      },
    );

    test(
      '3. Schema migration v1 -> v2 preserves existing rows and adds v2 columns/tables',
      () async {
        final dbFile = File(p.join(tempDir.path, 'migrate_v1_to_v2.sqlite'));

        // Build a real v1 SQLite database manually (PRAGMA user_version = 1)
        // missing `sync_checkpoints` table and `conflict_server_payload_json` column
        final rawDb = raw_sqlite.sqlite3.open(dbFile.path);
        rawDb.execute('PRAGMA user_version = 1;');
        rawDb.execute('''
          CREATE TABLE workspaces (
            id TEXT NOT NULL PRIMARY KEY,
            name TEXT NOT NULL,
            code TEXT NOT NULL,
            currency_code TEXT NOT NULL DEFAULT 'MYR',
            operational_state TEXT NOT NULL DEFAULT 'ACTIVE',
            audit_retention_state TEXT NOT NULL DEFAULT 'RETAINED',
            local_lifecycle_state TEXT NOT NULL DEFAULT 'SYNCED_ACTIVE',
            version INTEGER NOT NULL DEFAULT 1,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          );
          CREATE TABLE workspace_memberships (
            id TEXT NOT NULL PRIMARY KEY,
            workspace_id TEXT NOT NULL,
            user_id TEXT NOT NULL,
            role_type TEXT NOT NULL,
            custom_role_id TEXT,
            status TEXT NOT NULL DEFAULT 'ACTIVE',
            joined_at TEXT NOT NULL
          );
          CREATE TABLE products (
            id TEXT NOT NULL PRIMARY KEY,
            workspace_id TEXT NOT NULL,
            category_id TEXT,
            sku TEXT NOT NULL,
            name TEXT NOT NULL,
            primary_barcode TEXT,
            base_uom_id TEXT NOT NULL,
            base_uom_code TEXT NOT NULL,
            base_dimension TEXT NOT NULL,
            is_batch_tracked INTEGER NOT NULL DEFAULT 0,
            allow_fractional INTEGER NOT NULL DEFAULT 0,
            max_decimal_places INTEGER NOT NULL DEFAULT 0,
            low_stock_threshold_scaled INTEGER NOT NULL DEFAULT 0,
            is_archived INTEGER NOT NULL DEFAULT 0,
            version INTEGER NOT NULL DEFAULT 1,
            updated_at TEXT NOT NULL
          );
          CREATE TABLE product_packaging_configurations (
            id TEXT NOT NULL PRIMARY KEY,
            workspace_id TEXT NOT NULL,
            product_id TEXT NOT NULL,
            package_code TEXT NOT NULL,
            display_name TEXT NOT NULL,
            base_units_per_package_scaled INTEGER NOT NULL,
            is_active INTEGER NOT NULL DEFAULT 1
          );
          CREATE TABLE physical_batches (
            id TEXT NOT NULL PRIMARY KEY,
            workspace_id TEXT NOT NULL,
            product_id TEXT NOT NULL,
            batch_number TEXT NOT NULL,
            expiry_date TEXT,
            status TEXT NOT NULL DEFAULT 'ACTIVE',
            updated_at TEXT NOT NULL
          );
          CREATE TABLE inventory_balances (
            id TEXT NOT NULL PRIMARY KEY,
            workspace_id TEXT NOT NULL,
            location_id TEXT NOT NULL,
            product_id TEXT NOT NULL,
            physical_batch_id TEXT,
            quantity_scaled INTEGER NOT NULL DEFAULT 0,
            reserved_quantity_scaled INTEGER NOT NULL DEFAULT 0,
            version INTEGER NOT NULL DEFAULT 1,
            updated_at TEXT NOT NULL
          );
          CREATE TABLE stock_transactions (
            id TEXT NOT NULL PRIMARY KEY,
            workspace_id TEXT NOT NULL,
            transaction_type TEXT NOT NULL,
            status TEXT NOT NULL,
            location_id TEXT NOT NULL,
            product_id TEXT NOT NULL,
            physical_batch_id TEXT,
            canonical_quantity_delta_scaled INTEGER NOT NULL,
            unit_snapshot_json TEXT NOT NULL,
            reason TEXT,
            actor_display_name TEXT NOT NULL,
            actor_role TEXT NOT NULL,
            approver_display_name TEXT,
            created_at TEXT NOT NULL
          );
          CREATE TABLE sync_queue_items (
            operation_id TEXT NOT NULL PRIMARY KEY,
            workspace_id TEXT NOT NULL,
            aggregate_key TEXT NOT NULL,
            operation_type TEXT NOT NULL,
            idempotency_key TEXT NOT NULL UNIQUE,
            payload_hash TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            expected_version INTEGER,
            status TEXT NOT NULL,
            attempt_count INTEGER NOT NULL DEFAULT 0,
            last_status_code INTEGER,
            last_error_message TEXT,
            next_retry_at TEXT,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          );
        ''');

        rawDb.execute('''
          INSERT INTO workspaces (id, name, code, created_at, updated_at)
          VALUES ('ws_v1', 'Legacy V1 Workspace', 'V1W', '2026-01-01T00:00:00Z', '2026-01-01T00:00:00Z');
        ''');
        rawDb.execute('''
          INSERT INTO products (id, workspace_id, sku, name, base_uom_id, base_uom_code, base_dimension, updated_at)
          VALUES ('prod_v1', 'ws_v1', 'SKU-V1-KEEP', 'Preserved V1 Item', 'uom_ea', 'EA', 'COUNT', '2026-01-01T00:00:00Z');
        ''');
        rawDb.execute('''
          INSERT INTO sync_queue_items (operation_id, workspace_id, aggregate_key, operation_type, idempotency_key, payload_hash, payload_json, status, created_at, updated_at)
          VALUES ('op_v1', 'ws_v1', 'ws_v1::product::prod_v1', 'UPDATE_PRODUCT', 'idem_v1_keep', 'h1', '{"name":"Preserved"}', 'PENDING', '2026-01-01T00:00:00Z', '2026-01-01T00:00:00Z');
        ''');
        rawDb.close();

        // Open with SmartInventoryDatabase (schemaVersion => 2) to trigger onUpgrade(1 -> 2)
        final service = DatabaseService(databaseFile: dbFile);
        addTearDown(() async => service.close());
        await service.initialize();
        final db = service.database;

        final userVersion =
            (await db.customSelect('PRAGMA user_version;').get())
                .first
                .data
                .values
                .first;
        expect(userVersion, 2);

        // Verify v1 rows were 100% preserved
        final workspaces = await db.catalogAndWorkspaceDao.getAllWorkspaces();
        expect(workspaces.any((w) => w.id == 'ws_v1' && w.name == 'Legacy V1 Workspace'), isTrue);

        final products = await db.catalogAndWorkspaceDao.getProductsForWorkspace('ws_v1');
        expect(products.any((p) => p.id == 'prod_v1' && p.sku == 'SKU-V1-KEEP'), isTrue);

        final queue = await db.syncQueueDao.getAllQueueItems();
        expect(queue.any((q) => q.operationId == 'op_v1' && q.idempotencyKey == 'idem_v1_keep'), isTrue);

        // Verify v2 schema additions exist and work
        final cols = await db.customSelect('PRAGMA table_info(sync_queue_items);').get();
        expect(
          cols.any((r) => r.read<String>('name') == 'conflict_server_payload_json'),
          isTrue,
        );

        await db.syncQueueDao.saveCheckpoint(
          workspaceId: 'ws_v1',
          deviceId: 'dev_migrated',
          lastCursor: '2026-12-16T11:00:00Z',
          serverSequence: 5,
        );
        final cp = await db.syncQueueDao.getCheckpoint('ws_v1');
        expect(cp?.lastCursor, '2026-12-16T11:00:00Z');

        await service.close();
      },
    );

    test(
      '4. Enforces idempotency duplicate prevention, Group A partial unique index, and stale PROCESSING recovery',
      () async {
        final service = DatabaseService(inMemory: true);
        await service.initialize();
        final db = service.database;

        final nowIso = DateTime.utc(2026, 12, 16, 12, 0).toIso8601String();
        await db.catalogAndWorkspaceDao.upsertWorkspace(
          WorkspacesTableCompanion.insert(
            id: 'ws_guard',
            name: 'Guard Workspace',
            code: 'GRD',
            createdAt: nowIso,
            updatedAt: nowIso,
          ),
        );
        await db.catalogAndWorkspaceDao.upsertWarehouse(
          WarehousesTableCompanion.insert(
            id: 'wh_guard',
            workspaceId: 'ws_guard',
            code: 'WH1',
            name: 'Main',
            updatedAt: nowIso,
          ),
        );
        await db.catalogAndWorkspaceDao.upsertLocation(
          StorageLocationsTableCompanion.insert(
            id: 'loc_guard',
            workspaceId: 'ws_guard',
            warehouseId: 'wh_guard',
            code: 'A1',
            name: 'Aisle 1',
            updatedAt: nowIso,
          ),
        );
        await db.catalogAndWorkspaceDao.upsertProduct(
          ProductsTableCompanion.insert(
            id: 'prod_guard',
            workspaceId: 'ws_guard',
            sku: 'GUARD-1',
            name: 'Guard Item',
            baseUomId: 'uom_ea',
            baseUomCode: 'EA',
            baseDimension: 'COUNT',
            updatedAt: nowIso,
          ),
        );

        // Idempotent enqueue prevents duplicate idempotencyKey
        final entry = SyncQueueItemsTableCompanion.insert(
          operationId: 'op_idem_1',
          workspaceId: 'ws_guard',
          aggregateKey: 'ws_guard::product::prod_guard',
          operationType: 'STOCK_OUT',
          idempotencyKey: 'idem_unique_123',
          payloadHash: 'hash_abc',
          payloadJson: '{"qty":5}',
          status: 'PROCESSING',
          createdAt: nowIso,
          updatedAt: nowIso,
        );
        final firstInsert = await db.syncQueueDao.enqueueIfNotExists(entry);
        final secondInsert = await db.syncQueueDao.enqueueIfNotExists(
          entry.copyWith(operationId: const Value('op_idem_2')),
        );
        expect(firstInsert, isTrue);
        expect(secondInsert, isFalse);

        // Crash recovery resets stale PROCESSING items back to PENDING
        final futureCutoffIso =
            DateTime.utc(2026, 12, 16, 13, 0).toIso8601String();
        final recoveredCount = await db.syncQueueDao
            .recoverStaleProcessingItems(futureCutoffIso);
        expect(recoveredCount, 1);
        final rows = await db.syncQueueDao.getAllQueueItems();
        expect(rows.single.status, 'PENDING');

        // Group A partial unique index prevents duplicate non-batched balance for same (ws, loc, prod)
        await db.inventoryLedgerDao.upsertBalance(
          InventoryBalancesTableCompanion.insert(
            id: 'bal_1',
            workspaceId: 'ws_guard',
            locationId: 'loc_guard',
            productId: 'prod_guard',
            physicalBatchId: const Value(null),
            quantityScaled: const Value(10000),
            updatedAt: nowIso,
          ),
        );
        await expectLater(
          () => db.into(db.inventoryBalancesTable).insert(
                InventoryBalancesTableCompanion.insert(
                  id: 'bal_duplicate_non_batched',
                  workspaceId: 'ws_guard',
                  locationId: 'loc_guard',
                  productId: 'prod_guard',
                  physicalBatchId: const Value(null),
                  quantityScaled: const Value(5000),
                  updatedAt: nowIso,
                ),
              ),
          throwsA(anything),
        );

        await service.close();
      },
    );

    test(
      '5. Detects corrupted SQLite file, quarantines it, and rebuilds clean database automatically',
      () async {
        final corruptFile = File(p.join(tempDir.path, 'corrupt_db.sqlite'));
        await corruptFile.writeAsBytes(
          utf8.encode('NOT A VALID SQLITE DATABASE HEADER CORRUPT BYTES 1234567890'),
          flush: true,
        );

        final service = DatabaseService(databaseFile: corruptFile);
        await service.initialize();

        expect(service.isInitialized, isTrue);
        expect(service.recoveredFromCorruption, isTrue);
        expect(await service.database.verifyIntegrity(), isTrue);

        // Quarantined backup file exists alongside rebuilt database
        final quarantinedFiles = tempDir
            .listSync()
            .where((e) => p.basename(e.path).startsWith('corrupt_db.sqlite.corrupt.'))
            .toList();
        expect(quarantinedFiles.length, 1);

        await service.close();
      },
    );

    test(
      '6. Non-destructively migrates legacy pre-Gate-4 JSON snapshot into Drift SQLite on first launch',
      () async {
        final dbFile = File(p.join(tempDir.path, 'legacy_json_import.sqlite'));
        final legacyJsonFile =
            File(p.join(tempDir.path, 'smart_inventory_offline_state_v2.json'));

        // Seed a legacy repository snapshot to JSON
        final tempService = DatabaseService(inMemory: true);
        addTearDown(() async => tempService.close());
        await tempService.initialize();
        final seedRepo = DriftInventoryRepository(database: tempService.database);
        final categories = await seedRepo.getCategories('ws_apex');
        final legacyProduct = await seedRepo.createProduct(
          workspaceId: 'ws_apex',
          sku: 'LEGACY-JSON-777',
          name: 'Migrated From Legacy JSON',
          categoryId: categories.isNotEmpty ? categories.first.id : null,
          baseUomId: 'uom_ea',
          isBatchTracked: false,
          fractionalPolicy: const ProductFractionalPolicy(
            allowFractional: false,
            maxDecimalPlaces: 0,
          ),
          lowStockThresholdScaled: 20000,
        );
        await legacyJsonFile.writeAsString(
          jsonEncode({
            'schemaVersion': 2,
            'localState': seedRepo.exportFullLocalSnapshot(),
          }),
          flush: true,
        );
        await tempService.close();

        // First boot with fresh SQLite file + legacyJsonFile
        final service = DatabaseService(databaseFile: dbFile);
        await service.initialize();
        final repo = DriftInventoryRepository(database: service.database);
        await repo.initializeFromDatabase(legacyJsonFile: legacyJsonFile);

        final products = await repo.getProducts('ws_apex');
        expect(
          products.any(
            (p) =>
                p.id == legacyProduct.id && p.sku == 'LEGACY-JSON-777',
          ),
          isTrue,
        );

        // Verify relational Drift table actually received the migrated row
        final daoRows =
            await repo.catalogDao.getProductsForWorkspace('ws_apex');
        expect(
          daoRows.any((r) => r.sku == 'LEGACY-JSON-777'),
          isTrue,
        );
        // Legacy file was NOT deleted (non-destructive)
        expect(await legacyJsonFile.exists(), isTrue);

        await service.close();
      },
    );
  });
}
