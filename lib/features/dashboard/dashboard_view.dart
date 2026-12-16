/// Inventory Operations Dashboard with KPIs, Alerts, Pending Approvals & Quick Actions.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/domain/lifecycle_models.dart';
import '../../core/domain/rbac_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/domain_entities.dart';
import '../../services/csv_export_service.dart';
import '../../viewmodels/auth_workspace_viewmodel.dart';
import '../../viewmodels/error_formatter.dart';
import '../../viewmodels/inventory_viewmodel.dart';
import '../../viewmodels/operations_viewmodel.dart';
import '../../viewmodels/sync_viewmodel.dart';
import '../../views/components/glass_button.dart';
import '../../views/components/glass_card.dart';
import '../../views/components/glass_ui_kit.dart';
import '../../views/components/status_chip.dart';
import '../inventory/facility_locator_sheet.dart';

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

    final isGuest = authVm.isGuest;
    final canExportAudit = authVm
        .checkPermission(ConfirmedPermission.auditLogRead)
        .allowed;

    return RefreshIndicator(
      onRefresh: () async {
        if (syncVm.isOnline) {
          await syncVm.runSyncNow();
          await syncVm.pullLatestFromServer();
        }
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
                            label: isGuest
                                ? 'GUEST (READ-ONLY)'
                                : authVm.effectiveRole.name.toUpperCase(),
                            type: isGuest
                                ? StatusChipType.warning
                                : StatusChipType.info,
                            icon: isGuest
                                ? Icons.visibility_outlined
                                : Icons.badge_outlined,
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
                if (isGuest)
                  GlassButton(
                    label: 'Sign In',
                    icon: Icons.login_rounded,
                    isPrimary: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    onPressed: authVm.signOut,
                  )
                else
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
              GlassButton(
                label: 'Nearest Facility',
                icon: Icons.near_me_outlined,
                isPrimary: false,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                onPressed: () => showFacilityLocatorSheet(context),
              ),
              GlassButton(
                label: 'Export CSV',
                icon: Icons.download_outlined,
                isPrimary: false,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                onPressed: () => _showExportCsvSheet(
                  context,
                  syncVm: syncVm,
                  canExportAudit: canExportAudit,
                ),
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
              final nowUtc = DateTime.now().toUtc();
              final isQuarantined = b.status == PhysicalBatchStatus.quarantined;
              final isExpired = b.isExpired(nowUtc);
              final daysDelta =
                  b.expiryDate?.toUtc().difference(nowUtc).inDays;
              final isUrgent = isQuarantined ||
                  isExpired ||
                  (daysDelta != null && daysDelta <= 7);
              final dateStr =
                  b.expiryDate?.toIso8601String().split('T').first ?? '';
              final subtitle = isQuarantined
                  ? 'Quarantined — blocked from allocation (D05)'
                  : isExpired
                  ? 'Expired (${(daysDelta ?? 0).abs()}d overdue • $dateStr)'
                  : daysDelta != null && daysDelta <= 0
                  ? 'Expires today ($dateStr)'
                  : 'Expires in ${daysDelta ?? 0}d ($dateStr)';
              final chipLabel = isQuarantined
                  ? 'Quarantined'
                  : isExpired
                  ? 'Expired'
                  : daysDelta != null && daysDelta <= 0
                  ? 'Today'
                  : '${daysDelta ?? 0}d left';
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: GlassCard(
                  padding: AppSpacing.paddingSm,
                  onTap: () {
                    invVm.setFilterMode(InventoryFilterMode.expiringSoon);
                    onNavigateTab(1);
                  },
                  child: Row(
                    children: [
                      Icon(
                        isQuarantined
                            ? Icons.gpp_bad_outlined
                            : Icons.event_busy_outlined,
                        color: isUrgent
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
                              subtitle,
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      StatusChip(
                        label: chipLabel,
                        type: isUrgent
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

  Future<void> _showExportCsvSheet(
    BuildContext context, {
    required SyncViewModel syncVm,
    required bool canExportAudit,
  }) async {
    final chosen = await showGlassBottomSheet<CsvExportType>(
      context: context,
      builder: (ctx) => Padding(
        padding: AppSpacing.paddingMd,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Export Workspace CSV',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Read-only CSV report with formula-injection neutralization.',
              style: Theme.of(ctx).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            ListTile(
              leading: const Icon(Icons.inventory_2_outlined),
              title: const Text('Inventory Balances (CSV)'),
              subtitle: const Text('SKUs, locations, batches, on-hand & available'),
              onTap: () => Navigator.of(ctx).pop(CsvExportType.balances),
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Stock Transactions (CSV)'),
              subtitle: const Text('Append-only stock ledger history'),
              onTap: () => Navigator.of(ctx).pop(CsvExportType.transactions),
            ),
            if (canExportAudit)
              ListTile(
                leading: const Icon(Icons.verified_user_outlined),
                title: const Text('Audit Logs (CSV)'),
                subtitle: const Text('OWNER / ADMIN governance audit trail'),
                onTap: () => Navigator.of(ctx).pop(CsvExportType.audit),
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
    if (chosen == null || !context.mounted) return;

    try {
      final result = await syncVm.exportWorkspaceCsv(
        type: chosen,
        allowAuditExport: canExportAudit,
      );
      if (!context.mounted) return;
      final previewLines = result.csvContent
          .split(RegExp(r'\r?\n'))
          .take(8)
          .join('\n');
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('${chosen.displayLabel} Exported'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Source: ${result.fromServer ? 'Live Server API' : 'Local Offline Snapshot'} • ${result.rowCount} row(s)',
                ),
                const SizedBox(height: 6),
                Text(
                  'Saved to:\n${result.savedFilePath}',
                  style: Theme.of(ctx).textTheme.labelSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SelectableText(
                    previewLines,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: result.csvContent));
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Copied ${result.filename} to clipboard.')),
                );
              },
              child: const Text('Copy CSV'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: ${formatUserError(e)}')),
      );
    }
  }
}
