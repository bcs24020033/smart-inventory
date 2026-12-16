/// Async Repository Contract isolating UI/ViewModels from persistence layer.
/// Remediates AUD-CRIT-02: all repository methods return `Future<...>` so both
/// pre-F2.2 [LocalFileInventoryRepository] and future F2.2 Drift DAOs plug in
/// with zero ViewModel or UI rewrites once F2.1 Gate 1/2 are signed off.
library;

import '../../core/domain/lifecycle_models.dart';
import '../../core/domain/quantity_math.dart';
import '../../core/domain/rbac_policy.dart';
import '../../core/domain/sync_queue_scheduler.dart';
import '../../models/domain_entities.dart';

/// Input unit selection for stock movements (Group B Option B — D11, D12, D14-D16).
class MovementUnitChoice {
  final String label;
  final String unitCode;
  final bool isPackagingUnit;
  final UnitDimension? sourceDimension;
  final String? unitConversionId;
  final String? packagingConfigId;
  final RationalRatio ratio;

  const MovementUnitChoice({
    required this.label,
    required this.unitCode,
    required this.isPackagingUnit,
    this.sourceDimension,
    this.unitConversionId,
    this.packagingConfigId,
    required this.ratio,
  });
}

abstract class IInventoryRepository {
  // Global reference catalogue (CM-02)
  Future<List<UnitOfMeasureItem>> getGlobalUnits();
  Future<UserIdentity> getCurrentUser();
  Future<void> setCurrentUser(UserIdentity user);
  Future<void> hydrateServerWorkspaces({
    required UserIdentity user,
    required List<Map<String, dynamic>> serverWorkspaces,
  });

  // Workspaces, Warehouses, Locations & Memberships (D01, D08, OPEN-WS-03)
  Future<List<WorkspaceSummary>> getWorkspacesForUser(String userId);
  Future<WorkspaceSummary?> getWorkspaceById(String workspaceId);
  Future<List<WarehouseItem>> getWarehouses(String workspaceId);
  Future<WarehouseItem> createWarehouse({
    required String workspaceId,
    required String code,
    required String name,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  });
  Future<List<StorageLocationItem>> getLocations(String workspaceId);
  Future<StorageLocationItem> createLocation({
    required String workspaceId,
    required String warehouseId,
    required String code,
    required String name,
    double? latitude,
    double? longitude,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  });
  Future<List<WorkspaceMembershipItem>> getMemberships(String workspaceId);
  Future<WorkspaceMembershipItem?> getActiveMembership(
    String workspaceId,
    String userId,
  );
  Future<WorkspaceMembershipItem> inviteMember({
    required String workspaceId,
    required String displayName,
    required String email,
    required WorkspaceRole role,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  });
  Future<WorkspaceMembershipItem> updateMemberRole({
    required String workspaceId,
    required String membershipId,
    required WorkspaceRole newRole,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  });
  Future<WorkspaceMembershipItem> revokeMember({
    required String workspaceId,
    required String membershipId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  });
  Future<WorkspaceSummary> updateWorkspaceOperationalState({
    required String workspaceId,
    required WorkspaceOperationalState newState,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  });
  Future<List<CustomRoleItem>> getCustomRoles(String workspaceId);
  Future<CustomRoleItem> createCustomRole({
    required String workspaceId,
    required String name,
    required String description,
    required List<String> permissions,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  });

  // Categories, Products, Packaging & Batches
  Future<List<CategoryItem>> getCategories(String workspaceId);
  Future<CategoryItem> createCategory({
    required String workspaceId,
    required String name,
    String description = '',
    String? actorUserId,
    String actorDisplayName = 'System',
    WorkspaceRole actorRole = WorkspaceRole.owner,
  });
  Future<CategoryItem> updateCategory({
    required String workspaceId,
    required String categoryId,
    String? name,
    String? description,
    bool? isArchived,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  });
  Future<List<ProductItem>> getProducts(String workspaceId);
  Future<ProductItem> createProduct({
    required String workspaceId,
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
  });
  Future<ProductItem> updateProduct({
    required String workspaceId,
    required String productId,
    String? name,
    String? categoryId,
    String? primaryBarcode,
    int? lowStockThresholdScaled,
    bool? isArchived,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  });
  Future<ProductItem> addPackagingConfiguration({
    required String workspaceId,
    required String productId,
    required String packageCode,
    required RationalRatio baseRatio,
    String actorDisplayName = 'System',
    WorkspaceRole actorRole = WorkspaceRole.owner,
  });
  Future<List<PhysicalBatchItem>> getBatches(
    String workspaceId, {
    String? productId,
  });
  Future<PhysicalBatchItem> createBatch({
    required String workspaceId,
    required String productId,
    required String batchNumber,
    DateTime? expiryDate,
    String actorDisplayName = 'System',
    WorkspaceRole actorRole = WorkspaceRole.owner,
  });
  Future<PhysicalBatchItem> setBatchStatus({
    required String workspaceId,
    required String batchId,
    required PhysicalBatchStatus status,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  });

