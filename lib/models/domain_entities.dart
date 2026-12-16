/// Revision 12A.6 Aligned Mobile Domain Models.
/// Strictly reflects approved decisions D01-D30, RBAC-01..03, CM-01..08,
/// and approved structural triad A + B + A (OPEN-INV-05/06, OPEN-UOM-06, OPEN-WS-03).
///
/// NOTE (§7 Database Approval Gate): These are pure Dart domain/application
/// models decoupled from SQLite/Drift DDL until F2.1 formal approval unlocks F2.2.
library;

import '../core/domain/lifecycle_models.dart';
import '../core/domain/quantity_math.dart';
import '../core/domain/rbac_policy.dart';

/// Formats a canonical 1,000,000-scaled INT64 quantity into clean human text.
String formatScaledQuantity(int scaledQuantity, {int? maxDecimals}) {
  final isNegative = scaledQuantity < 0;
  final absVal = scaledQuantity.abs();
  final whole = absVal ~/ QuantityMath.scaleFactor;
  final frac = absVal % QuantityMath.scaleFactor;
  final prefix = isNegative ? '-' : '';
  if (frac == 0) {
    return '$prefix$whole';
  }
  var fracStr = frac.toString().padLeft(QuantityMath.scaleDecimals, '0');
  if (maxDecimals != null && maxDecimals < fracStr.length) {
    fracStr = fracStr.substring(0, maxDecimals);
  }
  fracStr = fracStr.replaceFirst(RegExp(r'0+$'), '');
  if (fracStr.isEmpty) {
    return '$prefix$whole';
  }
  return '$prefix$whole.$fracStr';
}

/// Global UserIdentityReference (OPEN-WS-01, CM-02: zero workspace_id).
class UserIdentity {
  final String id;
  final String displayName;
  final String email;

  const UserIdentity({
    required this.id,
    required this.displayName,
    required this.email,
  });
}

/// Global physical UnitOfMeasure (OPEN-UOM-03, D12, CM-02: zero workspace_id).
class UnitOfMeasureItem {
  final String id;
  final String code;
  final String name;
  final UnitDimension dimension;

  const UnitOfMeasureItem({
    required this.id,
    required this.code,
    required this.name,
    required this.dimension,
  });
}

/// Workspace tenant root with Three-Axis Lifecycle state (D01, D08).
class WorkspaceSummary {
  final String id;
  final String name;
  final String code;
  final String currencyCode;
  final WorkspaceOperationalState operationalState;
  final AuditRetentionState auditRetentionState;
  final LocalDeviceLifecycleState localLifecycleState;
  final DateTime createdAt;

  const WorkspaceSummary({
    required this.id,
    required this.name,
    required this.code,
    required this.currencyCode,
    required this.operationalState,
    this.auditRetentionState = AuditRetentionState.retained,
    this.localLifecycleState = LocalDeviceLifecycleState.syncedActive,
    required this.createdAt,
  });

  WorkspaceSummary copyWith({
    String? name,
    String? currencyCode,
    WorkspaceOperationalState? operationalState,
    AuditRetentionState? auditRetentionState,
    LocalDeviceLifecycleState? localLifecycleState,
  }) {
    return WorkspaceSummary(
      id: id,
      name: name ?? this.name,
      code: code,
      currencyCode: currencyCode ?? this.currencyCode,
      operationalState: operationalState ?? this.operationalState,
      auditRetentionState: auditRetentionState ?? this.auditRetentionState,
      localLifecycleState: localLifecycleState ?? this.localLifecycleState,
      createdAt: createdAt,
    );
  }
}

/// Warehouse under Workspace (REL-WS-01).
class WarehouseItem {
  final String id;
  final String workspaceId;
  final String name;
  final String code;

  const WarehouseItem({
    required this.id,
    required this.workspaceId,
    required this.name,
    required this.code,
  });
}

/// Storage Location under Warehouse & Workspace (REL-WS-02).
class StorageLocationItem {
  final String id;
  final String workspaceId;
  final String warehouseId;
  final String name;
  final String code;
  final double? latitude;
  final double? longitude;

