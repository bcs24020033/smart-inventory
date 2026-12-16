/// Inventory Operations Dashboard with KPIs, Alerts, Pending Approvals & Quick Actions.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/domain/lifecycle_models.dart';
import '../../core/domain/rbac_policy.dart';
import '../../core/theme/app_colors.dart';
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

class DashboardView extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const DashboardView({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthWorkspaceViewModel>();
    final invVm = context.watch<InventoryViewModel>();
    final opsVm = context.watch<OperationsViewModel>();
    final syncVm = context.watch<SyncViewModel>();
    final brightness = Theme.of(context).brightness;
    final ws = authVm.activeWorkspace;

    final lowStock = invVm.lowStockProducts;
    final batchAlerts = invVm.expiringOrQuarantinedBatches;
    final pendingDisposals = opsVm.pendingDisposals;
    final activeTransfers = opsVm.activeTransfers;
    final recentTx = opsVm.transactions.take(5).toList();
    final canApproveDisposal = authVm
        .checkPermission(ConfirmedPermission.disposalApproveAndExecute)
        .allowed;

    return RefreshIndicator(
      onRefresh: () async {
        await authVm.refresh();
        await invVm.refresh();
        await opsVm.refresh();
        await syncVm.refresh();
      },
      child: ListView(
        padding: AppSpacing.paddingMd,
        children: [
          if (ws != null && ws.operationalState.isReadOnly) ...[
            const GlassErrorBanner(
              isWarning: true,
              message:
                  'This Workspace is ARCHIVED (Read-Only per D08). '
                  'Operational writes and outbound sync are locked; AuditLog remains retained.',
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          GlassCard(
            padding: AppSpacing.paddingMd,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ws?.name ?? 'Workspace',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          StatusChip(
                            label: authVm.effectiveRole.name.toUpperCase(),
                            type: StatusChipType.info,
                            icon: Icons.badge_outlined,
                          ),
                          StatusChip(
                            label: syncVm.isOnline ? 'Online' : 'Offline Mode',
                            type: syncVm.isOnline
                                ? StatusChipType.fresh
                                : StatusChipType.warning,
                            icon: syncVm.isOnline
                                ? Icons.wifi_rounded
                                : Icons.wifi_off_rounded,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                GlassButton(
                  label: 'Switch',
                  icon: Icons.swap_horiz_rounded,
                  isPrimary: false,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  onPressed: authVm.clearActiveWorkspace,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 640 ? 4 : 2;
              return GridView.count(
                crossAxisCount: cols,
                crossAxisSpacing: AppSpacing.sm,
                mainAxisSpacing: AppSpacing.sm,
                childAspectRatio: cols == 4 ? 1.15 : 1.25,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  GlassMetricTile(
                    label: 'Catalog SKUs',
                    value: '${invVm.allProducts.length}',
                    icon: Icons.inventory_2_outlined,
                    footer: '${invVm.allBalances.length} balance rows',
                    onTap: () => onNavigateTab(1),
                  ),
                  GlassMetricTile(
                    label: 'Low Stock',
                    value: '${lowStock.length}',
                    icon: Icons.warning_amber_rounded,
                    accentColor: lowStock.isEmpty
                        ? AppColors.successGreen
                        : AppColors.warningOrange,
                    footer: '${batchAlerts.length} batch alerts',
                    onTap: () {
                      invVm.setFilterMode(InventoryFilterMode.lowStock);
                      onNavigateTab(1);
                    },
                  ),
                  GlassMetricTile(
                    label: 'Active Transfers',
                    value: '${activeTransfers.length}',
                    icon: Icons.local_shipping_outlined,
                    accentColor: AppColors.primaryFor(brightness),
                    footer: '${pendingDisposals.length} pending disposals',
                    onTap: () => onNavigateTab(2),
                  ),
                  GlassMetricTile(
                    label: 'Sync Queue',
                    value: '${syncVm.pendingCount}',
                    icon: Icons.sync_rounded,
                    accentColor: syncVm.issueCount > 0
                        ? AppColors.dangerRed
                        : AppColors.successGreen,
                    footer: syncVm.issueCount > 0
                        ? '${syncVm.issueCount} need action'
                        : '${syncVm.acknowledgedCount} ACK\'d',
                    onTap: () => onNavigateTab(3),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          const GlassSectionHeader(
            title: 'Quick Actions',
            subtitle: 'Jump straight into inventory workflows',
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              GlassButton(
                label: 'Stock Movement',
                icon: Icons.add_box_outlined,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                onPressed: () => onNavigateTab(2),
              ),
              GlassButton(
                label: 'Catalog & Batches',
                icon: Icons.qr_code_2_rounded,
                isPrimary: false,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                onPressed: () => onNavigateTab(1),
              ),
              GlassButton(
                label: 'Sync Queue',
                icon: Icons.cloud_sync_outlined,
                isPrimary: false,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                onPressed: () => onNavigateTab(3),
              ),
            ],
          ),
          if (pendingDisposals.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            const GlassSectionHeader(
              title: 'Pending Disposal Approvals (RBAC-02)',
              subtitle: 'STAFF submits requests; MANAGER+ approves execution',
            ),
            const SizedBox(height: AppSpacing.sm),
            ...pendingDisposals.map((tx) {
              final product = invVm.productById(tx.productId);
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
                              product?.name ?? tx.productId,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          const StatusChip(
                            label: 'PENDING APPROVAL',
                            type: StatusChipType.warning,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '${formatScaledQuantity(tx.unitSnapshot.enteredQuantityScaled)} '
                        '${tx.unitSnapshot.inputUnitCode} '
                        '(= ${formatScaledQuantity(tx.absoluteCanonicalQuantityScaled)} '
                        '${tx.unitSnapshot.baseUomCode}) • Requested by ${tx.actorDisplayName}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (tx.reason.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          tx.reason,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      Align(
                        alignment: Alignment.centerRight,
                        child: GlassButton(
                          label: canApproveDisposal
                              ? 'Approve & Execute'
                              : 'Manager Role Required',
                          icon: Icons.check_circle_outline,
                          isPrimary: canApproveDisposal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          onPressed: canApproveDisposal
                              ? () async {
                                  final confirmed =
                                      await showGlassConfirmDialog(
                                        context: context,
                                        title: 'Approve Disposal?',
                                        message:
                                            'Approve and deduct ${formatScaledQuantity(tx.absoluteCanonicalQuantityScaled)} ${tx.unitSnapshot.baseUomCode} of ${product?.sku ?? tx.productId}?',
                                        confirmLabel: 'Approve',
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
                                            'Disposal approved and stock deducted (RBAC-02).',
                                      ),
                                    ),
                                  );
                                }
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
          if (lowStock.isNotEmpty || batchAlerts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            const GlassSectionHeader(
              title: 'Inventory Alerts',
              subtitle: 'Low-stock thresholds, expiring lots & D05 quarantine',
            ),
            const SizedBox(height: AppSpacing.sm),
            ...lowStock.map(
              (p) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: GlassCard(
                  padding: AppSpacing.paddingSm,
                  onTap: () => onNavigateTab(1),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.trending_down_rounded,
                        color: AppColors.warningOrange,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.name,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                            Text(
                              'On hand: ${formatScaledQuantity(invVm.totalOnHandScaled(p.id))} '
                              '${p.unitConfig.baseUomCode} (Threshold: '
                              '${formatScaledQuantity(p.lowStockThresholdScaled)})',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      const StatusChip(
                        label: 'Low Stock',
                        type: StatusChipType.warning,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ...batchAlerts.map((b) {
              final product = invVm.productById(b.productId);
              final isQuarantined = b.status == PhysicalBatchStatus.quarantined;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: GlassCard(
                  padding: AppSpacing.paddingSm,
                  onTap: () => onNavigateTab(1),
                  child: Row(
                    children: [
                      Icon(
                        isQuarantined
                            ? Icons.gpp_bad_outlined
                            : Icons.event_busy_outlined,
                        color: isQuarantined
                            ? AppColors.dangerRed
                            : AppColors.warningOrange,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${b.batchNumber} • ${product?.sku ?? b.productId}',
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                            Text(
                              isQuarantined
                                  ? 'Quarantined — blocked from allocation (D05)'
                                  : 'Expiring soon: ${b.expiryDate?.toIso8601String().split("T").first ?? ""}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      StatusChip(
                        label: isQuarantined ? 'Quarantined' : 'Expiring',
                        type: isQuarantined
                            ? StatusChipType.danger
                            : StatusChipType.warning,
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: AppSpacing.lg),
          GlassSectionHeader(
            title: 'Recent Ledger Activity',
            subtitle: 'Append-only StockTransactions with frozen unit snapshots',
            trailing: TextButton(
              onPressed: () => onNavigateTab(2),
              child: const Text('See All'),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (recentTx.isEmpty)
            const GlassEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No Transactions Yet',
              message:
                  'Post a Stock In, Stock Out, or Transfer to populate the ledger.',
            )
          else
            ...recentTx.map((tx) {
              final product = invVm.productById(tx.productId);
              final isPositive = tx.canonicalQuantityDeltaScaled > 0;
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
                              '${tx.type.name.toUpperCase()} • ${product?.sku ?? tx.productId}',
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                            Text(
                              '${tx.actorDisplayName} • '
                              '${formatScaledQuantity(tx.unitSnapshot.enteredQuantityScaled)} '
                              '${tx.unitSnapshot.inputUnitCode}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      StatusChip(
                        label:
                            '${isPositive ? '+' : ''}${formatScaledQuantity(tx.canonicalQuantityDeltaScaled)} '
                            '${tx.unitSnapshot.baseUomCode}',
                        type: tx.status == StockTransactionStatus.pendingApproval
                            ? StatusChipType.warning
                            : isPositive
                            ? StatusChipType.fresh
                            : StatusChipType.info,
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}
