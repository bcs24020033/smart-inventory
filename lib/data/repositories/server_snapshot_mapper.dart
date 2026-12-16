/// Maps `/api/v1/sync/pull` JSON payloads from the live Smart Inventory Node.js
/// backend into strongly-typed Flutter domain entities.
library;

import '../../core/domain/lifecycle_models.dart';
import '../../core/domain/quantity_math.dart';
import '../../core/domain/rbac_policy.dart';
import '../../models/domain_entities.dart';

class MappedServerSnapshot {
  final WorkspaceSummary? workspace;
  final List<UnitOfMeasureItem> units;
  final List<WarehouseItem> warehouses;
  final List<StorageLocationItem> locations;
  final List<CategoryItem> categories;
  final List<ProductItem> products;
  final List<PhysicalBatchItem> batches;
  final List<InventoryBalanceItem> balances;
  final List<InventoryReservationItem> reservations;
  final List<StockTransactionRecord> transactions;
  final List<StockTransferRecord> transfers;
  final List<WorkspaceMembershipItem> memberships;
  final List<CustomRoleItem> customRoles;
  final List<AuditLogEntry> auditLogs;
  final List<NotificationRecord> notifications;

  const MappedServerSnapshot({
    this.workspace,
    this.units = const [],
    this.warehouses = const [],
    this.locations = const [],
    this.categories = const [],
    this.products = const [],
    this.batches = const [],
    this.balances = const [],
    this.reservations = const [],
    this.transactions = const [],
    this.transfers = const [],
    this.memberships = const [],
    this.customRoles = const [],
    this.auditLogs = const [],
    this.notifications = const [],
  });
}

abstract class ServerSnapshotMapper {
  static UnitDimension _parseDimension(String? raw) {
    switch ((raw ?? '').toUpperCase()) {
      case 'MASS':
        return UnitDimension.mass;
      case 'VOLUME':
        return UnitDimension.volume;
      default:
        return UnitDimension.count;
    }
  }

  static WorkspaceRole _parseRole(String? raw) {
    switch ((raw ?? '').toUpperCase()) {
      case 'OWNER':
        return WorkspaceRole.owner;
      case 'ADMIN':
        return WorkspaceRole.admin;
      case 'MANAGER':
        return WorkspaceRole.manager;
      default:
        return WorkspaceRole.staff;
    }
  }

  static WorkspaceOperationalState _parseWsState(String? raw) {
    switch ((raw ?? '').toUpperCase()) {
      case 'ARCHIVED':
        return WorkspaceOperationalState.archived;
      case 'DELETED':
        return WorkspaceOperationalState.deleted;
      default:
        return WorkspaceOperationalState.active;
    }
  }

  static StockTransactionType _parseTxType(String? raw, String? status) {
    switch ((raw ?? '').toUpperCase()) {
      case 'STOCK_IN':
        return StockTransactionType.stockIn;
      case 'STOCK_OUT':
        return StockTransactionType.stockOut;
      case 'ADJUSTMENT':
        return StockTransactionType.adjustment;
      case 'DISPOSAL':
        return (status ?? '').toUpperCase() == 'PENDING_APPROVAL'
            ? StockTransactionType.disposalRequest
            : StockTransactionType.disposalPosted;
      case 'REVERSAL':
        return StockTransactionType.reversal;
      case 'TRANSFER_OUT':
        return StockTransactionType.transferOut;
      case 'TRANSFER_IN':
        return StockTransactionType.transferIn;
      default:
        return StockTransactionType.transferVarianceAdj;
    }
  }

  static StockTransactionStatus _parseTxStatus(String? raw) {
    switch ((raw ?? '').toUpperCase()) {
      case 'PENDING_APPROVAL':
        return StockTransactionStatus.pendingApproval;
      case 'REJECTED':
        return StockTransactionStatus.rejected;
      case 'CANCELLED':
        return StockTransactionStatus.cancelled;
      default:
        return StockTransactionStatus.posted;
    }
  }

  static TransferLifecycleStatus _parseTransferStatus(String? raw) {
    switch ((raw ?? '').toUpperCase()) {
      case 'REQUESTED':
        return TransferLifecycleStatus.approved;
      case 'PARTIALLY_SHIPPED':
      case 'IN_TRANSIT':
        return TransferLifecycleStatus.inTransit;
      case 'PARTIALLY_RECEIVED':
        return TransferLifecycleStatus.partiallyReceived;
      case 'VARIANCE_PENDING_APPROVAL':
        return TransferLifecycleStatus.closedWithVariance;
      case 'COMPLETED':
        return TransferLifecycleStatus.completed;
      case 'CANCELLED':
        return TransferLifecycleStatus.cancelled;
      default:
        return TransferLifecycleStatus.approved;
    }
  }

