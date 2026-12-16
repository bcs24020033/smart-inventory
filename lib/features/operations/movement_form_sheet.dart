/// Adaptive Liquid Glass Modal Sheets for Stock Movements (Stock In/Out/Adjust/Disposal),
/// D06 Inventory Reservations, and Partial/Full Transaction Reversals (D07).
/// Remediates AUD-HIGH-07 (proper StatefulWidgets with dispose()).
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/domain/rbac_policy.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/repositories/inventory_repository_contract.dart';
import '../../models/domain_entities.dart';
import '../../viewmodels/auth_workspace_viewmodel.dart';
import '../../viewmodels/inventory_viewmodel.dart';
import '../../viewmodels/operations_viewmodel.dart';
import '../../viewmodels/sync_viewmodel.dart';
import '../../views/components/glass_button.dart';
import '../../views/components/glass_ui_kit.dart';
import '../../views/components/status_chip.dart';

Future<void> showStockMovementSheet(
  BuildContext context, {
  required StockTransactionType initialType,
}) async {
  final invVm = context.read<InventoryViewModel>();
  if (invVm.allProducts.isEmpty || invVm.locations.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Create at least one Product and Storage Location first.'),
      ),
    );
    return;
  }

  await showGlassBottomSheet<void>(
    context: context,
    builder: (_) => _StockMovementSheet(initialType: initialType),
  );
}

Future<void> showReversalSheet(
  BuildContext context,
  StockTransactionRecord tx,
) async {
  await showGlassBottomSheet<void>(
    context: context,
    builder: (_) => _ReversalSheet(tx: tx),
  );
}

Future<void> showCreateReservationSheet(BuildContext context) async {
  final invVm = context.read<InventoryViewModel>();
  if (invVm.allProducts.isEmpty || invVm.locations.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Create at least one Product and Storage Location first.'),
      ),
    );
    return;
  }
  await showGlassBottomSheet<void>(
    context: context,
    builder: (_) => const _CreateReservationSheet(),
  );
}

class _StockMovementSheet extends StatefulWidget {
  final StockTransactionType initialType;

  const _StockMovementSheet({required this.initialType});

  @override
  State<_StockMovementSheet> createState() => _StockMovementSheetState();
}

class _StockMovementSheetState extends State<_StockMovementSheet> {
  late StockTransactionType _selectedType;
  late ProductItem _selectedProduct;
  late String _selectedLocationId;
  late List<MovementUnitChoice> _unitChoices;
  late MovementUnitChoice _selectedUnit;
  late List<PhysicalBatchItem> _batches;
  String? _selectedBatchId;

  final _qtyCtrl = TextEditingController(text: '1');
  final _reasonCtrl = TextEditingController();
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final invVm = context.read<InventoryViewModel>();
    _selectedType = widget.initialType;
    _selectedProduct = invVm.allProducts.first;
    _selectedLocationId = invVm.locations.first.id;
    _unitChoices = invVm.unitChoicesForProduct(_selectedProduct);
    _selectedUnit = _unitChoices.first;
    _batches = invVm.batchesForProduct(_selectedProduct.id);
    _selectedBatchId = _batches.isNotEmpty ? _batches.first.id : null;
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _reasonCtrl.dispose();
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

    final previewScaled = opsVm.previewCanonicalScaled(
      decimalInput: _qtyCtrl.text,
      product: _selectedProduct,
      unitChoice: _selectedUnit,
    );
    final isDisposal =
        _selectedType == StockTransactionType.disposalRequest ||
        _selectedType == StockTransactionType.disposalPosted;
    final canDirectDispose = authVm
        .checkPermission(ConfirmedPermission.disposalApproveAndExecute)
        .allowed;

