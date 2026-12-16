import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/smart_inventory_tables.dart';

part 'smart_inventory_daos.g.dart';

/// DAO 1: Workspaces, Warehouses, Storage Locations, Categories, Products & Batches.
@DriftAccessor(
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
  ],
)
class CatalogAndWorkspaceDao extends DatabaseAccessor<SmartInventoryDatabase>
    with _$CatalogAndWorkspaceDaoMixin {
  CatalogAndWorkspaceDao(super.db);

  Future<List<WorkspaceRow>> getAllWorkspaces() =>
      select(workspacesTable).get();

  Future<void> upsertWorkspace(WorkspacesTableCompanion entry) =>
      into(workspacesTable).insertOnConflictUpdate(entry);

  Future<List<WarehouseRow>> getWarehousesForWorkspace(String workspaceId) =>
      (select(warehousesTable)
            ..where((t) => t.workspaceId.equals(workspaceId))
            ..orderBy([(t) => OrderingTerm.asc(t.code)]))
          .get();

  Future<void> upsertWarehouse(WarehousesTableCompanion entry) =>
      into(warehousesTable).insertOnConflictUpdate(entry);

  Future<List<StorageLocationRow>> getLocationsForWorkspace(
    String workspaceId,
  ) =>
      (select(storageLocationsTable)
            ..where((t) => t.workspaceId.equals(workspaceId))
            ..orderBy([(t) => OrderingTerm.asc(t.code)]))
          .get();

  Future<void> upsertLocation(StorageLocationsTableCompanion entry) =>
      into(storageLocationsTable).insertOnConflictUpdate(entry);

  Future<List<CategoryRow>> getCategoriesForWorkspace(String workspaceId) =>
      (select(categoriesTable)
            ..where((t) => t.workspaceId.equals(workspaceId))
            ..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();

  Future<void> upsertCategory(CategoriesTableCompanion entry) =>
      into(categoriesTable).insertOnConflictUpdate(entry);

  Future<List<ProductRow>> getProductsForWorkspace(String workspaceId) =>
      (select(productsTable)
            ..where((t) => t.workspaceId.equals(workspaceId))
            ..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();

  Future<void> upsertProduct(ProductsTableCompanion entry) =>
      into(productsTable).insertOnConflictUpdate(entry);

  Future<List<PhysicalBatchRow>> getBatchesForWorkspace(String workspaceId) =>
      (select(physicalBatchesTable)
            ..where((t) => t.workspaceId.equals(workspaceId))
            ..orderBy([(t) => OrderingTerm.asc(t.expiryDate)]))
          .get();

  Future<void> upsertBatch(PhysicalBatchesTableCompanion entry) =>
      into(physicalBatchesTable).insertOnConflictUpdate(entry);

  Future<int> deleteProductById(String productId) =>
      (delete(productsTable)..where((t) => t.id.equals(productId))).go();
}

/// DAO 2: Inventory Balances, Reservations, Stock Transactions, Reversals, Transfers, Audit & Notifications.
@DriftAccessor(
  tables: [
    InventoryBalancesTable,
    InventoryReservationsTable,
    StockTransactionsTable,
    TransactionUnitSnapshotsTable,
    TransactionReversalsTable,
    StockTransfersTable,
    AuditLogsTable,
    NotificationsTable,
  ],
)
class InventoryLedgerDao extends DatabaseAccessor<SmartInventoryDatabase>
    with _$InventoryLedgerDaoMixin {
  InventoryLedgerDao(super.db);

  Future<List<InventoryBalanceRow>> getBalancesForWorkspace(
    String workspaceId,
  ) =>
      (select(inventoryBalancesTable)
            ..where((t) => t.workspaceId.equals(workspaceId)))
          .get();

  Future<void> upsertBalance(InventoryBalancesTableCompanion entry) =>
      into(inventoryBalancesTable).insertOnConflictUpdate(entry);

  Future<List<StockTransactionRow>> getTransactionsForWorkspace(
    String workspaceId,
  ) =>
      (select(stockTransactionsTable)
            ..where((t) => t.workspaceId.equals(workspaceId))
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();

  Future<void> insertTransaction(StockTransactionsTableCompanion entry) =>
      into(stockTransactionsTable).insertOnConflictUpdate(entry);

  Future<void> insertUnitSnapshot(
    TransactionUnitSnapshotsTableCompanion entry,
  ) =>
      into(transactionUnitSnapshotsTable).insertOnConflictUpdate(entry);

  Future<List<StockTransferRow>> getTransfersForWorkspace(String workspaceId) =>
      (select(stockTransfersTable)
            ..where((t) => t.workspaceId.equals(workspaceId))
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();

  Future<List<AuditLogRow>> getAuditLogsForWorkspace(String workspaceId) =>
      (select(auditLogsTable)
            ..where((t) => t.workspaceId.equals(workspaceId))
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();

  Future<void> insertAuditLog(AuditLogsTableCompanion entry) =>
      into(auditLogsTable).insertOnConflictUpdate(entry);
}

/// DAO 3: Durable Offline Sync Queue, Duplicate Prevention, Stale Recovery & Incremental Cursors.
@DriftAccessor(
  tables: [
    SyncQueueItemsTable,
    SyncCheckpointsTable,
    LocalAppMetadataTable,
  ],
)
class SyncQueueDao extends DatabaseAccessor<SmartInventoryDatabase>
    with _$SyncQueueDaoMixin {
  SyncQueueDao(super.db);

  Future<List<SyncQueueItemRow>> getAllQueueItems() =>
      (select(syncQueueItemsTable)
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();

  Future<List<SyncQueueItemRow>> getPendingItemsForWorkspace(
    String workspaceId,
  ) =>
      (select(syncQueueItemsTable)
            ..where(
              (t) =>
                  t.workspaceId.equals(workspaceId) &
                  t.status.isIn(const ['PENDING', 'PROCESSING', 'CONFLICT']),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();

  /// Idempotent enqueue: ignores duplicates with an identical `idempotencyKey`.
  Future<bool> enqueueIfNotExists(SyncQueueItemsTableCompanion entry) async {
    final existing = await (select(syncQueueItemsTable)
          ..where((t) => t.idempotencyKey.equals(entry.idempotencyKey.value)))
        .getSingleOrNull();
    if (existing != null) return false;
    await into(syncQueueItemsTable).insert(entry);
    return true;
  }

  Future<void> upsertQueueItem(SyncQueueItemsTableCompanion entry) =>
      into(syncQueueItemsTable).insertOnConflictUpdate(entry);

  Future<int> markAcknowledgedAndPrune(String operationId) =>
      (delete(syncQueueItemsTable)
            ..where((t) => t.operationId.equals(operationId)))
          .go();

  /// D25 Stale PROCESSING recovery directly in SQLite:
  /// Resets `PROCESSING` rows older than [staleCutoffIso] back to `PENDING`;
  /// never touches `FAILED` or `CONFLICT` rows.
  Future<int> recoverStaleProcessingItems(String staleCutoffIso) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return (update(syncQueueItemsTable)
          ..where(
            (t) =>
                t.status.equals('PROCESSING') &
                t.updatedAt.isSmallerThanValue(staleCutoffIso),
          ))
        .write(
          SyncQueueItemsTableCompanion(
            status: const Value('PENDING'),
            updatedAt: Value(nowIso),
          ),
        );
  }

  Future<SyncCheckpointRow?> getCheckpoint(String workspaceId) =>
      (select(syncCheckpointsTable)
            ..where((t) => t.workspaceId.equals(workspaceId)))
          .getSingleOrNull();

  Future<void> saveCheckpoint({
    required String workspaceId,
    required String deviceId,
    required String? lastCursor,
    required int serverSequence,
  }) =>
      into(syncCheckpointsTable).insertOnConflictUpdate(
        SyncCheckpointsTableCompanion.insert(
          workspaceId: workspaceId,
          deviceId: deviceId,
          lastCursor: Value(lastCursor),
          lastSyncedAt: DateTime.now().toUtc().toIso8601String(),
          serverSequence: Value(serverSequence),
        ),
      );

  Future<String?> getMetadata(String key) async {
    final row = await (select(localAppMetadataTable)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.valueJson;
  }

  Future<void> setMetadata(String key, String valueJson) =>
      into(localAppMetadataTable).insertOnConflictUpdate(
        LocalAppMetadataTableCompanion.insert(
          key: key,
          valueJson: valueJson,
          updatedAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
}
