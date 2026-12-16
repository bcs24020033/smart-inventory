import 'package:drift/drift.dart';

/// Gate 4 — Drift SQLite Relational Tables aligned with Revision 12A.6 & Supabase PostgreSQL.
/// All quantities use canonical 1,000,000-scaled 64-bit integers (D15, D21).
/// Partial unique indexes (Groups A/B/C & non-empty barcodes) are enforced in
/// [SmartInventoryDatabase.migration] via `CREATE UNIQUE INDEX ... WHERE ...`.

@DataClassName('UnitOfMeasureRow')
class UnitsOfMeasureTable extends Table {
  @override
  String get tableName => 'units_of_measure';

  TextColumn get id => text()();
  TextColumn get code => text().unique()();
  TextColumn get name => text()();
  TextColumn get dimension => text()();
  TextColumn get unitCategory =>
      text().withDefault(const Constant('PHYSICAL'))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('WorkspaceRow')
class WorkspacesTable extends Table {
  @override
  String get tableName => 'workspaces';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get code => text()();
  TextColumn get currencyCode => text().withDefault(const Constant('USD'))();
  TextColumn get operationalState =>
      text().withDefault(const Constant('ACTIVE'))();
  TextColumn get auditRetentionState =>
      text().withDefault(const Constant('RETAINED'))();
  TextColumn get localLifecycleState =>
      text().withDefault(const Constant('SYNCED_ACTIVE'))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('WarehouseRow')
class WarehousesTable extends Table {
  @override
  String get tableName => 'warehouses';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get status => text().withDefault(const Constant('ACTIVE'))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {workspaceId, code},
  ];
}

@DataClassName('StorageLocationRow')
class StorageLocationsTable extends Table {
  @override
  String get tableName => 'storage_locations';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get warehouseId => text().references(WarehousesTable, #id)();
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get zone => text().withDefault(const Constant('GENERAL'))();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  TextColumn get status => text().withDefault(const Constant('ACTIVE'))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {workspaceId, code},
  ];
}

@DataClassName('CustomRoleRow')
class CustomRolesTable extends Table {
  @override
  String get tableName => 'custom_roles';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get permissionsJson => text()();
  TextColumn get createdAt => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {workspaceId, name},
  ];
}

@DataClassName('WorkspaceMembershipRow')
class WorkspaceMembershipsTable extends Table {
  @override
  String get tableName => 'workspace_memberships';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get userId => text()();
  TextColumn get userDisplayName => text()();
  TextColumn get userEmail => text()();
  TextColumn get role => text()();
  TextColumn get customRoleName => text().nullable()();
  TextColumn get status => text()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  TextColumn get joinedAt => text()();
  TextColumn get revokedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CategoryRow')
class CategoriesTable extends Table {
  @override
  String get tableName => 'categories';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {workspaceId, name},
  ];
}

@DataClassName('ProductRow')
class ProductsTable extends Table {
  @override
  String get tableName => 'products';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get categoryId => text().nullable()();
  TextColumn get sku => text()();
  TextColumn get name => text()();
  TextColumn get primaryBarcode => text().nullable()();
  TextColumn get baseUomId => text()();
  TextColumn get baseUomCode => text()();
  TextColumn get baseDimension => text()();
  BoolColumn get isBatchTracked =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get allowFractional =>
      boolean().withDefault(const Constant(false))();
  IntColumn get maxDecimalPlaces => integer().withDefault(const Constant(0))();
  IntColumn get lowStockThresholdScaled =>
      integer().withDefault(const Constant(10000000))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {workspaceId, sku},
  ];
}

