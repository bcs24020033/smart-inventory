// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'smart_inventory_daos.dart';

// ignore_for_file: type=lint
mixin _$CatalogAndWorkspaceDaoMixin
    on DatabaseAccessor<SmartInventoryDatabase> {
  $UnitsOfMeasureTableTable get unitsOfMeasureTable =>
      attachedDatabase.unitsOfMeasureTable;
  $WorkspacesTableTable get workspacesTable => attachedDatabase.workspacesTable;
  $WarehousesTableTable get warehousesTable => attachedDatabase.warehousesTable;
  $StorageLocationsTableTable get storageLocationsTable =>
      attachedDatabase.storageLocationsTable;
  $CustomRolesTableTable get customRolesTable =>
      attachedDatabase.customRolesTable;
  $WorkspaceMembershipsTableTable get workspaceMembershipsTable =>
      attachedDatabase.workspaceMembershipsTable;
  $CategoriesTableTable get categoriesTable => attachedDatabase.categoriesTable;
  $ProductsTableTable get productsTable => attachedDatabase.productsTable;
  $ProductPackagingConfigsTableTable get productPackagingConfigsTable =>
      attachedDatabase.productPackagingConfigsTable;
  $PhysicalBatchesTableTable get physicalBatchesTable =>
      attachedDatabase.physicalBatchesTable;
  CatalogAndWorkspaceDaoManager get managers =>
      CatalogAndWorkspaceDaoManager(this);
}

class CatalogAndWorkspaceDaoManager {
  final _$CatalogAndWorkspaceDaoMixin _db;
  CatalogAndWorkspaceDaoManager(this._db);
  $$UnitsOfMeasureTableTableTableManager get unitsOfMeasureTable =>
      $$UnitsOfMeasureTableTableTableManager(
        _db.attachedDatabase,
        _db.unitsOfMeasureTable,
      );
  $$WorkspacesTableTableTableManager get workspacesTable =>
      $$WorkspacesTableTableTableManager(
        _db.attachedDatabase,
        _db.workspacesTable,
      );
  $$WarehousesTableTableTableManager get warehousesTable =>
      $$WarehousesTableTableTableManager(
        _db.attachedDatabase,
        _db.warehousesTable,
      );
  $$StorageLocationsTableTableTableManager get storageLocationsTable =>
      $$StorageLocationsTableTableTableManager(
        _db.attachedDatabase,
        _db.storageLocationsTable,
      );
  $$CustomRolesTableTableTableManager get customRolesTable =>
      $$CustomRolesTableTableTableManager(
        _db.attachedDatabase,
        _db.customRolesTable,
      );
  $$WorkspaceMembershipsTableTableTableManager get workspaceMembershipsTable =>
      $$WorkspaceMembershipsTableTableTableManager(
        _db.attachedDatabase,
        _db.workspaceMembershipsTable,
      );
  $$CategoriesTableTableTableManager get categoriesTable =>
      $$CategoriesTableTableTableManager(
        _db.attachedDatabase,
        _db.categoriesTable,
      );
  $$ProductsTableTableTableManager get productsTable =>
      $$ProductsTableTableTableManager(_db.attachedDatabase, _db.productsTable);
  $$ProductPackagingConfigsTableTableTableManager
  get productPackagingConfigsTable =>
      $$ProductPackagingConfigsTableTableTableManager(
        _db.attachedDatabase,
        _db.productPackagingConfigsTable,
      );
  $$PhysicalBatchesTableTableTableManager get physicalBatchesTable =>
      $$PhysicalBatchesTableTableTableManager(
        _db.attachedDatabase,
        _db.physicalBatchesTable,
      );
}

mixin _$InventoryLedgerDaoMixin on DatabaseAccessor<SmartInventoryDatabase> {
  $WorkspacesTableTable get workspacesTable => attachedDatabase.workspacesTable;
  $WarehousesTableTable get warehousesTable => attachedDatabase.warehousesTable;
  $StorageLocationsTableTable get storageLocationsTable =>
      attachedDatabase.storageLocationsTable;
  $ProductsTableTable get productsTable => attachedDatabase.productsTable;
  $InventoryBalancesTableTable get inventoryBalancesTable =>
      attachedDatabase.inventoryBalancesTable;
  $InventoryReservationsTableTable get inventoryReservationsTable =>
      attachedDatabase.inventoryReservationsTable;
  $StockTransactionsTableTable get stockTransactionsTable =>
      attachedDatabase.stockTransactionsTable;
  $TransactionUnitSnapshotsTableTable get transactionUnitSnapshotsTable =>
      attachedDatabase.transactionUnitSnapshotsTable;
  $TransactionReversalsTableTable get transactionReversalsTable =>
      attachedDatabase.transactionReversalsTable;
  $StockTransfersTableTable get stockTransfersTable =>
      attachedDatabase.stockTransfersTable;
  $AuditLogsTableTable get auditLogsTable => attachedDatabase.auditLogsTable;
  $NotificationsTableTable get notificationsTable =>
      attachedDatabase.notificationsTable;
  InventoryLedgerDaoManager get managers => InventoryLedgerDaoManager(this);
}

