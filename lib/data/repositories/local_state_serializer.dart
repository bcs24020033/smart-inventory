/// Full Lossless Local State Snapshot Serializer for [LocalFileInventoryRepository].
/// Ensures ALL offline entities, balances, transactions, reservations, transfers,
/// memberships, custom roles, audit logs, notifications, and sync queue items
/// survive cold app restarts while offline (FAUD-HIGH-01) without violating the
/// F2.1/F2.2 Drift Database Governance Gate.
library;

import '../../core/domain/lifecycle_models.dart';
import '../../core/domain/quantity_math.dart';
import '../../core/domain/rbac_policy.dart';
import '../../core/domain/sync_queue_scheduler.dart';
import '../../models/domain_entities.dart';

class SerializedLocalState {
  final UserIdentity currentUser;
  final List<UnitOfMeasureItem> globalUnits;
  final List<WorkspaceSummary> workspaces;
  final List<WarehouseItem> warehouses;
  final List<StorageLocationItem> locations;
  final List<WorkspaceMembershipItem> memberships;
  final List<CustomRoleItem> customRoles;
  final List<CategoryItem> categories;
  final List<ProductItem> products;
  final List<PhysicalBatchItem> batches;
  final List<InventoryBalanceItem> balances;
  final List<InventoryReservationItem> reservations;
  final List<StockTransactionRecord> transactions;
  final List<ReversalRecord> reversals;
  final List<StockTransferRecord> transfers;
  final List<AuditLogEntry> auditLogs;
  final List<NotificationRecord> notifications;
  final List<SyncQueueItemSnapshot> syncQueue;
  final int idCounter;
  final int syncSeqCounter;

  const SerializedLocalState({
    required this.currentUser,
    required this.globalUnits,
    required this.workspaces,
    required this.warehouses,
    required this.locations,
    required this.memberships,
    required this.customRoles,
    required this.categories,
    required this.products,
    required this.batches,
    required this.balances,
    required this.reservations,
    required this.transactions,
    required this.reversals,
    required this.transfers,
    required this.auditLogs,
    required this.notifications,
    required this.syncQueue,
    required this.idCounter,
    required this.syncSeqCounter,
  });

