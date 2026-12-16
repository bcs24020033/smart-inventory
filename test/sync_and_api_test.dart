import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/core/domain/lifecycle_models.dart';
import 'package:smart_inventory/core/domain/sync_queue_scheduler.dart';
import 'package:smart_inventory/data/repositories/in_memory_inventory_repository.dart';
import 'package:smart_inventory/services/api_exceptions.dart';
import 'package:smart_inventory/services/auth_service_impl.dart';
import 'package:smart_inventory/services/http_rest_api_service.dart';
import 'package:smart_inventory/services/offline_sync_engine.dart';
import 'package:smart_inventory/services/service_contracts.dart';

void main() {
  group('OfflineSyncEngine — D22, D23, D25, D26, D27', () {
    test('D26: Healthy sync embeds ACK and purges cleanly after acknowledgement', () async {
      final repo = InMemoryInventoryRepository();
      final connectivity = ConnectivityServiceImpl(initialOnline: true);
      final api = SimulatedOfflineRestApiService(
        mode: SimulatedTransportMode.healthyAck,
        simulatedLatency: Duration.zero,
      );
      final engine = OfflineSyncEngine(
        repository: repo,
        apiService: api,
        connectivityService: connectivity,
        autoSyncOnReconnect: false,
      );

      final summary = await engine.runSyncCycle();
      expect(summary.attemptedCount, 1);
      expect(summary.acknowledgedCount, 1);
      expect((await repo.getSyncQueue()).single.embeddedAck, isNotNull);

      final purged = await engine.purgeAcknowledged();
      expect(purged, 1);
      expect(await repo.getSyncQueue(), isEmpty);
    });

    test('D25: Startup recovery resets stale PROCESSING but preserves FAILED', () async {
      final repo = InMemoryInventoryRepository();
      final now = DateTime.utc(2026, 12, 12, 12, 0);
      await repo.replaceSyncQueue([
        SyncQueueItemSnapshot(
          operationId: 'op_stale',
          workspaceId: 'ws_apex',
          aggregateType: 'Product',
          aggregateId: 'prd_1',
          idempotencyKey: 'idem_1',
          payloadHash: 'h1',
          sequenceOrder: 1,
          createdAt: now.subtract(const Duration(minutes: 10)),
          status: SyncOperationStatus.processing,
          processingStartedAt: now.subtract(const Duration(minutes: 5)),
        ),
        SyncQueueItemSnapshot(
          operationId: 'op_failed',
          workspaceId: 'ws_apex',
          aggregateType: 'Product',
          aggregateId: 'prd_2',
          idempotencyKey: 'idem_2',
          payloadHash: 'h2',
          sequenceOrder: 2,
          createdAt: now.subtract(const Duration(minutes: 9)),
          status: SyncOperationStatus.failed,
        ),
      ]);

      final engine = OfflineSyncEngine(
        repository: repo,
        apiService: SimulatedOfflineRestApiService(
          simulatedLatency: Duration.zero,
        ),
        connectivityService: ConnectivityServiceImpl(),
        staleProcessingTimeout: const Duration(minutes: 2),
        autoSyncOnReconnect: false,
      );

      final recovered = await engine.recoverStaleOperationsOnStartup(now: now);
      expect(recovered, 1);
      final q = await repo.getSyncQueue();
      expect(
        q.firstWhere((i) => i.operationId == 'op_stale').status,
        SyncOperationStatus.pending,
      );
      expect(
        q.firstWhere((i) => i.operationId == 'op_failed').status,
        SyncOperationStatus.failed,
      );
    });

    test('D27: Classifies 409 quarantine, 423 pause, 410 stop, and 503 backoff', () async {
      final repo = InMemoryInventoryRepository();
      final connectivity = ConnectivityServiceImpl(initialOnline: true);
      final api = SimulatedOfflineRestApiService(
        mode: SimulatedTransportMode.conflict409,
        simulatedLatency: Duration.zero,
      );
      final engine = OfflineSyncEngine(
        repository: repo,
        apiService: api,
        connectivityService: connectivity,
        autoSyncOnReconnect: false,
      );

      // 409 -> QUARANTINED
      final s409 = await engine.runSyncCycle();
      expect(s409.conflictCount, 1);
      expect(
        (await repo.getSyncQueue()).single.status,
        SyncOperationStatus.quarantined,
      );

      // Manual retry + 503 -> PENDING with backoff diagnostic
      final opId = (await repo.getSyncQueue()).single.operationId;
      await engine.retryOperation(opId);
      api.mode = SimulatedTransportMode.transient503;
      final s503 = await engine.runSyncCycle();
      expect(s503.retriedCount, 1);
      expect(
        (await repo.getSyncQueue()).single.status,
        SyncOperationStatus.pending,
      );

      // Immediate cycle respects nextRetryAt backoff (0 attempted)
      final sBackoff = await engine.runSyncCycle();
      expect(sBackoff.attemptedCount, 0);

      // Manual retry resets backoff + 423 -> pauses workspace sync
      await engine.retryOperation(opId);
      api.mode = SimulatedTransportMode.workspaceLocked423;
      final s423 = await engine.runSyncCycle();
      expect(s423.pausedWorkspaces.contains('ws_apex'), isTrue);

      // Resume + 410 -> stops workspace sync & marks FAILED
      engine.clearWorkspacePause('ws_apex');
      api.mode = SimulatedTransportMode.workspacePurged410;
      final s410 = await engine.runSyncCycle();
      expect(s410.stoppedWorkspaces.contains('ws_apex'), isTrue);
      expect(
        (await repo.getSyncQueue()).single.status,
        SyncOperationStatus.failed,
      );
    });
  });

  group('HttpRestApiService — Real HTTP Loopback D24 & D27 Verification', () {
    test('Sends exact D24 headers without X-Fencing-Token, joins /api/v1 cleanly, and parses ACK + 409/423', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);

      final capturedHeaders = <String, String>{};
      String capturedPath = '';
      int nextStatusCode = 200;

      server.listen((HttpRequest req) async {
        capturedPath = req.uri.path;
        capturedHeaders.clear();
        req.headers.forEach((name, values) {
          capturedHeaders[name.toLowerCase()] = values.join(',');
        });
        await utf8.decoder.bind(req).join();

        req.response.statusCode = nextStatusCode;
        req.response.headers.contentType = ContentType.json;
        if (nextStatusCode == 200) {
          req.response.write(
            jsonEncode({
              'syncAck': {
                'operationId': 'op_http_1',
                'idempotencyKey': 'idem_http_1',
                'acknowledgedAt': '2026-12-12T10:00:00.000Z',
                'serverVersionOrEtag': 'etag_v42',
              },
            }),
          );
        } else {
          req.response.write(
            jsonEncode({
              'code': 'TEST_ERR',
              'message': 'Simulated HTTP $nextStatusCode',
            }),
          );
        }
        await req.response.close();
      });

      final client = HttpRestApiService(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}/api/v1'),
        bearerTokenProvider: () async => 'test_jwt_token',
      );
      addTearDown(client.close);

      const req = RestMutationRequest(
        workspaceId: 'ws_apex',
        path: '/sync/mutations',
        method: 'POST',
        idempotencyKey: 'idem_http_1',
        payloadHash: 'sha256_abc123',
        expectedVersionOrEtag: 'v1',
        body: {'operationId': 'op_http_1'},
      );

      final ack = await client.sendMutation(req);
      expect(capturedPath, '/api/v1/sync/mutations');
      expect(ack.operationId, 'op_http_1');
      expect(ack.serverVersionOrEtag, 'etag_v42');
      expect(capturedHeaders['authorization'], 'Bearer test_jwt_token');
      expect(capturedHeaders['x-workspace-id'], 'ws_apex');
      expect(capturedHeaders['idempotency-key'], 'idem_http_1');
      expect(capturedHeaders['x-payload-hash'], 'sha256_abc123');
      expect(capturedHeaders['if-match'], 'v1');
      expect(capturedHeaders.containsKey('x-fencing-token'), isFalse);

      nextStatusCode = 409;
      await expectLater(
        client.sendMutation(req),
        throwsA(isA<ConflictApiException>()),
      );

      nextStatusCode = 423;
      await expectLater(
        client.sendMutation(req),
        throwsA(isA<WorkspaceLockedApiException>()),
      );
    });
  });

  group('AuthServiceImpl — Session Persistence', () {
    test('Persists and restores AuthSession & activeWorkspaceId via ISecureStorageService', () async {
      final storage = InMemorySecureStorageService();
      final auth1 = AuthServiceImpl(
        secureStorage: storage,
        allowLocalFallback: true,
      );

      final session = await auth1.signIn(
        identifier: 'owner@smartinventory.app',
        secret: 'SmartInv2026!',
      );
      expect(session.activeWorkspaceId, isNull);

      await auth1.switchActiveWorkspace('ws_apex');

      // New AuthServiceImpl instance restores session from storage
      final auth2 = AuthServiceImpl(
        secureStorage: storage,
        allowLocalFallback: true,
      );
      final restored = await auth2.getCurrentSession();
      expect(restored, isNotNull);
      expect(restored!.activeWorkspaceId, 'ws_apex');

      await auth2.signOut();
      expect(await auth2.getCurrentSession(), isNull);
    });
  });
}