class InventoryLedgerDaoManager {
  final _$InventoryLedgerDaoMixin _db;
  InventoryLedgerDaoManager(this._db);
  $$WorkspacesTableTableTableManager get workspacesTable =>
      $$WorkspacesTableTableTableManager(
        _db.attachedDatabase,
        _db.workspacesTable,
      );
  $$WarehousesTableTableTableManager get warehousesTable =>
      $$WarehousesTableTableTableManager(
        _db.attachedDatabase,
        _db.warehousesTable,
      );
  $$StorageLocationsTableTableTableManager get storageLocationsTable =>
      $$StorageLocationsTableTableTableManager(
        _db.attachedDatabase,
        _db.storageLocationsTable,
      );
  $$ProductsTableTableTableManager get productsTable =>
      $$ProductsTableTableTableManager(_db.attachedDatabase, _db.productsTable);
  $$InventoryBalancesTableTableTableManager get inventoryBalancesTable =>
      $$InventoryBalancesTableTableTableManager(
        _db.attachedDatabase,
        _db.inventoryBalancesTable,
      );
  $$InventoryReservationsTableTableTableManager
  get inventoryReservationsTable =>
      $$InventoryReservationsTableTableTableManager(
        _db.attachedDatabase,
        _db.inventoryReservationsTable,
      );
  $$StockTransactionsTableTableTableManager get stockTransactionsTable =>
      $$StockTransactionsTableTableTableManager(
        _db.attachedDatabase,
        _db.stockTransactionsTable,
      );
  $$TransactionUnitSnapshotsTableTableTableManager
  get transactionUnitSnapshotsTable =>
      $$TransactionUnitSnapshotsTableTableTableManager(
        _db.attachedDatabase,
        _db.transactionUnitSnapshotsTable,
      );
  $$TransactionReversalsTableTableTableManager get transactionReversalsTable =>
      $$TransactionReversalsTableTableTableManager(
        _db.attachedDatabase,
        _db.transactionReversalsTable,
      );
  $$StockTransfersTableTableTableManager get stockTransfersTable =>
      $$StockTransfersTableTableTableManager(
        _db.attachedDatabase,
        _db.stockTransfersTable,
      );
  $$AuditLogsTableTableTableManager get auditLogsTable =>
      $$AuditLogsTableTableTableManager(
        _db.attachedDatabase,
        _db.auditLogsTable,
      );
  $$NotificationsTableTableTableManager get notificationsTable =>
      $$NotificationsTableTableTableManager(
        _db.attachedDatabase,
        _db.notificationsTable,
      );
}

mixin _$SyncQueueDaoMixin on DatabaseAccessor<SmartInventoryDatabase> {
  $SyncQueueItemsTableTable get syncQueueItemsTable =>
      attachedDatabase.syncQueueItemsTable;
  $SyncCheckpointsTableTable get syncCheckpointsTable =>
      attachedDatabase.syncCheckpointsTable;
  $LocalAppMetadataTableTable get localAppMetadataTable =>
      attachedDatabase.localAppMetadataTable;
  SyncQueueDaoManager get managers => SyncQueueDaoManager(this);
}

class SyncQueueDaoManager {
  final _$SyncQueueDaoMixin _db;
  SyncQueueDaoManager(this._db);
  $$SyncQueueItemsTableTableTableManager get syncQueueItemsTable =>
      $$SyncQueueItemsTableTableTableManager(
        _db.attachedDatabase,
        _db.syncQueueItemsTable,
      );
  $$SyncCheckpointsTableTableTableManager get syncCheckpointsTable =>
      $$SyncCheckpointsTableTableTableManager(
        _db.attachedDatabase,
        _db.syncCheckpointsTable,
      );
  $$LocalAppMetadataTableTableTableManager get localAppMetadataTable =>
      $$LocalAppMetadataTableTableTableManager(
        _db.attachedDatabase,
        _db.localAppMetadataTable,
      );
}
