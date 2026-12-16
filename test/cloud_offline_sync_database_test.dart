import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:smart_inventory/core/domain/lifecycle_models.dart';
import 'package:smart_inventory/core/domain/quantity_math.dart';
import 'package:smart_inventory/core/domain/sync_queue_scheduler.dart';
import 'package:smart_inventory/data/repositories/drift_inventory_repository.dart';
import 'package:smart_inventory/services/api_exceptions.dart';
import 'package:smart_inventory/services/database_service.dart';
import 'package:smart_inventory/services/offline_sync_engine.dart';
import 'package:smart_inventory/services/service_contracts.dart';

/// Deterministic multi-device cloud server harness simulating backend `/sync/pull`
/// (FULL + INCREMENTAL `?since=`), `/sync/mutations` with IETF `Idempotency-Key`
/// deduplication, HTTP 409 optimistic locking (`If-Match`), and transient HTTP 503.
class _SimulatedCloudBackend implements IRestApiService {
  final Map<String, Map<String, Object?>> productsById = {};
  final Map<String, int> productVersions = {};
  final Map<String, String> productUpdatedAt = {};
  final Map<String, EmbeddedSyncAck> idempotencyLedger = {};
  final List<String> recordedGetPaths = [];
  int transient503Remaining = 0;
  int stockMovementAppliedCount = 0;
  int _clockCounter = 0;

  _SimulatedCloudBackend() {
    final t0 = _nextIso();
    productsById['prod_cloud_1'] = {
      'id': 'prod_cloud_1',
      'workspace_id': 'ws_apex',
      'category_id': null,
      'sku': 'CLOUD-BASE-01',
      'name': 'Cloud Baseline Vaccine',
      'primary_barcode': '9900112233445',
      'base_unit_id': 'uom_ea',
      'batch_tracking_enabled': 1,
      'allow_fractional': 0,
      'max_decimal_places': 0,
      'low_stock_threshold_scaled': 100000,
      'is_archived': 0,
      'version': 1,
      'updated_at': t0,
    };
    productVersions['prod_cloud_1'] = 1;
    productUpdatedAt['prod_cloud_1'] = t0;
  }

  String _nextIso() {
    _clockCounter++;
    return DateTime.utc(2026, 12, 16, 12, 0, _clockCounter).toIso8601String();
  }

  @override
  Future<Map<String, Object?>> get({
    required String workspaceId,
    required String path,
    Map<String, String> queryParameters = const {},
  }) async {
    final qs = queryParameters.entries.map((e) => '${e.key}=${e.value}').join('&');
    recordedGetPaths.add(qs.isEmpty ? path : '$path?$qs');
    final since = queryParameters['since'];
    final isIncremental = since != null && since.isNotEmpty;
    final cursor = _nextIso();

    final selectedProducts = productsById.values.where((prod) {
      if (!isIncremental) return true;
      final updated = productUpdatedAt[prod['id']] ?? '';
      return updated.compareTo(since) > 0;
    }).toList();

    return {
      'syncMode': isIncremental ? 'INCREMENTAL' : 'FULL',
      'since': since,
      'cursor': cursor,
      'serverTimestamp': cursor,
      'workspace': {
        'id': workspaceId,
        'name': 'Apex Logistics (Cloud)',
        'code': 'APEX',
        'currency_code': 'MYR',
        'status': 'ACTIVE',
        'version': 1,
        'created_at': '2026-01-01T00:00:00.000Z',
        'updated_at': cursor,
      },
      'units': [
        {
          'id': 'uom_ea',
          'code': 'EA',
          'name': 'Each',
          'dimension': 'COUNT',
        },
      ],
      'warehouses': const [],
      'locations': const [],
      'categories': const [],
      'products': selectedProducts,
      'packaging': const [],
      'batches': const [],
      'balances': const [],
      'reservations': const [],
      'transactions': const [],
      'transfers': const [],
      'members': const [],
      'customRoles': const [],
      'notifications': const [],
      'auditLogs': const [],
    };
  }

