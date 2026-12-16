/// Product Catalog, Unified Inventory Balance, Locations & Batch Management View.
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
import 'facility_locator_sheet.dart';
import 'product_detail_sheet.dart';

class InventoryView extends StatefulWidget {
  const InventoryView({super.key});

  @override
  State<InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<InventoryView> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthWorkspaceViewModel>();
    final invVm = context.watch<InventoryViewModel>();
    final syncVm = context.read<SyncViewModel>();
    final products = invVm.filteredProducts;
    final categories = invVm.categories;
    final readOnly = authVm.isWorkspaceReadOnly;
    final canManageCatalog =
        !readOnly && authVm.effectiveRole.isManagerOrHigher;

    return RefreshIndicator(
      onRefresh: () async {
        await invVm.refresh();
        await syncVm.refresh();
      },
      child: ListView(
        padding: AppSpacing.paddingMd,
        children: [
          GlassSectionHeader(
            title: 'Products & Inventory',
            subtitle:
                '${invVm.allProducts.length} SKUs • ${invVm.warehouses.length} Warehouses • ${invVm.locations.length} Locations',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'GPS Facility Map',
                  icon: const Icon(Icons.map_outlined),
                  onPressed: () => showFacilityLocatorSheet(context),
                ),
                if (readOnly)
                  const StatusChip(
                    label: 'Read-Only',
                    type: StatusChipType.warning,
                  )
                else if (canManageCatalog)
                  GlassButton(
                    label: 'Add SKU',
                    icon: Icons.add,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onPressed: () => showCreateProductSheet(context),
                  )
                else
                  const StatusChip(
                    label: 'View Only',
                    type: StatusChipType.info,
                  ),
              ],
            ),
          ),
          if (canManageCatalog) ...[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                GlassButton(
                  label: 'Warehouse',
                  icon: Icons.warehouse_outlined,
                  isPrimary: false,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  onPressed: () => showCreateWarehouseSheet(context),
                ),
                GlassButton(
                  label: 'Location (GPS)',
                  icon: Icons.add_location_alt_outlined,
                  isPrimary: false,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  onPressed: () => showCreateLocationSheet(context),
                ),
                GlassButton(
                  label: 'Category',
                  icon: Icons.create_new_folder_outlined,
                  isPrimary: false,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  onPressed: () => showCreateCategorySheet(context),
                ),
              ],
            ),
          ],
          if (invVm.isLoading) ...[
            const SizedBox(height: AppSpacing.sm),
            const LinearProgressIndicator(minHeight: 3),
          ],
          if (invVm.errorMessage != null) ...[
            const SizedBox(height: AppSpacing.sm),
            GlassErrorBanner(
              message: invVm.errorMessage!,
              onDismiss: invVm.clearError,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _searchCtrl,
            label: 'Search SKU, Name, or Barcode',
            prefixIcon: Icons.search_rounded,
            onChanged: invVm.setSearchQuery,
            suffixIcon: invVm.searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchCtrl.clear();
                      invVm.setSearchQuery('');
                    },
                  )
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterPill(
                  label: 'All',
                  selected: invVm.filterMode == InventoryFilterMode.all,
                  onTap: () => invVm.setFilterMode(InventoryFilterMode.all),
                ),
                const SizedBox(width: AppSpacing.xs),
                _FilterPill(
                  label: 'Low Stock (${invVm.lowStockProducts.length})',
                  selected: invVm.filterMode == InventoryFilterMode.lowStock,
                  onTap: () =>
                      invVm.setFilterMode(InventoryFilterMode.lowStock),
                ),
                const SizedBox(width: AppSpacing.xs),
                _FilterPill(
                  label:
                      'Expiring / QA (${invVm.productsWithBatchAlerts.length})',
                  selected:
                      invVm.filterMode == InventoryFilterMode.expiringSoon,
                  onTap: () =>
                      invVm.setFilterMode(InventoryFilterMode.expiringSoon),
                ),
                const SizedBox(width: AppSpacing.xs),
                _FilterPill(
                  label: 'Batch Tracked',
                  selected:
                      invVm.filterMode == InventoryFilterMode.batchTracked,
                  onTap: () =>
                      invVm.setFilterMode(InventoryFilterMode.batchTracked),
                ),
                const SizedBox(width: AppSpacing.xs),
                _FilterPill(
                  label: 'Non-Batched',
                  selected: invVm.filterMode == InventoryFilterMode.nonBatched,
                  onTap: () =>
                      invVm.setFilterMode(InventoryFilterMode.nonBatched),
                ),
                const SizedBox(width: AppSpacing.xs),
                _FilterPill(
                  label: 'Archived (${invVm.archivedProducts.length})',
                  selected: invVm.filterMode == InventoryFilterMode.archived,
                  onTap: () =>
                      invVm.setFilterMode(InventoryFilterMode.archived),
                ),
              ],
            ),
          ),
          if (categories.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: invVm.selectedCategoryId,
              decoration: const InputDecoration(
                labelText: 'Filter by Category',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All Categories'),
                ),
                ...categories.map(
                  (c) => DropdownMenuItem<String?>(
                    value: c.id,
                    child: Text(c.name),
                  ),
                ),
              ],
              onChanged: invVm.setSelectedCategory,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (products.isEmpty)
            GlassEmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'No Matching Products',
              message:
                  'Adjust your search filter or create a new SKU in this workspace.',
              actionLabel: readOnly ? null : 'Create Product',
              onAction: readOnly ? null : () => showCreateProductSheet(context),
            )
          else
            ...products.map((product) {
              final onHand = invVm.totalOnHandScaled(product.id);
              final reserved = invVm.totalReservedScaled(product.id);
              final isLow = invVm.isProductLowStock(product);
              final cat = invVm.categoryById(product.categoryId);
              final balCount = invVm.balancesForProduct(product.id).length;
              final activePacks = product.packagingConfigs
                  .where((p) => p.isActive)
                  .length;
              final urgentBatch = invVm.mostUrgentAlertBatch(product.id);
              final nowUtc = DateTime.now().toUtc();
              final urgentExpired = urgentBatch?.isExpired(nowUtc) ?? false;
              final urgentQuarantined =
                  urgentBatch?.status == PhysicalBatchStatus.quarantined;
              final urgentDaysLeft = urgentBatch?.expiryDate != null
                  ? urgentBatch!.expiryDate!.toUtc().difference(nowUtc).inDays
                  : null;

              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: GlassCard(
                  onTap: () => showProductDetailSheet(context, product.id),
                  padding: AppSpacing.paddingMd,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${product.sku}'
                                  '${cat != null ? ' • ${cat.name}' : ''}',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                          StatusChip(
                            label:
                                '${formatScaledQuantity(onHand)} ${product.unitConfig.baseUomCode}',
                            type: isLow
                                ? StatusChipType.warning
                                : StatusChipType.fresh,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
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
                            label: product.isBatchTracked
                                ? 'Batch Tracked'
                                : 'Non-Batched',
                            type: StatusChipType.info,
                            icon: product.isBatchTracked
                                ? Icons.qr_code_scanner_outlined
                                : Icons.inventory_outlined,
                          ),
                          if (reserved > 0)
                            StatusChip(
                              label:
                                  'Reserved: ${formatScaledQuantity(reserved)}',
                              type: StatusChipType.warning,
                              icon: Icons.bookmark_outline,
                            ),
                          if (activePacks > 0)
                            StatusChip(
                              label: '$activePacks Pack Config(s)',
                              type: StatusChipType.info,
                              icon: Icons.layers_outlined,
                            ),
                          if (isLow)
                            const StatusChip(
                              label: 'Low Stock',
                              type: StatusChipType.warning,
                              icon: Icons.warning_amber_rounded,
                            ),
                          if (urgentBatch != null)
                            StatusChip(
                              label: urgentExpired
                                  ? 'Expired Lot'
                                  : urgentQuarantined
                                  ? 'Quarantined'
                                  : urgentDaysLeft != null && urgentDaysLeft <= 0
                                  ? 'Expires Today'
                                  : 'Exp in ${urgentDaysLeft ?? 0}d',
                              type:
                                  urgentExpired ||
                                      urgentQuarantined ||
                                      (urgentDaysLeft != null &&
                                          urgentDaysLeft <= 7)
                                  ? StatusChipType.danger
                                  : StatusChipType.warning,
                              icon: urgentQuarantined
                                  ? Icons.gpp_bad_outlined
                                  : Icons.event_busy_outlined,
                            ),
                          StatusChip(
                            label: '$balCount Location Row(s)',
                            type: StatusChipType.info,
                            icon: Icons.place_outlined,
                          ),
                        ],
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

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}
