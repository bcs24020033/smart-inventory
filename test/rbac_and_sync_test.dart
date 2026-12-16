import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/core/domain/lifecycle_models.dart';
import 'package:smart_inventory/core/domain/rbac_policy.dart';
import 'package:smart_inventory/core/domain/sync_queue_scheduler.dart';
import 'package:smart_inventory/services/api_exceptions.dart';
import 'package:smart_inventory/services/service_contracts.dart';

void main() {
  group('RbacPolicy (D08, D18, D20, RBAC-01..03)', () {
    test('RBAC-01 restricts workspace archive/delete strictly to OWNER', () {
      expect(
        RbacPolicy.evaluate(
          role: WorkspaceRole.owner,
          isMembershipActive: true,
          workspaceState: WorkspaceOperationalState.active,
          permission: ConfirmedPermission.workspaceArchiveOrDelete,
        ).allowed,
        isTrue,
      );
      for (final nonOwner in [
        WorkspaceRole.admin,
        WorkspaceRole.manager,
        WorkspaceRole.staff,
      ]) {
        expect(
          RbacPolicy.evaluate(
            role: nonOwner,
            isMembershipActive: true,
            workspaceState: WorkspaceOperationalState.active,
            permission: ConfirmedPermission.workspaceArchiveOrDelete,
          ).allowed,
          isFalse,
        );
      }
    });

    test('RBAC-02 allows STAFF disposal request but requires MANAGER+ for execution', () {
      expect(
        RbacPolicy.evaluate(
          role: WorkspaceRole.staff,
          isMembershipActive: true,
          workspaceState: WorkspaceOperationalState.active,
          permission: ConfirmedPermission.disposalRequestSubmit,
        ).allowed,
        isTrue,
      );
      expect(
        RbacPolicy.evaluate(
          role: WorkspaceRole.staff,
          isMembershipActive: true,
          workspaceState: WorkspaceOperationalState.active,
          permission: ConfirmedPermission.disposalApproveAndExecute,
        ).allowed,
        isFalse,
      );
      expect(
        RbacPolicy.evaluate(
          role: WorkspaceRole.manager,
          isMembershipActive: true,
          workspaceState: WorkspaceOperationalState.active,
          permission: ConfirmedPermission.disposalApproveAndExecute,
        ).allowed,
        isTrue,
      );
      expect(
        RbacPolicy.evaluate(
          role: WorkspaceRole.staff,
          isMembershipActive: true,
          workspaceState: WorkspaceOperationalState.active,
          permission: ConfirmedPermission.transferVarianceResolve,
        ).allowed,
        isFalse,
      );
      expect(
        RbacPolicy.evaluate(
          role: WorkspaceRole.manager,
          isMembershipActive: true,
          workspaceState: WorkspaceOperationalState.active,
          permission: ConfirmedPermission.transferVarianceResolve,
        ).allowed,
        isTrue,
      );
    });

    test('RBAC-03 denies inactive memberships, writes on ARCHIVED, and all ops on DELETED', () {
      expect(
        RbacPolicy.evaluate(
          role: WorkspaceRole.owner,
          isMembershipActive: false,
          workspaceState: WorkspaceOperationalState.active,
          permission: ConfirmedPermission.operationalRead,
        ).allowed,
        isFalse,
      );
      expect(
        RbacPolicy.evaluate(
          role: WorkspaceRole.owner,
          isMembershipActive: true,
          workspaceState: WorkspaceOperationalState.archived,
          permission: ConfirmedPermission.disposalApproveAndExecute,
        ).allowed,
        isFalse,
      );
      expect(
        RbacPolicy.evaluate(
          role: WorkspaceRole.staff,
          isMembershipActive: true,
          workspaceState: WorkspaceOperationalState.archived,
          permission: ConfirmedPermission.operationalRead,
        ).allowed,
        isTrue,
      );
      expect(
        RbacPolicy.evaluate(
          role: WorkspaceRole.owner,
          isMembershipActive: true,
          workspaceState: WorkspaceOperationalState.deleted,
          permission: ConfirmedPermission.operationalRead,
        ).allowed,
        isFalse,
      );
    });
  });

  group('SyncQueueScheduler, Mutex, LedgerConservation & ApiExceptions (D07, D19-D27)', () {
    final t0 = DateTime.utc(2026, 12, 11, 12, 0, 0);

    SyncQueueItemSnapshot item({
      required String id,
      required int seq,
      String ws = 'ws-1',
      String aggId = 'agg-1',
      SyncOperationStatus status = SyncOperationStatus.pending,
      DateTime? startedAt,
    }) {
      return SyncQueueItemSnapshot(
        operationId: id,
        workspaceId: ws,
        aggregateType: 'StockTransaction',
        aggregateId: aggId,
        idempotencyKey: 'idem-$id',
        payloadHash: 'hash-$id',
        sequenceOrder: seq,
        createdAt: t0.add(Duration(seconds: seq)),
        status: status,
        processingStartedAt: startedAt,
      );
    }

    test('D22 blocks failed aggregate FIFO while skipping to unrelated aggregates', () {
      final queue = [
        item(id: 'op-1', seq: 1, aggId: 'batch-A', status: SyncOperationStatus.failed),
        item(id: 'op-2', seq: 2, aggId: 'batch-A', status: SyncOperationStatus.pending),
        item(id: 'op-3', seq: 3, aggId: 'batch-B', status: SyncOperationStatus.pending),
        item(id: 'op-4', seq: 4, aggId: 'batch-B', status: SyncOperationStatus.pending),
        item(id: 'op-5', seq: 5, ws: 'ws-paused', aggId: 'batch-C', status: SyncOperationStatus.pending),
      ];

      final dispatchable = SyncQueueScheduler.selectNextDispatchable(
        queue,
        pausedOrStoppedWorkspaces: const {'ws-paused'},
      );
      expect(dispatchable.map((e) => e.operationId).toList(), equals(['op-3']));
    });

    test('D25 recovers stale PROCESSING to PENDING and NEVER resets FAILED', () {
      final queue = [
        item(
          id: 'stale-proc',
          seq: 1,
          status: SyncOperationStatus.processing,
          startedAt: t0.subtract(const Duration(minutes: 10)),
        ),
        item(
          id: 'fresh-proc',
          seq: 2,
          status: SyncOperationStatus.processing,
          startedAt: t0.subtract(const Duration(seconds: 30)),
        ),
        item(
          id: 'failed-op',
          seq: 3,
          status: SyncOperationStatus.failed,
          startedAt: t0.subtract(const Duration(hours: 2)),
        ),
      ];

      final recovered = SyncQueueScheduler.recoverStaleProcessing(
        queue,
        now: t0,
        staleTimeout: const Duration(minutes: 5),
      );
      expect(recovered[0].status, equals(SyncOperationStatus.pending));
      expect(recovered[0].processingStartedAt, isNull);
      expect(recovered[1].status, equals(SyncOperationStatus.processing));
      expect(recovered[2].status, equals(SyncOperationStatus.failed));
    });

    test('D23 SingleWorkerSyncMutex serializes concurrent executions strictly', () async {
      final mutex = SingleWorkerSyncMutex();
      final trace = <String>[];
      final f1 = mutex.runExclusive(() async {
        trace.add('start-1');
        await Future<void>.delayed(const Duration(milliseconds: 25));
        trace.add('end-1');
        return 1;
      });
      final f2 = mutex.runExclusive(() async {
        trace.add('start-2');
        trace.add('end-2');
        return 2;
      });
      final results = await Future.wait([f1, f2]);
      expect(results, equals([1, 2]));
      expect(trace, equals(['start-1', 'end-1', 'start-2', 'end-2']));
      expect(mutex.isLocked, isFalse);
    });

    test('D07 validates partial/full reversal and rejects over-reversal', () {
      expect(
        LedgerConservationValidator.validateReversal(
          originalQuantityScaled: 10000000,
          alreadyReversedScaled: 0,
          requestedReversalScaled: 4000000,
        ),
        equals(6000000),
      );
      expect(
        LedgerConservationValidator.validateReversal(
          originalQuantityScaled: 10000000,
          alreadyReversedScaled: 4000000,
          requestedReversalScaled: 6000000,
        ),
        equals(0),
      );
      expect(
        () => LedgerConservationValidator.validateReversal(
          originalQuantityScaled: 10000000,
          alreadyReversedScaled: 4000000,
          requestedReversalScaled: 6000001,
        ),
        throwsA(isA<LedgerInvariantException>()),
      );
    });

    test('D19/D20 enforces transfer in-transit conservation', () {
      expect(
        LedgerConservationValidator.computeTransferInTransitScaled(
          shippedScaled: 10000000,
          receivedScaled: 7000000,
          resolvedVarianceScaled: 1000000,
        ),
        equals(2000000),
      );
      expect(
        () => LedgerConservationValidator.computeTransferInTransitScaled(
          shippedScaled: 10000000,
          receivedScaled: 9000000,
          resolvedVarianceScaled: 2000000,
        ),
        throwsA(isA<LedgerInvariantException>()),
      );
    });

    test('D24/D27 RestMutationRequest omits X-Fencing-Token and ApiExceptions map accurately', () {
      const req = RestMutationRequest(
        workspaceId: 'ws-1',
        path: '/api/v1/workspaces/ws-1/stock/transactions',
        method: 'POST',
        idempotencyKey: 'idem-123',
        payloadHash: 'sha256-abc',
        expectedVersionOrEtag: '"v4"',
        body: {'qty': 1000000},
      );
      final headers = req.buildHeaders(bearerToken: 'tok-xyz');
      expect(headers['Idempotency-Key'], equals('idem-123'));
      expect(headers['X-Payload-Hash'], equals('sha256-abc'));
      expect(headers['If-Match'], equals('"v4"'));
      expect(headers.containsKey('X-Fencing-Token'), isFalse);

      expect(
        const WorkspaceLockedApiException(workspaceId: 'ws-1').syncDisposition,
        equals(SyncFailureDisposition.pauseWorkspaceSync),
      );
      expect(
        const WorkspacePurgedApiException(workspaceId: 'ws-1').syncDisposition,
        equals(SyncFailureDisposition.stopWorkspaceSync),
      );
      expect(
        const ConflictApiException(message: 'stale').syncDisposition,
        equals(SyncFailureDisposition.conflictRequiresResolution),
      );
      expect(const NetworkApiException().isRetryable, isTrue);
    });
  });
}