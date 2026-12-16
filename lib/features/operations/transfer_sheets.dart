/// Adaptive Liquid Glass Modal Sheets for Multi-Event Stock Transfers
/// (Create -> Ship -> Receive / Record Variance -> Approve Variance — D09/D19/D20).
/// Remediates AUD-HIGH-07 (proper StatefulWidgets with dispose()).
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../models/domain_entities.dart';
import '../../viewmodels/auth_workspace_viewmodel.dart';
import '../../viewmodels/inventory_viewmodel.dart';
import '../../viewmodels/operations_viewmodel.dart';
import '../../viewmodels/sync_viewmodel.dart';
import '../../views/components/glass_button.dart';
import '../../views/components/glass_ui_kit.dart';

Future<void> showCreateTransferSheet(BuildContext context) async {
  final invVm = context.read<InventoryViewModel>();
  if (invVm.allProducts.isEmpty || invVm.locations.length < 2) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'At least 1 Product and 2 Storage Locations are required for transfers.',
        ),
      ),
    );
    return;
  }
  await showGlassBottomSheet<void>(
    context: context,
    builder: (_) => const _CreateTransferSheet(),
  );
}

Future<void> showShipTransferSheet(
  BuildContext context,
  StockTransferRecord transfer,
) async {
  await showGlassBottomSheet<void>(
    context: context,
    builder: (_) => _ShipTransferSheet(transfer: transfer),
  );
}

Future<void> showReceiveTransferSheet(
  BuildContext context,
  StockTransferRecord transfer,
) async {
  await showGlassBottomSheet<void>(
    context: context,
    builder: (_) => _ReceiveTransferSheet(transfer: transfer),
  );
}

class _CreateTransferSheet extends StatefulWidget {
  const _CreateTransferSheet();

  @override
  State<_CreateTransferSheet> createState() => _CreateTransferSheetState();
}

class _CreateTransferSheetState extends State<_CreateTransferSheet> {
  late ProductItem _selectedProduct;
  late String _sourceLocId;
  late String _destLocId;
  late List<PhysicalBatchItem> _batches;
  String? _selectedBatchId;
  final _qtyCtrl = TextEditingController(text: '10');
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final invVm = context.read<InventoryViewModel>();
    _selectedProduct = invVm.allProducts.first;
    _sourceLocId = invVm.locations.first.id;
    _destLocId = invVm.locations[1].id;
    _batches = invVm.batchesForProduct(_selectedProduct.id);
    _selectedBatchId = _batches.isNotEmpty ? _batches.first.id : null;
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final invVm = context.read<InventoryViewModel>();
    final opsVm = context.read<OperationsViewModel>();
    final authVm = context.read<AuthWorkspaceViewModel>();
    final syncVm = context.read<SyncViewModel>();
    final products = invVm.allProducts;
    final locations = invVm.locations;

