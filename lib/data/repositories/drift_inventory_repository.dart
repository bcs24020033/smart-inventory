/// Gate 4 — Production SQLite + Drift Inventory Repository.
/// Implements [IInventoryRepository] over [SmartInventoryDatabase] (SQLite WAL),
/// atomically persisting all domain entities, relational tables, sync queue
/// items, and incremental sync cursors across cold restarts while preserving
/// 100% Revision 12A.6 domain invariant parity.
library;

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../core/domain/lifecycle_models.dart';
import '../../core/domain/sync_queue_scheduler.dart';
import '../local/app_database.dart';
import '../local/daos/smart_inventory_daos.dart';
import 'in_memory_inventory_repository.dart';

class DriftInventoryRepository extends InMemoryInventoryRepository {
  static const String _stateMetadataKey = 'repository_state_v2';

  final SmartInventoryDatabase database;
  bool _initialized = false;
  bool _isRestoring = false;

  DriftInventoryRepository({
    required this.database,
    super.seedClock,
    super.includeSeedDemoQueue = false,
  });

  CatalogAndWorkspaceDao get catalogDao => database.catalogAndWorkspaceDao;
  InventoryLedgerDao get ledgerDao => database.inventoryLedgerDao;
  SyncQueueDao get syncQueueDao => database.syncQueueDao;

  /// Hydrates local state from Drift SQLite. If this is the first launch after
  /// upgrading from pre-Gate-4 JSON storage, non-destructively migrates any
  /// existing [legacyJsonFile] into SQLite so zero user data is lost.
  Future<void> initializeFromDatabase({File? legacyJsonFile}) async {
    if (_initialized) return;
    _initialized = true;
    _isRestoring = true;
    try {
      final rawState = await syncQueueDao.getMetadata(_stateMetadataKey);
      if (rawState != null && rawState.trim().isNotEmpty) {
        final decoded = jsonDecode(rawState);
        if (decoded is Map<String, dynamic>) {
          restoreFullLocalSnapshot(decoded);
        }
        // Reconcile any rows updated directly in Drift sync_queue_items
        await _syncQueueFromRelationalTable();
        return;
      }

      // One-time safe migration from legacy pre-Gate-4 JSON snapshot if present
      if (legacyJsonFile != null && await legacyJsonFile.exists()) {
        final legacyRaw = await legacyJsonFile.readAsString();
        if (legacyRaw.trim().isNotEmpty) {
          final decoded = jsonDecode(legacyRaw);
          if (decoded is Map<String, dynamic> && decoded['localState'] is Map) {
            restoreFullLocalSnapshot(
              Map<String, dynamic>.from(decoded['localState'] as Map),
            );
          }
        }
      }

      // Persist initial relational state into Drift SQLite tables
      _isRestoring = false;
      await _persistAllToDrift();
    } catch (e) {
      debugPrint('DriftInventoryRepository: startup hydration error: $e');
    } finally {
      _isRestoring = false;
    }
  }

  Future<void> _syncQueueFromRelationalTable() async {
    final rows = await syncQueueDao.getAllQueueItems();
    if (rows.isEmpty) return;
    final restored = <SyncQueueItemSnapshot>[];
    for (var i = 0; i < rows.length; i++) {
      restored.add(_rowToSyncSnapshot(rows[i], i + 1));
    }
    await super.replaceSyncQueue(restored);
  }

  SyncQueueItemSnapshot _rowToSyncSnapshot(SyncQueueItemRow row, int seq) {
    final status = SyncOperationStatus.values.firstWhere(
      (s) => s.name.toUpperCase() == row.status.toUpperCase(),
      orElse: () => SyncOperationStatus.pending,
    );
    Map<String, Object?> payload = const {};
    try {
      final decoded = jsonDecode(row.payloadJson);
      if (decoded is Map) {
        payload = Map<String, Object?>.from(decoded);
      }
    } catch (_) {
      payload = const {};
    }
    final parts = row.aggregateKey.split('::');
    final aggType = parts.length >= 2 ? parts[1] : 'entity';
    final aggId = parts.length >= 3 ? parts[2] : row.operationId;
    return SyncQueueItemSnapshot(
      operationId: row.operationId,
      workspaceId: row.workspaceId,
      aggregateType: aggType,
      aggregateId: aggId,
      sequenceOrder: seq,
      operationType: row.operationType,
      idempotencyKey: row.idempotencyKey,
      payloadHash: row.payloadHash,
      payload: payload,
      expectedVersionOrEtag: row.expectedVersion?.toString(),
      status: status,
      createdAt: DateTime.parse(row.createdAt),
      attemptCount: row.attemptCount,
      lastStatusCode: row.lastStatusCode,
      lastErrorMessage: row.lastErrorMessage,
      nextRetryAt:
          row.nextRetryAt != null ? DateTime.tryParse(row.nextRetryAt!) : null,
    );
  }

