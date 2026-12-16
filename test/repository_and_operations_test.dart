import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/core/domain/quantity_math.dart';
import 'package:smart_inventory/core/domain/rbac_policy.dart';
import 'package:smart_inventory/core/domain/sync_queue_scheduler.dart';
import 'package:smart_inventory/data/repositories/in_memory_inventory_repository.dart';
import 'package:smart_inventory/data/repositories/inventory_repository_contract.dart';
import 'package:smart_inventory/models/domain_entities.dart';

void main() {
  const s = QuantityMath.scaleFactor;

  group('Group A Option A — Unified InventoryBalance & Batch Policy', () {
    test('Supports both batched and non-batched balances and enforces policy', () async {
      final repo = InMemoryInventoryRepository();

      // Batch-tracked product (prd_vial) MUST reject null physicalBatchId
      await expectLater(
        repo.postStockMovement(
          workspaceId: 'ws_apex',
          type: StockTransactionType.stockIn,
          locationId: 'loc_a1',
          productId: 'prd_vial',
          physicalBatchId: null,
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
          reason: 'Should fail without batch',
        ),
        throwsA(isA<DomainRuleException>()),
      );

      // Non-batched product (prd_labels) MUST reject non-null physicalBatchId
      await expectLater(
        repo.postStockMovement(
          workspaceId: 'ws_apex',
          type: StockTransactionType.stockIn,
          locationId: 'loc_b2',
          productId: 'prd_labels',
          physicalBatchId: 'bat_vial_a',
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
          reason: 'Should fail with batch on non-batched SKU',
        ),
        throwsA(isA<DomainRuleException>()),
      );

      // Non-batched product succeeds cleanly with null physicalBatchId & PACK packaging
      final tx = await repo.postStockMovement(
        workspaceId: 'ws_apex',
        type: StockTransactionType.stockIn,
        locationId: 'loc_b2',
        productId: 'prd_labels',
        physicalBatchId: null,
        enteredQuantityScaled: 2 * s,
        unitChoice: MovementUnitChoice(
          label: 'PACK',
          unitCode: 'PACK',
          isPackagingUnit: true,
          packagingConfigId: 'pkg_labels_pack',
          ratio: RationalRatio(numerator: 10, denominator: 1),
        ),
        actorUserId: 'usr_owner_01',
        actorDisplayName: 'Alex Chen',
        actorRole: WorkspaceRole.owner,
        reason: 'Received 2 PACKs = 20 EA',
      );
      expect(tx.canonicalQuantityDeltaScaled, 20 * s);
      expect(tx.unitSnapshot.packagingConfigId, 'pkg_labels_pack');
      expect(tx.unitSnapshot.unitConversionId, isNull);
    });

    test('D05: Quarantined batch is blocked from normal Stock Out', () async {
      final repo = InMemoryInventoryRepository();

      await expectLater(
        repo.postStockMovement(
          workspaceId: 'ws_apex',
          type: StockTransactionType.stockOut,
          locationId: 'loc_a1',
          productId: 'prd_vial',
          physicalBatchId: 'bat_vial_q',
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
          reason: 'Blocked quarantined pick',
        ),
        throwsA(isA<DomainRuleException>()),
      );
    });
  });

  group('Group B Option B — Versioned Packaging & Exact Rational Math', () {
    test('D11 versioned replacement deactivates previous packaging version', () async {
      final repo = InMemoryInventoryRepository();
      final updated = await repo.addPackagingConfiguration(
        workspaceId: 'ws_apex',
        productId: 'prd_vial',
        packageCode: 'BOX',
        baseRatio: RationalRatio(numerator: 30, denominator: 1),
      );
      final boxes = updated.packagingConfigs
          .where((p) => p.packageCode == 'BOX')
          .toList();
      expect(boxes.length, 2);
      expect(boxes.where((b) => b.isActive).single.version, 2);
      expect(boxes.where((b) => b.isActive).single.baseRatio.numerator, 30);
    });
  });

  group('RBAC-02 Disposals, D07 Reversals & D19/D20 Multi-Event Transfers', () {
    test('RBAC-02: STAFF creates pending disposal; MANAGER approves and deducts', () async {
      final repo = InMemoryInventoryRepository();

      final pending = await repo.postStockMovement(
        workspaceId: 'ws_apex',
        type: StockTransactionType.disposalRequest,
        locationId: 'loc_a1',
        productId: 'prd_vial',
        physicalBatchId: 'bat_vial_a',
        enteredQuantityScaled: 6 * s,
        unitChoice: const MovementUnitChoice(
          label: 'EA',
          unitCode: 'EA',
          isPackagingUnit: false,
          ratio: RationalRatio.identity,
        ),
        actorUserId: 'usr_staff_04',
        actorDisplayName: 'Lin Wei',
        actorRole: WorkspaceRole.staff,
        reason: 'Broken ampoules',
      );
      expect(pending.status, StockTransactionStatus.pendingApproval);

      // STAFF cannot approve disposal
      await expectLater(
        repo.approveDisposalRequest(
          workspaceId: 'ws_apex',
          transactionId: pending.id,
          approverDisplayName: 'Lin Wei',
          approverRole: WorkspaceRole.staff,
        ),
        throwsA(isA<DomainRuleException>()),
      );

      // MANAGER approves and balance decreases from 96 -> 90 EA
      final approved = await repo.approveDisposalRequest(
        workspaceId: 'ws_apex',
        transactionId: pending.id,
        approverDisplayName: 'Marcus Vance',
        approverRole: WorkspaceRole.manager,
      );
      expect(approved.status, StockTransactionStatus.posted);
      final bal = (await repo.getBalances('ws_apex')).firstWhere(
        (b) => b.locationId == 'loc_a1' && b.physicalBatchId == 'bat_vial_a',
      );
      expect(bal.quantityScaled, 90 * s);
    });

    test('D07: Partial reversals succeed up to original quantity and block overflow', () async {
      final repo = InMemoryInventoryRepository();

      await repo.postReversal(
        workspaceId: 'ws_apex',
        originalTransactionId: 'tx_seed_01',
        requestedReversalScaled: 20 * s,
        actorUserId: 'usr_owner_01',
        actorDisplayName: 'Alex Chen',
        actorRole: WorkspaceRole.owner,
        reason: 'Partial return',
      );
      expect(
        await repo.getAlreadyReversedScaled('ws_apex', 'tx_seed_01'),
        20 * s,
      );

      // Reversing 80 more would exceed original 96 -> throws LedgerInvariantException
      await expectLater(
        repo.postReversal(
          workspaceId: 'ws_apex',
          originalTransactionId: 'tx_seed_01',
          requestedReversalScaled: 80 * s,
          actorUserId: 'usr_owner_01',
          actorDisplayName: 'Alex Chen',
          actorRole: WorkspaceRole.owner,
          reason: 'Over-reversal',
        ),
        throwsA(isA<LedgerInvariantException>()),
      );
    });

    test('D19/D20: Multi-event Transfer ship -> partial receive + variance -> manager approve', () async {
      final repo = InMemoryInventoryRepository();

      final tr = await repo.createTransfer(
        workspaceId: 'ws_apex',
        sourceLocationId: 'loc_b2',
        destinationLocationId: 'loc_e1',
        productId: 'prd_labels',
        physicalBatchId: null,
        requestedQuantityScaled: 10 * s,
        actorDisplayName: 'Marcus Vance',
      );
      final shipped = await repo.shipTransfer(
        workspaceId: 'ws_apex',
        transferId: tr.id,
        shipQuantityScaled: 10 * s,
        actorUserId: 'usr_mgr_03',
        actorDisplayName: 'Marcus Vance',
        actorRole: WorkspaceRole.manager,
      );
      expect(shipped.inTransitQuantityScaled, 10 * s);

      final received = await repo.receiveTransfer(
        workspaceId: 'ws_apex',
        transferId: tr.id,
        receiveQuantityScaled: 8 * s,
        varianceQuantityScaled: 2 * s,
        varianceReason: '2 rolls damaged in transit',
        actorUserId: 'usr_staff_04',
        actorDisplayName: 'Lin Wei',
        actorRole: WorkspaceRole.staff,
      );
      expect(received.variances.length, 1);
      expect(received.inTransitQuantityScaled, 2 * s);

      // STAFF cannot approve variance (D20)
      await expectLater(
        repo.approveTransferVariance(
          workspaceId: 'ws_apex',
          transferId: tr.id,
          varianceId: received.variances.first.id,
          approverUserId: 'usr_staff_04',
          approverDisplayName: 'Lin Wei',
          approverRole: WorkspaceRole.staff,
        ),
        throwsA(isA<DomainRuleException>()),
      );

      // MANAGER approves variance -> closedWithVariance and 0 in-transit
      final closed = await repo.approveTransferVariance(
        workspaceId: 'ws_apex',
        transferId: tr.id,
        varianceId: received.variances.first.id,
        approverUserId: 'usr_mgr_03',
        approverDisplayName: 'Marcus Vance',
        approverRole: WorkspaceRole.manager,
      );
      expect(closed.inTransitQuantityScaled, 0);
      expect(closed.status, TransferLifecycleStatus.closedWithVariance);
    });
  });

  group('Group C Option A, OPEN-WS-08 & D08 Archived Workspace', () {
    test('Sole OWNER cannot be demoted or revoked; soft-revoked retains D02 history', () async {
      final repo = InMemoryInventoryRepository();

      await expectLater(
        repo.updateMemberRole(
          workspaceId: 'ws_apex',
          membershipId: 'mem_01',
          newRole: WorkspaceRole.admin,
          actorDisplayName: 'Alex Chen',
          actorRole: WorkspaceRole.owner,
        ),
        throwsA(isA<DomainRuleException>()),
      );

      await expectLater(
        repo.revokeMember(
          workspaceId: 'ws_apex',
          membershipId: 'mem_01',
          actorDisplayName: 'Alex Chen',
          actorRole: WorkspaceRole.owner,
        ),
        throwsA(isA<DomainRuleException>()),
      );

      final revoked = await repo.revokeMember(
        workspaceId: 'ws_apex',
        membershipId: 'mem_04',
        actorDisplayName: 'Alex Chen',
        actorRole: WorkspaceRole.owner,
      );
      expect(revoked.status, MembershipStatus.revoked);
      expect(
        (await repo.getMemberships('ws_apex')).any((m) => m.id == 'mem_04'),
        isTrue,
      );
    });

    test('D08: Archived workspace blocks operational writes while retaining AuditLog', () async {
      final repo = InMemoryInventoryRepository();

      await expectLater(
        repo.createCategory(
          workspaceId: 'ws_legacy',
          name: 'Blocked Category',
        ),
        throwsA(isA<DomainRuleException>()),
      );
      expect(await repo.getAuditLogs('ws_legacy'), isNotEmpty);
    });
  });
}
