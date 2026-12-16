/// Adaptive Liquid Glass Modal Form Sheets for Product (Create/Edit), Category,
/// Warehouse/Location (with native GPS capture), Packaging (Group B Option B),
/// and PhysicalBatch (D05) creation.
/// Remediates AUD-HIGH-07 (every modal uses a StatefulWidget with dispose())
/// and AUD-HIGH-08 (complete catalog & location CRUD).
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/domain/quantity_math.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/domain_entities.dart';
import '../../services/device_features_service.dart';
import '../../services/http_rest_api_service.dart';
import '../../services/service_contracts.dart';
import '../../viewmodels/auth_workspace_viewmodel.dart';
import '../../viewmodels/error_formatter.dart';
import '../../viewmodels/inventory_viewmodel.dart';
import '../../viewmodels/sync_viewmodel.dart';
import '../../views/components/glass_button.dart';
import '../../views/components/glass_ui_kit.dart';

Future<void> showCreateProductSheet(BuildContext context) async {
  await showGlassBottomSheet<void>(
    context: context,
    builder: (_) => const _CreateProductSheet(),
  );
}

Future<void> showEditProductSheet(
  BuildContext context,
  ProductItem product,
) async {
  await showGlassBottomSheet<void>(
    context: context,
    builder: (_) => _EditProductSheet(product: product),
  );
}

Future<void> showCreateCategorySheet(BuildContext context) async {
  await showGlassBottomSheet<void>(
    context: context,
    builder: (_) => const _CreateCategorySheet(),
  );
}

Future<void> showCreateWarehouseSheet(BuildContext context) async {
  await showGlassBottomSheet<void>(
    context: context,
    builder: (_) => const _CreateWarehouseSheet(),
  );
}

Future<void> showCreateLocationSheet(BuildContext context) async {
  await showGlassBottomSheet<void>(
    context: context,
    builder: (_) => const _CreateLocationSheet(),
  );
}

Future<void> showAddPackagingSheet(
  BuildContext context,
  ProductItem product,
) async {
  await showGlassBottomSheet<void>(
    context: context,
    builder: (_) => _AddPackagingSheet(product: product),
  );
}

Future<void> showCreateBatchSheet(
  BuildContext context,
  ProductItem product,
) async {
  await showGlassBottomSheet<void>(
    context: context,
    builder: (_) => _CreateBatchSheet(product: product),
  );
}

class _CreateProductSheet extends StatefulWidget {
  const _CreateProductSheet();

  @override
  State<_CreateProductSheet> createState() => _CreateProductSheetState();
}

class _CreateProductSheetState extends State<_CreateProductSheet> {
  final _skuCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  final _thresholdCtrl = TextEditingController(text: '10');