    return SingleChildScrollView(
      padding: AppSpacing.paddingMd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Post Stock Movement',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Exact scaled-integer conversion (D14-D16) with immutable TransactionUnitSnapshot (D11).',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          DropdownButtonFormField<StockTransactionType>(
            isExpanded: true,
            initialValue: _selectedType,
            decoration: const InputDecoration(labelText: 'Operation Type'),
            items: [
              const DropdownMenuItem(
                value: StockTransactionType.stockIn,
                child: Text('Stock In (Receive)'),
              ),
              const DropdownMenuItem(
                value: StockTransactionType.stockOut,
                child: Text('Stock Out (Issue / Deduct)'),
              ),
              const DropdownMenuItem(
                value: StockTransactionType.adjustment,
                child: Text('Stock Adjustment (+/-)'),
              ),
              DropdownMenuItem(
                value: canDirectDispose
                    ? StockTransactionType.disposalPosted
                    : StockTransactionType.disposalRequest,
                child: Text(
                  canDirectDispose
                      ? 'Disposal (Execute Now — RBAC-02)'
                      : 'Disposal Request (Needs Manager Approval — RBAC-02)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _selectedType = v);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _selectedProduct.id,
            decoration: const InputDecoration(labelText: 'Product'),
            items: products
                .map(
                  (p) => DropdownMenuItem(
                    value: p.id,
                    child: Text('${p.sku} — ${p.name}'),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v == null) return;
              final nextProd = products.firstWhere((p) => p.id == v);
              final nextChoices = invVm.unitChoicesForProduct(nextProd);
              final nextBatches = invVm.batchesForProduct(nextProd.id);
              setState(() {
                _selectedProduct = nextProd;
                _unitChoices = nextChoices;
                _selectedUnit = nextChoices.first;
                _batches = nextBatches;
                _selectedBatchId = nextBatches.isNotEmpty
                    ? nextBatches.first.id
                    : null;
              });
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            initialValue: _selectedLocationId,
            decoration: const InputDecoration(labelText: 'Storage Location'),
            items: locations
                .map(
                  (l) => DropdownMenuItem(
                    value: l.id,
                    child: Text('${l.code} — ${l.name}'),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedLocationId = v);
            },
          ),
          if (_selectedProduct.isBatchTracked) ...[
            const SizedBox(height: AppSpacing.sm),
            if (_batches.isEmpty)
              const GlassErrorBanner(
                isWarning: true,
                message:
                    'This batch-tracked product has no PhysicalBatches. Create a lot in Catalog first.',
              )
            else
              DropdownButtonFormField<String>(
                initialValue: _selectedBatchId,
                decoration: const InputDecoration(
                  labelText: 'PhysicalBatch (Required — Group A)',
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
          DropdownButtonFormField<MovementUnitChoice>(
            initialValue: _selectedUnit,
            decoration: const InputDecoration(
              labelText: 'Input Unit / Packaging (Group B)',
            ),
            items: _unitChoices
                .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedUnit = v);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _qtyCtrl,
            label: _selectedType == StockTransactionType.adjustment
                ? 'Quantity (+/-)'
                : 'Quantity',
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              const Text('Canonical Base Preview: '),
              StatusChip(
                label: previewScaled != null
                    ? '${formatScaledQuantity(previewScaled)} ${_selectedProduct.unitConfig.baseUomCode}'
                    : 'Invalid / Inexact (D16/D21)',
                type: previewScaled != null
                    ? StatusChipType.fresh
                    : StatusChipType.danger,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _reasonCtrl,
            label: 'Reason / Reference Note',
            hint: isDisposal
                ? 'e.g. Damaged / expired stock disposal'
                : 'e.g. Supplier PO or Order #',
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: isDisposal && !canDirectDispose
                ? 'Submit Disposal Request'
                : 'Post Movement',
            icon: Icons.check_circle_outline,
            onPressed: () async {
              final err = await opsVm.postMovement(
                type: _selectedType,
                locationId: _selectedLocationId,
                productId: _selectedProduct.id,
                physicalBatchId: _selectedProduct.isBatchTracked
                    ? _selectedBatchId
                    : null,
                decimalQuantityText: _qtyCtrl.text,
                unitChoice: _selectedUnit,
                actorUserId: authVm.currentUser.id,
                actorDisplayName: authVm.currentUser.displayName,
                actorRole: authVm.effectiveRole,
                reason: _reasonCtrl.text,
              );
              if (!mounted) return;
              if (err != null) {
                setState(() => _errorText = err);
                return;
              }
              await invVm.refresh();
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

class _ReversalSheet extends StatefulWidget {
  final StockTransactionRecord tx;

  const _ReversalSheet({required this.tx});

  @override
  State<_ReversalSheet> createState() => _ReversalSheetState();
}

class _ReversalSheetState extends State<_ReversalSheet> {
  late final TextEditingController _qtyCtrl;
  final _reasonCtrl = TextEditingController(text: 'Correction reversal');
  late final int _remainingScaled;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final opsVm = context.read<OperationsViewModel>();
    final alreadyReversed = opsVm.alreadyReversedScaled(widget.tx.id);
    _remainingScaled =
        widget.tx.absoluteCanonicalQuantityScaled - alreadyReversed;
    _qtyCtrl = TextEditingController(
      text: formatScaledQuantity(_remainingScaled),
    );
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _reasonCtrl.dispose();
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
            'Partial / Full Reversal (D07)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Original: ${formatScaledQuantity(widget.tx.absoluteCanonicalQuantityScaled)} '
            '${widget.tx.unitSnapshot.baseUomCode} • Remaining reversible: '
            '${formatScaledQuantity(_remainingScaled)} ${widget.tx.unitSnapshot.baseUomCode}',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassTextField(
            controller: _qtyCtrl,
            label: 'Quantity to Reverse (${widget.tx.unitSnapshot.baseUomCode})',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _reasonCtrl,
            label: 'Reversal Reason',
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: 'Post Compensating Reversal',
            icon: Icons.undo_rounded,
            onPressed: () async {
              final err = await opsVm.postReversal(
                originalTransactionId: widget.tx.id,
                decimalQuantityText: _qtyCtrl.text,
                actorUserId: authVm.currentUser.id,
                actorDisplayName: authVm.currentUser.displayName,
                actorRole: authVm.effectiveRole,
                reason: _reasonCtrl.text,
              );
              if (!mounted) return;
              if (err != null) {
                setState(() => _errorText = err);
                return;
              }
              await invVm.refresh();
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

class _CreateReservationSheet extends StatefulWidget {
  const _CreateReservationSheet();

  @override
  State<_CreateReservationSheet> createState() =>
      _CreateReservationSheetState();
}

class _CreateReservationSheetState extends State<_CreateReservationSheet> {
  late ProductItem _selectedProduct;
  late String _selectedLocationId;
  late List<PhysicalBatchItem> _batches;
  String? _selectedBatchId;
  final _qtyCtrl = TextEditingController(text: '5');
  final _reasonCtrl = TextEditingController(text: 'Customer order hold');
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final invVm = context.read<InventoryViewModel>();
    _selectedProduct = invVm.allProducts.first;
    _selectedLocationId = invVm.locations.first.id;
    _batches = invVm.batchesForProduct(_selectedProduct.id);
    _selectedBatchId = _batches.isNotEmpty ? _batches.first.id : null;
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final invVm = context.read<InventoryViewModel>();
    final authVm = context.read<AuthWorkspaceViewModel>();
    final syncVm = context.read<SyncViewModel>();

    return SingleChildScrollView(
      padding: AppSpacing.paddingMd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Reserve Inventory (D06)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Soft-reserves stock so available quantity is protected from over-allocation.',
            style: Theme.of(context).textTheme.labelSmall,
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
            items: invVm.allProducts
                .map(
                  (p) => DropdownMenuItem(
                    value: p.id,
                    child: Text('${p.sku} — ${p.name}'),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v == null) return;
              final nextProd = invVm.allProducts.firstWhere((p) => p.id == v);
              final nextBatches = invVm.batchesForProduct(nextProd.id);
              setState(() {
                _selectedProduct = nextProd;
                _batches = nextBatches;
                _selectedBatchId = nextBatches.isNotEmpty
                    ? nextBatches.first.id
                    : null;
              });
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _selectedLocationId,
            decoration: const InputDecoration(labelText: 'Storage Location'),
            items: invVm.locations
                .map(
                  (l) => DropdownMenuItem(
                    value: l.id,
                    child: Text('${l.code} — ${l.name}'),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedLocationId = v);
            },
          ),
          if (_selectedProduct.isBatchTracked && _batches.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _selectedBatchId,
              decoration: const InputDecoration(labelText: 'PhysicalBatch'),
              items: _batches
                  .map(
                    (b) => DropdownMenuItem(
                      value: b.id,
                      child: Text(b.batchNumber),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _selectedBatchId = v),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _qtyCtrl,
            label: 'Quantity to Reserve (${_selectedProduct.unitConfig.baseUomCode})',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _reasonCtrl,
            label: 'Reservation Reference / Reason',
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: 'Confirm Reservation',
            icon: Icons.bookmark_added_outlined,
            onPressed: () async {
              final err = await invVm.createReservation(
                productId: _selectedProduct.id,
                locationId: _selectedLocationId,
                physicalBatchId: _selectedProduct.isBatchTracked
                    ? _selectedBatchId
                    : null,
                decimalQuantityText: _qtyCtrl.text,
                reason: _reasonCtrl.text,
                actorUserId: authVm.currentUser.id,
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