  Map<String, Object?> toJson() => <String, Object?>{
        'currentUser': {
          'id': currentUser.id,
          'displayName': currentUser.displayName,
          'email': currentUser.email,
        },
        'globalUnits': globalUnits
            .map(
              (u) => {
                'id': u.id,
                'code': u.code,
                'name': u.name,
                'dimension': u.dimension.name,
              },
            )
            .toList(),
        'workspaces': workspaces
            .map(
              (w) => {
                'id': w.id,
                'name': w.name,
                'code': w.code,
                'currencyCode': w.currencyCode,
                'operationalState': w.operationalState.name,
                'auditRetentionState': w.auditRetentionState.name,
                'localLifecycleState': w.localLifecycleState.name,
                'createdAt': w.createdAt.toIso8601String(),
              },
            )
            .toList(),
        'warehouses': warehouses
            .map(
              (w) => {
                'id': w.id,
                'workspaceId': w.workspaceId,
                'name': w.name,
                'code': w.code,
              },
            )
            .toList(),
        'locations': locations
            .map(
              (l) => {
                'id': l.id,
                'workspaceId': l.workspaceId,
                'warehouseId': l.warehouseId,
                'name': l.name,
                'code': l.code,
                'latitude': l.latitude,
                'longitude': l.longitude,
              },
            )
            .toList(),
        'memberships': memberships
            .map(
              (m) => {
                'id': m.id,
                'workspaceId': m.workspaceId,
                'userId': m.userId,
                'userDisplayName': m.userDisplayName,
                'userEmail': m.userEmail,
                'role': m.role.name,
                'customRoleName': m.customRoleName,
                'status': m.status.name,
                'version': m.version,
                'joinedAt': m.joinedAt.toIso8601String(),
                'revokedAt': m.revokedAt?.toIso8601String(),
              },
            )
            .toList(),
        'customRoles': customRoles
            .map(
              (r) => {
                'id': r.id,
                'workspaceId': r.workspaceId,
                'name': r.name,
                'description': r.description,
                'permissions': r.permissions,
              },
            )
            .toList(),
        'categories': categories
            .map(
              (c) => {
                'id': c.id,
                'workspaceId': c.workspaceId,
                'name': c.name,
                'description': c.description,
                'isArchived': c.isArchived,
              },
            )
            .toList(),
        'products': products
            .map(
              (p) => {
                'id': p.id,
                'workspaceId': p.workspaceId,
                'sku': p.sku,
                'name': p.name,
                'categoryId': p.categoryId,
                'primaryBarcode': p.primaryBarcode,
                'isBatchTracked': p.isBatchTracked,
                'allowFractional': p.fractionalPolicy.allowFractional,
                'maxDecimalPlaces': p.fractionalPolicy.maxDecimalPlaces,
                'lowStockThresholdScaled': p.lowStockThresholdScaled,
                'isArchived': p.isArchived,
                'unitConfig': {
                  'id': p.unitConfig.id,
                  'workspaceId': p.unitConfig.workspaceId,
                  'productId': p.unitConfig.productId,
                  'baseUomId': p.unitConfig.baseUomId,
                  'baseUomCode': p.unitConfig.baseUomCode,
                  'dimension': p.unitConfig.dimension.name,
                  'isActive': p.unitConfig.isActive,
                },
                'physicalConversions': p.physicalConversions
                    .map(
                      (c) => {
                        'id': c.id,
                        'workspaceId': c.workspaceId,
                        'productUnitConfigId': c.productUnitConfigId,
                        'sourceUomId': c.sourceUomId,
                        'sourceUomCode': c.sourceUomCode,
                        'targetUomId': c.targetUomId,
                        'targetUomCode': c.targetUomCode,
                        'dimension': c.dimension.name,
                        'numerator': c.ratio.numerator,
                        'denominator': c.ratio.denominator,
                        'version': c.version,
                        'isActive': c.isActive,
                      },
                    )
                    .toList(),
                'packagingConfigs': p.packagingConfigs
                    .map(
                      (pkg) => {
                        'id': pkg.id,
                        'workspaceId': pkg.workspaceId,
                        'productId': pkg.productId,
                        'productUnitConfigId': pkg.productUnitConfigId,
                        'packageCode': pkg.packageCode,
                        'numerator': pkg.baseRatio.numerator,
                        'denominator': pkg.baseRatio.denominator,
                        'version': pkg.version,
                        'isActive': pkg.isActive,
                      },
                    )
                    .toList(),
              },
            )
            .toList(),
        'batches': batches
            .map(
              (b) => {
                'id': b.id,
                'workspaceId': b.workspaceId,
                'productId': b.productId,
                'batchNumber': b.batchNumber,
                'status': b.status.name,
                'expiryDate': b.expiryDate?.toIso8601String(),
                'createdAt': b.createdAt.toIso8601String(),
              },
            )
            .toList(),
        'balances': balances
            .map(
              (b) => {
                'id': b.id,
                'workspaceId': b.workspaceId,
                'locationId': b.locationId,
                'productId': b.productId,
                'physicalBatchId': b.physicalBatchId,
                'quantityScaled': b.quantityScaled,
                'reservedQuantityScaled': b.reservedQuantityScaled,
                'version': b.version,
                'updatedAt': b.updatedAt.toIso8601String(),
              },
            )
            .toList(),
        'reservations': reservations
            .map(
              (r) => {
                'id': r.id,
                'workspaceId': r.workspaceId,
                'productId': r.productId,
                'locationId': r.locationId,
                'physicalBatchId': r.physicalBatchId,
                'quantityScaled': r.quantityScaled,
                'status': r.status.name,
                'reason': r.reason,
                'createdByDisplayName': r.createdByDisplayName,
                'createdAt': r.createdAt.toIso8601String(),
                'expiresAt': r.expiresAt.toIso8601String(),
              },
            )
            .toList(),
        'transactions': transactions
            .map(
              (t) => {
                'id': t.id,
                'workspaceId': t.workspaceId,
                'type': t.type.name,
                'status': t.status.name,
                'locationId': t.locationId,
                'productId': t.productId,
                'physicalBatchId': t.physicalBatchId,
                'canonicalQuantityDeltaScaled': t.canonicalQuantityDeltaScaled,
                'absoluteCanonicalQuantityScaled':
                    t.absoluteCanonicalQuantityScaled,
                'unitSnapshot': {
                  'id': t.unitSnapshot.id,
                  'stockTransactionLineId':
                      t.unitSnapshot.stockTransactionLineId,
                  'unitConversionId': t.unitSnapshot.unitConversionId,
                  'packagingConfigId': t.unitSnapshot.packagingConfigId,
                  'inputUnitCode': t.unitSnapshot.inputUnitCode,
                  'isPackagingUnit': t.unitSnapshot.isPackagingUnit,
                  'baseUomCode': t.unitSnapshot.baseUomCode,
                  'numerator': t.unitSnapshot.appliedRatio.numerator,
                  'denominator': t.unitSnapshot.appliedRatio.denominator,
                  'enteredQuantityScaled': t.unitSnapshot.enteredQuantityScaled,
                  'canonicalQuantityScaled':
                      t.unitSnapshot.canonicalQuantityScaled,
                },
                'actorUserId': t.actorUserId,
                'actorDisplayName': t.actorDisplayName,
                'approvedByDisplayName': t.approvedByDisplayName,
                'transferHeaderId': t.transferHeaderId,
                'reversesTransactionId': t.reversesTransactionId,
                'reason': t.reason,
                'occurredAt': t.occurredAt.toIso8601String(),
              },
            )
            .toList(),
        'reversals': reversals
            .map(
              (r) => {
                'id': r.id,
                'workspaceId': r.workspaceId,
                'originalTransactionId': r.originalTransactionId,
                'compensatingTransactionId': r.compensatingTransactionId,
                'reversedQuantityScaled': r.reversedQuantityScaled,
                'actorUserId': r.actorUserId,
                'actorDisplayName': r.actorDisplayName,
                'reason': r.reason,
                'createdAt': r.createdAt.toIso8601String(),
              },
            )
            .toList(),
        'transfers': transfers
            .map(
              (tr) => {
                'id': tr.id,
                'workspaceId': tr.workspaceId,
                'referenceCode': tr.referenceCode,
                'sourceLocationId': tr.sourceLocationId,
                'destinationLocationId': tr.destinationLocationId,
                'productId': tr.productId,
                'physicalBatchId': tr.physicalBatchId,
                'requestedQuantityScaled': tr.requestedQuantityScaled,
                'shippedQuantityScaled': tr.shippedQuantityScaled,
                'receivedQuantityScaled': tr.receivedQuantityScaled,
                'resolvedVarianceScaled': tr.resolvedVarianceScaled,
                'status': tr.status.name,
                'initiatedByDisplayName': tr.initiatedByDisplayName,
                'createdAt': tr.createdAt.toIso8601String(),
                'variances': tr.variances
                    .map(
                      (v) => {
                        'id': v.id,
                        'workspaceId': v.workspaceId,
                        'transferHeaderId': v.transferHeaderId,
                        'varianceQuantityScaled': v.varianceQuantityScaled,
                        'reason': v.reason,
                        'status': v.status.name,
                        'adjustmentTransactionId': v.adjustmentTransactionId,
                        'approvedByDisplayName': v.approvedByDisplayName,
                        'recordedAt': v.recordedAt.toIso8601String(),
                      },
                    )
                    .toList(),
              },
            )
            .toList(),
        'auditLogs': auditLogs
            .map(
              (a) => {
                'id': a.id,
                'workspaceId': a.workspaceId,
                'actorDisplayName': a.actorDisplayName,
                'actorRoleSnapshot': a.actorRoleSnapshot,
                'action': a.action,
                'targetEntityType': a.targetEntityType,
                'targetEntityId': a.targetEntityId,
                'summary': a.summary,
                'occurredAt': a.occurredAt.toIso8601String(),
              },
            )
            .toList(),
        'notifications': notifications
            .map(
              (n) => {
                'id': n.id,
                'workspaceId': n.workspaceId,
                'title': n.title,
                'body': n.body,
                'category': n.category,
                'isReadByCurrentUser': n.isReadByCurrentUser,
                'readByUserIds': n.readByUserIds.toList(),
                'createdAt': n.createdAt.toIso8601String(),
              },
            )
            .toList(),
        'syncQueue': syncQueue.map((q) => q.toJson()).toList(),
        'idCounter': idCounter,
        'syncSeqCounter': syncSeqCounter,
      };