  late String _selectedUomId;
  String? _selectedCatId;
  bool _isBatchTracked = false;
  bool _allowFractional = false;
  int _maxDecimalPlaces = 3;
  String? _capturedPhotoStatus;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final invVm = context.read<InventoryViewModel>();
    _selectedUomId = invVm.globalUnits.first.id;
    _selectedCatId = invVm.categories.isNotEmpty
        ? invVm.categories.first.id
        : null;
  }

  @override
  void dispose() {
    _skuCtrl.dispose();
    _nameCtrl.dispose();
    _barcodeCtrl.dispose();
    _thresholdCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final invVm = context.read<InventoryViewModel>();
    final authVm = context.read<AuthWorkspaceViewModel>();
    final syncVm = context.read<SyncViewModel>();
    final units = invVm.globalUnits;
    final categories = invVm.categories;

    return SingleChildScrollView(
      padding: AppSpacing.paddingMd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('New Product', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Select a global physical UOM (COUNT/MASS/VOLUME, D12) and Batch Tracking policy.',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassTextField(
            controller: _skuCtrl,
            label: 'SKU',
            hint: 'e.g. CLN-GLV-001',
            prefixIcon: Icons.qr_code_outlined,
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _nameCtrl,
            label: 'Product Name',
            hint: 'e.g. Nitrile Exam Gloves',
            prefixIcon: Icons.inventory_2_outlined,
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _barcodeCtrl,
            label: 'Primary Barcode (Optional)',
            prefixIcon: Icons.barcode_reader,
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _selectedUomId,
            decoration: const InputDecoration(
              labelText: 'Base Physical Unit (Global — D12)',
            ),
            items: units
                .map(
                  (u) => DropdownMenuItem(
                    value: u.id,
                    child: Text(
                      '${u.code} — ${u.name} (${u.dimension.name.toUpperCase()})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedUomId = v);
            },
          ),
          if (categories.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _selectedCatId,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Uncategorized'),
                ),
                ...categories.map(
                  (c) => DropdownMenuItem<String?>(
                    value: c.id,
                    child: Text(c.name),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => _selectedCatId = v),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _thresholdCtrl,
            label: 'Low Stock Alert Threshold',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            prefixIcon: Icons.notifications_active_outlined,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Batch / Lot Tracked (OPEN-INV-01)'),
            subtitle: const Text(
              'Requires PhysicalBatch on every InventoryBalance row',
            ),
            value: _isBatchTracked,
            onChanged: (v) => setState(() => _isBatchTracked = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Allow Fractional Quantities (D21)'),
            subtitle: Text(
              _allowFractional
                  ? 'Up to $_maxDecimalPlaces decimal place(s) in base unit'
                  : 'Whole integer quantities only (0 decimals)',
            ),
            value: _allowFractional,
            onChanged: (v) => setState(() => _allowFractional = v),
          ),
          if (_allowFractional) ...[
            const SizedBox(height: AppSpacing.xs),
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _maxDecimalPlaces,
              decoration: const InputDecoration(
                labelText: 'Max Decimal Places (D21: 1–6)',
              ),
              items: const [1, 2, 3, 4, 5, 6]
                  .map(
                    (d) => DropdownMenuItem<int>(
                      value: d,
                      child: Text('$d decimal place${d == 1 ? '' : 's'}'),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _maxDecimalPlaces = v);
              },
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  _capturedPhotoStatus ?? 'Product Photo: None attached',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  final deviceFeatures = context.read<DeviceFeaturesService>();
                  final api = context.read<IRestApiService>();
                  final wsId = authVm.activeWorkspace?.id;
                  final base64Photo = await deviceFeatures.capturePhotoBase64();
                  if (!mounted) return;
                  if (base64Photo == null || base64Photo.isEmpty) {
                    setState(
                      () => _capturedPhotoStatus =
                          'Camera unavailable or capture cancelled.',
                    );
                    return;
                  }
                  if (api is HttpRestApiService && wsId != null) {
                    try {
                      final res = await api.postJson(
                        workspaceId: wsId,
                        path: '/uploads/images',
                        body: {
                          'filename':
                              '${_skuCtrl.text.trim().isEmpty ? 'product' : _skuCtrl.text.trim()}.jpg',
                          'base64': base64Photo,
                        },
                        requireAuth: true,
                      );
                      if (!mounted) return;
                      final fileObj = res['file'] as Map?;
                      setState(
                        () => _capturedPhotoStatus =
                            'Uploaded: ${fileObj?['url'] ?? fileObj?['id'] ?? 'ok'}',
                      );
                      return;
                    } catch (_) {
                      // Fall back to local capture confirmation when offline
                    }
                  }
                  if (!mounted) return;
                  setState(
                    () => _capturedPhotoStatus =
                        'Photo captured locally (${base64Photo.length} chars)',
                  );
                },
                icon: const Icon(Icons.camera_alt_outlined, size: 16),
                label: const Text('Capture Photo'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: 'Create Product',
            icon: Icons.check_rounded,
            onPressed: () async {
              try {
                final threshold = QuantityMath.parseExactDecimal(
                  _thresholdCtrl.text.trim().isEmpty
                      ? '0'
                      : _thresholdCtrl.text,
                );
                final err = await invVm.createProduct(
                  sku: _skuCtrl.text,
                  name: _nameCtrl.text,
                  categoryId: _selectedCatId,
                  primaryBarcode: _barcodeCtrl.text,
                  baseUomId: _selectedUomId,
                  isBatchTracked: _isBatchTracked,
                  fractionalPolicy: ProductFractionalPolicy(
                    allowFractional: _allowFractional,
                    maxDecimalPlaces: _allowFractional ? _maxDecimalPlaces : 0,
                  ),
                  lowStockThresholdScaled: threshold,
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
              } catch (e) {
                if (mounted) setState(() => _errorText = formatUserError(e));
              }
            },
          ),
        ],
      ),
    );
  }
}

class _EditProductSheet extends StatefulWidget {
  final ProductItem product;

  const _EditProductSheet({required this.product});

  @override
  State<_EditProductSheet> createState() => _EditProductSheetState();
}

class _EditProductSheetState extends State<_EditProductSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _barcodeCtrl;
  late final TextEditingController _thresholdCtrl;
  String? _selectedCatId;
  String? _capturedPhotoStatus;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.product.name);
    _barcodeCtrl = TextEditingController(
      text: widget.product.primaryBarcode ?? '',
    );
    _thresholdCtrl = TextEditingController(
      text: formatScaledQuantity(widget.product.lowStockThresholdScaled),
    );
    _selectedCatId = widget.product.categoryId;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _barcodeCtrl.dispose();
    _thresholdCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final invVm = context.read<InventoryViewModel>();
    final authVm = context.read<AuthWorkspaceViewModel>();
    final syncVm = context.read<SyncViewModel>();
    final categories = invVm.categories;

    return SingleChildScrollView(
      padding: AppSpacing.paddingMd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Edit ${widget.product.sku}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassTextField(
            controller: _nameCtrl,
            label: 'Product Name',
            prefixIcon: Icons.inventory_2_outlined,
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _barcodeCtrl,
            label: 'Primary Barcode',
            prefixIcon: Icons.barcode_reader,
          ),
          if (categories.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _selectedCatId,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Uncategorized'),
                ),
                ...categories.map(
                  (c) => DropdownMenuItem<String?>(
                    value: c.id,
                    child: Text(c.name),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => _selectedCatId = v),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _thresholdCtrl,
            label: 'Low Stock Alert Threshold',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  _capturedPhotoStatus ?? 'Product Photo: Unchanged',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  final deviceFeatures = context.read<DeviceFeaturesService>();
                  final api = context.read<IRestApiService>();
                  final wsId = authVm.activeWorkspace?.id;
                  final base64Photo = await deviceFeatures.capturePhotoBase64();
                  if (!mounted) return;
                  if (base64Photo == null || base64Photo.isEmpty) {
                    setState(
                      () => _capturedPhotoStatus =
                          'Camera unavailable or capture cancelled.',
                    );
                    return;
                  }
                  if (api is HttpRestApiService && wsId != null) {
                    try {
                      final res = await api.postJson(
                        workspaceId: wsId,
                        path: '/uploads/images',
                        body: {
                          'filename': '${widget.product.sku}.jpg',
                          'base64': base64Photo,
                        },
                        requireAuth: true,
                      );
                      if (!mounted) return;
                      final fileObj = res['file'] as Map?;
                      setState(
                        () => _capturedPhotoStatus =
                            'Uploaded: ${fileObj?['url'] ?? fileObj?['id'] ?? 'ok'}',
                      );
                      return;
                    } catch (_) {
                      // Fall back to local capture confirmation when offline
                    }
                  }
                  if (!mounted) return;
                  setState(
                    () => _capturedPhotoStatus =
                        'Photo captured locally (${base64Photo.length} chars)',
                  );
                },
                icon: const Icon(Icons.camera_alt_outlined, size: 16),
                label: const Text('Capture Photo'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: 'Save Changes',
            icon: Icons.check_rounded,
            onPressed: () async {
              try {
                final threshold = QuantityMath.parseExactDecimal(
                  _thresholdCtrl.text.trim().isEmpty
                      ? '0'
                      : _thresholdCtrl.text,
                );
                final err = await invVm.updateProduct(
                  productId: widget.product.id,
                  name: _nameCtrl.text,
                  categoryId: _selectedCatId,
                  primaryBarcode: _barcodeCtrl.text,
                  lowStockThresholdScaled: threshold,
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
              } catch (e) {
                if (mounted) setState(() => _errorText = formatUserError(e));
              }
            },
          ),
        ],
      ),
    );
  }
}