  @override
  Future<EmbeddedSyncAck> sendMutation(RestMutationRequest request) async {
    if (transient503Remaining > 0) {
      transient503Remaining--;
      throw const TransientServerApiException(
        statusCode: 503,
        message: 'Temporary cloud maintenance',
        retryAfter: Duration(milliseconds: 50),
      );
    }

    // IETF Idempotency-Key deduplication
    final replay = idempotencyLedger[request.idempotencyKey];
    if (replay != null) {
      return replay;
    }

    final opType = request.body['operationType']?.toString().toUpperCase() ?? '';
    final payload = Map<String, Object?>.from(
      (request.body['payload'] as Map?) ?? const {},
    );
    final nowIso = _nextIso();

    if (opType == 'PRODUCT_CREATE' || opType == 'CREATE_PRODUCT') {
      final id = payload['id']?.toString() ?? 'prod_srv_$_clockCounter';
      productsById[id] = {
        'id': id,
        'workspace_id': request.workspaceId,
        'category_id': null,
        'sku': payload['sku']?.toString() ?? 'SKU-$_clockCounter',
        'name': payload['name']?.toString() ?? 'Cloud Synced Item',
        'primary_barcode': payload['primaryBarcode']?.toString(),
        'base_unit_id': 'uom_ea',
        'batch_tracking_enabled': 0,
        'allow_fractional': 0,
        'max_decimal_places': 0,
        'low_stock_threshold_scaled': 50000,
        'is_archived': 0,
        'version': 1,
        'updated_at': nowIso,
      };
      productVersions[id] = 1;
      productUpdatedAt[id] = nowIso;
    } else if (opType == 'PRODUCT_UPDATE') {
      final id = payload['productId']?.toString() ?? 'prod_cloud_1';
      final currentVer = productVersions[id] ?? 1;
      final expectedVer = request.expectedVersionOrEtag != null
          ? int.tryParse(request.expectedVersionOrEtag!)
          : null;
      if (expectedVer != null && expectedVer != currentVer) {
        throw ConflictApiException(
          message:
              'Expected version $currentVer but client sent $expectedVer.',
          code: 'VERSION_CONFLICT',
          serverVersionOrEtag: currentVer.toString(),
        );
      }
      final nextVer = currentVer + 1;
      productVersions[id] = nextVer;
      productUpdatedAt[id] = nowIso;
      final existing = productsById[id];
      if (existing != null) {
        existing['name'] = payload['name'] ?? existing['name'];
        existing['version'] = nextVer;
        existing['updated_at'] = nowIso;
      }
    } else if (opType == 'STOCK_IN' || opType == 'STOCK_OUT' || opType == 'STOCK_MOVEMENT') {
      stockMovementAppliedCount++;
    }

    final ack = EmbeddedSyncAck(
      operationId: 'srv_ack_$_clockCounter',
      idempotencyKey: request.idempotencyKey,
      acknowledgedAt: DateTime.parse(nowIso),
    );
    idempotencyLedger[request.idempotencyKey] = ack;
    return ack;
  }

  void simulateRemoteServerUpdate(String productId, String newName) {
    final nowIso = _nextIso();
    final nextVer = (productVersions[productId] ?? 1) + 1;
    productVersions[productId] = nextVer;
    productUpdatedAt[productId] = nowIso;
    productsById[productId]!['name'] = newName;
    productsById[productId]!['version'] = nextVer;
    productsById[productId]!['updated_at'] = nowIso;
  }
}

