import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:smart_inventory/core/domain/lifecycle_models.dart';
import 'package:smart_inventory/core/domain/sync_queue_scheduler.dart';
import 'package:smart_inventory/data/repositories/in_memory_inventory_repository.dart';
import 'package:smart_inventory/data/repositories/local_file_inventory_repository.dart';
import 'package:smart_inventory/services/api_exceptions.dart';
import 'package:smart_inventory/services/offline_sync_engine.dart';
import 'package:smart_inventory/services/service_contracts.dart';
import 'package:smart_inventory/viewmodels/sync_viewmodel.dart';

class _ControllableApiService implements IRestApiService {
  int mutationCalls = 0;
  final List<String> receivedIdempotencyKeys = [];
  Duration delay;
  Future<EmbeddedSyncAck> Function(RestMutationRequest request)? handler;

  _ControllableApiService({this.delay = Duration.zero, this.handler});

  @override
  Future<Map<String, Object?>> get({
    required String workspaceId,
    required String path,
    Map<String, String>? queryParameters,
  }) async => <String, Object?>{};

  @override
  Future<EmbeddedSyncAck> sendMutation(RestMutationRequest request) async {
    mutationCalls++;
    receivedIdempotencyKeys.add(request.idempotencyKey);
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (handler != null) {
      return handler!(request);
    }
    return EmbeddedSyncAck(
      operationId: request.idempotencyKey,
      idempotencyKey: request.idempotencyKey,
      acknowledgedAt: DateTime.now().toUtc(),
    );
  }
}

SyncQueueItemSnapshot _makeQueueItem({
  required String opId,
  String workspaceId = 'ws_apex',
  String aggregateId = 'prod_001',
  int sequence = 1,
}) {
  return SyncQueueItemSnapshot(
    operationId: opId,
    workspaceId: workspaceId,
    aggregateType: 'product',
    aggregateId: aggregateId,
    sequenceOrder: sequence,
    operationType: 'STOCK_IN',
    endpointPath: '/sync/mutations',
    httpMethod: 'POST',
    idempotencyKey: 'idem_$opId',
    payloadHash: 'hash_$opId',
    payload: <String, Object?>{'productId': aggregateId, 'qty': 5},
    status: SyncOperationStatus.pending,
    createdAt: DateTime.utc(2026, 12, 16, 10, 0, 0),
  );
}