class _CreateCategorySheet extends StatefulWidget {
  const _CreateCategorySheet();

  @override
  State<_CreateCategorySheet> createState() => _CreateCategorySheetState();
}

class _CreateCategorySheetState extends State<_CreateCategorySheet> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final invVm = context.read<InventoryViewModel>();
    final authVm = context.read<AuthWorkspaceViewModel>();
    final syncVm = context.read<SyncViewModel>();

    return Padding(
      padding: AppSpacing.paddingMd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('New Category', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassTextField(
            controller: _nameCtrl,
            label: 'Category Name',
            hint: 'e.g. Cold Chain PPE',
            prefixIcon: Icons.category_outlined,
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _descCtrl,
            label: 'Description (Optional)',
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: 'Save Category',
            icon: Icons.check_rounded,
            onPressed: () async {
              final err = await invVm.createCategory(
                name: _nameCtrl.text,
                description: _descCtrl.text,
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

class _CreateWarehouseSheet extends StatefulWidget {
  const _CreateWarehouseSheet();

  @override
  State<_CreateWarehouseSheet> createState() => _CreateWarehouseSheetState();
}

class _CreateWarehouseSheetState extends State<_CreateWarehouseSheet> {
  final _codeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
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
            'New Warehouse',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassTextField(
            controller: _codeCtrl,
            label: 'Warehouse Code',
            hint: 'e.g. WH-EAST',
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _nameCtrl,
            label: 'Warehouse Name',
            hint: 'e.g. East Distribution Center',
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: 'Create Warehouse',
            icon: Icons.warehouse_outlined,
            onPressed: () async {
              final err = await invVm.createWarehouse(
                code: _codeCtrl.text,
                name: _nameCtrl.text,
                actorUserId: authVm.currentUser.id,
                actorDisplayName: authVm.currentUser.displayName,
                actorRole: authVm.effectiveRole,
              );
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

class _CreateLocationSheet extends StatefulWidget {
  const _CreateLocationSheet();

  @override
  State<_CreateLocationSheet> createState() => _CreateLocationSheetState();
}

class _CreateLocationSheetState extends State<_CreateLocationSheet> {
  final _codeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  String? _warehouseId;
  double? _lat;
  double? _lng;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final warehouses = context.read<InventoryViewModel>().warehouses;
    if (warehouses.isNotEmpty) {
      _warehouseId = warehouses.first.id;
    }
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final invVm = context.read<InventoryViewModel>();
    final authVm = context.read<AuthWorkspaceViewModel>();
    final syncVm = context.read<SyncViewModel>();
    final deviceFeatures = context.read<DeviceFeaturesService>();
    final warehouses = invVm.warehouses;

    return SingleChildScrollView(
      padding: AppSpacing.paddingMd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'New Storage Location',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (warehouses.isNotEmpty)
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _warehouseId,
              decoration: const InputDecoration(labelText: 'Warehouse'),
              items: warehouses
                  .map(
                    (w) => DropdownMenuItem(
                      value: w.id,
                      child: Text('${w.code} — ${w.name}'),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _warehouseId = v),
            ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _codeCtrl,
            label: 'Location Code',
            hint: 'e.g. DOCK-B2',
            prefixIcon: Icons.place_outlined,
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _nameCtrl,
            label: 'Location Name',
            hint: 'e.g. Receiving Bay B2',
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  _lat != null && _lng != null
                      ? 'GPS: ${_lat!.toStringAsFixed(5)}, ${_lng!.toStringAsFixed(5)}'
                      : 'GPS Coordinates: Not tagged',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  final loc = await deviceFeatures.getCurrentLocation();
                  if (!mounted) return;
                  if (loc == null) {
                    setState(
                      () => _errorText =
                          'GPS unavailable or permission not granted on this device.',
                    );
                    return;
                  }
                  setState(() {
                    _lat = loc.latitude;
                    _lng = loc.longitude;
                    _errorText = null;
                  });
                },
                icon: const Icon(Icons.my_location_outlined, size: 16),
                label: const Text('Tag GPS'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: 'Create Location',
            icon: Icons.check_rounded,
            onPressed: () async {
              if (_warehouseId == null) {
                setState(() => _errorText = 'Select a parent warehouse first.');
                return;
              }
              final err = await invVm.createLocation(
                warehouseId: _warehouseId!,
                code: _codeCtrl.text,
                name: _nameCtrl.text,
                latitude: _lat,
                longitude: _lng,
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

class _AddPackagingSheet extends StatefulWidget {
  final ProductItem product;

  const _AddPackagingSheet({required this.product});

  @override
  State<_AddPackagingSheet> createState() => _AddPackagingSheetState();
}

class _AddPackagingSheetState extends State<_AddPackagingSheet> {
  final _codeCtrl = TextEditingController(text: 'CARTON');
  final _numCtrl = TextEditingController(text: '12');
  final _denCtrl = TextEditingController(text: '1');
  String? _errorText;

  @override
  void dispose() {
    _codeCtrl.dispose();
    _numCtrl.dispose();
    _denCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
            'Add Packaging Config (Group B)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Anchored to ${widget.product.sku} base unit (${widget.product.unitConfig.baseUomCode}) '
            'with exact rational ratio (D11/D14).',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassTextField(
            controller: _codeCtrl,
            label: 'Package Code',
            hint: 'BOX, CASE, PACK, PALLET',
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: GlassTextField(
                  controller: _numCtrl,
                  label: 'Numerator',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: GlassTextField(
                  controller: _denCtrl,
                  label: 'Denominator',
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: 'Save Packaging Config',
            icon: Icons.layers_outlined,
            onPressed: () async {
              try {
                final n = int.parse(_numCtrl.text.trim());
                final d = int.parse(_denCtrl.text.trim());
                final err = await invVm.addPackagingConfiguration(
                  productId: widget.product.id,
                  packageCode: _codeCtrl.text,
                  baseRatio: RationalRatio(numerator: n, denominator: d),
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
              } catch (e) {
                if (mounted) setState(() => _errorText = formatUserError(e));
              }
            },
          ),
        ],
      ),
    );
  }
}

class _CreateBatchSheet extends StatefulWidget {
  final ProductItem product;

  const _CreateBatchSheet({required this.product});

  @override
  State<_CreateBatchSheet> createState() => _CreateBatchSheetState();
}

class _CreateBatchSheetState extends State<_CreateBatchSheet> {
  final _lotCtrl = TextEditingController();
  DateTime? _expiryDate = DateTime.now().toUtc().add(const Duration(days: 180));
  String? _errorText;

  @override
  void dispose() {
    _lotCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
            'New PhysicalBatch (D05)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassTextField(
            controller: _lotCtrl,
            label: 'Batch / Lot Number',
            hint: 'e.g. LOT-2026-B205',
            prefixIcon: Icons.qr_code_scanner_outlined,
          ),
          const SizedBox(height: AppSpacing.sm),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Expiry Date'),
            subtitle: Text(
              _expiryDate?.toIso8601String().split('T').first ?? 'None',
            ),
            trailing: TextButton(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _expiryDate ?? DateTime.now(),
                  firstDate: DateTime(2024),
                  lastDate: DateTime(2035),
                );
                if (picked != null && mounted) {
                  setState(() => _expiryDate = picked.toUtc());
                }
              },
              child: const Text('Change'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: 'Create Batch',
            icon: Icons.add_circle_outline,
            onPressed: () async {
              final err = await invVm.createBatch(
                productId: widget.product.id,
                batchNumber: _lotCtrl.text,
                expiryDate: _expiryDate,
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
