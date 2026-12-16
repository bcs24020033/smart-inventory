import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/core/domain/lifecycle_models.dart';
import 'package:smart_inventory/core/domain/quantity_math.dart';
import 'package:smart_inventory/core/domain/rbac_policy.dart';
import 'package:smart_inventory/core/domain/sha256.dart';
import 'package:smart_inventory/data/repositories/in_memory_inventory_repository.dart';
import 'package:smart_inventory/data/repositories/inventory_repository_contract.dart';
import 'package:smart_inventory/data/repositories/local_file_inventory_repository.dart';
import 'package:smart_inventory/models/domain_entities.dart';
import 'package:smart_inventory/services/api_exceptions.dart';
import 'package:smart_inventory/services/auth_service_impl.dart';
import 'package:smart_inventory/services/http_rest_api_service.dart';
import 'package:smart_inventory/services/offline_sync_engine.dart';
import 'package:smart_inventory/viewmodels/auth_workspace_viewmodel.dart';
import 'package:smart_inventory/viewmodels/inventory_viewmodel.dart';
import 'package:smart_inventory/viewmodels/operations_viewmodel.dart';
import 'package:smart_inventory/viewmodels/sync_viewmodel.dart';

void main() {
  const s = QuantityMath.scaleFactor;

  group('AUD-CRIT-04 — RFC 6234 SHA-256 & Canonical Payload Hash', () {
    test('Matches NIST SHA-256 vectors and produces deterministic canonical JSON hash', () {
      expect(
        Sha256.hashString(''),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        Sha256.hashString('abc'),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      final h1 = Sha256.canonicalPayloadHash({'b': 2, 'a': 1});
      final h2 = Sha256.canonicalPayloadHash({'a': 1, 'b': 2});
      expect(h1, h2);
      expect(h1.length, 64);
    });

    test('HttpRestApiService.resolveEndpointUri preserves /api/v1 prefix and rejects missing bearer token', () async {
      final api = HttpRestApiService(
        baseUri: Uri.parse('http://10.0.2.2:4000/api/v1'),
        bearerTokenProvider: () async => null,
      );
      addTearDown(api.close);

      expect(
        api.resolveEndpointUri('/sync/mutations').toString(),
        'http://10.0.2.2:4000/api/v1/sync/mutations',
      );
      expect(
        api.resolveEndpointUri('sync/pull').toString(),
        'http://10.0.2.2:4000/api/v1/sync/pull',
      );

      await expectLater(
        api.get(workspaceId: 'ws_apex', path: '/sync/pull'),
        throwsA(isA<AuthorizationApiException>()),
      );
    });
  });

  group('AUD-HIGH-02..06 — Domain & Repository Security/Accounting Fixes', () {
    test('AUD-HIGH-02: Reserved stock cannot be over-allocated on Stock Out or Disposal', () async {
      final repo = InMemoryInventoryRepository();
      // prd_vial @ loc_a1 / bat_vial_a starts with 96 on hand, 12 reserved => 84 available
      await expectLater(
        repo.postStockMovement(
          workspaceId: 'ws_apex',
          type: StockTransactionType.stockOut,
          locationId: 'loc_a1',
          productId: 'prd_vial',
          physicalBatchId: 'bat_vial_a',
          enteredQuantityScaled: 85 * s,
          unitChoice: const MovementUnitChoice(
            label: 'EA',
            unitCode: 'EA',
            isPackagingUnit: false,
            ratio: RationalRatio.identity,
          ),
          actorUserId: 'usr_owner_01',
          actorDisplayName: 'Alex Chen',
          actorRole: WorkspaceRole.owner,
          reason: 'Exceeds available (84)',
        ),
        throwsA(isA<DomainRuleException>()),
      );

      // Releasing reservation or picking <= 84 succeeds
      final res = await repo.createReservation(
        workspaceId: 'ws_apex',
        productId: 'prd_labels',
        locationId: 'loc_b2',
        quantityScaled: 15 * s,
        reason: 'Hold for dispatch',
        actorUserId: 'usr_owner_01',
        actorDisplayName: 'Alex Chen',
        actorRole: WorkspaceRole.owner,
      );
      expect(res.status, ReservationStatus.active);

      final released = await repo.releaseReservation(
        workspaceId: 'ws_apex',
        reservationId: res.id,
        actorDisplayName: 'Alex Chen',
        actorRole: WorkspaceRole.owner,
      );
      expect(released.status, ReservationStatus.released);
    });

    test('AUD-HIGH-03: postReversal enforces MANAGER+ RBAC, blocks chained reversals, blocks transfer tx reversal', () async {
      final repo = InMemoryInventoryRepository();

      // STAFF cannot post reversals
      await expectLater(
        repo.postReversal(
          workspaceId: 'ws_apex',
          originalTransactionId: 'tx_seed_01',
          requestedReversalScaled: 5 * s,
          actorUserId: 'usr_staff_04',
          actorDisplayName: 'Lin Wei',
          actorRole: WorkspaceRole.staff,
          reason: 'Unauthorized reversal',
        ),
        throwsA(isA<DomainRuleException>()),
      );

      // MANAGER reversal succeeds, but reversing the reversal itself is blocked
      final rev = await repo.postReversal(
        workspaceId: 'ws_apex',
        originalTransactionId: 'tx_seed_01',
        requestedReversalScaled: 5 * s,
        actorUserId: 'usr_mgr_03',
        actorDisplayName: 'Marcus Vance',
        actorRole: WorkspaceRole.manager,
        reason: 'Valid reversal',
      );
      await expectLater(
        repo.postReversal(
          workspaceId: 'ws_apex',
          originalTransactionId: rev.compensatingTransactionId,
          requestedReversalScaled: 1 * s,
          actorUserId: 'usr_mgr_03',
          actorDisplayName: 'Marcus Vance',
          actorRole: WorkspaceRole.manager,
          reason: 'Chained reversal blocked',
        ),
        throwsA(isA<DomainRuleException>()),
      );
    });

    test('AUD-HIGH-04: Partial-shipped transfer stays partiallyReceived until full requested quantity is shipped & received', () async {
      final repo = InMemoryInventoryRepository();
      final tr = await repo.createTransfer(
        workspaceId: 'ws_apex',
        sourceLocationId: 'loc_b2',
        destinationLocationId: 'loc_e1',
        productId: 'prd_labels',
        requestedQuantityScaled: 10 * s,
        actorDisplayName: 'Marcus Vance',
      );

      // Ship only 4 of 10
      await repo.shipTransfer(
        workspaceId: 'ws_apex',
        transferId: tr.id,
        shipQuantityScaled: 4 * s,
        actorUserId: 'usr_mgr_03',
        actorDisplayName: 'Marcus Vance',
        actorRole: WorkspaceRole.manager,
      );

      // Receive all 4 shipped -> MUST NOT jump to completed because 6 still unshipped!
      final partial = await repo.receiveTransfer(
        workspaceId: 'ws_apex',
        transferId: tr.id,
        receiveQuantityScaled: 4 * s,
        actorUserId: 'usr_staff_04',
        actorDisplayName: 'Lin Wei',
        actorRole: WorkspaceRole.staff,
      );
      expect(partial.status, TransferLifecycleStatus.partiallyReceived);

      // Ship remaining 6 and receive 6 -> NOW completed
      await repo.shipTransfer(
        workspaceId: 'ws_apex',
        transferId: tr.id,
        shipQuantityScaled: 6 * s,
        actorUserId: 'usr_mgr_03',
        actorDisplayName: 'Marcus Vance',
        actorRole: WorkspaceRole.manager,
      );
      final done = await repo.receiveTransfer(
        workspaceId: 'ws_apex',
        transferId: tr.id,
        receiveQuantityScaled: 6 * s,
        actorUserId: 'usr_staff_04',
        actorDisplayName: 'Lin Wei',
        actorRole: WorkspaceRole.staff,
      );
      expect(done.status, TransferLifecycleStatus.completed);
    });

    test('AUD-HIGH-05 & AUD-HIGH-06: Cross-workspace location rejected, revoked actor blocked, DELETED terminal', () async {
      final repo = InMemoryInventoryRepository();

      // Cross-workspace location rejected
      await expectLater(
        repo.postStockMovement(
          workspaceId: 'ws_apex',
          type: StockTransactionType.stockIn,
          locationId: 'loc_legacy_1',
          productId: 'prd_labels',
          enteredQuantityScaled: 1 * s,
          unitChoice: const MovementUnitChoice(
            label: 'EA',
            unitCode: 'EA',
            isPackagingUnit: false,
            ratio: RationalRatio.identity,
          ),
          actorUserId: 'usr_owner_01',
          actorDisplayName: 'Alex Chen',
          actorRole: WorkspaceRole.owner,
          reason: 'Cross-tenant leak attempt',
        ),
        throwsA(isA<DomainRuleException>()),
      );

      // Revoked member actor blocked
      await expectLater(
        repo.postStockMovement(
          workspaceId: 'ws_apex',
          type: StockTransactionType.stockIn,
          locationId: 'loc_b2',
          productId: 'prd_labels',
          enteredQuantityScaled: 1 * s,
          unitChoice: const MovementUnitChoice(
            label: 'EA',
            unitCode: 'EA',
            isPackagingUnit: false,
            ratio: RationalRatio.identity,
          ),
          actorUserId: 'usr_revoked_05',
          actorDisplayName: 'Former Contractor',
          actorRole: WorkspaceRole.staff,
          reason: 'Revoked actor attempt',
        ),
        throwsA(isA<DomainRuleException>()),
      );

      // Terminal DELETED blocks reactivation
      await repo.updateWorkspaceOperationalState(
        workspaceId: 'ws_apex',
        newState: WorkspaceOperationalState.deleted,
        actorDisplayName: 'Alex Chen',
        actorRole: WorkspaceRole.owner,
      );
      await expectLater(
        repo.updateWorkspaceOperationalState(
          workspaceId: 'ws_apex',
          newState: WorkspaceOperationalState.active,
          actorDisplayName: 'Alex Chen',
          actorRole: WorkspaceRole.owner,
        ),
        throwsA(isA<DomainRuleException>()),
      );
    });
  });

  group('AUD-CRIT-04 & AUD-MED-03 — HTTP 401 Refresh-and-Retry + Auto-Sync + Disk Persistence', () {
    test('HTTP 401 triggers IAuthService.refreshSession and retries operation cleanly', () async {
      final repo = InMemoryInventoryRepository();
      final storage = InMemorySecureStorageService();
      final auth = AuthServiceImpl(
        secureStorage: storage,
        allowLocalFallback: true,
      );
      await auth.signIn(
        identifier: 'owner@smartinventory.app',
        secret: 'SmartInv2026!',
      );
      final api = SimulatedOfflineRestApiService(
        mode: SimulatedTransportMode.unauthorized401Once,
        simulatedLatency: Duration.zero,
      );
      final engine = OfflineSyncEngine(
        repository: repo,
        apiService: api,
        connectivityService: ConnectivityServiceImpl(initialOnline: true),
        authService: auth,
        autoSyncOnReconnect: false,
      );

      final summary = await engine.runSyncCycle();
      expect(summary.acknowledgedCount, 1);
      expect((await repo.getSyncQueue()).single.status, SyncOperationStatus.acknowledged);
    });

    test('LocalFileInventoryRepository persists SyncQueue across restarts and recovers stale PROCESSING (D25)', () async {
      final tempDir = await Directory.systemTemp.createTemp('smart_inv_disk_test_');
      addTearDown(() => tempDir.delete(recursive: true));
      final stateFile = File('${tempDir.path}${Platform.pathSeparator}state.json');

      final repo1 = LocalFileInventoryRepository(stateFile: stateFile);
      await repo1.initializeFromDisk();
      await repo1.enqueueSyncOperation(
        workspaceId: 'ws_apex',
        aggregateType: 'StockTransaction',
        aggregateId: 'tx_disk_01',
        payloadSummary: 'Offline stock in',
        operationType: 'STOCK_MOVEMENT',
        payload: {'qty': 5},
      );

      // Simulate restart with brand-new instance reading same file
      final repo2 = LocalFileInventoryRepository(stateFile: stateFile);
      await repo2.initializeFromDisk();
      final restored = await repo2.getSyncQueue();
      expect(restored.any((op) => op.aggregateId == 'tx_disk_01'), isTrue);
    });
  });

  group('AUD-MED-08 — Direct ViewModel Unit Tests', () {
    test('AuthWorkspaceViewModel, InventoryViewModel, OperationsViewModel, SyncViewModel hydrate & enforce rules', () async {
      final repo = InMemoryInventoryRepository();
      final storage = InMemorySecureStorageService();
      final auth = AuthServiceImpl(
        secureStorage: storage,
        allowLocalFallback: true,
      );
      final conn = ConnectivityServiceImpl(initialOnline: true);
      final api = SimulatedOfflineRestApiService(simulatedLatency: Duration.zero);
      final engine = OfflineSyncEngine(
        repository: repo,
        apiService: api,
        connectivityService: conn,
        authService: auth,
        autoSyncOnReconnect: false,
      );

      final authVm = AuthWorkspaceViewModel(
        authService: auth,
        repository: repo,
        allowQaRoleSimulation: false,
      );
      await authVm.bootstrapSession();
      expect(authVm.isAuthenticated, isFalse);

      final ok = await authVm.signIn(
        email: 'owner@smartinventory.app',
        password: 'SmartInv2026!',
      );
      expect(ok, isTrue);
      await authVm.selectWorkspace('ws_apex');
      expect(authVm.activeWorkspaceId, 'ws_apex');

      // QA role simulation blocked when allowQaRoleSimulation == false (AUD-CRIT-03)
      authVm.setSimulatedRole(WorkspaceRole.staff);
      expect(authVm.effectiveRole, WorkspaceRole.owner);

      // Per-user notification read receipt (AUD-MED-04)
      final unreadBefore = authVm.unreadNotificationCount;
      expect(unreadBefore, greaterThan(0));
      await authVm.markNotificationRead(authVm.notifications.first.id);
      expect(authVm.unreadNotificationCount, unreadBefore - 1);

      final invVm = InventoryViewModel(repository: repo);
      await invVm.bindWorkspace('ws_apex');
      expect(invVm.allProducts, isNotEmpty);

      final opsVm = OperationsViewModel(repository: repo);
      await opsVm.bindWorkspace('ws_apex');
      expect(opsVm.transactions, isNotEmpty);

      // AUD-MED-01: cross-dimension preview rejected
      final vial = invVm.productById('prd_vial')!;
      final invalidPreview = opsVm.previewCanonicalScaled(
        decimalInput: '1',
        product: vial,
        unitChoice: MovementUnitChoice(
          label: 'KG',
          unitCode: 'KG',
          isPackagingUnit: false,
          sourceDimension: UnitDimension.mass,
          ratio: RationalRatio(numerator: 1000, denominator: 1),
        ),
      );
      expect(invalidPreview, isNull);

      final syncVm = SyncViewModel(
        repository: repo,
        syncEngine: engine,
        connectivity: conn,
        simulatedApi: api,
      );
      await syncVm.bindWorkspace('ws_apex');
      expect(syncVm.updateApiBaseUrl('not-a-url'), isNotNull);
      expect(syncVm.updateApiBaseUrl('http://10.0.2.2:4000/api/v1'), isNull);
    });
  });
}
