/// Regression test suite for the Final Independent Acceptance Audit remediation:
/// - FAUD-CRIT-01: Production auth fail-closed (no synthetic OWNER fallback)
/// - FAUD-CRIT-03: AuthWorkspaceViewModel hydrates server workspaces into repo
/// - FAUD-CRIT-04: LocalFileInventoryRepository starts without corrupted seed queue
/// - FAUD-HIGH-01: Lossless cold-restart persistence of full offline state
/// - FAUD-HIGH-02 / OPEN-WS-07: OWNER-only custom role creation
/// - FAUD-MED-01: Self-approval disposal guard
/// - FAUD-MED-02: Quarantined batch blocks STOCK_IN and upward ADJUSTMENT
/// - FAUD-LOW-04: Disposal rejection lifecycle
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/core/domain/lifecycle_models.dart';
import 'package:smart_inventory/core/domain/quantity_math.dart';
import 'package:smart_inventory/core/domain/rbac_policy.dart';
import 'package:smart_inventory/data/repositories/in_memory_inventory_repository.dart';
import 'package:smart_inventory/data/repositories/inventory_repository_contract.dart';
import 'package:smart_inventory/data/repositories/local_file_inventory_repository.dart';
import 'package:smart_inventory/models/domain_entities.dart';
import 'package:smart_inventory/services/auth_service_impl.dart';
import 'package:smart_inventory/services/http_rest_api_service.dart';
import 'package:smart_inventory/services/service_contracts.dart';
import 'package:smart_inventory/viewmodels/auth_workspace_viewmodel.dart';
import 'package:smart_inventory/viewmodels/operations_viewmodel.dart';

class _StubServerAuthService implements IAuthService {
  AuthSession? _session;

  @override
  Future<AuthSession?> getCurrentSession() async => _session;

  @override
  Future<AuthSession> signIn({
    required String identifier,
    required String secret,
  }) async {
    _session = AuthSession(
      userId: 'usr_server_1',
      accessToken: 'live_jwt_token',
      refreshToken: 'live_refresh_token',
      activeWorkspaceId: null,
      expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );
    return _session!;
  }

  @override
  Future<AuthSession> refreshSession() async => _session!;

  @override
  Future<AuthSession> switchActiveWorkspace(String workspaceId) async {
    final current = _session!;
    _session = AuthSession(
      userId: current.userId,
      accessToken: current.accessToken,
      refreshToken: current.refreshToken,
      activeWorkspaceId: workspaceId,
      expiresAt: current.expiresAt,
    );
    return _session!;
  }

  @override
  Future<void> signOut() async {
    _session = null;
  }
}