  // Unified InventoryBalance & D06 Reservations (Group A Option A — OPEN-INV-05/06)
  Future<List<InventoryBalanceItem>> getBalances(String workspaceId);
  Future<List<InventoryReservationItem>> getReservations(String workspaceId);
  Future<InventoryReservationItem> createReservation({
    required String workspaceId,
    required String productId,
    required String locationId,
    String? physicalBatchId,
    required int quantityScaled,
    required String reason,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  });
  Future<InventoryReservationItem> releaseReservation({
    required String workspaceId,
    required String reservationId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  });

  // Stock Transactions, Disposals & Reversals (D07, D28, RBAC-02)
  Future<List<StockTransactionRecord>> getTransactions(String workspaceId);
  Future<List<ReversalRecord>> getReversals(String workspaceId);
  Future<int> getAlreadyReversedScaled(String workspaceId, String originalTxId);

  Future<StockTransactionRecord> postStockMovement({
    required String workspaceId,
    required StockTransactionType type,
    required String locationId,
    required String productId,
    String? physicalBatchId,
    required int enteredQuantityScaled,
    required MovementUnitChoice unitChoice,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
    required String reason,
  });

  Future<StockTransactionRecord> approveDisposalRequest({
    required String workspaceId,
    required String transactionId,
    String? approverUserId,
    required String approverDisplayName,
    required WorkspaceRole approverRole,
  });

  Future<StockTransactionRecord> rejectDisposalRequest({
    required String workspaceId,
    required String transactionId,
    required String approverDisplayName,
    required WorkspaceRole approverRole,
    String notes = '',
  });

  Future<ReversalRecord> postReversal({
    required String workspaceId,
    required String originalTransactionId,
    required int requestedReversalScaled,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
    required String reason,
  });

  // Multi-Event Stock Transfers (D09, D19, D20)
  Future<List<StockTransferRecord>> getTransfers(String workspaceId);
  Future<StockTransferRecord> createTransfer({
    required String workspaceId,
    required String sourceLocationId,
    required String destinationLocationId,
    required String productId,
    String? physicalBatchId,
    required int requestedQuantityScaled,
    required String actorDisplayName,
    WorkspaceRole actorRole = WorkspaceRole.manager,
  });
  Future<StockTransferRecord> shipTransfer({
    required String workspaceId,
    required String transferId,
    required int shipQuantityScaled,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  });
  Future<StockTransferRecord> receiveTransfer({
    required String workspaceId,
    required String transferId,
    required int receiveQuantityScaled,
    int varianceQuantityScaled = 0,
    String varianceReason = '',
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  });
  Future<StockTransferRecord> approveTransferVariance({
    required String workspaceId,
    required String transferId,
    required String varianceId,
    required String approverUserId,
    required String approverDisplayName,
    required WorkspaceRole approverRole,
  });

  // Independent AuditLog & Notifications (D02, D03)
  Future<List<AuditLogEntry>> getAuditLogs(
    String workspaceId, {
    WorkspaceRole? requesterRole,
  });
  Future<List<NotificationRecord>> getNotifications(String workspaceId);
  Future<void> markNotificationRead(String notificationId, {String? userId});

  // Sync Queue Storage Bridge (D22-D30) + Inbound Server Pull
  Future<List<SyncQueueItemSnapshot>> getSyncQueue({String? workspaceId});
  Future<SyncQueueItemSnapshot> enqueueSyncOperation({
    required String workspaceId,
    required String aggregateType,
    required String aggregateId,
    required String payloadSummary,
    String operationType = 'STOCK_MOVEMENT',
    Map<String, Object?> payload = const <String, Object?>{},
    String? expectedVersionOrEtag,
  });
  Future<void> replaceSyncQueue(List<SyncQueueItemSnapshot> updatedQueue);
  Future<void> updateSyncItem(SyncQueueItemSnapshot updated);
  Future<int> purgeAcknowledgedSyncItems();
  Future<void> applyServerPullSnapshot(Map<String, Object?> snapshot);
}