@DataClassName('ProductPackagingConfigRow')
class ProductPackagingConfigsTable extends Table {
  @override
  String get tableName => 'product_packaging_configurations';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get productId => text().references(ProductsTable, #id)();
  TextColumn get packageCode => text()();
  IntColumn get conversionNumerator => integer()();
  IntColumn get conversionDenominator => integer()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get effectiveFrom => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PhysicalBatchRow')
class PhysicalBatchesTable extends Table {
  @override
  String get tableName => 'physical_batches';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get productId => text().references(ProductsTable, #id)();
  TextColumn get batchNumber => text()();
  TextColumn get expiryDate => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('ACTIVE'))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {workspaceId, productId, batchNumber},
  ];
}

@DataClassName('InventoryBalanceRow')
class InventoryBalancesTable extends Table {
  @override
  String get tableName => 'inventory_balances';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get locationId => text().references(StorageLocationsTable, #id)();
  TextColumn get productId => text().references(ProductsTable, #id)();
  TextColumn get physicalBatchId => text().nullable()();
  IntColumn get quantityScaled => integer().withDefault(const Constant(0))();
  IntColumn get reservedQuantityScaled =>
      integer().withDefault(const Constant(0))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('InventoryReservationRow')
class InventoryReservationsTable extends Table {
  @override
  String get tableName => 'inventory_reservations';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get productId => text().references(ProductsTable, #id)();
  TextColumn get locationId => text().references(StorageLocationsTable, #id)();
  TextColumn get physicalBatchId => text().nullable()();
  IntColumn get quantityScaled => integer()();
  TextColumn get status => text()();
  TextColumn get createdByUserId => text()();
  TextColumn get reason => text().withDefault(const Constant(''))();
  TextColumn get createdAt => text()();
  TextColumn get expiresAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('StockTransactionRow')
class StockTransactionsTable extends Table {
  @override
  String get tableName => 'stock_transactions';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get transactionType => text()();
  TextColumn get status => text()();
  TextColumn get locationId => text()();
  TextColumn get productId => text()();
  TextColumn get physicalBatchId => text().nullable()();
  IntColumn get canonicalQuantityDeltaScaled => integer()();
  TextColumn get unitSnapshotJson => text()();
  TextColumn get reason => text().withDefault(const Constant(''))();
  TextColumn get actorDisplayName => text()();
  TextColumn get actorRole => text()();
  TextColumn get approverDisplayName => text().nullable()();
  TextColumn get createdAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TransactionUnitSnapshotRow')
class TransactionUnitSnapshotsTable extends Table {
  @override
  String get tableName => 'transaction_unit_snapshots';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get transactionId => text().unique()();
  TextColumn get enteredUnitCode => text()();
  TextColumn get baseUnitCode => text()();
  IntColumn get conversionNumerator => integer()();
  IntColumn get conversionDenominator => integer()();
  IntColumn get enteredQuantityScaled => integer()();
  IntColumn get canonicalQuantityScaled => integer()();
  TextColumn get createdAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TransactionReversalRow')
class TransactionReversalsTable extends Table {
  @override
  String get tableName => 'transaction_reversals';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get originalTransactionId => text()();
  TextColumn get reversalTransactionId => text()();
  IntColumn get reversedQuantityScaled => integer()();
  TextColumn get reason => text()();
  TextColumn get actorDisplayName => text()();
  TextColumn get createdAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('StockTransferRow')
class StockTransfersTable extends Table {
  @override
  String get tableName => 'stock_transfers';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get productId => text()();
  TextColumn get physicalBatchId => text().nullable()();
  TextColumn get sourceLocationId => text()();
  TextColumn get destinationLocationId => text()();
  IntColumn get requestedQuantityScaled => integer()();
  IntColumn get shippedQuantityScaled =>
      integer().withDefault(const Constant(0))();
  IntColumn get receivedQuantityScaled =>
      integer().withDefault(const Constant(0))();
  IntColumn get resolvedVarianceScaled =>
      integer().withDefault(const Constant(0))();
  TextColumn get status => text()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('AuditLogRow')
class AuditLogsTable extends Table {
  @override
  String get tableName => 'audit_logs';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get actorDisplayName => text()();
  TextColumn get actorRole => text()();
  TextColumn get action => text()();
  TextColumn get summary => text()();
  TextColumn get createdAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('NotificationRow')
class NotificationsTable extends Table {
  @override
  String get tableName => 'notifications';

  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(WorkspacesTable, #id)();
  TextColumn get title => text()();
  TextColumn get body => text()();
  TextColumn get severity => text()();
  TextColumn get readByUserIdsJson => text().withDefault(const Constant('[]'))();
  TextColumn get createdAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SyncQueueItemRow')
class SyncQueueItemsTable extends Table {
  @override
  String get tableName => 'sync_queue_items';

  TextColumn get operationId => text()();
  TextColumn get workspaceId => text()();
  TextColumn get aggregateKey => text()();
  TextColumn get operationType => text()();
  TextColumn get idempotencyKey => text().unique()();
  TextColumn get payloadHash => text()();
  TextColumn get payloadJson => text()();
  IntColumn get expectedVersion => integer().nullable()();
  TextColumn get status => text()();
  IntColumn get attemptCount => integer().withDefault(const Constant(0))();
  IntColumn get lastStatusCode => integer().nullable()();
  TextColumn get lastErrorMessage => text().nullable()();
  TextColumn get nextRetryAt => text().nullable()();
  TextColumn get conflictServerPayloadJson => text().nullable()();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {operationId};
}

@DataClassName('SyncCheckpointRow')
class SyncCheckpointsTable extends Table {
  @override
  String get tableName => 'sync_checkpoints';

  TextColumn get workspaceId => text()();
  TextColumn get deviceId => text()();
  TextColumn get lastCursor => text().nullable()();
  TextColumn get lastSyncedAt => text()();
  IntColumn get serverSequence => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {workspaceId};
}

@DataClassName('LocalAppMetadataRow')
class LocalAppMetadataTable extends Table {
  @override
  String get tableName => 'local_app_metadata';

  TextColumn get key => text()();
  TextColumn get valueJson => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {key};
}
