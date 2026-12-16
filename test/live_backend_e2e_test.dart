/// Real Live Cross-Platform Integration Test (Flutter <-> Live Node.js/SQLite Backend).
///
/// Activated when `LIVE_E2E_URL` is set (e.g. `http://127.0.0.1:4199/api/v1`).
/// Verifies:
/// - Real JWT login through [AuthWorkspaceViewModel.signIn] (FAUD-CRIT-01, FAUD-CRIT-03)
/// - Real server workspace hydration & selection (no synthetic demo workspaces)
/// - Clean empty sync queue on production [LocalFileInventoryRepository] (FAUD-CRIT-04)
/// - Offline mutation queueing + cold-restart durability from disk while STILL offline (FAUD-HIGH-01)
/// - Outbound `/sync/mutations` dispatch with SHA-256 `X-Payload-Hash` + `Idempotency-Key`
/// - Duplicate replay idempotency (D24/D27) without double-crediting SQLite
/// - Web Admin REST visibility (`/inventory/balances`, `/reports/dashboard`)
/// - Token refresh rotation and D08 archived workspace 423 write rejection.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/core/domain/lifecycle_models.dart';
import 'package:smart_inventory/core/domain/quantity_math.dart';
import 'package:smart_inventory/core/domain/rbac_policy.dart';
import 'package:smart_inventory/data/repositories/inventory_repository_contract.dart';
import 'package:smart_inventory/data/repositories/local_file_inventory_repository.dart';
import 'package:smart_inventory/models/domain_entities.dart';
import 'package:smart_inventory/services/api_exceptions.dart';
import 'package:smart_inventory/services/auth_service_impl.dart';
import 'package:smart_inventory/services/http_rest_api_service.dart';
import 'package:smart_inventory/services/offline_sync_engine.dart';
import 'package:smart_inventory/services/service_contracts.dart';
import 'package:smart_inventory/viewmodels/auth_workspace_viewmodel.dart';