    return SingleChildScrollView(
      padding: AppSpacing.paddingMd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'New Multi-Event Transfer (D19)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _selectedProduct.id,
            decoration: const InputDecoration(labelText: 'Product'),
            items: products
                .map(
                  (p) => DropdownMenuItem(
                    value: p.id,
                    child: Text(
                      '${p.sku} — ${p.name}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v == null) return;
              final p = products.firstWhere((item) => item.id == v);
              final nextBatches = invVm.batchesForProduct(p.id);
              setState(() {
                _selectedProduct = p;
                _batches = nextBatches;
                _selectedBatchId = nextBatches.isNotEmpty
                    ? nextBatches.first.id
                    : null;
              });
            },
          ),
          if (_selectedProduct.isBatchTracked && _batches.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _selectedBatchId,
              decoration: const InputDecoration(
                labelText: 'PhysicalBatch (Active Only — D05)',
              ),
              items: _batches
                  .map(
                    (b) => DropdownMenuItem(
                      value: b.id,
                      child: Text(
                        '${b.batchNumber} (${b.status.name.toUpperCase()})',
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _selectedBatchId = v),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _sourceLocId,
            decoration: const InputDecoration(labelText: 'Source Location'),
            items: locations
                .map(
                  (l) => DropdownMenuItem(
                    value: l.id,
                    child: Text('${l.code} — ${l.name}'),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _sourceLocId = v);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _destLocId,
            decoration: const InputDecoration(
              labelText: 'Destination Location',
            ),
            items: locations
                .map(
                  (l) => DropdownMenuItem(
                    value: l.id,
                    child: Text('${l.code} — ${l.name}'),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _destLocId = v);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _qtyCtrl,
            label:
                'Requested Quantity (${_selectedProduct.unitConfig.baseUomCode})',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: 'Create Transfer',
            icon: Icons.local_shipping_outlined,
            onPressed: () async {
              final err = await opsVm.createTransfer(
                sourceLocationId: _sourceLocId,
                destinationLocationId: _destLocId,
                productId: _selectedProduct.id,
                physicalBatchId: _selectedProduct.isBatchTracked
                    ? _selectedBatchId
                    : null,
                decimalQuantityText: _qtyCtrl.text,
                actorDisplayName: authVm.currentUser.displayName,
                actorRole: authVm.effectiveRole,
              );
              if (!mounted) return;
              if (err != null) {
                setState(() => _errorText = err);
                return;
              }
              await syncVm.refresh();
              await authVm.refresh();
              if (!context.mounted) return;
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _ShipTransferSheet extends StatefulWidget {
  final StockTransferRecord transfer;

  const _ShipTransferSheet({required this.transfer});

  @override
  State<_ShipTransferSheet> createState() => _ShipTransferSheetState();
}

class _ShipTransferSheetState extends State<_ShipTransferSheet> {
  late final TextEditingController _qtyCtrl;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final remainingToShip =
        widget.transfer.requestedQuantityScaled -
        widget.transfer.shippedQuantityScaled;
    _qtyCtrl = TextEditingController(
      text: formatScaledQuantity(remainingToShip),
    );
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final opsVm = context.read<OperationsViewModel>();
    final invVm = context.read<InventoryViewModel>();
    final authVm = context.read<AuthWorkspaceViewModel>();
    final syncVm = context.read<SyncViewModel>();

    return Padding(
      padding: AppSpacing.paddingMd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Ship ${widget.transfer.referenceCode} (TRANSFER_OUT)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassTextField(
            controller: _qtyCtrl,
            label: 'Quantity to Ship',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: 'Confirm Shipment',
            icon: Icons.outbound_outlined,
            onPressed: () async {
              final err = await opsVm.shipTransfer(
                transferId: widget.transfer.id,
                decimalQuantityText: _qtyCtrl.text,
                actorUserId: authVm.currentUser.id,
                actorDisplayName: authVm.currentUser.displayName,
                actorRole: authVm.effectiveRole,
              );
              if (!mounted) return;
              if (err != null) {
                setState(() => _errorText = err);
                return;
              }
              await invVm.refresh();
              await syncVm.refresh();
              if (!context.mounted) return;
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _ReceiveTransferSheet extends StatefulWidget {
  final StockTransferRecord transfer;

  const _ReceiveTransferSheet({required this.transfer});

  @override
  State<_ReceiveTransferSheet> createState() => _ReceiveTransferSheetState();
}

class _ReceiveTransferSheetState extends State<_ReceiveTransferSheet> {
  late final TextEditingController _receiveCtrl;
  final _varianceCtrl = TextEditingController(text: '0');
  final _reasonCtrl = TextEditingController();
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _receiveCtrl = TextEditingController(
      text: formatScaledQuantity(widget.transfer.inTransitQuantityScaled),
    );
  }

  @override
  void dispose() {
    _receiveCtrl.dispose();
    _varianceCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final opsVm = context.read<OperationsViewModel>();
    final invVm = context.read<InventoryViewModel>();
    final authVm = context.read<AuthWorkspaceViewModel>();
    final syncVm = context.read<SyncViewModel>();
    final inTransit = widget.transfer.inTransitQuantityScaled;

    return SingleChildScrollView(
      padding: AppSpacing.paddingMd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Receive ${widget.transfer.referenceCode} (TRANSFER_IN)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'In transit: ${formatScaledQuantity(inTransit)} • '
            'Any recorded shortage requires MANAGER approval (D20).',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassTextField(
            controller: _receiveCtrl,
            label: 'Good Quantity Received',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _varianceCtrl,
            label: 'Shortage / Damage Variance (Optional — D20)',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _reasonCtrl,
            label: 'Variance Reason (If Variance > 0)',
            hint: 'e.g. Crushed carton in transit',
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: 'Confirm Receipt',
            icon: Icons.move_to_inbox_outlined,
            onPressed: () async {
              final err = await opsVm.receiveTransfer(
                transferId: widget.transfer.id,
                receiveDecimalText: _receiveCtrl.text,
                varianceDecimalText: _varianceCtrl.text,
                varianceReason: _reasonCtrl.text,
                actorUserId: authVm.currentUser.id,
                actorDisplayName: authVm.currentUser.displayName,
                actorRole: authVm.effectiveRole,
              );
              if (!mounted) return;
              if (err != null) {
                setState(() => _errorText = err);
                return;
              }
              await invVm.refresh();
              await syncVm.refresh();
              if (!context.mounted) return;
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}