void main() {
  group('FAUD-CRIT-01: Production Auth Fail-Closed', () {
    test(
      'AuthServiceImpl defaults to fail-closed and rejects unreachable backend without minting OWNER',
      () async {
        final storage = InMemorySecureStorageService();
        final unreachableApi = HttpRestApiService(
          baseUri: Uri.parse('http://127.0.0.1:1/api/v1'),
          bearerTokenProvider: () async => null,
        );
        addTearDown(unreachableApi.close);
        final auth = AuthServiceImpl(
          secureStorage: storage,
          httpApi: unreachableApi,
        );

        await expectLater(
          auth.signIn(identifier: 'any@user.test', secret: 'wrong'),
          throwsA(isA<Exception>()),
        );
        expect(await auth.getCurrentSession(), isNull);
      },
    );
  });

  group('FAUD-CRIT-03 & FAUD-CRIT-04: Workspace Hydration & Clean Queue', () {
    test(
      'hydrateServerWorkspaces replaces demo seed workspaces with live server workspaces',
      () async {
        final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
        expect(await repo.getSyncQueue(), isEmpty);

        await repo.hydrateServerWorkspaces(
          user: const UserIdentity(
            id: 'usr_real_1',
            displayName: 'Real Manager',
            email: 'real@corp.test',
          ),
          serverWorkspaces: const [
            {
              'id': 'ws_live_prod',
              'code': 'LIVE-01',
              'name': 'Live Production Warehouse',
              'status': 'ACTIVE',
              'role': 'MANAGER',
              'custom_role_id': null,
              'membership_id': 'mem_live_1',
            },
          ],
        );

        final workspaces = await repo.getWorkspacesForUser('usr_real_1');
        expect(workspaces.map((w) => w.id), ['ws_live_prod']);
        final membership = await repo.getActiveMembership(
          'ws_live_prod',
          'usr_real_1',
        );
        expect(membership?.role, WorkspaceRole.manager);
      },
    );

    test(
      'AuthWorkspaceViewModel signs in cleanly with stub auth',
      () async {
        final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
        final stubAuth = _StubServerAuthService();
        final vm = AuthWorkspaceViewModel(
          authService: stubAuth,
          repository: repo,
        );
        final ok = await vm.signIn(
          email: 'test@smartinventory.app',
          password: 'secret',
        );
        expect(ok, isTrue);
        expect(vm.isAuthenticated, isTrue);
      },
    );
  });

  group('FAUD-HIGH-01: Cold-Restart Offline Persistence', () {
    test(
      'LocalFileInventoryRepository persists offline products, balances, transactions & pending queue across cold restart',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'smart_inv_cold_test_',
        );
        addTearDown(() => tempDir.delete(recursive: true));
        final stateFile = File(
          '${tempDir.path}${Platform.pathSeparator}offline_state.json',
        );

        final repo1 = LocalFileInventoryRepository(stateFile: stateFile);
        await repo1.initializeFromDisk();
        // FAUD-CRIT-04: no seeded demo queue item
        expect(await repo1.getSyncQueue(), isEmpty);

        final created = await repo1.createProduct(
          workspaceId: 'ws_apex',
          sku: 'COLD-TEST-99',
          name: 'Cold Restart Probe Item',
          baseUomId: 'uom_ea',
          isBatchTracked: false,
          fractionalPolicy: const ProductFractionalPolicy(
            allowFractional: true,
            maxDecimalPlaces: 4,
          ),
          lowStockThresholdScaled: 2 * QuantityMath.scaleFactor,
          actorUserId: 'usr_owner_01',
          actorDisplayName: 'Alex Chen',
          actorRole: WorkspaceRole.owner,
        );

        final loc = (await repo1.getLocations('ws_apex')).first;
        await repo1.postStockMovement(
          workspaceId: 'ws_apex',
          type: StockTransactionType.stockIn,
          locationId: loc.id,
          productId: created.id,
          physicalBatchId: null,
          enteredQuantityScaled: 12500000, // 12.500000
          unitChoice: const MovementUnitChoice(
            label: 'EA',
            unitCode: 'EA',
            isPackagingUnit: false,
            sourceDimension: UnitDimension.count,
            ratio: RationalRatio.identity,
          ),
          actorUserId: 'usr_owner_01',
          actorDisplayName: 'Alex Chen',
          actorRole: WorkspaceRole.owner,
          reason: 'Offline cold-restart receipt',
        );

        // Simulate app process termination & cold start with a brand-new instance
        final repo2 = LocalFileInventoryRepository(stateFile: stateFile);
        await repo2.initializeFromDisk();

        final restoredProducts = await repo2.getProducts('ws_apex');
        final restoredProduct = restoredProducts.firstWhere(
          (p) => p.sku == 'COLD-TEST-99',
        );
        expect(restoredProduct.name, 'Cold Restart Probe Item');
        expect(restoredProduct.fractionalPolicy.maxDecimalPlaces, 4);

        final restoredBalances = await repo2.getBalances('ws_apex');
        final probeBalance = restoredBalances.firstWhere(
          (b) => b.productId == created.id && b.locationId == loc.id,
        );
        expect(probeBalance.quantityScaled, 12500000);

        final restoredQueue = await repo2.getSyncQueue(workspaceId: 'ws_apex');
        expect(restoredQueue.length, 2);
        expect(
          restoredQueue.map((q) => q.operationType),
          containsAll(<String>['PRODUCT_CREATE', 'STOCK_IN']),
        );
      },
    );
  });

  group('FAUD-HIGH-02 / FAUD-MED-01 / FAUD-MED-02 / FAUD-LOW-04', () {
    test('OPEN-WS-07: ADMIN cannot create custom roles; OWNER can', () async {
      final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);

      await expectLater(
        repo.createCustomRole(
          workspaceId: 'ws_apex',
          name: 'Blocked Admin Role',
          description: 'Should fail for ADMIN',
          permissions: const ['inventory:move'],
          actorDisplayName: 'Admin User',
          actorRole: WorkspaceRole.admin,
        ),
        throwsA(
          isA<DomainRuleException>().having(
            (e) => e.code,
            'code',
            'OWNER_REQUIRED',
          ),
        ),
      );

      final role = await repo.createCustomRole(
        workspaceId: 'ws_apex',
        name: 'Cycle Counter',
        description: 'Owner-created custom role',
        permissions: const ['inventory:move', 'reports:read'],
        actorDisplayName: 'Owner User',
        actorRole: WorkspaceRole.owner,
      );
      expect(role.name, 'Cycle Counter');
    });

    test(
      'FAUD-MED-01 & FAUD-LOW-04: Self-approval of disposal is blocked; rejection works without deducting balance',
      () async {
        final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
        final opsVm = OperationsViewModel(repository: repo);
        await opsVm.bindWorkspace('ws_apex');

        final products = await repo.getProducts('ws_apex');
        final nonBatched = products.firstWhere((p) => !p.isBatchTracked);
        final loc = (await repo.getLocations('ws_apex')).first;

        // Ensure stock exists
        await repo.postStockMovement(
          workspaceId: 'ws_apex',
          type: StockTransactionType.stockIn,
          locationId: loc.id,
          productId: nonBatched.id,
          physicalBatchId: null,
          enteredQuantityScaled: 10 * QuantityMath.scaleFactor,
          unitChoice: MovementUnitChoice(
            label: nonBatched.unitConfig.baseUomCode,
            unitCode: nonBatched.unitConfig.baseUomCode,
            isPackagingUnit: false,
            sourceDimension: nonBatched.unitConfig.dimension,
            ratio: RationalRatio.identity,
          ),
          actorUserId: 'usr_owner_01',
          actorDisplayName: 'Owner',
          actorRole: WorkspaceRole.owner,
          reason: 'Initial stock',
        );

        final req = await repo.postStockMovement(
          workspaceId: 'ws_apex',
          type: StockTransactionType.disposalRequest,
          locationId: loc.id,
          productId: nonBatched.id,
          physicalBatchId: null,
          enteredQuantityScaled: 2 * QuantityMath.scaleFactor,
          unitChoice: MovementUnitChoice(
            label: nonBatched.unitConfig.baseUomCode,
            unitCode: nonBatched.unitConfig.baseUomCode,
            isPackagingUnit: false,
            sourceDimension: nonBatched.unitConfig.dimension,
            ratio: RationalRatio.identity,
          ),
          actorUserId: 'usr_owner_01',
          actorDisplayName: 'Self Requester',
          actorRole: WorkspaceRole.staff,
          reason: 'Damaged box',
        );

        // Self-approval MUST fail
        await expectLater(
          repo.approveDisposalRequest(
            workspaceId: 'ws_apex',
            transactionId: req.id,
            approverUserId: 'usr_owner_01',
            approverDisplayName: 'Self Requester',
            approverRole: WorkspaceRole.manager,
          ),
          throwsA(
            isA<DomainRuleException>().having(
              (e) => e.code,
              'code',
              'SELF_APPROVAL_FORBIDDEN',
            ),
          ),
        );

        final beforeRejectBal = (await repo.getBalances('ws_apex'))
            .where((b) => b.productId == nonBatched.id && b.locationId == loc.id)
            .fold<int>(0, (s, b) => s + b.quantityScaled);

        // Reject disposal via OperationsViewModel
        final rejectErr = await opsVm.rejectDisposal(
          transactionId: req.id,
          approverDisplayName: 'Independent Manager',
          approverRole: WorkspaceRole.manager,
          notes: 'Items are salvageable',
        );
        expect(rejectErr, isNull);

        final afterRejectBal = (await repo.getBalances('ws_apex'))
            .where((b) => b.productId == nonBatched.id && b.locationId == loc.id)
            .fold<int>(0, (s, b) => s + b.quantityScaled);
        expect(afterRejectBal, beforeRejectBal);

        final rejectedTx = (await repo.getTransactions('ws_apex')).firstWhere(
          (t) => t.id == req.id,
        );
        expect(rejectedTx.status, StockTransactionStatus.rejected);
      },
    );

    test(
      'FAUD-MED-02: Quarantined batch blocks STOCK_IN and positive ADJUSTMENT',
      () async {
        final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
        final batches = await repo.getBatches('ws_apex');
        final quarantined = batches.firstWhere(
          (b) => b.status == PhysicalBatchStatus.quarantined,
        );
        final product = (await repo.getProducts('ws_apex')).firstWhere(
          (p) => p.id == quarantined.productId,
        );
        final loc = (await repo.getLocations('ws_apex')).first;

        final unitChoice = MovementUnitChoice(
          label: product.unitConfig.baseUomCode,
          unitCode: product.unitConfig.baseUomCode,
          isPackagingUnit: false,
          sourceDimension: product.unitConfig.dimension,
          ratio: RationalRatio.identity,
        );

        await expectLater(
          repo.postStockMovement(
            workspaceId: 'ws_apex',
            type: StockTransactionType.stockIn,
            locationId: loc.id,
            productId: product.id,
            physicalBatchId: quarantined.id,
            enteredQuantityScaled: 1 * QuantityMath.scaleFactor,
            unitChoice: unitChoice,
            actorUserId: 'usr_owner_01',
            actorDisplayName: 'Owner',
            actorRole: WorkspaceRole.owner,
            reason: 'Should fail on quarantined batch',
          ),
          throwsA(isA<DomainRuleException>()),
        );

        await expectLater(
          repo.postStockMovement(
            workspaceId: 'ws_apex',
            type: StockTransactionType.adjustment,
            locationId: loc.id,
            productId: product.id,
            physicalBatchId: quarantined.id,
            enteredQuantityScaled: 1 * QuantityMath.scaleFactor,
            unitChoice: unitChoice,
            actorUserId: 'usr_owner_01',
            actorDisplayName: 'Owner',
            actorRole: WorkspaceRole.owner,
            reason: 'Positive adj should fail on quarantined batch',
          ),
          throwsA(isA<DomainRuleException>()),
        );
      },
    );
  });
}