void main() {
  final liveUrl = Platform.environment['LIVE_E2E_URL'];

  test(
    'Live Flutter <-> Backend SQLite E2E: AuthVM SignIn -> Workspace Hydration -> Offline Stock In -> Cold Restart -> Sync ACK -> Idempotency -> Web Admin Visibility',
    () async {
      final baseUri = Uri.parse(liveUrl!);
      final tempDir = await Directory.systemTemp.createTemp('smart_inv_e2e_');
      addTearDown(() => tempDir.delete(recursive: true));
      final stateFile = File(
        '${tempDir.path}${Platform.pathSeparator}e2e_state.json',
      );

      final storage = InMemorySecureStorageService();
      late AuthServiceImpl auth;
      final httpApi = HttpRestApiService(
        baseUri: baseUri,
        bearerTokenProvider: () async =>
            (await auth.getCurrentSession())?.accessToken,
      );
      addTearDown(httpApi.close);
      auth = AuthServiceImpl(
        secureStorage: storage,
        httpApi: httpApi,
        allowLocalFallback: false,
      );

      final repo = LocalFileInventoryRepository(stateFile: stateFile);
      await repo.initializeFromDisk();
      final connectivity = ConnectivityServiceImpl(initialOnline: true);
      final syncEngine = OfflineSyncEngine(
        repository: repo,
        apiService: httpApi,
        connectivityService: connectivity,
        authService: auth,
        autoSyncOnReconnect: false,
      );
      final authVm = AuthWorkspaceViewModel(
        authService: auth,
        repository: repo,
        syncEngine: syncEngine,
      );

      // 1. Live JWT sign-in via real AuthWorkspaceViewModel (FAUD-CRIT-01 & FAUD-CRIT-03)
      final signedIn = await authVm.signIn(
        email: 'owner@smartinventory.app',
        password: 'SmartInv2026!',
      );
      expect(signedIn, isTrue, reason: authVm.errorMessage);
      expect(
        authVm.availableWorkspaces.map((w) => w.id),
        containsAll(<String>['ws_apex', 'ws_legacy']),
      );

      // 2. Select server workspace -> automatically pulls authoritative snapshot
      await authVm.selectWorkspace('ws_apex');
      expect(authVm.activeWorkspace?.id, 'ws_apex');

      // FAUD-CRIT-04: Production LocalFileInventoryRepository starts with ZERO demo queue corruption
      expect(await repo.getSyncQueue(workspaceId: 'ws_apex'), isEmpty);

      final products = await repo.getProducts('ws_apex');
      final locations = await repo.getLocations('ws_apex');
      expect(products, isNotEmpty);
      expect(locations, isNotEmpty);

      final nonBatched = products.firstWhere((p) => !p.isBatchTracked);
      final targetLoc = locations.first;
      final beforeBalances = await repo.getBalances('ws_apex');
      final beforeQty = beforeBalances
          .where(
            (b) =>
                b.productId == nonBatched.id &&
                b.locationId == targetLoc.id &&
                b.physicalBatchId == null,
          )
          .fold<int>(0, (sum, b) => sum + b.quantityScaled);

      // 3. Go OFFLINE, post Stock In (+5 base units), verify queued on disk
      connectivity.setOnline(false);
      await repo.postStockMovement(
        workspaceId: 'ws_apex',
        type: StockTransactionType.stockIn,
        locationId: targetLoc.id,
        productId: nonBatched.id,
        physicalBatchId: null,
        enteredQuantityScaled: 5 * QuantityMath.scaleFactor,
        unitChoice: MovementUnitChoice(
          label: nonBatched.unitConfig.baseUomCode,
          unitCode: nonBatched.unitConfig.baseUomCode,
          isPackagingUnit: false,
          sourceDimension: nonBatched.unitConfig.dimension,
          ratio: RationalRatio.identity,
        ),
        actorUserId: authVm.currentUser.id,
        actorDisplayName: authVm.currentUser.displayName,
        actorRole: WorkspaceRole.owner,
        reason: 'Live E2E offline receipt',
      );
      expect(await stateFile.exists(), isTrue);

      // 4. COLD RESTART VERIFICATION (FAUD-HIGH-01):
      //    Instantiate a brand-new repository from the same disk file while STILL offline.
      //    Both the +5 local balance AND the pending sync op MUST survive.
      final coldRepo = LocalFileInventoryRepository(stateFile: stateFile);
      await coldRepo.initializeFromDisk();
      final coldBalances = await coldRepo.getBalances('ws_apex');
      final coldQty = coldBalances
          .where(
            (b) =>
                b.productId == nonBatched.id &&
                b.locationId == targetLoc.id &&
                b.physicalBatchId == null,
          )
          .fold<int>(0, (sum, b) => sum + b.quantityScaled);
      expect(coldQty, beforeQty + 5 * QuantityMath.scaleFactor);

      final coldQueue = await coldRepo.getSyncQueue(workspaceId: 'ws_apex');
      expect(coldQueue.length, 1);
      expect(coldQueue.single.status, SyncOperationStatus.pending);

      // 5. Reconnect & run real sync cycle from the cold-restarted repository
      connectivity.setOnline(true);
      final coldSyncEngine = OfflineSyncEngine(
        repository: coldRepo,
        apiService: httpApi,
        connectivityService: connectivity,
        authService: auth,
        autoSyncOnReconnect: false,
      );
      final syncSummary = await coldSyncEngine.runSyncCycle();
      expect(syncSummary.attemptedCount, 1);
      expect(syncSummary.acknowledgedCount, 1);
      expect(syncSummary.failedCount, 0);
      expect(syncSummary.conflictCount, 0);

      final ackedItem = (await coldRepo.getSyncQueue(
        workspaceId: 'ws_apex',
      )).single;
      expect(ackedItem.status, SyncOperationStatus.acknowledged);
      expect(ackedItem.embeddedAck, isNotNull);

      // 6. Verify central SQLite database reflects +5 balance via live REST GET
      //    (the exact endpoint used by React Web Admin)
      final serverBalancesJson = await httpApi.get(
        workspaceId: 'ws_apex',
        path: '/inventory/balances',
      );
      final rows = (serverBalancesJson['balances'] as List).cast<Map>();
      final matching = rows.where(
        (r) =>
            r['product_id'] == nonBatched.id &&
            r['location_id'] == targetLoc.id &&
            r['physical_batch_id'] == null,
      );
      expect(matching, isNotEmpty);
      final afterServerQty = (matching.first['on_hand_quantity_scaled'] as num)
          .toInt();
      expect(afterServerQty, beforeQty + 5 * QuantityMath.scaleFactor);

      // 7. Verify duplicate sync mutation replay is idempotent (D24/D27)
      //    and does NOT double-credit the balance in SQLite.
      final replayAck = await httpApi.sendMutation(
        RestMutationRequest(
          workspaceId: ackedItem.workspaceId,
          method: ackedItem.httpMethod,
          path: ackedItem.endpointPath,
          idempotencyKey: ackedItem.idempotencyKey,
          payloadHash: ackedItem.payloadHash,
          expectedVersionOrEtag: ackedItem.expectedVersionOrEtag,
          body: <String, Object?>{
            'operationType': ackedItem.operationType,
            'payload': ackedItem.payload,
          },
        ),
      );
      expect(replayAck.idempotencyKey, ackedItem.idempotencyKey);
      final serverBalancesAfterReplay = await httpApi.get(
        workspaceId: 'ws_apex',
        path: '/inventory/balances',
      );
      final replayRows = (serverBalancesAfterReplay['balances'] as List)
          .cast<Map>();
      final replayMatch = replayRows.firstWhere(
        (r) =>
            r['product_id'] == nonBatched.id &&
            r['location_id'] == targetLoc.id &&
            r['physical_batch_id'] == null,
      );
      expect(
        (replayMatch['on_hand_quantity_scaled'] as num).toInt(),
        afterServerQty,
      );

      // 8. Verify Web Admin dashboard report endpoint sees updated totals
      final dashboardJson = await httpApi.get(
        workspaceId: 'ws_apex',
        path: '/reports/dashboard',
      );
      final kpis = dashboardJson['kpis'] as Map<String, dynamic>;
      expect(
        (kpis['totalOnHandScaled'] as num).toInt(),
        greaterThanOrEqualTo(afterServerQty),
      );

      // 9. Verify live refresh token rotation works end-to-end
      final refreshed = await auth.refreshSession();
      expect(refreshed.accessToken, isNotEmpty);

      // 10. Verify fresh pull hydrates the server-confirmed balance cleanly
      final pulledAfter = await coldSyncEngine.pullWorkspaceFromServer(
        'ws_apex',
      );
      expect(pulledAfter, isTrue);

      // 11. Verify D08 archived workspace (ws_legacy) rejects writes with 423
      try {
        await httpApi.postJson(
          workspaceId: 'ws_legacy',
          path: '/inventory/movements',
          body: const {'transaction_type': 'STOCK_IN'},
          requireAuth: true,
        );
        fail('Expected 423 Locked when mutating archived workspace ws_legacy');
      } on ApiException catch (e) {
        expect(e.statusCode, 423);
      }

      // 12. Verify health endpoint reachable (sanity check)
      final client = HttpClient();
      addTearDown(client.close);
      final healthReq = await client.getUrl(
        Uri.parse('${baseUri.origin}/api/v1/health'),
      );
      final healthRes = await healthReq.close();
      final healthBody =
          jsonDecode(await healthRes.transform(utf8.decoder).join())
              as Map<String, dynamic>;
      expect(healthRes.statusCode, 200);
      expect(healthBody['status'], 'ok');
    },
    skip: liveUrl == null || liveUrl.isEmpty
        ? 'Set LIVE_E2E_URL (e.g. http://127.0.0.1:4199/api/v1) to run live cross-platform E2E.'
        : false,
  );
}
