/// Inventory Operations Screen: Stock Movements, D06 Reservations,
/// RBAC-02 Disposal Approvals (with confirmation dialog),
/// Multi-Event Stock Transfers (D09/D19/D20) & Append-Only Ledger History (D07).
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/domain/rbac_policy.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/domain_entities.dart';
import '../../viewmodels/auth_workspace_viewmodel.dart';
import '../../viewmodels/inventory_viewmodel.dart';
import '../../viewmodels/operations_viewmodel.dart';
import '../../viewmodels/sync_viewmodel.dart';
import '../../views/components/glass_button.dart';
import '../../views/components/glass_card.dart';
import '../../views/components/glass_ui_kit.dart';
import '../../views/components/status_chip.dart';
import 'movement_form_sheet.dart';
import 'transfer_sheets.dart';

class OperationsView extends StatefulWidget {
  const OperationsView({super.key});

  @override
  State<OperationsView> createState() => _OperationsViewState();
}

class _OperationsViewState extends State<OperationsView> {
  int _segmentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthWorkspaceViewModel>();
    final opsVm = context.watch<OperationsViewModel>();
    final invVm = context.watch<InventoryViewModel>();
    final syncVm = context.watch<SyncViewModel>();
    final readOnly = authVm.isWorkspaceReadOnly;