  static List<Map<String, dynamic>> _list(Object? raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
  }

  static DateTime _dt(Object? raw) =>
      raw is String ? (DateTime.tryParse(raw) ?? DateTime.now().toUtc()) : DateTime.now().toUtc();

  static MappedServerSnapshot fromPullJson(Map<String, Object?> json) {
    final wsMap = json['workspace'] is Map
        ? Map<String, dynamic>.from(json['workspace'] as Map)
        : null;
    final wsId = wsMap?['id'] as String? ?? '';
    final wsState = _parseWsState(wsMap?['status'] as String?);
    final workspace = wsMap == null
        ? null
        : WorkspaceSummary(
            id: wsId,
            code: (wsMap['code'] as String?) ?? wsId.toUpperCase(),
            name: wsMap['name'] as String? ?? 'Workspace',
            currencyCode: (wsMap['currency_code'] as String?) ?? 'USD',
            operationalState: wsState,
            auditRetentionState: AuditRetentionState.retained,
            localLifecycleState: wsState == WorkspaceOperationalState.active
                ? LocalDeviceLifecycleState.syncedActive
                : wsState == WorkspaceOperationalState.archived
                ? LocalDeviceLifecycleState.pausedReadOnly
                : LocalDeviceLifecycleState.stoppedPendingDrain,
            createdAt: _dt(wsMap['created_at']),
          );

    final units = _list(json['units']).map((u) {
      return UnitOfMeasureItem(
        id: u['id'] as String,
        code: u['code'] as String,
        name: u['name'] as String,
        dimension: _parseDimension(u['dimension'] as String?),
      );
    }).toList();
    final unitById = {for (final u in units) u.id: u};

    final warehouses = _list(json['warehouses'])
        .map(
          (w) => WarehouseItem(
            id: w['id'] as String,
            workspaceId: w['workspace_id'] as String? ?? wsId,
            name: w['name'] as String,
            code: w['code'] as String,
          ),
        )
        .toList();

    final locations = _list(json['locations'])
        .map(
          (l) => StorageLocationItem(
            id: l['id'] as String,
            workspaceId: l['workspace_id'] as String? ?? wsId,
            warehouseId: l['warehouse_id'] as String,
            name: l['name'] as String,
            code: l['code'] as String,
            latitude: (l['latitude'] as num?)?.toDouble(),
            longitude: (l['longitude'] as num?)?.toDouble(),
          ),
        )
        .toList();

    final categories = _list(json['categories'])
        .map(
          (c) => CategoryItem(
            id: c['id'] as String,
            workspaceId: c['workspace_id'] as String? ?? wsId,
            name: c['name'] as String,
            description: c['description'] as String? ?? '',
            isArchived: (c['status'] as String?)?.toUpperCase() == 'ARCHIVED',
          ),
        )
        .toList();

    final rawPackaging = _list(json['packaging']);
    final products = _list(json['products']).map((p) {
      final pid = p['id'] as String;
      final baseUom = unitById[p['base_unit_id'] as String] ??
          const UnitOfMeasureItem(
            id: 'uom_ea',
            code: 'EA',
            name: 'Each',
            dimension: UnitDimension.count,
          );
      final pkgs = rawPackaging
          .where((pk) => pk['product_id'] == pid)
          .map(
            (pk) => ProductPackagingConfig(
              id: pk['id'] as String,
              workspaceId: pk['workspace_id'] as String? ?? wsId,
              productId: pid,
              productUnitConfigId: 'puc_$pid',
              packageCode: unitById[pk['packaging_unit_id'] as String]?.code ?? 'BOX',
              baseRatio: RationalRatio(
                numerator: (pk['conversion_numerator'] as num).toInt(),
                denominator: (pk['conversion_denominator'] as num).toInt(),
              ),
              version: (pk['version'] as num?)?.toInt() ?? 1,
              isActive: (pk['is_active'] as num?)?.toInt() == 1,
            ),
          )
          .toList();
      final allowFrac = (p['allow_fractional'] as num?)?.toInt() == 1;
      final maxDec = (p['max_decimal_places'] as num?)?.toInt() ?? 0;
      return ProductItem(
        id: pid,
        workspaceId: p['workspace_id'] as String? ?? wsId,
        sku: p['sku'] as String,
        name: p['name'] as String,
        categoryId: p['category_id'] as String?,
        primaryBarcode: p['barcode'] as String?,
        isBatchTracked: (p['batch_tracking_enabled'] as num?)?.toInt() == 1,
        fractionalPolicy: ProductFractionalPolicy(
          allowFractional: allowFrac,
          maxDecimalPlaces: allowFrac ? maxDec : 0,
        ),
        lowStockThresholdScaled: (p['low_stock_threshold_scaled'] as num?)?.toInt() ?? 10000000,
        unitConfig: ProductUnitConfig(
          id: 'puc_$pid',
          workspaceId: wsId,
          productId: pid,
          baseUomId: baseUom.id,
          baseUomCode: baseUom.code,
          dimension: baseUom.dimension,
        ),
        packagingConfigs: pkgs,
        isArchived: (p['status'] as String?)?.toUpperCase() == 'ARCHIVED',
      );
    }).toList();

    final batches = _list(json['batches']).map((b) {
      final isQuar = (b['is_quarantined'] as num?)?.toInt() == 1;
      return PhysicalBatchItem(
        id: b['id'] as String,
        workspaceId: b['workspace_id'] as String? ?? wsId,
        productId: b['product_id'] as String,
        batchNumber: b['batch_number'] as String,
        status: isQuar ? PhysicalBatchStatus.quarantined : PhysicalBatchStatus.active,
        expiryDate: b['expiry_date'] is String ? DateTime.tryParse(b['expiry_date'] as String) : null,
        createdAt: _dt(b['created_at']),
      );
    }).toList();

    final balances = _list(json['balances'])
        .map(
          (b) => InventoryBalanceItem(
            id: b['id'] as String,
            workspaceId: b['workspace_id'] as String? ?? wsId,
            locationId: b['location_id'] as String,
            productId: b['product_id'] as String,
            physicalBatchId: b['physical_batch_id'] as String?,
            quantityScaled: (b['on_hand_quantity_scaled'] as num?)?.toInt() ?? 0,
            reservedQuantityScaled: (b['reserved_quantity_scaled'] as num?)?.toInt() ?? 0,
            version: (b['version'] as num?)?.toInt() ?? 1,
            updatedAt: _dt(b['updated_at']),
          ),
        )
        .toList();

    final reservations = _list(json['reservations']).map((r) {
      final st = (r['status'] as String? ?? 'ACTIVE').toUpperCase();
      return InventoryReservationItem(
        id: r['id'] as String,
        workspaceId: r['workspace_id'] as String? ?? wsId,
        productId: r['product_id'] as String,
        locationId: r['location_id'] as String,
        physicalBatchId: r['physical_batch_id'] as String?,
        quantityScaled: (r['quantity_scaled'] as num).toInt(),
        status: st == 'RELEASED'
            ? ReservationStatus.released
            : st == 'EXPIRED'
            ? ReservationStatus.expired
            : st == 'COMMITTED'
            ? ReservationStatus.committed
            : ReservationStatus.active,
        reason: r['reason'] as String? ?? '',
        createdByDisplayName: r['created_by_user_id'] as String? ?? 'User',
        createdAt: _dt(r['created_at']),
        expiresAt: _dt(r['expires_at']),
      );
    }).toList();

    final transactions = _list(json['transactions']).map((t) {
      final tid = t['id'] as String;
      final unit = unitById[t['unit_id'] as String];
      final origQty = (t['original_quantity_scaled'] as num?)?.toInt() ?? 0;
      return StockTransactionRecord(
        id: tid,
        workspaceId: t['workspace_id'] as String? ?? wsId,
        type: _parseTxType(t['transaction_type'] as String?, t['status'] as String?),
        status: _parseTxStatus(t['status'] as String?),
        locationId: t['location_id'] as String,
        productId: t['product_id'] as String,
        physicalBatchId: t['physical_batch_id'] as String?,
        canonicalQuantityDeltaScaled: (t['quantity_delta_scaled'] as num?)?.toInt() ?? 0,
        absoluteCanonicalQuantityScaled: origQty,
        unitSnapshot: TransactionUnitSnapshotItem(
          id: 'snap_$tid',
          stockTransactionLineId: tid,
          inputUnitCode: unit?.code ?? 'EA',
          isPackagingUnit: t['packaging_config_id'] != null,
          baseUomCode: unit?.code ?? 'EA',
          appliedRatio: RationalRatio.identity,
          enteredQuantityScaled: origQty,
          canonicalQuantityScaled: origQty,
        ),
        actorUserId: t['created_by_user_id'] as String? ?? 'usr',
        actorDisplayName: t['created_by_user_id'] as String? ?? 'User',
        approvedByDisplayName: t['approved_by_user_id'] as String?,
        reason: t['notes'] as String? ?? t['reason_code'] as String? ?? '',
        occurredAt: _dt(t['created_at']),
      );
    }).toList();

    final transfers = _list(json['transfers'])
        .map(
          (tr) => StockTransferRecord(
            id: tr['id'] as String,
            workspaceId: tr['workspace_id'] as String? ?? wsId,
            referenceCode: (tr['id'] as String).toUpperCase(),
            sourceLocationId: tr['source_location_id'] as String,
            destinationLocationId: tr['destination_location_id'] as String,
            productId: tr['product_id'] as String,
            physicalBatchId: tr['physical_batch_id'] as String?,
            requestedQuantityScaled: (tr['requested_quantity_scaled'] as num).toInt(),
            shippedQuantityScaled: (tr['shipped_quantity_scaled'] as num?)?.toInt() ?? 0,
            receivedQuantityScaled: (tr['received_quantity_scaled'] as num?)?.toInt() ?? 0,
            resolvedVarianceScaled: (tr['variance_quantity_scaled'] as num?)?.toInt() ?? 0,
            status: _parseTransferStatus(tr['status'] as String?),
            initiatedByDisplayName: tr['created_by_user_id'] as String? ?? 'User',
            createdAt: _dt(tr['created_at']),
          ),
        )
        .toList();

    final memberships = _list(json['members'])
        .map(
          (m) => WorkspaceMembershipItem(
            id: m['id'] as String,
            workspaceId: m['workspace_id'] as String? ?? wsId,
            userId: m['user_id'] as String,
            userDisplayName: m['display_name'] as String? ?? 'Member',
            userEmail: m['email'] as String? ?? '',
            role: _parseRole(m['role'] as String?),
            status: (m['status'] as String?)?.toUpperCase() == 'REVOKED'
                ? MembershipStatus.revoked
                : MembershipStatus.active,
            joinedAt: _dt(m['created_at']),
          ),
        )
        .toList();

    final customRoles = _list(json['customRoles']).map((r) {
      final perms = r['permissions'] is List
          ? (r['permissions'] as List).map((e) => e.toString()).toList()
          : const <String>[];
      return CustomRoleItem(
        id: r['id'] as String,
        workspaceId: r['workspace_id'] as String? ?? wsId,
        name: r['name'] as String,
        description: r['description'] as String? ?? '',
        permissions: perms,
      );
    }).toList();

    final auditLogs = _list(json['auditLogs'])
        .map(
          (a) => AuditLogEntry(
            id: a['id'] as String,
            workspaceId: a['workspace_id'] as String? ?? wsId,
            actorDisplayName: a['actor_user_id'] as String? ?? 'Actor',
            actorRoleSnapshot: a['actor_role'] as String? ?? 'USER',
            action: a['action'] as String? ?? '',
            targetEntityType: a['entity_type'] as String? ?? '',
            targetEntityId: a['entity_id'] as String? ?? '',
            summary: a['summary'] as String? ?? '',
            occurredAt: _dt(a['created_at']),
          ),
        )
        .toList();

    final notifications = _list(json['notifications'])
        .map(
          (n) => NotificationRecord(
            id: n['id'] as String,
            workspaceId: n['workspace_id'] as String? ?? wsId,
            title: n['title'] as String? ?? '',
            body: n['body'] as String? ?? '',
            category: n['type'] as String? ?? 'INFO',
            isReadByCurrentUser: n['is_read'] == 1 || n['isRead'] == true,
            createdAt: _dt(n['created_at']),
          ),
        )
        .toList();

    return MappedServerSnapshot(
      workspace: workspace,
      units: units,
      warehouses: warehouses,
      locations: locations,
      categories: categories,
      products: products,
      batches: batches,
      balances: balances,
      reservations: reservations,
      transactions: transactions,
      transfers: transfers,
      memberships: memberships,
      customRoles: customRoles,
      auditLogs: auditLogs,
      notifications: notifications,
    );
  }
}
