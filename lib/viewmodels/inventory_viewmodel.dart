/// Inventory Catalog, Unified InventoryBalance (Group A Option A),
/// PhysicalBatch (D05), Packaging (Group B Option B), Warehouses/Locations,
/// D06 Reservations & Dashboard KPI ViewModel.
library;

import 'package:flutter/foundation.dart';

import '../core/domain/lifecycle_models.dart';
import '../core/domain/quantity_math.dart';
import '../core/domain/rbac_policy.dart';
import '../data/repositories/inventory_repository_contract.dart';
import '../models/domain_entities.dart';
import 'error_formatter.dart';

enum InventoryFilterMode {
  all,
  lowStock,
  expiringSoon,
  batchTracked,
  nonBatched,
  archived,
}

class InventoryViewModel extends ChangeNotifier {
  final IInventoryRepository _repository;

  String? _workspaceId;
  String _searchQuery = '';
  String? _selectedCategoryId;
  InventoryFilterMode _filterMode = InventoryFilterMode.all;
  bool _isLoading = false;
  String? _errorMessage;

  List<UnitOfMeasureItem> _globalUnits = const [];
  List<WarehouseItem> _warehouses = const [];
  List<StorageLocationItem> _locations = const [];
  List<CategoryItem> _categories = const [];
  List<ProductItem> _products = const [];
  List<PhysicalBatchItem> _batches = const [];
  List<InventoryBalanceItem> _balances = const [];
  List<InventoryReservationItem> _reservations = const [];

  InventoryViewModel({required this._repository});