void main() {
  late Directory tempDir;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('smart_inv_cloud_sync_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Phase 7 — Offline & Cloud Multi-Device Sync over Drift SQLite', () {
    test(
      '1. Initial FULL sync + INCREMENTAL ?since= cursor persistence without clobbering untouched local records',
      () async {
        final dbFile = File(p.join(tempDir.path, 'sync_incremental.sqlite'));
        final dbService = DatabaseService(databaseFile: dbFile);
        addTearDown(() async => dbService.close());
        await dbService.initialize();

        final repo = DriftInventoryRepository(database: dbService.database);
        await repo.initializeFromDatabase();

        final cloud = _SimulatedCloudBackend();
        final connectivity = ConnectivityServiceImpl(initialOnline: true);
        addTearDown(connectivity.dispose);
        final engine = OfflineSyncEngine(
          repository: repo,
          apiService: cloud,
          connectivityService: connectivity,
          autoSyncOnReconnect: false,
        );
        addTearDown(engine.dispose);

        // Full pull
        final fullOk = await engine.pullWorkspaceFromServer(
          'ws_apex',
          incremental: false,
          deviceId: 'dev_a',
        );
        expect(fullOk, isTrue);
        final cp1 = await repo.getSyncCheckpoint('ws_apex');
        expect(cp1, isNotNull);
        expect(cp1!.lastCursor, isNotNull);
        expect(cp1.serverSequence, 1);

        final productsAfterFull = await repo.getProducts('ws_apex');
        expect(productsAfterFull.length, 1);
        expect(productsAfterFull.first.name, 'Cloud Baseline Vaccine');

        // Another user adds a second product on the cloud
        await cloud.sendMutation(
          const RestMutationRequest(
            workspaceId: 'ws_apex',
            path: '/sync/mutations',
            method: 'POST',
            idempotencyKey: 'remote_peer_create_1',
            payloadHash: 'hash_peer_1',
            body: {
              'operationType': 'PRODUCT_CREATE',
              'payload': {
                'id': 'prod_cloud_2',
                'sku': 'CLOUD-DELTA-02',
                'name': 'Incremental Delta Serum',
              },
            },
          ),
        );

        // Incremental pull passes ?since=<cursor> and merges ONLY the delta without erasing prod_cloud_1!
        final incOk = await engine.pullWorkspaceFromServer(
          'ws_apex',
          incremental: true,
          deviceId: 'dev_a',
        );
        expect(incOk, isTrue);
        expect(
          cloud.recordedGetPaths.last,
          contains('since='),
        );

        final productsAfterInc = await repo.getProducts('ws_apex');
        expect(productsAfterInc.length, 2);
        expect(
          productsAfterInc.any((p) => p.id == 'prod_cloud_1'),
          isTrue,
          reason: 'Incremental pull must NOT erase untouched existing records',
        );
        expect(
          productsAfterInc.any((p) => p.id == 'prod_cloud_2' && p.sku == 'CLOUD-DELTA-02'),
          isTrue,
        );

        final cp2 = await repo.getSyncCheckpoint('ws_apex');
        expect(cp2!.serverSequence, 2);
      },
    );

    test(
      '2. Offline mutation survives cold restart and auto-syncs on network reconnection',
      () async {
        final dbFile = File(p.join(tempDir.path, 'offline_reconnect.sqlite'));
        final cloud = _SimulatedCloudBackend();

        // Session 1: Offline — create product locally & enqueue sync operation
        final service1 = DatabaseService(databaseFile: dbFile);
        await service1.initialize();
        final repo1 = DriftInventoryRepository(database: service1.database);
        await repo1.initializeFromDatabase();

        final offlineProd = await repo1.createProduct(
          workspaceId: 'ws_apex',
          sku: 'OFFLINE-RECON-1',
          name: 'Queued Offline Pack',
          baseUomId: 'uom_ea',
          isBatchTracked: false,
          fractionalPolicy: const ProductFractionalPolicy(
            allowFractional: false,
            maxDecimalPlaces: 0,
          ),
          lowStockThresholdScaled: 10000,
        );
        // createProduct automatically enqueues a durable PRODUCT_CREATE sync item in Drift
        expect((await repo1.getSyncQueue()).length, 1);
        await service1.close();

        // Session 2: Cold restart offline, then reconnect -> auto-sync pushes to cloud
        final service2 = DatabaseService(databaseFile: dbFile);
        addTearDown(() async => service2.close());
        await service2.initialize();
        final repo2 = DriftInventoryRepository(database: service2.database);
        await repo2.initializeFromDatabase();

        final connectivity = ConnectivityServiceImpl(initialOnline: false);
        addTearDown(connectivity.dispose);
        final engine = OfflineSyncEngine(
          repository: repo2,
          apiService: cloud,
          connectivityService: connectivity,
          autoSyncOnReconnect: true,
        );
        addTearDown(engine.dispose);

        expect((await repo2.getSyncQueue()).length, 1);

        // Simulate network reconnect!
        connectivity.setOnline(true);
        await Future<void>.delayed(const Duration(milliseconds: 120));

        expect(cloud.productsById.containsKey(offlineProd.id), isTrue);
        final queueAfter = await repo2.getSyncQueue();
        expect(
          queueAfter.single.status,
          SyncOperationStatus.acknowledged,
        );
      },
    );

    test(
      '3. Retries after transient HTTP 503 failure and prevents duplicate execution via Idempotency-Key',
      () async {
        final dbService = DatabaseService(inMemory: true);
        addTearDown(() async => dbService.close());
        await dbService.initialize();
        final repo = DriftInventoryRepository(database: dbService.database);
        await repo.initializeFromDatabase();

        final cloud = _SimulatedCloudBackend()..transient503Remaining = 1;
        final connectivity = ConnectivityServiceImpl(initialOnline: true);
        addTearDown(connectivity.dispose);
        final engine = OfflineSyncEngine(
          repository: repo,
          apiService: cloud,
          connectivityService: connectivity,
          autoSyncOnReconnect: false,
        );
        addTearDown(engine.dispose);

        final queued = await repo.enqueueSyncOperation(
          workspaceId: 'ws_apex',
          aggregateType: 'stock',
          aggregateId: 'bal_1',
          payloadSummary: 'Stock in 10 EA',
          operationType: 'STOCK_IN',
          payload: {'qty': 10},
        );

        // Attempt 1 hits 503 -> stays PENDING with backoff
        final t1 = DateTime.utc(2026, 12, 16, 14, 0, 0);
        final batch1 = await engine.runSyncCycle(nowOverride: t1);
        expect(batch1.retriedCount, 1);
        expect(batch1.acknowledgedCount, 0);
        expect(cloud.stockMovementAppliedCount, 0);

        // Attempt 2 after backoff succeeds cleanly
        final t2 = t1.add(const Duration(seconds: 5));
        final batch2 = await engine.runSyncCycle(nowOverride: t2);
        expect(batch2.acknowledgedCount, 1);
        expect(cloud.stockMovementAppliedCount, 1);

        // Duplicate replay with identical Idempotency-Key produces ZERO duplicate stock mutations
        await cloud.sendMutation(
          RestMutationRequest(
            workspaceId: 'ws_apex',
            path: '/sync/mutations',
            method: 'POST',
            idempotencyKey: queued.idempotencyKey,
            payloadHash: queued.payloadHash,
            body: const {'operationType': 'STOCK_IN', 'payload': {'qty': 10}},
          ),
        );
        expect(cloud.stockMovementAppliedCount, 1);
      },
    );

    test(
      '4. Conflict detection (HTTP 409) persists conflict payload in Drift and supports both Keep Server & Rebase Retry without silent overwrite',
      () async {
        final dbFile = File(p.join(tempDir.path, 'conflict_resolution.sqlite'));
        final dbService = DatabaseService(databaseFile: dbFile);
        addTearDown(() async => dbService.close());
        await dbService.initialize();
        final repo = DriftInventoryRepository(database: dbService.database);
        await repo.initializeFromDatabase();

        final cloud = _SimulatedCloudBackend();
        final connectivity = ConnectivityServiceImpl(initialOnline: true);
        addTearDown(connectivity.dispose);
        final engine = OfflineSyncEngine(
          repository: repo,
          apiService: cloud,
          connectivityService: connectivity,
          autoSyncOnReconnect: false,
        );
        addTearDown(engine.dispose);

        await engine.pullWorkspaceFromServer('ws_apex', deviceId: 'dev_a');

        // Remote user updates prod_cloud_1 from v1 -> v2 on cloud
        cloud.simulateRemoteServerUpdate(
          'prod_cloud_1',
          'Server Authoritative Name v2',
        );

        // Local device submits stale update expecting v1 -> triggers HTTP 409
        final opA = await repo.enqueueSyncOperation(
          workspaceId: 'ws_apex',
          aggregateType: 'product',
          aggregateId: 'prod_cloud_1',
          payloadSummary: 'Stale local edit',
          operationType: 'PRODUCT_UPDATE',
          expectedVersionOrEtag: '1',
          payload: {
            'productId': 'prod_cloud_1',
            'name': 'Stale Local Name',
          },
        );

        final conflictSummary = await engine.runSyncCycle();
        expect(conflictSummary.conflictCount, 1);

        // Server was NOT silently overwritten!
        expect(
          cloud.productsById['prod_cloud_1']!['name'],
          'Server Authoritative Name v2',
        );

        // Drift persisted conflict_server_payload_json
        final driftRows = await repo.syncQueueDao.getAllQueueItems();
        final conflictRow =
            driftRows.firstWhere((r) => r.operationId == opA.operationId);
        expect(conflictRow.status, 'QUARANTINED');
        expect(conflictRow.conflictServerPayloadJson, isNotNull);
        expect(conflictRow.conflictServerPayloadJson, contains('VERSION_CONFLICT'));

        // Strategy A: Keep authoritative server state
        final resolvedKeepServer = await engine.resolveConflictUseServer(
          opA.operationId,
          deviceId: 'dev_a',
        );
        expect(resolvedKeepServer, isTrue);
        final localAfterKeep = await repo.getProducts('ws_apex');
        expect(
          localAfterKeep.firstWhere((p) => p.id == 'prod_cloud_1').name,
          'Server Authoritative Name v2',
        );

        // Strategy B: New conflict, then explicitly rebase to v2 & retry cleanly
        final opB = await repo.enqueueSyncOperation(
          workspaceId: 'ws_apex',
          aggregateType: 'product',
          aggregateId: 'prod_cloud_1',
          payloadSummary: 'Second stale edit',
          operationType: 'PRODUCT_UPDATE',
          expectedVersionOrEtag: '1',
          payload: {
            'productId': 'prod_cloud_1',
            'name': 'Rebased User Edit v3',
          },
        );
        final conflict2 = await engine.runSyncCycle();
        expect(conflict2.conflictCount, 1);

        final rebased = await engine.resolveConflictRetryWithLatestVersion(
          opB.operationId,
          latestVersionOrEtag: '2',
          mergedPayload: {
            'productId': 'prod_cloud_1',
            'name': 'Merged Approved Name v3',
          },
        );
        expect(rebased, isTrue);

        final retrySummary = await engine.runSyncCycle();
        expect(retrySummary.acknowledgedCount, 1);
        expect(
          cloud.productsById['prod_cloud_1']!['name'],
          'Merged Approved Name v3',
        );
        expect(cloud.productVersions['prod_cloud_1'], 3);
      },
    );

    test(
      '5. Multi-device sync: User A on Device 1 mutates -> syncs -> User B on Device 2 pulls into independent Drift SQLite DB',
      () async {
        final cloud = _SimulatedCloudBackend();
        final connA = ConnectivityServiceImpl(initialOnline: true);
        final connB = ConnectivityServiceImpl(initialOnline: true);
        addTearDown(connA.dispose);
        addTearDown(connB.dispose);

        // Device 1 (User A)
        final svcA = DatabaseService(
          databaseFile: File(p.join(tempDir.path, 'device_a.sqlite')),
        );
        addTearDown(() async => svcA.close());
        await svcA.initialize();
        final repoA = DriftInventoryRepository(database: svcA.database);
        await repoA.initializeFromDatabase();
        final engineA = OfflineSyncEngine(
          repository: repoA,
          apiService: cloud,
          connectivityService: connA,
          autoSyncOnReconnect: false,
        );
        addTearDown(engineA.dispose);

        // Device 2 (User B)
        final svcB = DatabaseService(
          databaseFile: File(p.join(tempDir.path, 'device_b.sqlite')),
        );
        addTearDown(() async => svcB.close());
        await svcB.initialize();
        final repoB = DriftInventoryRepository(database: svcB.database);
        await repoB.initializeFromDatabase();
        final engineB = OfflineSyncEngine(
          repository: repoB,
          apiService: cloud,
          connectivityService: connB,
          autoSyncOnReconnect: false,
        );
        addTearDown(engineB.dispose);

        // Both devices do initial full sync
        await engineA.pullWorkspaceFromServer('ws_apex', deviceId: 'device_a');
        await engineB.pullWorkspaceFromServer('ws_apex', deviceId: 'device_b');

        // User A creates a new item offline on Device 1, then syncs to cloud
        connA.setOnline(false);
        await repoA.enqueueSyncOperation(
          workspaceId: 'ws_apex',
          aggregateType: 'product',
          aggregateId: 'prod_multi_dev_99',
          payloadSummary: 'Create multi-device item',
          operationType: 'PRODUCT_CREATE',
          payload: {
            'id': 'prod_multi_dev_99',
            'sku': 'MDEV-99',
            'name': 'Synced From User A Device 1',
          },
        );
        connA.setOnline(true);
        final pushRes = await engineA.runSyncCycle();
        expect(pushRes.acknowledgedCount, 1);

        // User B on Device 2 performs incremental pull -> immediately receives User A's item in Drift DB #2!
        final pullRes = await engineB.pullWorkspaceFromServer(
          'ws_apex',
          incremental: true,
          deviceId: 'device_b',
        );
        expect(pullRes, isTrue);

        final deviceBProducts = await repoB.getProducts('ws_apex');
        expect(
          deviceBProducts.any(
            (p) =>
                p.id == 'prod_multi_dev_99' &&
                p.sku == 'MDEV-99' &&
                p.name == 'Synced From User A Device 1',
          ),
          isTrue,
        );
        // Verify Device B persisted it into its relational Drift SQLite table
        final daoProductsB =
            await repoB.catalogDao.getProductsForWorkspace('ws_apex');
        expect(daoProductsB.any((r) => r.sku == 'MDEV-99'), isTrue);
      },
    );

    test(
      '6. Mid-sync crash recovery resets stale PROCESSING op on startup and completes cleanly',
      () async {
        final dbFile = File(p.join(tempDir.path, 'crash_recovery.sqlite'));
        final cloud = _SimulatedCloudBackend();

        // Simulate app crash right after marking operation PROCESSING
        final svc1 = DatabaseService(databaseFile: dbFile);
        await svc1.initialize();
        final repo1 = DriftInventoryRepository(database: svc1.database);
        await repo1.initializeFromDatabase();

        final op = await repo1.enqueueSyncOperation(
          workspaceId: 'ws_apex',
          aggregateType: 'stock',
          aggregateId: 'bal_crash',
          payloadSummary: 'Mid-sync crash stock op',
          operationType: 'STOCK_IN',
          payload: {'qty': 3},
        );
        final staleStart = DateTime.utc(2026, 12, 16, 10, 0, 0);
        await repo1.updateSyncItem(
          op.copyWith(
            status: SyncOperationStatus.processing,
            processingStartedAt: staleStart,
          ),
        );
        await svc1.close();

        // Restart 5 minutes later -> recoverStaleOperationsOnStartup resets to PENDING -> syncs!
        final svc2 = DatabaseService(databaseFile: dbFile);
        addTearDown(() async => svc2.close());
        await svc2.initialize();
        final repo2 = DriftInventoryRepository(database: svc2.database);
        await repo2.initializeFromDatabase();
        final conn = ConnectivityServiceImpl(initialOnline: true);
        addTearDown(conn.dispose);
        final engine = OfflineSyncEngine(
          repository: repo2,
          apiService: cloud,
          connectivityService: conn,
          autoSyncOnReconnect: false,
        );
        addTearDown(engine.dispose);

        final recovered = await engine.recoverStaleOperationsOnStartup(
          now: staleStart.add(const Duration(minutes: 5)),
        );
        expect(recovered, 1);

        final synced = await engine.runSyncCycle();
        expect(synced.acknowledgedCount, 1);
        expect(cloud.stockMovementAppliedCount, 1);
      },
    );
  });
}