  static T _enumByName<T extends Enum>(
    List<T> values,
    Object? raw,
    T fallback,
  ) {
    final name = raw?.toString() ?? '';
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }

  static List<Map<String, dynamic>> _listOfMaps(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
  }

  static SerializedLocalState fromJson(Map<String, dynamic> json) {
    final uMap = Map<String, dynamic>.from(json['currentUser'] as Map);
    final currentUser = UserIdentity(
      id: uMap['id'] as String,
      displayName: uMap['displayName'] as String,
      email: uMap['email'] as String,
    );

    final globalUnits = _listOfMaps(json['globalUnits'])
        .map(
          (u) => UnitOfMeasureItem(
            id: u['id'] as String,
            code: u['code'] as String,
            name: u['name'] as String,
            dimension: _enumByName(
              UnitDimension.values,
              u['dimension'],
              UnitDimension.count,
            ),
          ),
        )
        .toList();

    final workspaces = _listOfMaps(json['workspaces'])
        .map(
          (w) => WorkspaceSummary(
            id: w['id'] as String,
            name: w['name'] as String,
            code: w['code'] as String,
            currencyCode: (w['currencyCode'] as String?) ?? 'USD',
            operationalState: _enumByName(
              WorkspaceOperationalState.values,
              w['operationalState'],
              WorkspaceOperationalState.active,
            ),
            auditRetentionState: _enumByName(
              AuditRetentionState.values,
              w['auditRetentionState'],
              AuditRetentionState.retained,
            ),
            localLifecycleState: _enumByName(
              LocalDeviceLifecycleState.values,
              w['localLifecycleState'],
              LocalDeviceLifecycleState.syncedActive,
            ),
            createdAt: DateTime.parse(w['createdAt'] as String),
          ),
        )
        .toList();

    final warehouses = _listOfMaps(json['warehouses'])
        .map(
          (w) => WarehouseItem(
            id: w['id'] as String,
            workspaceId: w['workspaceId'] as String,
            name: w['name'] as String,
            code: w['code'] as String,
          ),
        )
        .toList();

    final locations = _listOfMaps(json['locations'])
        .map(
          (l) => StorageLocationItem(
            id: l['id'] as String,
            workspaceId: l['workspaceId'] as String,
            warehouseId: l['warehouseId'] as String,
            name: l['name'] as String,
            code: l['code'] as String,
            latitude: (l['latitude'] as num?)?.toDouble(),
            longitude: (l['longitude'] as num?)?.toDouble(),
          ),
        )
        .toList();

    final memberships = _listOfMaps(json['memberships'])
        .map(
          (m) => WorkspaceMembershipItem(
            id: m['id'] as String,
            workspaceId: m['workspaceId'] as String,
            userId: m['userId'] as String,
            userDisplayName: m['userDisplayName'] as String,
            userEmail: m['userEmail'] as String,
            role: _enumByName(
              WorkspaceRole.values,
              m['role'],
              WorkspaceRole.staff,
            ),
            customRoleName: m['customRoleName'] as String?,
            status: _enumByName(
              MembershipStatus.values,
              m['status'],
              MembershipStatus.active,
            ),
            version: (m['version'] as num?)?.toInt() ?? 1,
            joinedAt: DateTime.parse(m['joinedAt'] as String),
            revokedAt: m['revokedAt'] != null
                ? DateTime.parse(m['revokedAt'] as String)
                : null,
          ),
        )
        .toList();

    final customRoles = _listOfMaps(json['customRoles'])
        .map(
          (r) => CustomRoleItem(
            id: r['id'] as String,
            workspaceId: r['workspaceId'] as String,
            name: r['name'] as String,
            description: (r['description'] as String?) ?? '',
            permissions: (r['permissions'] is List)
                ? (r['permissions'] as List).map((e) => e.toString()).toList()
                : const [],
          ),
        )
        .toList();

    final categories = _listOfMaps(json['categories'])
        .map(
          (c) => CategoryItem(
            id: c['id'] as String,
            workspaceId: c['workspaceId'] as String,
            name: c['name'] as String,
            description: (c['description'] as String?) ?? '',
            isArchived: c['isArchived'] == true,
          ),
        )
        .toList();

    final products = _listOfMaps(json['products']).map((p) {
      final uc = Map<String, dynamic>.from(p['unitConfig'] as Map);
      return ProductItem(
        id: p['id'] as String,
        workspaceId: p['workspaceId'] as String,
        sku: p['sku'] as String,
        name: p['name'] as String,
        categoryId: p['categoryId'] as String?,
        primaryBarcode: p['primaryBarcode'] as String?,
        isBatchTracked: p['isBatchTracked'] == true,
        fractionalPolicy: ProductFractionalPolicy(
          allowFractional: p['allowFractional'] == true,
          maxDecimalPlaces: (p['maxDecimalPlaces'] as num?)?.toInt() ?? 0,
        ),
        lowStockThresholdScaled:
            (p['lowStockThresholdScaled'] as num?)?.toInt() ?? 0,
        isArchived: p['isArchived'] == true,
        unitConfig: ProductUnitConfig(
          id: uc['id'] as String,
          workspaceId: uc['workspaceId'] as String,
          productId: uc['productId'] as String,
          baseUomId: uc['baseUomId'] as String,
          baseUomCode: uc['baseUomCode'] as String,
          dimension: _enumByName(
            UnitDimension.values,
            uc['dimension'],
            UnitDimension.count,
          ),
          isActive: uc['isActive'] != false,
        ),
        physicalConversions: _listOfMaps(p['physicalConversions'])
            .map(
              (c) => UnitConversionItem(
                id: c['id'] as String,
                workspaceId: c['workspaceId'] as String,
                productUnitConfigId: c['productUnitConfigId'] as String,
                sourceUomId: c['sourceUomId'] as String,
                sourceUomCode: c['sourceUomCode'] as String,
                targetUomId: c['targetUomId'] as String,
                targetUomCode: c['targetUomCode'] as String,
                dimension: _enumByName(
                  UnitDimension.values,
                  c['dimension'],
                  UnitDimension.count,
                ),
                ratio: RationalRatio(
                  numerator: (c['numerator'] as num).toInt(),
                  denominator: (c['denominator'] as num).toInt(),
                ),
                version: (c['version'] as num?)?.toInt() ?? 1,
                isActive: c['isActive'] != false,
              ),
            )
            .toList(),
        packagingConfigs: _listOfMaps(p['packagingConfigs'])
            .map(
              (pkg) => ProductPackagingConfig(
                id: pkg['id'] as String,
                workspaceId: pkg['workspaceId'] as String,
                productId: pkg['productId'] as String,
                productUnitConfigId: pkg['productUnitConfigId'] as String,
                packageCode: pkg['packageCode'] as String,
                baseRatio: RationalRatio(
                  numerator: (pkg['numerator'] as num).toInt(),
                  denominator: (pkg['denominator'] as num).toInt(),
                ),
                version: (pkg['version'] as num?)?.toInt() ?? 1,
                isActive: pkg['isActive'] != false,
              ),
            )
            .toList(),
      );
    }).toList();

    final batches = _listOfMaps(json['batches'])
        .map(
          (b) => PhysicalBatchItem(
            id: b['id'] as String,
            workspaceId: b['workspaceId'] as String,
            productId: b['productId'] as String,
            batchNumber: b['batchNumber'] as String,
            status: _enumByName(
              PhysicalBatchStatus.values,
              b['status'],
              PhysicalBatchStatus.active,
            ),
            expiryDate: b['expiryDate'] != null
                ? DateTime.parse(b['expiryDate'] as String)
                : null,
            createdAt: DateTime.parse(b['createdAt'] as String),
          ),
        )
        .toList();

    final balances = _listOfMaps(json['balances'])
        .map(
          (b) => InventoryBalanceItem(
            id: b['id'] as String,
            workspaceId: b['workspaceId'] as String,
            locationId: b['locationId'] as String,
            productId: b['productId'] as String,
            physicalBatchId: b['physicalBatchId'] as String?,
            quantityScaled: (b['quantityScaled'] as num).toInt(),
            reservedQuantityScaled:
                (b['reservedQuantityScaled'] as num?)?.toInt() ?? 0,
            version: (b['version'] as num?)?.toInt() ?? 1,
            updatedAt: DateTime.parse(b['updatedAt'] as String),
          ),
        )
        .toList();

    final reservations = _listOfMaps(json['reservations'])
        .map(
          (r) => InventoryReservationItem(
            id: r['id'] as String,
            workspaceId: r['workspaceId'] as String,
            productId: r['productId'] as String,
            locationId: r['locationId'] as String,
            physicalBatchId: r['physicalBatchId'] as String?,
            quantityScaled: (r['quantityScaled'] as num).toInt(),
            status: _enumByName(
              ReservationStatus.values,
              r['status'],
              ReservationStatus.active,
            ),
            reason: (r['reason'] as String?) ?? '',
            createdByDisplayName:
                (r['createdByDisplayName'] as String?) ?? 'User',
            createdAt: DateTime.parse(r['createdAt'] as String),
            expiresAt: DateTime.parse(r['expiresAt'] as String),
          ),
        )
        .toList();

    final transactions = _listOfMaps(json['transactions']).map((t) {
      final snap = Map<String, dynamic>.from(t['unitSnapshot'] as Map);
      return StockTransactionRecord(
        id: t['id'] as String,
        workspaceId: t['workspaceId'] as String,
        type: _enumByName(
          StockTransactionType.values,
          t['type'],
          StockTransactionType.stockIn,
        ),
        status: _enumByName(
          StockTransactionStatus.values,
          t['status'],
          StockTransactionStatus.posted,
        ),
        locationId: t['locationId'] as String,
        productId: t['productId'] as String,
        physicalBatchId: t['physicalBatchId'] as String?,
        canonicalQuantityDeltaScaled:
            (t['canonicalQuantityDeltaScaled'] as num).toInt(),
        absoluteCanonicalQuantityScaled:
            (t['absoluteCanonicalQuantityScaled'] as num).toInt(),
        unitSnapshot: TransactionUnitSnapshotItem(
          id: snap['id'] as String,
          stockTransactionLineId: snap['stockTransactionLineId'] as String,
          unitConversionId: snap['unitConversionId'] as String?,
          packagingConfigId: snap['packagingConfigId'] as String?,
          inputUnitCode: snap['inputUnitCode'] as String,
          isPackagingUnit: snap['isPackagingUnit'] == true,
          baseUomCode: snap['baseUomCode'] as String,
          appliedRatio: RationalRatio(
            numerator: (snap['numerator'] as num).toInt(),
            denominator: (snap['denominator'] as num).toInt(),
          ),
          enteredQuantityScaled: (snap['enteredQuantityScaled'] as num).toInt(),
          canonicalQuantityScaled:
              (snap['canonicalQuantityScaled'] as num).toInt(),
        ),
        actorUserId: t['actorUserId'] as String,
        actorDisplayName: t['actorDisplayName'] as String,
        approvedByDisplayName: t['approvedByDisplayName'] as String?,
        transferHeaderId: t['transferHeaderId'] as String?,
        reversesTransactionId: t['reversesTransactionId'] as String?,
        reason: (t['reason'] as String?) ?? '',
        occurredAt: DateTime.parse(t['occurredAt'] as String),
      );
    }).toList();

    final reversals = _listOfMaps(json['reversals'])
        .map(
          (r) => ReversalRecord(
            id: r['id'] as String,
            workspaceId: r['workspaceId'] as String,
            originalTransactionId: r['originalTransactionId'] as String,
            compensatingTransactionId: r['compensatingTransactionId'] as String,
            reversedQuantityScaled: (r['reversedQuantityScaled'] as num).toInt(),
            actorUserId: r['actorUserId'] as String,
            actorDisplayName: r['actorDisplayName'] as String,
            reason: (r['reason'] as String?) ?? '',
            createdAt: DateTime.parse(r['createdAt'] as String),
          ),
        )
        .toList();

    final transfers = _listOfMaps(json['transfers'])
        .map(
          (tr) => StockTransferRecord(
            id: tr['id'] as String,
            workspaceId: tr['workspaceId'] as String,
            referenceCode: tr['referenceCode'] as String,
            sourceLocationId: tr['sourceLocationId'] as String,
            destinationLocationId: tr['destinationLocationId'] as String,
            productId: tr['productId'] as String,
            physicalBatchId: tr['physicalBatchId'] as String?,
            requestedQuantityScaled:
                (tr['requestedQuantityScaled'] as num).toInt(),
            shippedQuantityScaled: (tr['shippedQuantityScaled'] as num).toInt(),
            receivedQuantityScaled:
                (tr['receivedQuantityScaled'] as num).toInt(),
            resolvedVarianceScaled:
                (tr['resolvedVarianceScaled'] as num).toInt(),
            status: _enumByName(
              TransferLifecycleStatus.values,
              tr['status'],
              TransferLifecycleStatus.approved,
            ),
            initiatedByDisplayName: tr['initiatedByDisplayName'] as String,
            createdAt: DateTime.parse(tr['createdAt'] as String),
            variances: _listOfMaps(tr['variances'])
                .map(
                  (v) => TransferVarianceRecord(
                    id: v['id'] as String,
                    workspaceId: v['workspaceId'] as String,
                    transferHeaderId: v['transferHeaderId'] as String,
                    varianceQuantityScaled:
                        (v['varianceQuantityScaled'] as num).toInt(),
                    reason: (v['reason'] as String?) ?? '',
                    status: _enumByName(
                      TransferVarianceStatus.values,
                      v['status'],
                      TransferVarianceStatus.recorded,
                    ),
                    adjustmentTransactionId:
                        v['adjustmentTransactionId'] as String?,
                    approvedByDisplayName: v['approvedByDisplayName'] as String?,
                    recordedAt: DateTime.parse(v['recordedAt'] as String),
                  ),
                )
                .toList(),
          ),
        )
        .toList();

    final auditLogs = _listOfMaps(json['auditLogs'])
        .map(
          (a) => AuditLogEntry(
            id: a['id'] as String,
            workspaceId: a['workspaceId'] as String?,
            actorDisplayName: a['actorDisplayName'] as String,
            actorRoleSnapshot: a['actorRoleSnapshot'] as String,
            action: a['action'] as String,
            targetEntityType: a['targetEntityType'] as String,
            targetEntityId: a['targetEntityId'] as String,
            summary: a['summary'] as String,
            occurredAt: DateTime.parse(a['occurredAt'] as String),
          ),
        )
        .toList();

    final notifications = _listOfMaps(json['notifications'])
        .map(
          (n) => NotificationRecord(
            id: n['id'] as String,
            workspaceId: n['workspaceId'] as String?,
            title: n['title'] as String,
            body: n['body'] as String,
            category: n['category'] as String,
            isReadByCurrentUser: n['isReadByCurrentUser'] == true,
            readByUserIds: (n['readByUserIds'] is List)
                ? (n['readByUserIds'] as List).map((e) => e.toString()).toSet()
                : const {},
            createdAt: DateTime.parse(n['createdAt'] as String),
          ),
        )
        .toList();

    final syncQueue = _listOfMaps(json['syncQueue'])
        .map((q) => SyncQueueItemSnapshot.fromJson(q))
        .toList();

    return SerializedLocalState(
      currentUser: currentUser,
      globalUnits: globalUnits,
      workspaces: workspaces,
      warehouses: warehouses,
      locations: locations,
      memberships: memberships,
      customRoles: customRoles,
      categories: categories,
      products: products,
      batches: batches,
      balances: balances,
      reservations: reservations,
      transactions: transactions,
      reversals: reversals,
      transfers: transfers,
      auditLogs: auditLogs,
      notifications: notifications,
      syncQueue: syncQueue,
      idCounter: (json['idCounter'] as num?)?.toInt() ?? 100,
      syncSeqCounter: (json['syncSeqCounter'] as num?)?.toInt() ?? 10,
    );
  }
}