void main() {
  group('DEF-02: Offline Connectivity Monitoring & Persisted Diagnostics', () {
    test('Offline to online transition auto-triggers sync and updates SyncViewModel', () async {
      final nativeStream = StreamController<bool>.broadcast();
      addTearDown(nativeStream.close);

      final connectivity = ConnectivityServiceImpl(
        initialOnline: false,
        externalConnectivityStream: nativeStream.stream,
      );
      addTearDown(connectivity.dispose);

      final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
      await repo.replaceSyncQueue([_makeQueueItem(opId: 'op_offline_to_online')]);

      final api = _ControllableApiService();
      final engine = OfflineSyncEngine(
        repository: repo,
        apiService: api,
        connectivityService: connectivity,
        autoSyncOnReconnect: true,
      );
      addTearDown(engine.dispose);

      final vm = SyncViewModel(
        repository: repo,
        syncEngine: engine,
        connectivity: connectivity,
      );
      addTearDown(vm.dispose);

      expect(vm.isOnline, isFalse);
      expect(api.mutationCalls, 0);

      // Simulate Android NetworkCallback reporting network available
      nativeStream.add(true);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(vm.isOnline, isTrue);
      expect(api.mutationCalls, 1);
      final queue = await repo.getSyncQueue();
      expect(queue.single.status, SyncOperationStatus.acknowledged);
    });

    test('Online to offline transition deduplicates signals and prevents dispatch while offline', () async {
      final nativeStream = StreamController<bool>.broadcast();
      addTearDown(nativeStream.close);

      final connectivity = ConnectivityServiceImpl(
        initialOnline: true,
        externalConnectivityStream: nativeStream.stream,
      );
      addTearDown(connectivity.dispose);

      final emitted = <bool>[];
      final sub = connectivity.connectivityChanges.listen(emitted.add);
      addTearDown(sub.cancel);

      final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
      await repo.replaceSyncQueue([_makeQueueItem(opId: 'op_stay_pending')]);
      final api = _ControllableApiService();
      final engine = OfflineSyncEngine(
        repository: repo,
        apiService: api,
        connectivityService: connectivity,
        autoSyncOnReconnect: true,
      );
      addTearDown(engine.dispose);

      // Emit duplicate true (ignored), then false twice (only 1 transition emitted)
      nativeStream.add(true);
      nativeStream.add(false);
      nativeStream.add(false);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(emitted, [false]);
      expect(await connectivity.isOnline(), isFalse);

      final summary = await engine.runSyncCycle();
      expect(summary.attemptedCount, 0);
      expect(api.mutationCalls, 0);
      expect(
        (await repo.getSyncQueue()).single.status,
        SyncOperationStatus.pending,
      );
    });

    test('Application restart preserves pending sync items and persisted retry/backoff diagnostics', () async {
      final tempDir = await Directory.systemTemp.createTemp('def02_restart_');
      addTearDown(() => tempDir.delete(recursive: true));
      final stateFile = File('${tempDir.path}/local_state.json');

      final t0 = DateTime.utc(2026, 12, 16, 11, 0, 0);

      // Process 1: enqueue item and hit HTTP 503 with Retry-After: 30s
      final repo1 = LocalFileInventoryRepository(stateFile: stateFile);
      await repo1.initializeFromDisk();
      await repo1.replaceSyncQueue([_makeQueueItem(opId: 'op_restart_503')]);

      final connectivity1 = ConnectivityServiceImpl(initialOnline: true);
      final api1 = _ControllableApiService(
        handler: (_) async => throw const TransientServerApiException(
          statusCode: 503,
          message: 'Upstream maintenance',
          retryAfter: Duration(seconds: 30),
        ),
      );
      final engine1 = OfflineSyncEngine(
        repository: repo1,
        apiService: api1,
        connectivityService: connectivity1,
        autoSyncOnReconnect: false,
      );

      final firstRun = await engine1.runSyncCycle(nowOverride: t0);
      expect(firstRun.retriedCount, 1);
      expect(firstRun.acknowledgedCount, 0);
      engine1.dispose();
      connectivity1.dispose();

      // Process 2: cold restart from disk with brand-new repository & sync engine
      final repo2 = LocalFileInventoryRepository(stateFile: stateFile);
      await repo2.initializeFromDisk();

      final connectivity2 = ConnectivityServiceImpl(initialOnline: true);
      final api2 = _ControllableApiService();
      final engine2 = OfflineSyncEngine(
        repository: repo2,
        apiService: api2,
        connectivityService: connectivity2,
        autoSyncOnReconnect: false,
      );
      addTearDown(() {
        engine2.dispose();
        connectivity2.dispose();
      });

      await engine2.hydrateDiagnosticsFromRepository();
      final restoredDiag = engine2.diagnosticFor('op_restart_503');
      expect(restoredDiag.attemptCount, 1);
      expect(restoredDiag.lastStatusCode, 503);
      expect(restoredDiag.lastErrorMessage, 'Upstream maintenance');
      expect(restoredDiag.nextRetryAt, t0.add(const Duration(seconds: 30)));

      // Before backoff expires (t0 + 10s), engine must respect persisted nextRetryAt
      final earlyRun = await engine2.runSyncCycle(
        nowOverride: t0.add(const Duration(seconds: 10)),
      );
      expect(earlyRun.attemptedCount, 0);
      expect(api2.mutationCalls, 0);

      // After backoff expires (t0 + 31s), engine dispatches, acknowledges, and clears diagnostics
      final readyRun = await engine2.runSyncCycle(
        nowOverride: t0.add(const Duration(seconds: 31)),
      );
      expect(readyRun.acknowledgedCount, 1);
      expect(api2.mutationCalls, 1);

      final persistedAfterAck = (await repo2.getSyncQueue()).single;
      expect(persistedAfterAck.status, SyncOperationStatus.acknowledged);
      expect(persistedAfterAck.attemptCount, 0);
      expect(persistedAfterAck.nextRetryAt, isNull);
      expect(persistedAfterAck.lastErrorMessage, isNull);
    });

    test('Retry after network recovery clears pure transport backoff on reconnect', () async {
      final nativeStream = StreamController<bool>.broadcast();
      addTearDown(nativeStream.close);

      final connectivity = ConnectivityServiceImpl(
        initialOnline: true,
        externalConnectivityStream: nativeStream.stream,
      );
      addTearDown(connectivity.dispose);

      final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
      await repo.replaceSyncQueue([_makeQueueItem(opId: 'op_net_recover')]);

      var failNetwork = true;
      final api = _ControllableApiService(
        handler: (req) async {
          if (failNetwork) {
            throw const NetworkApiException(message: 'Socket closed');
          }
          return EmbeddedSyncAck(
            operationId: req.idempotencyKey,
            idempotencyKey: req.idempotencyKey,
            acknowledgedAt: DateTime.now().toUtc(),
          );
        },
      );

      final engine = OfflineSyncEngine(
        repository: repo,
        apiService: api,
        connectivityService: connectivity,
        autoSyncOnReconnect: true,
      );
      addTearDown(engine.dispose);

      // Initial attempt fails with transport error -> backoff window set
      final failSummary = await engine.runSyncCycle();
      expect(failSummary.retriedCount, 1);
      expect(engine.diagnosticFor('op_net_recover').attemptCount, 1);
      expect(engine.diagnosticFor('op_net_recover').lastStatusCode, isNull);
      expect(engine.diagnosticFor('op_net_recover').nextRetryAt, isNotNull);

      // Network drops, then recovers
      failNetwork = false;
      nativeStream.add(false);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      nativeStream.add(true);
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(api.mutationCalls, 2);
      expect(
        (await repo.getSyncQueue()).single.status,
        SyncOperationStatus.acknowledged,
      );
    });

    test('Duplicate synchronization prevention under rapid reconnect signals and concurrent cycles', () async {
      final nativeStream = StreamController<bool>.broadcast();
      addTearDown(nativeStream.close);

      final connectivity = ConnectivityServiceImpl(
        initialOnline: false,
        externalConnectivityStream: nativeStream.stream,
      );
      addTearDown(connectivity.dispose);

      final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
      await repo.replaceSyncQueue([_makeQueueItem(opId: 'op_single_dispatch')]);

      final api = _ControllableApiService(
        delay: const Duration(milliseconds: 40),
      );
      final engine = OfflineSyncEngine(
        repository: repo,
        apiService: api,
        connectivityService: connectivity,
        autoSyncOnReconnect: true,
      );
      addTearDown(engine.dispose);

      // Trigger reconnect plus duplicate true events and simultaneous manual sync calls
      nativeStream.add(true);
      nativeStream.add(true);
      nativeStream.add(true);
      await Future.wait([
        engine.runSyncCycle(),
        engine.runSyncCycle(),
      ]);
      await Future<void>.delayed(const Duration(milliseconds: 80));

      // The single pending operation must be sent exactly ONCE
      expect(api.mutationCalls, 1);
      expect(api.receivedIdempotencyKeys, ['idem_op_single_dispatch']);
      expect(
        (await repo.getSyncQueue()).single.status,
        SyncOperationStatus.acknowledged,
      );
    });

    test('Failed synchronization recovery persists failure diagnostic and succeeds after manual retry', () async {
      final tempDir = await Directory.systemTemp.createTemp('def02_failed_');
      addTearDown(() => tempDir.delete(recursive: true));
      final stateFile = File('${tempDir.path}/local_state.json');

      final repo1 = LocalFileInventoryRepository(stateFile: stateFile);
      await repo1.initializeFromDisk();
      await repo1.replaceSyncQueue([_makeQueueItem(opId: 'op_fail_recover')]);

      final connectivity1 = ConnectivityServiceImpl(initialOnline: true);
      final failingApi = _ControllableApiService(
        handler: (_) async => throw const ValidationApiException(
          message: 'Temporary SKU validation block',
        ),
      );

      final engine1 = OfflineSyncEngine(
        repository: repo1,
        apiService: failingApi,
        connectivityService: connectivity1,
        autoSyncOnReconnect: false,
      );

      final failSummary = await engine1.runSyncCycle();
      expect(failSummary.failedCount, 1);
      engine1.dispose();
      connectivity1.dispose();

      // Cold restart and verify FAILED status + diagnostics survived
      final repo2 = LocalFileInventoryRepository(stateFile: stateFile);
      await repo2.initializeFromDisk();
      final connectivity2 = ConnectivityServiceImpl(initialOnline: true);
      final healthyApi = _ControllableApiService();
      final engine2 = OfflineSyncEngine(
        repository: repo2,
        apiService: healthyApi,
        connectivityService: connectivity2,
        autoSyncOnReconnect: false,
      );
      addTearDown(() {
        engine2.dispose();
        connectivity2.dispose();
      });

      await engine2.hydrateDiagnosticsFromRepository();
      expect(
        (await repo2.getSyncQueue()).single.status,
        SyncOperationStatus.failed,
      );
      expect(engine2.diagnosticFor('op_fail_recover').lastStatusCode, 422);
      expect(
        engine2.diagnosticFor('op_fail_recover').lastErrorMessage,
        'Temporary SKU validation block',
      );

      // User explicitly retries failed operation -> recovers and acknowledges
      await engine2.retryOperation('op_fail_recover');
      final recovered = await engine2.runSyncCycle();
      expect(recovered.acknowledgedCount, 1);
      expect(healthyApi.mutationCalls, 1);
      expect(
        (await repo2.getSyncQueue()).single.status,
        SyncOperationStatus.acknowledged,
      );
    });
  });
}