  const StorageLocationItem({
    required this.id,
    required this.workspaceId,
    required this.warehouseId,
    required this.name,
    required this.code,
    this.latitude,
    this.longitude,
  });
}

/// Membership status preserving soft-revoked D02 history (OPEN-WS-03 Option A).
enum MembershipStatus { invited, active, suspended, revoked }

/// WorkspaceMembership — Group C Option A (single role, partial unique active).
class WorkspaceMembershipItem {
  final String id;
  final String workspaceId;
  final String userId;
  final String userDisplayName;
  final String userEmail;
  final WorkspaceRole role;
  final String? customRoleName;
  final MembershipStatus status;
  final int version;
  final DateTime joinedAt;
  final DateTime? revokedAt;

  const WorkspaceMembershipItem({
    required this.id,
    required this.workspaceId,
    required this.userId,
    required this.userDisplayName,
    required this.userEmail,
    required this.role,
    this.customRoleName,
    required this.status,
    this.version = 1,
    required this.joinedAt,
    this.revokedAt,
  });

  bool get isActive => status == MembershipStatus.active;

  WorkspaceMembershipItem copyWith({
    WorkspaceRole? role,
    String? customRoleName,
    MembershipStatus? status,
    int? version,
    DateTime? revokedAt,
  }) {
    return WorkspaceMembershipItem(
      id: id,
      workspaceId: workspaceId,
      userId: userId,
      userDisplayName: userDisplayName,
      userEmail: userEmail,
      role: role ?? this.role,
      customRoleName: customRoleName ?? this.customRoleName,
      status: status ?? this.status,
      version: version ?? this.version,
      joinedAt: joinedAt,
      revokedAt: revokedAt ?? this.revokedAt,
    );
  }
}

/// Workspace-scoped Category (REL-PC-01).
class CategoryItem {
  final String id;
  final String workspaceId;
  final String name;
  final String description;
  final bool isArchived;

  const CategoryItem({
    required this.id,
    required this.workspaceId,
    required this.name,
    this.description = '',
    this.isArchived = false,
  });