  String? get workspaceId => _workspaceId;
  String get searchQuery => _searchQuery;
  String? get selectedCategoryId => _selectedCategoryId;
  InventoryFilterMode get filterMode => _filterMode;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> bindWorkspace(String? workspaceId) async {
    if (_workspaceId == workspaceId && _globalUnits.isNotEmpty) return;
    _workspaceId = workspaceId;
    _searchQuery = '';
    _selectedCategoryId = null;
    _filterMode = InventoryFilterMode.all;
    _errorMessage = null;
    await refresh();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(String? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void setFilterMode(InventoryFilterMode mode) {
    _filterMode = mode;
    notifyListeners();
  }

  Future<void> refresh() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _globalUnits = await _repository.getGlobalUnits();
      final wsId = _workspaceId;
      if (wsId == null) {
        _warehouses = const [];
        _locations = const [];
        _categories = const [];
        _products = const [];
        _batches = const [];
        _balances = const [];
        _reservations = const [];
      } else {
        _warehouses = await _repository.getWarehouses(wsId);
        _locations = await _repository.getLocations(wsId);
        _categories = await _repository.getCategories(wsId);
        _products = await _repository.getProducts(wsId);
        _batches = await _repository.getBatches(wsId);
        _balances = await _repository.getBalances(wsId);
        _reservations = await _repository.getReservations(wsId);
      }
    } catch (e) {
      _errorMessage = formatUserError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<UnitOfMeasureItem> get globalUnits => _globalUnits;
  List<WarehouseItem> get warehouses => _warehouses;
  List<StorageLocationItem> get locations => _locations;
  List<CategoryItem> get categories => _categories;
  List<ProductItem> get allProducts => _products;
  List<PhysicalBatchItem> get allBatches => _batches;
  List<InventoryBalanceItem> get allBalances => _balances;
  List<InventoryReservationItem> get reservations => _reservations;

  int totalOnHandScaled(String productId) {
    var sum = 0;
    for (final b in _balances) {
      if (b.productId == productId) {
        sum = QuantityMath.addChecked(sum, b.quantityScaled);
      }
    }
    return sum;
  }

  int totalReservedScaled(String productId) {
    var sum = 0;
    for (final b in _balances) {
      if (b.productId == productId) {
        sum = QuantityMath.addChecked(sum, b.reservedQuantityScaled);
      }
    }
    return sum;
  }

  int totalAvailableScaled(String productId) =>
      QuantityMath.subtractChecked(
        totalOnHandScaled(productId),
        totalReservedScaled(productId),
      );

  bool isProductLowStock(ProductItem product) =>
      !product.isArchived &&
      totalOnHandScaled(product.id) <= product.lowStockThresholdScaled;

  List<ProductItem> get lowStockProducts =>
      _products.where(isProductLowStock).toList(growable: false);

  List<ProductItem> get archivedProducts =>
      _products.where((p) => p.isArchived).toList(growable: false);

  List<PhysicalBatchItem> get expiringOrQuarantinedBatches {
    final now = DateTime.now().toUtc();
    return _batches
        .where(
          (b) =>
              b.status == PhysicalBatchStatus.quarantined ||
              b.isExpired(now) ||
              b.isExpiringSoon(now),
        )
        .toList(growable: false);
  }

  bool hasBatchAlert(String productId) {
    final alertIds = expiringOrQuarantinedBatches.map((b) => b.productId).toSet();
    return alertIds.contains(productId);
  }

  List<ProductItem> get productsWithBatchAlerts {
    final alertIds = expiringOrQuarantinedBatches.map((b) => b.productId).toSet();
    return _products
        .where((p) => !p.isArchived && alertIds.contains(p.id))
        .toList(growable: false);
  }

  /// Returns the highest-urgency batch alert for [productId]:
  /// expired > quarantined > soonest expiring within 30 days.
  PhysicalBatchItem? mostUrgentAlertBatch(String productId) {
    final now = DateTime.now().toUtc();
    final alerts = expiringOrQuarantinedBatches
        .where((b) => b.productId == productId)
        .toList();
    if (alerts.isEmpty) return null;
    alerts.sort((a, b) {
      int rank(PhysicalBatchItem item) {
        if (item.isExpired(now)) return 0;
        if (item.status == PhysicalBatchStatus.quarantined) return 1;
        return 2;
      }

      final rCmp = rank(a).compareTo(rank(b));
      if (rCmp != 0) return rCmp;
      final aExp = a.expiryDate ?? DateTime.utc(9999);
      final bExp = b.expiryDate ?? DateTime.utc(9999);
      return aExp.compareTo(bExp);
    });
    return alerts.first;
  }

  List<ProductItem> get filteredProducts {
    final q = _searchQuery.trim().toLowerCase();
    final alertProductIds = _filterMode == InventoryFilterMode.expiringSoon
        ? expiringOrQuarantinedBatches.map((b) => b.productId).toSet()
        : const <String>{};
    return _products.where((p) {
      if (_selectedCategoryId != null && p.categoryId != _selectedCategoryId) {
        return false;
      }
      switch (_filterMode) {
        case InventoryFilterMode.all:
          break;
        case InventoryFilterMode.lowStock:
          if (!isProductLowStock(p)) return false;
        case InventoryFilterMode.expiringSoon:
          if (p.isArchived || !alertProductIds.contains(p.id)) return false;
        case InventoryFilterMode.batchTracked:
          if (!p.isBatchTracked) return false;
        case InventoryFilterMode.nonBatched:
          if (p.isBatchTracked) return false;
        case InventoryFilterMode.archived:
          if (!p.isArchived) return false;
      }
      if (q.isNotEmpty) {
        final hay =
            '${p.sku} ${p.name} ${p.primaryBarcode ?? ''}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList(growable: false);
  }

  List<InventoryBalanceItem> balancesForProduct(String productId) =>
      _balances.where((b) => b.productId == productId).toList(growable: false);

  List<PhysicalBatchItem> batchesForProduct(String productId) =>
      _batches.where((b) => b.productId == productId).toList(growable: false);

  StorageLocationItem? locationById(String locationId) {
    for (final loc in _locations) {
      if (loc.id == locationId) return loc;
    }
    return null;
  }

  CategoryItem? categoryById(String? categoryId) {
    if (categoryId == null) return null;
    for (final c in _categories) {
      if (c.id == categoryId) return c;
    }
    return null;
  }

  ProductItem? productById(String productId) {
    for (final p in _products) {
      if (p.id == productId) return p;
    }
    return null;
  }

  PhysicalBatchItem? batchById(String? batchId) {
    if (batchId == null) return null;
    for (final b in _batches) {
      if (b.id == batchId) return b;
    }
    return null;
  }

  /// Builds valid input [MovementUnitChoice] options with explicit [sourceDimension]
  /// (AUD-MED-01 + Group B Option B).
  List<MovementUnitChoice> unitChoicesForProduct(ProductItem product) {
    final choices = <MovementUnitChoice>[
      MovementUnitChoice(
        label: '${product.unitConfig.baseUomCode} (Base)',
        unitCode: product.unitConfig.baseUomCode,
        isPackagingUnit: false,
        sourceDimension: product.unitConfig.dimension,
        ratio: RationalRatio.identity,
      ),
    ];
    for (final uc in product.physicalConversions.where((c) => c.isActive)) {
      choices.add(
        MovementUnitChoice(
          label: '${uc.sourceUomCode} (${uc.ratio} ${uc.targetUomCode})',
          unitCode: uc.sourceUomCode,
          isPackagingUnit: false,
          sourceDimension: uc.dimension,
          unitConversionId: uc.id,
          ratio: uc.ratio,
        ),
      );
    }
    for (final pkg in product.packagingConfigs.where((p) => p.isActive)) {
      choices.add(
        MovementUnitChoice(
          label:
              '${pkg.packageCode} (${pkg.baseRatio} ${product.unitConfig.baseUomCode})',
          unitCode: pkg.packageCode,
          isPackagingUnit: true,
          sourceDimension: product.unitConfig.dimension,
          packagingConfigId: pkg.id,
          ratio: pkg.baseRatio,
        ),
      );
    }
    return choices;
  }

  Future<String?> createWarehouse({
    required String code,
    required String name,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      await _repository.createWarehouse(
        workspaceId: wsId,
        code: code,
        name: name,
        actorUserId: actorUserId,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> createLocation({
    required String warehouseId,
    required String code,
    required String name,
    double? latitude,
    double? longitude,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      await _repository.createLocation(
        workspaceId: wsId,
        warehouseId: warehouseId,
        code: code,
        name: name,
        latitude: latitude,
        longitude: longitude,
        actorUserId: actorUserId,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> createCategory({
    required String name,
    String description = '',
    String? actorUserId,
    String actorDisplayName = 'System',
    WorkspaceRole actorRole = WorkspaceRole.owner,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      await _repository.createCategory(
        workspaceId: wsId,
        name: name,
        description: description,
        actorUserId: actorUserId,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> updateCategory({
    required String categoryId,
    String? name,
    String? description,
    bool? isArchived,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      await _repository.updateCategory(
        workspaceId: wsId,
        categoryId: categoryId,
        name: name,
        description: description,
        isArchived: isArchived,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> createProduct({
    required String sku,
    required String name,
    String? categoryId,
    String? primaryBarcode,
    required String baseUomId,
    required bool isBatchTracked,
    required ProductFractionalPolicy fractionalPolicy,
    required int lowStockThresholdScaled,
    String? actorUserId,
    String actorDisplayName = 'System',
    WorkspaceRole actorRole = WorkspaceRole.owner,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      await _repository.createProduct(
        workspaceId: wsId,
        sku: sku,
        name: name,
        categoryId: categoryId,
        primaryBarcode: primaryBarcode,
        baseUomId: baseUomId,
        isBatchTracked: isBatchTracked,
        fractionalPolicy: fractionalPolicy,
        lowStockThresholdScaled: lowStockThresholdScaled,
        actorUserId: actorUserId,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> updateProduct({
    required String productId,
    String? name,
    String? categoryId,
    String? primaryBarcode,
    int? lowStockThresholdScaled,
    bool? isArchived,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      await _repository.updateProduct(
        workspaceId: wsId,
        productId: productId,
        name: name,
        categoryId: categoryId,
        primaryBarcode: primaryBarcode,
        lowStockThresholdScaled: lowStockThresholdScaled,
        isArchived: isArchived,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> addPackagingConfiguration({
    required String productId,
    required String packageCode,
    required RationalRatio baseRatio,
    String actorDisplayName = 'System',
    WorkspaceRole actorRole = WorkspaceRole.owner,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      await _repository.addPackagingConfiguration(
        workspaceId: wsId,
        productId: productId,
        packageCode: packageCode,
        baseRatio: baseRatio,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> createBatch({
    required String productId,
    required String batchNumber,
    DateTime? expiryDate,
    String actorDisplayName = 'System',
    WorkspaceRole actorRole = WorkspaceRole.owner,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      await _repository.createBatch(
        workspaceId: wsId,
        productId: productId,
        batchNumber: batchNumber,
        expiryDate: expiryDate,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> setBatchStatus({
    required String batchId,
    required PhysicalBatchStatus status,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      await _repository.setBatchStatus(
        workspaceId: wsId,
        batchId: batchId,
        status: status,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> createReservation({
    required String productId,
    required String locationId,
    String? physicalBatchId,
    required String decimalQuantityText,
    required String reason,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      final qtyScaled = QuantityMath.parseExactDecimal(decimalQuantityText);
      await _repository.createReservation(
        workspaceId: wsId,
        productId: productId,
        locationId: locationId,
        physicalBatchId: physicalBatchId,
        quantityScaled: qtyScaled,
        reason: reason,
        actorUserId: actorUserId,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> releaseReservation({
    required String reservationId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      await _repository.releaseReservation(
        workspaceId: wsId,
        reservationId: reservationId,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }
}
