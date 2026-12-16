/// Adaptive Liquid Glass Product Detail Bottom Sheet.
/// Displays Product edit action, ProductUnitConfiguration & Group B Packaging,
/// Unified InventoryBalance per StorageLocation, and PhysicalBatch D05 Quarantine controls.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/domain/lifecycle_models.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/domain_entities.dart';
import '../../viewmodels/auth_workspace_viewmodel.dart';
import '../../viewmodels/inventory_viewmodel.dart';
import '../../viewmodels/sync_viewmodel.dart';
import '../../views/components/glass_button.dart';
import '../../views/components/glass_card.dart';
import '../../views/components/glass_ui_kit.dart';
import '../../views/components/status_chip.dart';
import 'catalog_form_sheets.dart';

Future<void> showProductDetailSheet(
  BuildContext context,
  String productId,
) async {
  await showGlassBottomSheet<void>(
    context: context,
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (ctx, scrollController) => _ProductDetailContent(
        productId: productId,
        scrollController: scrollController,
      ),
    ),
  );
}

class _ProductDetailContent extends StatelessWidget {
  final String productId;
  final ScrollController scrollController;

  const _ProductDetailContent({
    required this.productId,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final invVm = context.watch<InventoryViewModel>();
    final authVm = context.watch<AuthWorkspaceViewModel>();
    final syncVm = context.watch<SyncViewModel>();
    final product = invVm.productById(productId);
    if (product == null) {
      return const Padding(
        padding: AppSpacing.paddingLg,
        child: Text('Product no longer available.'),
      );
    }

    final balances = invVm.balancesForProduct(product.id);
    final batches = invVm.batchesForProduct(product.id);
    final totalScaled = invVm.totalOnHandScaled(product.id);
    final readOnly = authVm.isWorkspaceReadOnly;
    final canManageCatalog =
        !readOnly && authVm.effectiveRole.isManagerOrHigher;
    final activePackaging = product.packagingConfigs
        .where((p) => p.isActive)
        .toList();

    return ListView(
      controller: scrollController,
      padding: AppSpacing.paddingMd,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            decoration: BoxDecoration(
              color: Theme.of(context).dividerColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'SKU: ${product.sku}'
                    '${product.primaryBarcode != null ? ' • Barcode: ${product.primaryBarcode}' : ''}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            if (canManageCatalog)
              IconButton(
                tooltip: 'Edit Product',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => showEditProductSheet(context, product),
              ),
            StatusChip(
              label:
                  '${formatScaledQuantity(totalScaled)} ${product.unitConfig.baseUomCode}',
              type: invVm.isProductLowStock(product)
                  ? StatusChipType.warning
                  : StatusChipType.fresh,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            if (product.isArchived)
              const StatusChip(
                label: 'ARCHIVED',
                type: StatusChipType.warning,
                icon: Icons.archive_outlined,
              ),
            StatusChip(
              label:
                  'Base: ${product.unitConfig.baseUomCode} (${product.unitConfig.dimension.name.toUpperCase()})',
              type: StatusChipType.info,
              icon: Icons.straighten_outlined,
            ),
            StatusChip(
              label: product.isBatchTracked ? 'Batch Tracked' : 'Non-Batched',
              type: product.isBatchTracked
                  ? StatusChipType.info
                  : StatusChipType.fresh,
              icon: product.isBatchTracked
                  ? Icons.qr_code_scanner_outlined
                  : Icons.layers_clear_outlined,
            ),
            StatusChip(
              label: product.fractionalPolicy.allowFractional
                  ? 'Fractional (${product.fractionalPolicy.maxDecimalPlaces} dp)'
                  : 'Whole Units Only',
              type: StatusChipType.info,
              icon: Icons.calculate_outlined,
            ),
          ],
        ),
        if (canManageCatalog) ...[
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: GlassButton(
              label: product.isArchived ? 'Restore Product' : 'Archive Product',
              icon: product.isArchived
                  ? Icons.unarchive_outlined
                  : Icons.archive_outlined,
              isPrimary: false,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              onPressed: () async {
                final nextArchived = !product.isArchived;
                final confirmed = await showGlassConfirmDialog(
                  context: context,
                  title: nextArchived ? 'Archive Product?' : 'Restore Product?',
                  message: nextArchived
                      ? 'Soft-archive ${product.sku} (${product.name})? Historical stock ledger entries and balances remain preserved (OPEN-PC-06).'
                      : 'Restore ${product.sku} (${product.name}) to ACTIVE catalog status?',
                  confirmLabel: nextArchived ? 'Archive' : 'Restore',
                  isDestructive: nextArchived,
                );
                if (!confirmed) return;
                final err = await invVm.updateProduct(
                  productId: product.id,
                  isArchived: nextArchived,
                  actorDisplayName: authVm.currentUser.displayName,
                  actorRole: authVm.effectiveRole,
                );
                await syncVm.refresh();
                await authVm.refresh();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      err ??
                          (nextArchived
                              ? 'Archived ${product.sku} (queued for sync).'
                              : 'Restored ${product.sku} to ACTIVE (queued for sync).'),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        GlassSectionHeader(
          title: 'Units & Packaging (Group B Option B)',
          subtitle:
              'Physical conversions & ProductPackagingConfiguration anchored to base unit',
          trailing: readOnly
              ? null
              : TextButton.icon(
                  onPressed: () => showAddPackagingSheet(context, product),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Pack'),
                ),
        ),
        const SizedBox(height: AppSpacing.xs),
        GlassCard(
          padding: AppSpacing.paddingSm,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Base Unit: 1 ${product.unitConfig.baseUomCode} (canonical 1,000,000 scale)',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              ...product.physicalConversions.map(
                (uc) => Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Physical: 1 ${uc.sourceUomCode} = ${uc.ratio} ${uc.targetUomCode} (v${uc.version})',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
              ),
              if (activePackaging.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'No packaging configurations defined.',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                )
              else
                ...activePackaging.map(
                  (pkg) => Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Packaging: 1 ${pkg.packageCode} = ${pkg.baseRatio} ${product.unitConfig.baseUomCode}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        StatusChip(
                          label: 'v${pkg.version}',
                          type: StatusChipType.info,
                          icon: Icons.layers_outlined,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const GlassSectionHeader(
          title: 'Unified Inventory Balances (Group A)',
          subtitle: 'Location-scoped rows (batched or non-batched per policy)',
        ),
        const SizedBox(height: AppSpacing.xs),
        if (balances.isEmpty)
          GlassCard(
            padding: AppSpacing.paddingMd,
            child: Text(
              'Zero on-hand stock recorded across locations. Post a Stock In movement to receive inventory.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          ...balances.map((bal) {
            final loc = invVm.locationById(bal.locationId);
            final batch = invVm.batchById(bal.physicalBatchId);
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
                            loc?.name ?? bal.locationId,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          Text(
                            batch != null
                                ? 'Batch: ${batch.batchNumber} (${batch.status.name.toUpperCase()})'
                                : 'Non-batched balance (physical_batch_id = NULL)',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          if (bal.reservedQuantityScaled > 0)
                            Text(
                              'Reserved: ${formatScaledQuantity(bal.reservedQuantityScaled)} '
                              '• Available: ${formatScaledQuantity(bal.availableQuantityScaled)}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                        ],
                      ),
                    ),
                    StatusChip(
                      label:
                          '${formatScaledQuantity(bal.quantityScaled)} ${product.unitConfig.baseUomCode}',
                      type: StatusChipType.fresh,
                    ),
                  ],
                ),
              ),
            );
          }),
        if (product.isBatchTracked) ...[
          const SizedBox(height: AppSpacing.lg),
          GlassSectionHeader(
            title: 'Physical Batches & Quarantine (D05)',
            subtitle:
                'Quarantined batches cannot be allocated for standard stock-out or transfer',
            trailing: readOnly
                ? null
                : TextButton.icon(
                    onPressed: () => showCreateBatchSheet(context, product),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Lot'),
                  ),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (batches.isEmpty)
            GlassCard(
              padding: AppSpacing.paddingMd,
              child: Text(
                'No PhysicalBatches registered yet. Create a batch before receiving stock.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          else
            ...batches.map((b) {
              final isQuarantined = b.status == PhysicalBatchStatus.quarantined;
              final canToggle =
                  !readOnly && authVm.effectiveRole.isManagerOrHigher;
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
                              b.batchNumber,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                            Text(
                              'Expiry: ${b.expiryDate?.toIso8601String().split("T").first ?? "No expiry"}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      StatusChip(
                        label: b.status.name.toUpperCase(),
                        type: isQuarantined
                            ? StatusChipType.danger
                            : StatusChipType.fresh,
                      ),
                      if (canToggle) ...[
                        const SizedBox(width: AppSpacing.xs),
                        GlassButton(
                          label: isQuarantined ? 'Release' : 'Quarantine',
                          isPrimary: false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          onPressed: () async {
                            final nextStatus = isQuarantined
                                ? PhysicalBatchStatus.active
                                : PhysicalBatchStatus.quarantined;
                            final err = await invVm.setBatchStatus(
                              batchId: b.id,
                              status: nextStatus,
                              actorDisplayName: authVm.currentUser.displayName,
                              actorRole: authVm.effectiveRole,
                            );
                            await syncVm.refresh();
                            await authVm.refresh();
                            if (err != null && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(err)),
                              );
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}