  /// Persists both normalized Drift SQLite tables AND atomic snapshot metadata
  /// inside a single ACID SQLite transaction.
  Future<void> _persistAllToDrift() async {
    if (_isRestoring) return;
    final snapshot = exportFullLocalSnapshot();
    final nowIso = DateTime.now().toUtc().toIso8601String();

    await database.transaction(() async {
      // 1. Atomic metadata envelope (exact round-trip fidelity)
      await syncQueueDao.setMetadata(_stateMetadataKey, jsonEncode(snapshot));

      // 2. Global Units of Measure
      final units = await getGlobalUnits();
      for (final u in units) {
        await database.into(database.unitsOfMeasureTable).insertOnConflictUpdate(
              UnitsOfMeasureTableCompanion.insert(
                id: u.id,
                code: u.code,
                name: u.name,
                dimension: u.dimension.name.toUpperCase(),
              ),
            );
      }

      // 3. Workspaces & workspace-scoped relational tables
      final workspaces = allKnownWorkspaces;
      for (final ws in workspaces) {
        await catalogDao.upsertWorkspace(
          WorkspacesTableCompanion.insert(
            id: ws.id,
            name: ws.name,
            code: ws.code,
            currencyCode: Value(ws.currencyCode),
            operationalState: Value(ws.operationalState.name.toUpperCase()),
            auditRetentionState:
                Value(ws.auditRetentionState.name.toUpperCase()),
            localLifecycleState:
                Value(ws.localLifecycleState.name.toUpperCase()),
            createdAt: ws.createdAt.toUtc().toIso8601String(),
            updatedAt: nowIso,
          ),
        );

        final warehouses = await getWarehouses(ws.id);
        for (final wh in warehouses) {
          await catalogDao.upsertWarehouse(
            WarehousesTableCompanion.insert(
              id: wh.id,
              workspaceId: ws.id,
              code: wh.code,
              name: wh.name,
              updatedAt: nowIso,
            ),
          );
        }

        final locations = await getLocations(ws.id);
        for (final loc in locations) {
          await catalogDao.upsertLocation(
            StorageLocationsTableCompanion.insert(
              id: loc.id,
              workspaceId: ws.id,
              warehouseId: loc.warehouseId,
              code: loc.code,
              name: loc.name,
              latitude: Value(loc.latitude),
              longitude: Value(loc.longitude),
              updatedAt: nowIso,
            ),
          );
        }

        final categories = await getCategories(ws.id);
        for (final cat in categories) {
          await catalogDao.upsertCategory(
            CategoriesTableCompanion.insert(
              id: cat.id,
              workspaceId: ws.id,
              name: cat.name,
              description: Value(cat.description),
              isArchived: Value(cat.isArchived),
              updatedAt: nowIso,
            ),
          );
        }

        final products = await getProducts(ws.id);
        for (final prod in products) {
          await catalogDao.upsertProduct(
            ProductsTableCompanion.insert(
              id: prod.id,
              workspaceId: ws.id,
              categoryId: Value(prod.categoryId),
              sku: prod.sku,
              name: prod.name,
              primaryBarcode: Value(prod.primaryBarcode),
              baseUomId: prod.unitConfig.baseUomId,
              baseUomCode: prod.unitConfig.baseUomCode,
              baseDimension: prod.unitConfig.dimension.name.toUpperCase(),
              isBatchTracked: Value(prod.isBatchTracked),
              allowFractional: Value(prod.fractionalPolicy.allowFractional),
              maxDecimalPlaces: Value(prod.fractionalPolicy.maxDecimalPlaces),
              lowStockThresholdScaled: Value(prod.lowStockThresholdScaled),
              isArchived: Value(prod.isArchived),
              version: const Value(1),
              updatedAt: nowIso,
            ),
          );
        }

        final batches = await getBatches(ws.id);
        for (final batch in batches) {
          await catalogDao.upsertBatch(
            PhysicalBatchesTableCompanion.insert(
              id: batch.id,
              workspaceId: ws.id,
              productId: batch.productId,
              batchNumber: batch.batchNumber,
              expiryDate: Value(batch.expiryDate?.toUtc().toIso8601String()),
              status: Value(batch.status.name.toUpperCase()),
              updatedAt: nowIso,
            ),
          );
        }

        final balances = await getBalances(ws.id);
        for (final bal in balances) {
          await ledgerDao.upsertBalance(
            InventoryBalancesTableCompanion.insert(
              id: bal.id,
              workspaceId: ws.id,
              locationId: bal.locationId,
              productId: bal.productId,
              physicalBatchId: Value(bal.physicalBatchId),
              quantityScaled: Value(bal.quantityScaled),
              reservedQuantityScaled: Value(bal.reservedQuantityScaled),
              version: Value(bal.version),
              updatedAt: bal.updatedAt.toUtc().toIso8601String(),
            ),
          );
        }

        final txs = await getTransactions(ws.id);
        for (final tx in txs) {
          final occurredIso = tx.occurredAt.toUtc().toIso8601String();
          await ledgerDao.insertTransaction(
            StockTransactionsTableCompanion.insert(
              id: tx.id,
              workspaceId: ws.id,
              transactionType: tx.type.name.toUpperCase(),
              status: tx.status.name.toUpperCase(),
              locationId: tx.locationId,
              productId: tx.productId,
              physicalBatchId: Value(tx.physicalBatchId),
              canonicalQuantityDeltaScaled: tx.canonicalQuantityDeltaScaled,
              unitSnapshotJson: jsonEncode({
                'enteredUnit': tx.unitSnapshot.inputUnitCode,
                'baseUnit': tx.unitSnapshot.baseUomCode,
                'num': tx.unitSnapshot.appliedRatio.numerator,
                'den': tx.unitSnapshot.appliedRatio.denominator,
              }),
              reason: Value(tx.reason),
              actorDisplayName: tx.actorDisplayName,
              actorRole: tx.actorUserId,
              approverDisplayName: Value(tx.approvedByDisplayName),
              createdAt: occurredIso,
            ),
          );
          await ledgerDao.insertUnitSnapshot(
            TransactionUnitSnapshotsTableCompanion.insert(
              id: tx.unitSnapshot.id,
              workspaceId: ws.id,
              transactionId: tx.id,
              enteredUnitCode: tx.unitSnapshot.inputUnitCode,
              baseUnitCode: tx.unitSnapshot.baseUomCode,
              conversionNumerator: tx.unitSnapshot.appliedRatio.numerator,
              conversionDenominator: tx.unitSnapshot.appliedRatio.denominator,
              enteredQuantityScaled: tx.unitSnapshot.enteredQuantityScaled,
              canonicalQuantityScaled: tx.unitSnapshot.canonicalQuantityScaled,
              createdAt: occurredIso,
            ),
          );
        }

        final audits = await getAuditLogs(ws.id);
        for (final log in audits) {
          await ledgerDao.insertAuditLog(
            AuditLogsTableCompanion.insert(
              id: log.id,
              workspaceId: ws.id,
              actorDisplayName: log.actorDisplayName,
              actorRole: log.actorRoleSnapshot,
              action: log.action,
              summary: log.summary,
              createdAt: log.occurredAt.toUtc().toIso8601String(),
            ),
          );
        }
      }

      // 4. Durable Sync Queue (replace cleanly to mirror pruned ACK'd items)
      await database.delete(database.syncQueueItemsTable).go();
      final queue = await getSyncQueue();
      for (final item in queue) {
        final expectedVer = item.expectedVersionOrEtag != null
            ? int.tryParse(item.expectedVersionOrEtag!)
            : null;
        await syncQueueDao.upsertQueueItem(
          SyncQueueItemsTableCompanion.insert(
            operationId: item.operationId,
            workspaceId: item.workspaceId,
            aggregateKey: item.aggregateKey.toString(),
            operationType: item.operationType,
            idempotencyKey: item.idempotencyKey,
            payloadHash: item.payloadHash,
            payloadJson: jsonEncode(item.payload),
            expectedVersion: Value(expectedVer),
            status: item.status.name.toUpperCase(),
            attemptCount: Value(item.attemptCount),
            lastStatusCode: Value(item.lastStatusCode),
            lastErrorMessage: Value(item.lastErrorMessage),
            nextRetryAt: Value(item.nextRetryAt?.toUtc().toIso8601String()),
            createdAt: item.createdAt.toUtc().toIso8601String(),
            updatedAt: (item.processingStartedAt ?? item.createdAt)
                .toUtc()
                .toIso8601String(),
          ),
        );
      }
    });
  }

  /// Reads the last incremental sync cursor stored in Drift `sync_checkpoints`.
  Future<SyncCheckpointRow?> getSyncCheckpoint(String workspaceId) =>
      syncQueueDao.getCheckpoint(workspaceId);

  /// Persists the incremental sync cursor in Drift `sync_checkpoints`.
  Future<void> saveSyncCheckpoint({
    required String workspaceId,
    required String deviceId,
    required String? cursor,
    int serverSequence = 1,
  }) =>
      syncQueueDao.saveCheckpoint(
        workspaceId: workspaceId,
        deviceId: deviceId,
        lastCursor: cursor,
        serverSequence: serverSequence,
      );

  @override
  @protected
  Future<void> onLocalStateMutated() async {
    await _persistAllToDrift();
  }
}