  CategoryItem copyWith({
    String? name,
    String? description,
    bool? isArchived,
  }) {
    return CategoryItem(
      id: id,
      workspaceId: workspaceId,
      name: name ?? this.name,
      description: description ?? this.description,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}

/// ProductUnitConfiguration — 1 active base config per Product (REL-UOM-01).
class ProductUnitConfig {
  final String id;
  final String workspaceId;
  final String productId;
  final String baseUomId;
  final String baseUomCode;
  final UnitDimension dimension;
  final bool isActive;

  const ProductUnitConfig({
    required this.id,
    required this.workspaceId,
    required this.productId,
    required this.baseUomId,
    required this.baseUomCode,
    required this.dimension,
    this.isActive = true,
  });
}

/// Physical-to-physical UnitConversion (REL-UOM-04, REL-UOM-05, D10-D16).
class UnitConversionItem {
  final String id;
  final String workspaceId;
  final String productUnitConfigId;
  final String sourceUomId;
  final String sourceUomCode;
  final String targetUomId;
  final String targetUomCode;
  final UnitDimension dimension;
  final RationalRatio ratio;
  final int version;
  final bool isActive;

  const UnitConversionItem({
    required this.id,
    required this.workspaceId,
    required this.productUnitConfigId,
    required this.sourceUomId,
    required this.sourceUomCode,
    required this.targetUomId,
    required this.targetUomCode,
    required this.dimension,
    required this.ratio,
    this.version = 1,
    this.isActive = true,
  });
}

/// Group B Option B: ProductPackagingConfiguration anchored directly to
/// ProductUnitConfiguration (REL-UOM-03, REL-UOM-08, D11, D12, D14-D16).
class ProductPackagingConfig {
  final String id;
  final String workspaceId;
  final String productId;
  final String productUnitConfigId;
  final String packageCode; // e.g., BOX, PACK, CASE, CARTON
  final RationalRatio baseRatio; // 1 package = baseRatio canonical base units
  final int version;
  final bool isActive;

  const ProductPackagingConfig({
    required this.id,
    required this.workspaceId,
    required this.productId,
    required this.productUnitConfigId,
    required this.packageCode,
    required this.baseRatio,
    this.version = 1,
    this.isActive = true,
  });
}

/// Product master entity (REL-PC-02/03, OPEN-INV-01, D21).
class ProductItem {
  final String id;
  final String workspaceId;
  final String sku;
  final String name;
  final String? categoryId;
  final String? primaryBarcode;
  final bool isBatchTracked;
  final ProductFractionalPolicy fractionalPolicy;
  final int lowStockThresholdScaled;
  final ProductUnitConfig unitConfig;
  final List<UnitConversionItem> physicalConversions;
  final List<ProductPackagingConfig> packagingConfigs;
  final bool isArchived;

  const ProductItem({
    required this.id,
    required this.workspaceId,
    required this.sku,
    required this.name,
    this.categoryId,
    this.primaryBarcode,
    required this.isBatchTracked,
    required this.fractionalPolicy,
    required this.lowStockThresholdScaled,
    required this.unitConfig,
    this.physicalConversions = const [],
    this.packagingConfigs = const [],
    this.isArchived = false,
  });

  ProductItem copyWith({
    String? name,
    String? categoryId,
    String? primaryBarcode,
    int? lowStockThresholdScaled,
    List<UnitConversionItem>? physicalConversions,
    List<ProductPackagingConfig>? packagingConfigs,
    bool? isArchived,
  }) {
    return ProductItem(
      id: id,
      workspaceId: workspaceId,
      sku: sku,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      primaryBarcode: primaryBarcode ?? this.primaryBarcode,
      isBatchTracked: isBatchTracked,
      fractionalPolicy: fractionalPolicy,
      lowStockThresholdScaled:
          lowStockThresholdScaled ?? this.lowStockThresholdScaled,
      unitConfig: unitConfig,
      physicalConversions: physicalConversions ?? this.physicalConversions,
      packagingConfigs: packagingConfigs ?? this.packagingConfigs,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}

/// PhysicalBatch — independent of Location (OPEN-INV-02, D05).
class PhysicalBatchItem {
  final String id;
  final String workspaceId;
  final String productId;
  final String batchNumber;
  final PhysicalBatchStatus status;
  final DateTime? expiryDate;
  final DateTime createdAt;

  const PhysicalBatchItem({
    required this.id,
    required this.workspaceId,
    required this.productId,
    required this.batchNumber,
    required this.status,
    this.expiryDate,
    required this.createdAt,
  });

  bool isExpired(DateTime now) =>
      expiryDate != null && expiryDate!.isBefore(now);

  bool isExpiringSoon(DateTime now, {int withinDays = 14}) =>
      expiryDate != null &&
      !expiryDate!.isBefore(now) &&
      expiryDate!.difference(now).inDays <= withinDays;

  PhysicalBatchItem copyWith({PhysicalBatchStatus? status}) {
    return PhysicalBatchItem(
      id: id,
      workspaceId: workspaceId,
      productId: productId,
      batchNumber: batchNumber,
      status: status ?? this.status,
      expiryDate: expiryDate,
      createdAt: createdAt,
    );
  }
}

/// Group A Option A: Unified InventoryBalance (REL-INV-03/04/05/07).
/// `productId` is mandatory; `physicalBatchId` is nullable (null iff non-batched).
class InventoryBalanceItem {
  final String id;
  final String workspaceId;
  final String locationId;
  final String productId;
  final String? physicalBatchId;
  final int quantityScaled;
  final int reservedQuantityScaled;
  final int version;
  final DateTime updatedAt;

  const InventoryBalanceItem({
    required this.id,
    required this.workspaceId,
    required this.locationId,
    required this.productId,
    this.physicalBatchId,
    required this.quantityScaled,
    this.reservedQuantityScaled = 0,
    this.version = 1,
    required this.updatedAt,
  });

  int get availableQuantityScaled => quantityScaled - reservedQuantityScaled;

  InventoryBalanceItem copyWith({
    int? quantityScaled,
    int? reservedQuantityScaled,
    int? version,
    DateTime? updatedAt,
  }) {
    return InventoryBalanceItem(
      id: id,
      workspaceId: workspaceId,
      locationId: locationId,
      productId: productId,
      physicalBatchId: physicalBatchId,
      quantityScaled: quantityScaled ?? this.quantityScaled,
      reservedQuantityScaled:
          reservedQuantityScaled ?? this.reservedQuantityScaled,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Immutable 1:1 TransactionUnitSnapshot (REL-LED-06, REL-UOM-07, REL-UOM-09, D11).
class TransactionUnitSnapshotItem {
  final String id;
  final String stockTransactionLineId;
  final String? unitConversionId; // XOR with packagingConfigId
  final String? packagingConfigId; // XOR with unitConversionId
  final String inputUnitCode;
  final bool isPackagingUnit;
  final String baseUomCode;
  final RationalRatio appliedRatio;
  final int enteredQuantityScaled;
  final int canonicalQuantityScaled;

  TransactionUnitSnapshotItem({
    required this.id,
    required this.stockTransactionLineId,
    this.unitConversionId,
    this.packagingConfigId,
    required this.inputUnitCode,
    required this.isPackagingUnit,
    required this.baseUomCode,
    required this.appliedRatio,
    required this.enteredQuantityScaled,
    required this.canonicalQuantityScaled,
  }) : assert(
         !(unitConversionId != null && packagingConfigId != null),
         'REL-UOM-07 and REL-UOM-09 are mutually exclusive (Group B Option B).',
       );
}

enum StockTransactionType {
  stockIn,
  stockOut,
  adjustment,
  disposalRequest,
  disposalPosted,
  transferOut,
  transferIn,
  transferVarianceAdj,
  reversal,
}

enum StockTransactionStatus { draft, pendingApproval, posted, rejected, cancelled }

/// Append-only StockTransactionHeader + single/multi line payload (D07, D09, D28).
class StockTransactionRecord {
  final String id;
  final String workspaceId;
  final StockTransactionType type;
  final StockTransactionStatus status;
  final String locationId;
  final String productId;
  final String? physicalBatchId;
  final int canonicalQuantityDeltaScaled; // + for IN, - for OUT
  final int absoluteCanonicalQuantityScaled;
  final TransactionUnitSnapshotItem unitSnapshot;
  final String actorUserId;
  final String actorDisplayName;
  final String? approvedByDisplayName;
  final String? transferHeaderId; // D09 shared Transfer ID
  final String? reversesTransactionId; // D07
  final String reason;
  final DateTime occurredAt;

  const StockTransactionRecord({
    required this.id,
    required this.workspaceId,
    required this.type,
    required this.status,
    required this.locationId,
    required this.productId,
    this.physicalBatchId,
    required this.canonicalQuantityDeltaScaled,
    required this.absoluteCanonicalQuantityScaled,
    required this.unitSnapshot,
    required this.actorUserId,
    required this.actorDisplayName,
    this.approvedByDisplayName,
    this.transferHeaderId,
    this.reversesTransactionId,
    this.reason = '',
    required this.occurredAt,
  });

  StockTransactionRecord copyWith({
    StockTransactionStatus? status,
    StockTransactionType? type,
    String? approvedByDisplayName,
  }) {
    return StockTransactionRecord(
      id: id,
      workspaceId: workspaceId,
      type: type ?? this.type,
      status: status ?? this.status,
      locationId: locationId,
      productId: productId,
      physicalBatchId: physicalBatchId,
      canonicalQuantityDeltaScaled: canonicalQuantityDeltaScaled,
      absoluteCanonicalQuantityScaled: absoluteCanonicalQuantityScaled,
      unitSnapshot: unitSnapshot,
      actorUserId: actorUserId,
      actorDisplayName: actorDisplayName,
      approvedByDisplayName:
          approvedByDisplayName ?? this.approvedByDisplayName,
      transferHeaderId: transferHeaderId,
      reversesTransactionId: reversesTransactionId,
      reason: reason,
      occurredAt: occurredAt,
    );
  }
}

/// Separate linked ReversalRecord (D07, REL-REV-01..05).
class ReversalRecord {
  final String id;
  final String workspaceId;
  final String originalTransactionId;
  final String compensatingTransactionId;
  final int reversedQuantityScaled;
  final String actorUserId;
  final String actorDisplayName;
  final String reason;
  final DateTime createdAt;

  const ReversalRecord({
    required this.id,
    required this.workspaceId,
    required this.originalTransactionId,
    required this.compensatingTransactionId,
    required this.reversedQuantityScaled,
    required this.actorUserId,
    required this.actorDisplayName,
    required this.reason,
    required this.createdAt,
  });
}

enum TransferLifecycleStatus {
  approved,
  inTransit,
  partiallyReceived,
  completed,
  closedWithVariance,
  cancelled,
}

enum TransferVarianceStatus { recorded, approvedResolved }

/// TransferVariance record following D20 (Record -> Approval -> Resolution).
class TransferVarianceRecord {
  final String id;
  final String workspaceId;
  final String transferHeaderId;
  final int varianceQuantityScaled;
  final String reason;
  final TransferVarianceStatus status;
  final String? adjustmentTransactionId;
  final String? approvedByDisplayName;
  final DateTime recordedAt;

  const TransferVarianceRecord({
    required this.id,
    required this.workspaceId,
    required this.transferHeaderId,
    required this.varianceQuantityScaled,
    required this.reason,
    required this.status,
    this.adjustmentTransactionId,
    this.approvedByDisplayName,
    required this.recordedAt,
  });

  TransferVarianceRecord copyWith({
    TransferVarianceStatus? status,
    String? adjustmentTransactionId,
    String? approvedByDisplayName,
  }) {
    return TransferVarianceRecord(
      id: id,
      workspaceId: workspaceId,
      transferHeaderId: transferHeaderId,
      varianceQuantityScaled: varianceQuantityScaled,
      reason: reason,
      status: status ?? this.status,
      adjustmentTransactionId:
          adjustmentTransactionId ?? this.adjustmentTransactionId,
      approvedByDisplayName:
          approvedByDisplayName ?? this.approvedByDisplayName,
      recordedAt: recordedAt,
    );
  }
}

/// Multi-Event Stock Transfer (D09, D19, D20, REL-TR-01..15).
class StockTransferRecord {
  final String id;
  final String workspaceId;
  final String referenceCode;
  final String sourceLocationId;
  final String destinationLocationId;
  final String productId;
  final String? physicalBatchId;
  final int requestedQuantityScaled;
  final int shippedQuantityScaled;
  final int receivedQuantityScaled;
  final int resolvedVarianceScaled;
  final TransferLifecycleStatus status;
  final String initiatedByDisplayName;
  final DateTime createdAt;
  final List<TransferVarianceRecord> variances;

  const StockTransferRecord({
    required this.id,
    required this.workspaceId,
    required this.referenceCode,
    required this.sourceLocationId,
    required this.destinationLocationId,
    required this.productId,
    this.physicalBatchId,
    required this.requestedQuantityScaled,
    this.shippedQuantityScaled = 0,
    this.receivedQuantityScaled = 0,
    this.resolvedVarianceScaled = 0,
    required this.status,
    required this.initiatedByDisplayName,
    required this.createdAt,
    this.variances = const [],
  });

  int get inTransitQuantityScaled =>
      shippedQuantityScaled - receivedQuantityScaled - resolvedVarianceScaled;

  StockTransferRecord copyWith({
    int? shippedQuantityScaled,
    int? receivedQuantityScaled,
    int? resolvedVarianceScaled,
    TransferLifecycleStatus? status,
    List<TransferVarianceRecord>? variances,
  }) {
    return StockTransferRecord(
      id: id,
      workspaceId: workspaceId,
      referenceCode: referenceCode,
      sourceLocationId: sourceLocationId,
      destinationLocationId: destinationLocationId,
      productId: productId,
      physicalBatchId: physicalBatchId,
      requestedQuantityScaled: requestedQuantityScaled,
      shippedQuantityScaled:
          shippedQuantityScaled ?? this.shippedQuantityScaled,
      receivedQuantityScaled:
          receivedQuantityScaled ?? this.receivedQuantityScaled,
      resolvedVarianceScaled:
          resolvedVarianceScaled ?? this.resolvedVarianceScaled,
      status: status ?? this.status,
      initiatedByDisplayName: initiatedByDisplayName,
      createdAt: createdAt,
      variances: variances ?? this.variances,
    );
  }
}

/// Independent AuditLog entry (D02, Axis 2 decoupled).
class AuditLogEntry {
  final String id;
  final String? workspaceId;
  final String actorDisplayName;
  final String actorRoleSnapshot;
  final String action;
  final String targetEntityType;
  final String targetEntityId;
  final String summary;
  final DateTime occurredAt;

  const AuditLogEntry({
    required this.id,
    this.workspaceId,
    required this.actorDisplayName,
    required this.actorRoleSnapshot,
    required this.action,
    required this.targetEntityType,
    required this.targetEntityId,
    required this.summary,
    required this.occurredAt,
  });
}

/// Independent Notification with per-user read-receipt tracking (D03, OPEN-NOTIF-01).
class NotificationRecord {
  final String id;
  final String? workspaceId;
  final String title;
  final String body;
  final String category;
  final bool isReadByCurrentUser;
  final Set<String> readByUserIds;
  final DateTime createdAt;

  const NotificationRecord({
    required this.id,
    this.workspaceId,
    required this.title,
    required this.body,
    required this.category,
    this.isReadByCurrentUser = false,
    this.readByUserIds = const {},
    required this.createdAt,
  });

  bool isReadByUser(String userId) =>
      isReadByCurrentUser || readByUserIds.contains(userId);

  NotificationRecord copyWith({
    bool? isReadByCurrentUser,
    Set<String>? readByUserIds,
  }) {
    return NotificationRecord(
      id: id,
      workspaceId: workspaceId,
      title: title,
      body: body,
      category: category,
      isReadByCurrentUser: isReadByCurrentUser ?? this.isReadByCurrentUser,
      readByUserIds: readByUserIds ?? this.readByUserIds,
      createdAt: createdAt,
    );
  }
}

/// D06 Short-Lived Reservation Lease (5 minutes default).
enum ReservationStatus { active, committed, released, expired }

class InventoryReservationItem {
  final String id;
  final String workspaceId;
  final String productId;
  final String locationId;
  final String? physicalBatchId;
  final int quantityScaled;
  final ReservationStatus status;
  final String reason;
  final String createdByDisplayName;
  final DateTime createdAt;
  final DateTime expiresAt;

  const InventoryReservationItem({
    required this.id,
    required this.workspaceId,
    required this.productId,
    required this.locationId,
    this.physicalBatchId,
    required this.quantityScaled,
    required this.status,
    required this.reason,
    required this.createdByDisplayName,
    required this.createdAt,
    required this.expiresAt,
  });

  InventoryReservationItem copyWith({ReservationStatus? status}) =>
      InventoryReservationItem(
        id: id,
        workspaceId: workspaceId,
        productId: productId,
        locationId: locationId,
        physicalBatchId: physicalBatchId,
        quantityScaled: quantityScaled,
        status: status ?? this.status,
        reason: reason,
        createdByDisplayName: createdByDisplayName,
        createdAt: createdAt,
        expiresAt: expiresAt,
      );
}

/// D04 / D18 Custom Workspace Role definition.
class CustomRoleItem {
  final String id;
  final String workspaceId;
  final String name;
  final String description;
  final List<String> permissions;

  const CustomRoleItem({
    required this.id,
    required this.workspaceId,
    required this.name,
    required this.description,
    required this.permissions,
  });
}