    return RefreshIndicator(
      onRefresh: () async {
        await opsVm.refresh();
        await invVm.refresh();
        await syncVm.refresh();
      },
      child: ListView(
        padding: AppSpacing.paddingMd,
        children: [
          const GlassSectionHeader(
            title: 'Inventory Operations',
            subtitle:
                'Exact rational movements, reservations, transfers & reversals',
          ),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: 0,
                label: Text(
                  'Movements (${opsVm.pendingDisposals.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                icon: const Icon(Icons.swap_vert_rounded, size: 16),
              ),
              ButtonSegment(
                value: 1,
                label: Text(
                  'Transfers (${opsVm.transfers.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                icon: const Icon(Icons.local_shipping_outlined, size: 16),
              ),
              ButtonSegment(
                value: 2,
                label: Text(
                  'History (${opsVm.transactions.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                icon: const Icon(Icons.history_rounded, size: 16),
              ),
            ],
            selected: {_segmentIndex},
            onSelectionChanged: (set) =>
                setState(() => _segmentIndex = set.first),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_segmentIndex == 0)
            _MovementsSection(
              readOnly: readOnly,
              authVm: authVm,
              invVm: invVm,
              opsVm: opsVm,
              syncVm: syncVm,
            )
          else if (_segmentIndex == 1)
            _TransfersSection(
              readOnly: readOnly,
              authVm: authVm,
              invVm: invVm,
              opsVm: opsVm,
              syncVm: syncVm,
            )
          else
            _HistorySection(
              readOnly: readOnly,
              authVm: authVm,
              invVm: invVm,
              opsVm: opsVm,
            ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _MovementsSection extends StatelessWidget {
  final bool readOnly;
  final AuthWorkspaceViewModel authVm;
  final InventoryViewModel invVm;
  final OperationsViewModel opsVm;
  final SyncViewModel syncVm;

  const _MovementsSection({
    required this.readOnly,
    required this.authVm,
    required this.invVm,
    required this.opsVm,
    required this.syncVm,
  });

  @override
  Widget build(BuildContext context) {
    final canApprove = authVm
        .checkPermission(ConfirmedPermission.disposalApproveAndExecute)
        .allowed;
    final pendingDisposals = opsVm.pendingDisposals;
    final activeReservations = invVm.reservations
        .where((r) => r.status == ReservationStatus.active)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          padding: AppSpacing.paddingMd,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Record Stock Movement',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                authVm.isGuest
                    ? 'Guest Demo Mode is read-only. Register or Sign In to record stock movements.'
                    : readOnly
                    ? 'Archived Workspace is read-only (D08).'
                    : 'Every movement writes an immutable TransactionUnitSnapshot (D11) and queues an offline sync op (D22).',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  GlassButton(
                    label: 'Stock In',
                    icon: Icons.add_circle_outline,
                    onPressed: readOnly
                        ? null
                        : () => showStockMovementSheet(
                            context,
                            initialType: StockTransactionType.stockIn,
                          ),
                  ),
                  GlassButton(
                    label: 'Stock Out',
                    icon: Icons.remove_circle_outline,
                    isPrimary: false,
                    onPressed: readOnly
                        ? null
                        : () => showStockMovementSheet(
                            context,
                            initialType: StockTransactionType.stockOut,
                          ),
                  ),
                  GlassButton(
                    label: 'Adjustment',
                    icon: Icons.tune_rounded,
                    isPrimary: false,
                    onPressed: readOnly
                        ? null
                        : () => showStockMovementSheet(
                            context,
                            initialType: StockTransactionType.adjustment,
                          ),
                  ),
                  GlassButton(
                    label: canApprove ? 'Disposal' : 'Disposal Req.',
                    icon: Icons.delete_sweep_outlined,
                    isPrimary: false,
                    onPressed: readOnly
                        ? null
                        : () => showStockMovementSheet(
                            context,
                            initialType: canApprove
                                ? StockTransactionType.disposalPosted
                                : StockTransactionType.disposalRequest,
                          ),
                  ),
                  GlassButton(
                    label: 'Reserve (D06)',
                    icon: Icons.bookmark_add_outlined,
                    isPrimary: false,
                    onPressed: readOnly
                        ? null
                        : () => showCreateReservationSheet(context),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (activeReservations.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          const GlassSectionHeader(
            title: 'Active Stock Reservations (D06)',
            subtitle: 'Soft-holds protected against over-allocation (AUD-HIGH-02)',
          ),
          const SizedBox(height: AppSpacing.xs),
          ...activeReservations.map((res) {
            final prod = invVm.productById(res.productId);
            final loc = invVm.locationById(res.locationId);
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: GlassCard(
                padding: AppSpacing.paddingSm,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${prod?.sku ?? res.productId} • '
                            '${formatScaledQuantity(res.quantityScaled)} ${prod?.unitConfig.baseUomCode ?? ''}',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          Text(
                            '${loc?.code ?? res.locationId} • ${res.reason}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: readOnly
                          ? null
                          : () async {
                              final err = await invVm.releaseReservation(
                                reservationId: res.id,
                                actorDisplayName:
                                    authVm.currentUser.displayName,
                                actorRole: authVm.effectiveRole,
                              );
                              await syncVm.refresh();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    err ?? 'Reservation released.',
                                  ),
                                ),
                              );
                            },
                      child: const Text('Release'),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
        const SizedBox(height: AppSpacing.lg),
        const GlassSectionHeader(
          title: 'Pending Disposal Requests (RBAC-02)',
          subtitle:
              'Requires MANAGER, ADMIN, or OWNER approval before deducting balance',
        ),
        const SizedBox(height: AppSpacing.sm),
        if (pendingDisposals.isEmpty)
          const GlassEmptyState(
            icon: Icons.verified_outlined,
            title: 'No Pending Disposal Requests',
            message:
                'All disposal requests have been approved or none are currently open.',
          )
        else
          ...pendingDisposals.map((tx) {
            final prod = invVm.productById(tx.productId);
            final loc = invVm.locationById(tx.locationId);
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: GlassCard(
                padding: AppSpacing.paddingMd,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            prod?.name ?? tx.productId,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        const StatusChip(
                          label: 'PENDING',
                          type: StatusChipType.warning,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatScaledQuantity(tx.unitSnapshot.enteredQuantityScaled)} '
                      '${tx.unitSnapshot.inputUnitCode} '
                      '(${formatScaledQuantity(tx.absoluteCanonicalQuantityScaled)} '
                      '${tx.unitSnapshot.baseUomCode}) @ ${loc?.name ?? tx.locationId}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Text(
                      'Requested by ${tx.actorDisplayName} • ${tx.reason}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          if (canApprove)
                            GlassButton(
                              label: 'Reject',
                              icon: Icons.close_rounded,
                              isPrimary: false,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              onPressed: !readOnly
                                  ? () async {
                                      final confirmed =
                                          await showGlassConfirmDialog(
                                            context: context,
                                            title: 'Reject Disposal Request?',
                                            message:
                                                'Reject disposal of ${formatScaledQuantity(tx.absoluteCanonicalQuantityScaled)} ${tx.unitSnapshot.baseUomCode} of ${prod?.sku ?? tx.productId}? Stock balance will remain unchanged.',
                                            confirmLabel: 'Reject Request',
                                            isDestructive: true,
                                          );
                                      if (!confirmed) return;
                                      final err = await opsVm.rejectDisposal(
                                        transactionId: tx.id,
                                        approverDisplayName:
                                            authVm.currentUser.displayName,
                                        approverRole: authVm.effectiveRole,
                                      );
                                      await invVm.refresh();
                                      await syncVm.refresh();
                                      await authVm.refresh();
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            err ??
                                                'Disposal request rejected.',
                                          ),
                                        ),
                                      );
                                    }
                                  : null,
                            ),
                          GlassButton(
                            label: canApprove
                                ? 'Approve & Deduct'
                                : 'Manager Role Needed',
                            icon: Icons.check_rounded,
                            isPrimary: canApprove,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            onPressed: !readOnly && canApprove
                                ? () async {
                                    final confirmed =
                                        await showGlassConfirmDialog(
                                          context: context,
                                          title: 'Approve Stock Disposal?',
                                          message:
                                              'Deduct ${formatScaledQuantity(tx.absoluteCanonicalQuantityScaled)} ${tx.unitSnapshot.baseUomCode} of ${prod?.sku ?? tx.productId}? This creates an immutable disposal ledger record.',
                                          confirmLabel: 'Approve & Deduct',
                                          isDestructive: true,
                                        );
                                    if (!confirmed) return;
                                    final err = await opsVm.approveDisposal(
                                      transactionId: tx.id,
                                      approverUserId: authVm.currentUser.id,
                                      approverDisplayName:
                                          authVm.currentUser.displayName,
                                      approverRole: authVm.effectiveRole,
                                    );
                                    await invVm.refresh();
                                    await syncVm.refresh();
                                    await authVm.refresh();
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          err ??
                                              'Disposal approved and posted.',
                                        ),
                                      ),
                                    );
                                  }
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _TransfersSection extends StatelessWidget {
  final bool readOnly;
  final AuthWorkspaceViewModel authVm;
  final InventoryViewModel invVm;
  final OperationsViewModel opsVm;
  final SyncViewModel syncVm;

  const _TransfersSection({
    required this.readOnly,
    required this.authVm,
    required this.invVm,
    required this.opsVm,
    required this.syncVm,
  });

  @override
  Widget build(BuildContext context) {
    final transfers = opsVm.transfers;
    final canApproveVar = authVm
        .checkPermission(ConfirmedPermission.transferVarianceResolve)
        .allowed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: GlassButton(
            label: 'New Transfer',
            icon: Icons.add_road_rounded,
            onPressed: readOnly ? null : () => showCreateTransferSheet(context),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (transfers.isEmpty)
          const GlassEmptyState(
            icon: Icons.local_shipping_outlined,
            title: 'No Stock Transfers',
            message:
                'Create a multi-event transfer to ship and receive stock across locations.',
          )
        else
          ...transfers.map((tr) {
            final prod = invVm.productById(tr.productId);
            final src = invVm.locationById(tr.sourceLocationId);
            final dst = invVm.locationById(tr.destinationLocationId);
            final uom = prod?.unitConfig.baseUomCode ?? '';
            final canShip =
                !readOnly &&
                tr.shippedQuantityScaled < tr.requestedQuantityScaled;
            final canReceive = !readOnly && tr.inTransitQuantityScaled > 0;

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: GlassCard(
                padding: AppSpacing.paddingMd,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${tr.referenceCode} • ${prod?.sku ?? tr.productId}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        StatusChip(
                          label: tr.status.name.toUpperCase(),
                          type: tr.status == TransferLifecycleStatus.completed
                              ? StatusChipType.fresh
                              : tr.status ==
                                    TransferLifecycleStatus.closedWithVariance
                              ? StatusChipType.warning
                              : StatusChipType.info,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${src?.code ?? tr.sourceLocationId} → ${dst?.code ?? tr.destinationLocationId}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Req: ${formatScaledQuantity(tr.requestedQuantityScaled)} $uom • '
                      'Shipped: ${formatScaledQuantity(tr.shippedQuantityScaled)} • '
                      'Received: ${formatScaledQuantity(tr.receivedQuantityScaled)} • '
                      'In Transit: ${formatScaledQuantity(tr.inTransitQuantityScaled)}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    if (tr.variances.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      ...tr.variances.map((v) {
                        final pending =
                            v.status == TransferVarianceStatus.recorded;
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Variance: ${formatScaledQuantity(v.varianceQuantityScaled)} $uom (${v.reason})',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ),
                              if (pending)
                                TextButton(
                                  onPressed: !readOnly && canApproveVar
                                      ? () async {
                                          final err = await opsVm
                                              .approveTransferVariance(
                                                transferId: tr.id,
                                                varianceId: v.id,
                                                approverUserId:
                                                    authVm.currentUser.id,
                                                approverDisplayName: authVm
                                                    .currentUser
                                                    .displayName,
                                                approverRole:
                                                    authVm.effectiveRole,
                                              );
                                          await invVm.refresh();
                                          await syncVm.refresh();
                                          await authVm.refresh();
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    err ??
                                                        'Transfer variance approved (D20).',
                                                  ),
                                                ),
                                              );
                                        }
                                      : null,
                                  child: Text(
                                    canApproveVar
                                        ? 'Approve (D20)'
                                        : 'Manager Only',
                                  ),
                                )
                              else
                                const StatusChip(
                                  label: 'RESOLVED',
                                  type: StatusChipType.fresh,
                                ),
                            ],
                          ),
                        );
                      }),
                    ],
                    if (canShip || canReceive) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs,
                        children: [
                          if (canShip)
                            GlassButton(
                              label: 'Ship Out',
                              icon: Icons.outbound_outlined,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              onPressed: () =>
                                  showShipTransferSheet(context, tr),
                            ),
                          if (canReceive)
                            GlassButton(
                              label: 'Receive / Variance',
                              icon: Icons.move_to_inbox_outlined,
                              isPrimary: !canShip,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              onPressed: () =>
                                  showReceiveTransferSheet(context, tr),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _HistorySection extends StatelessWidget {
  final bool readOnly;
  final AuthWorkspaceViewModel authVm;
  final InventoryViewModel invVm;
  final OperationsViewModel opsVm;

  const _HistorySection({
    required this.readOnly,
    required this.authVm,
    required this.invVm,
    required this.opsVm,
  });

  @override
  Widget build(BuildContext context) {
    final txs = opsVm.transactions;
    if (txs.isEmpty) {
      return const GlassEmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'Empty Stock Ledger',
        message: 'Posted stock movements and reversals will appear here.',
      );
    }

    return Column(
      children: txs.map((tx) {
        final prod = invVm.productById(tx.productId);
        final loc = invVm.locationById(tx.locationId);
        final alreadyRev = opsVm.alreadyReversedScaled(tx.id);
        final canReverse =
            !readOnly &&
            authVm.effectiveRole.isManagerOrHigher &&
            tx.status == StockTransactionStatus.posted &&
            tx.type != StockTransactionType.reversal &&
            tx.type != StockTransactionType.transferOut &&
            tx.type != StockTransactionType.transferIn &&
            tx.type != StockTransactionType.transferVarianceAdj &&
            alreadyRev < tx.absoluteCanonicalQuantityScaled;
        final isPos = tx.canonicalQuantityDeltaScaled > 0;

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: GlassCard(
            padding: AppSpacing.paddingMd,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${tx.type.name.toUpperCase()} • ${prod?.sku ?? tx.productId}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    StatusChip(
                      label:
                          '${isPos ? '+' : ''}${formatScaledQuantity(tx.canonicalQuantityDeltaScaled)} '
                          '${tx.unitSnapshot.baseUomCode}',
                      type: tx.status == StockTransactionStatus.pendingApproval
                          ? StatusChipType.warning
                          : isPos
                          ? StatusChipType.fresh
                          : StatusChipType.info,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Snapshot: ${formatScaledQuantity(tx.unitSnapshot.enteredQuantityScaled)} '
                  '${tx.unitSnapshot.inputUnitCode} × ${tx.unitSnapshot.appliedRatio} '
                  '→ ${formatScaledQuantity(tx.unitSnapshot.canonicalQuantityScaled)} '
                  '${tx.unitSnapshot.baseUomCode} @ ${loc?.code ?? tx.locationId}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  'By ${tx.actorDisplayName}'
                  '${tx.approvedByDisplayName != null ? ' • Approved by ${tx.approvedByDisplayName}' : ''}'
                  '${alreadyRev > 0 ? ' • Reversed: ${formatScaledQuantity(alreadyRev)}' : ''}',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                if (canReverse) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => showReversalSheet(context, tx),
                      icon: const Icon(Icons.undo_rounded, size: 16),
                      label: const Text('Reverse (D07)'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
