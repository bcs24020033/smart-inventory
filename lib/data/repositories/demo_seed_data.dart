/// Revision 12A.6 Aligned Seed Data for the Offline-First Repository.
/// Demonstrates:
/// - Multi-Workspace isolation (ACTIVE vs ARCHIVED — D01, D08)
/// - Global Physical UOM catalogue (COUNT / MASS / VOLUME — D12, CM-02)
/// - Group A Option A: Unified InventoryBalance (batched + non-batched rows)
/// - Group B Option B: ProductPackagingConfiguration anchored to ProductUnitConfig
/// - Group C Option A: Single-role WorkspaceMembership + soft-revoked D02 history
/// - D05 PhysicalBatch quarantine & expiry alerts
/// - RBAC-02 pending Disposal Request & D19/D20 multi-event Transfer in transit
library;

import '../../core/domain/lifecycle_models.dart';
import '../../core/domain/quantity_math.dart';
import '../../core/domain/rbac_policy.dart';
import '../../core/domain/sync_queue_scheduler.dart';
import '../../models/domain_entities.dart';

class RepositorySeedBundle {
  final UserIdentity currentUser;
  final List<UnitOfMeasureItem> globalUnits;
  final List<WorkspaceSummary> workspaces;
  final List<WarehouseItem> warehouses;
  final List<StorageLocationItem> locations;
  final List<WorkspaceMembershipItem> memberships;
  final List<CategoryItem> categories;
  final List<ProductItem> products;
  final List<PhysicalBatchItem> batches;
  final List<InventoryBalanceItem> balances;
  final List<StockTransactionRecord> transactions;
  final List<ReversalRecord> reversals;
  final List<StockTransferRecord> transfers;
  final List<AuditLogEntry> auditLogs;
  final List<NotificationRecord> notifications;
  final List<SyncQueueItemSnapshot> syncQueue;

  const RepositorySeedBundle({
    required this.currentUser,
    required this.globalUnits,
    required this.workspaces,
    required this.warehouses,
    required this.locations,
    required this.memberships,
    required this.categories,
    required this.products,
    required this.batches,
    required this.balances,
    required this.transactions,
    required this.reversals,
    required this.transfers,
    required this.auditLogs,
    required this.notifications,
    required this.syncQueue,
  });
}

abstract class DemoSeedData {
  static RepositorySeedBundle build({DateTime? clock}) {
    final now = clock ?? DateTime.now().toUtc();
    const s = QuantityMath.scaleFactor;

    const currentUser = UserIdentity(
      id: 'usr_owner_01',
      displayName: 'Alex Chen',
      email: 'alex.chen@smartinventory.app',
    );

    const globalUnits = <UnitOfMeasureItem>[
      UnitOfMeasureItem(
        id: 'uom_ea',
        code: 'EA',
        name: 'Each',
        dimension: UnitDimension.count,
      ),
      UnitOfMeasureItem(
        id: 'uom_g',
        code: 'g',
        name: 'Gram',
        dimension: UnitDimension.mass,
      ),
      UnitOfMeasureItem(
        id: 'uom_kg',
        code: 'kg',
        name: 'Kilogram',
        dimension: UnitDimension.mass,
      ),
      UnitOfMeasureItem(
        id: 'uom_ml',
        code: 'mL',
        name: 'Milliliter',
        dimension: UnitDimension.volume,
      ),
      UnitOfMeasureItem(
        id: 'uom_l',
        code: 'L',
        name: 'Liter',
        dimension: UnitDimension.volume,
      ),
    ];

    final workspaces = <WorkspaceSummary>[
      WorkspaceSummary(
        id: 'ws_apex',
        name: 'Apex Cold-Chain Logistics',
        code: 'APEX-SG',
        currencyCode: 'USD',
        operationalState: WorkspaceOperationalState.active,
        auditRetentionState: AuditRetentionState.retained,
        localLifecycleState: LocalDeviceLifecycleState.syncedActive,
        createdAt: now.subtract(const Duration(days: 120)),
      ),
      WorkspaceSummary(
        id: 'ws_legacy',
        name: 'Harbor Depot (2025 Archive)',
        code: 'HRB-ARC',
        currencyCode: 'USD',
        operationalState: WorkspaceOperationalState.archived,
        auditRetentionState: AuditRetentionState.retained,
        localLifecycleState: LocalDeviceLifecycleState.pausedReadOnly,
        createdAt: now.subtract(const Duration(days: 410)),
      ),
    ];

    const warehouses = <WarehouseItem>[
      WarehouseItem(
        id: 'wh_central',
        workspaceId: 'ws_apex',
        name: 'Central Distribution Hub',
        code: 'WH-CEN',
      ),
      WarehouseItem(
        id: 'wh_east',
        workspaceId: 'ws_apex',
        name: 'East Retail Depot',
        code: 'WH-EST',
      ),
      WarehouseItem(
        id: 'wh_legacy',
        workspaceId: 'ws_legacy',
        name: 'Archived Harbor Vault',
        code: 'WH-ARC',
      ),
    ];

    const locations = <StorageLocationItem>[
      StorageLocationItem(
        id: 'loc_a1',
        workspaceId: 'ws_apex',
        warehouseId: 'wh_central',
        name: 'Cold Room A1',
        code: 'CEN-A1',
        latitude: 30.2672,
        longitude: -97.7431,
      ),
      StorageLocationItem(
        id: 'loc_b2',
        workspaceId: 'ws_apex',
        warehouseId: 'wh_central',
        name: 'Dry Rack B2',
        code: 'CEN-B2',
        latitude: 30.2685,
        longitude: -97.7419,
      ),
      StorageLocationItem(
        id: 'loc_e1',
        workspaceId: 'ws_apex',
        warehouseId: 'wh_east',
        name: 'East Staging E1',
        code: 'EST-E1',
        latitude: 30.2748,
        longitude: -97.7315,
      ),
      StorageLocationItem(
        id: 'loc_arc1',
        workspaceId: 'ws_legacy',
        warehouseId: 'wh_legacy',
        name: 'Archive Bay 01',
        code: 'ARC-01',
        latitude: 30.2500,
        longitude: -97.7500,
      ),
    ];

    final memberships = <WorkspaceMembershipItem>[
      WorkspaceMembershipItem(
        id: 'mem_01',
        workspaceId: 'ws_apex',
        userId: currentUser.id,
        userDisplayName: currentUser.displayName,
        userEmail: currentUser.email,
        role: WorkspaceRole.owner,
        status: MembershipStatus.active,
        joinedAt: now.subtract(const Duration(days: 120)),
      ),
      WorkspaceMembershipItem(
        id: 'mem_02',
        workspaceId: 'ws_apex',
        userId: 'usr_admin_02',
        userDisplayName: 'Priya Nair',
        userEmail: 'priya.nair@smartinventory.app',
        role: WorkspaceRole.admin,
        status: MembershipStatus.active,
        joinedAt: now.subtract(const Duration(days: 90)),
      ),
      WorkspaceMembershipItem(
        id: 'mem_03',
        workspaceId: 'ws_apex',
        userId: 'usr_mgr_03',
        userDisplayName: 'Marcus Vance',
        userEmail: 'marcus.vance@smartinventory.app',
        role: WorkspaceRole.manager,
        status: MembershipStatus.active,
        joinedAt: now.subtract(const Duration(days: 65)),
      ),
      WorkspaceMembershipItem(
        id: 'mem_04',
        workspaceId: 'ws_apex',
        userId: 'usr_staff_04',
        userDisplayName: 'Lin Wei',
        userEmail: 'lin.wei@smartinventory.app',
        role: WorkspaceRole.staff,
        status: MembershipStatus.active,
        joinedAt: now.subtract(const Duration(days: 30)),
      ),
      // Soft-revoked membership preserved for D02 audit trail (OPEN-WS-03 Option A)
      WorkspaceMembershipItem(
        id: 'mem_05_revoked',
        workspaceId: 'ws_apex',
        userId: 'usr_former_05',
        userDisplayName: 'Devon Brooks',
        userEmail: 'devon.brooks@smartinventory.app',
        role: WorkspaceRole.staff,
        status: MembershipStatus.revoked,
        version: 2,
        joinedAt: now.subtract(const Duration(days: 100)),
        revokedAt: now.subtract(const Duration(days: 12)),
      ),
      WorkspaceMembershipItem(
        id: 'mem_legacy_01',
        workspaceId: 'ws_legacy',
        userId: currentUser.id,
        userDisplayName: currentUser.displayName,
        userEmail: currentUser.email,
        role: WorkspaceRole.owner,
        status: MembershipStatus.active,
        joinedAt: now.subtract(const Duration(days: 410)),
      ),
    ];

    const categories = <CategoryItem>[
      CategoryItem(
        id: 'cat_pharma',
        workspaceId: 'ws_apex',
        name: 'Clinical Consumables',
        description: 'Batch-controlled sterile and cold-chain supplies',
      ),
      CategoryItem(
        id: 'cat_raw',
        workspaceId: 'ws_apex',
        name: 'Bulk Reagents & Media',
        description: 'Mass and volume measured laboratory stock',
      ),
      CategoryItem(
        id: 'cat_hardware',
        workspaceId: 'ws_apex',
        name: 'Warehouse Equipment',
        description: 'Non-batched scanners, labels, and packaging supplies',
      ),
      CategoryItem(
        id: 'cat_legacy',
        workspaceId: 'ws_legacy',
        name: 'Archived Stock',
        description: 'Read-only historical items',
      ),
    ];

    final products = <ProductItem>[
      ProductItem(
        id: 'prd_vial',
        workspaceId: 'ws_apex',
        sku: 'CLN-SAL-100',
        name: 'Sterile Saline Ampoule 10mL',
        categoryId: 'cat_pharma',
        primaryBarcode: '8901234500011',
        isBatchTracked: true,
        fractionalPolicy: ProductFractionalPolicy.wholeUnitsOnly,
        lowStockThresholdScaled: 40 * s,
        unitConfig: const ProductUnitConfig(
          id: 'puc_vial',
          workspaceId: 'ws_apex',
          productId: 'prd_vial',
          baseUomId: 'uom_ea',
          baseUomCode: 'EA',
          dimension: UnitDimension.count,
        ),
        packagingConfigs: [
          ProductPackagingConfig(
            id: 'pkg_vial_box',
            workspaceId: 'ws_apex',
            productId: 'prd_vial',
            productUnitConfigId: 'puc_vial',
            packageCode: 'BOX',
            baseRatio: RationalRatio(numerator: 24, denominator: 1),
          ),
          ProductPackagingConfig(
            id: 'pkg_vial_case',
            workspaceId: 'ws_apex',
            productId: 'prd_vial',
            productUnitConfigId: 'puc_vial',
            packageCode: 'CASE',
            baseRatio: RationalRatio(numerator: 120, denominator: 1),
          ),
        ],
      ),
      ProductItem(
        id: 'prd_reagent',
        workspaceId: 'ws_apex',
        sku: 'RGT-BUF-500',
        name: 'Phosphate Buffer Powder',
        categoryId: 'cat_raw',
        primaryBarcode: '8901234500028',
        isBatchTracked: true,
        fractionalPolicy: const ProductFractionalPolicy(
          allowFractional: true,
          maxDecimalPlaces: 3,
        ),
        lowStockThresholdScaled: 2500 * s,
        unitConfig: const ProductUnitConfig(
          id: 'puc_reagent',
          workspaceId: 'ws_apex',
          productId: 'prd_reagent',
          baseUomId: 'uom_g',
          baseUomCode: 'g',
          dimension: UnitDimension.mass,
        ),
        physicalConversions: [
          UnitConversionItem(
            id: 'uc_reagent_kg',
            workspaceId: 'ws_apex',
            productUnitConfigId: 'puc_reagent',
            sourceUomId: 'uom_kg',
            sourceUomCode: 'kg',
            targetUomId: 'uom_g',
            targetUomCode: 'g',
            dimension: UnitDimension.mass,
            ratio: RationalRatio(numerator: 1000, denominator: 1),
          ),
        ],
        packagingConfigs: [
          ProductPackagingConfig(
            id: 'pkg_reagent_drum',
            workspaceId: 'ws_apex',
            productId: 'prd_reagent',
            productUnitConfigId: 'puc_reagent',
            packageCode: 'DRUM',
            baseRatio: RationalRatio(numerator: 5000, denominator: 1),
          ),
        ],
      ),
      ProductItem(
        id: 'prd_labels',
        workspaceId: 'ws_apex',
        sku: 'EQP-LBL-4X6',
        name: 'Thermal Shipping Labels 4x6',
        categoryId: 'cat_hardware',
        primaryBarcode: '8901234500035',
        isBatchTracked: false,
        fractionalPolicy: ProductFractionalPolicy.wholeUnitsOnly,
        lowStockThresholdScaled: 50 * s,
        unitConfig: const ProductUnitConfig(
          id: 'puc_labels',
          workspaceId: 'ws_apex',
          productId: 'prd_labels',
          baseUomId: 'uom_ea',
          baseUomCode: 'EA',
          dimension: UnitDimension.count,
        ),
        packagingConfigs: [
          ProductPackagingConfig(
            id: 'pkg_labels_pack',
            workspaceId: 'ws_apex',
            productId: 'prd_labels',
            productUnitConfigId: 'puc_labels',
            packageCode: 'PACK',
            baseRatio: RationalRatio(numerator: 10, denominator: 1),
          ),
        ],
      ),
      ProductItem(
        id: 'prd_ethanol',
        workspaceId: 'ws_apex',
        sku: 'SOL-ETH-70',
        name: 'Isopropyl Sanitizer Solution 70%',
        categoryId: 'cat_raw',
        primaryBarcode: '8901234500042',
        isBatchTracked: false,
        fractionalPolicy: const ProductFractionalPolicy(
          allowFractional: true,
          maxDecimalPlaces: 2,
        ),
        lowStockThresholdScaled: 15 * s,
        unitConfig: const ProductUnitConfig(
          id: 'puc_ethanol',
          workspaceId: 'ws_apex',
          productId: 'prd_ethanol',
          baseUomId: 'uom_l',
          baseUomCode: 'L',
          dimension: UnitDimension.volume,
        ),
        physicalConversions: [
          UnitConversionItem(
            id: 'uc_ethanol_ml',
            workspaceId: 'ws_apex',
            productUnitConfigId: 'puc_ethanol',
            sourceUomId: 'uom_ml',
            sourceUomCode: 'mL',
            targetUomId: 'uom_l',
            targetUomCode: 'L',
            dimension: UnitDimension.volume,
            ratio: RationalRatio(numerator: 1, denominator: 1000),
          ),
        ],
      ),
      ProductItem(
        id: 'prd_legacy_crate',
        workspaceId: 'ws_legacy',
        sku: 'ARC-CRT-01',
        name: 'Insulated Transit Crate (Legacy)',
        categoryId: 'cat_legacy',
        isBatchTracked: false,
        fractionalPolicy: ProductFractionalPolicy.wholeUnitsOnly,
        lowStockThresholdScaled: 5 * s,
        unitConfig: const ProductUnitConfig(
          id: 'puc_legacy',
          workspaceId: 'ws_legacy',
          productId: 'prd_legacy_crate',
          baseUomId: 'uom_ea',
          baseUomCode: 'EA',
          dimension: UnitDimension.count,
        ),
      ),
    ];

    final batches = <PhysicalBatchItem>[
      PhysicalBatchItem(
        id: 'bat_vial_a',
        workspaceId: 'ws_apex',
        productId: 'prd_vial',
        batchNumber: 'LOT-2026-A104',
        status: PhysicalBatchStatus.active,
        expiryDate: now.add(const Duration(days: 9)), // Expiring soon alert
        createdAt: now.subtract(const Duration(days: 45)),
      ),
      PhysicalBatchItem(
        id: 'bat_vial_q',
        workspaceId: 'ws_apex',
        productId: 'prd_vial',
        batchNumber: 'LOT-2026-Q099',
        status: PhysicalBatchStatus.quarantined, // D05 Quarantine alert
        expiryDate: now.add(const Duration(days: 120)),
        createdAt: now.subtract(const Duration(days: 20)),
      ),
      PhysicalBatchItem(
        id: 'bat_rgt_01',
        workspaceId: 'ws_apex',
        productId: 'prd_reagent',
        batchNumber: 'RGT-8842-M',
        status: PhysicalBatchStatus.active,
        expiryDate: now.add(const Duration(days: 180)),
        createdAt: now.subtract(const Duration(days: 15)),
      ),
    ];

    final balances = <InventoryBalanceItem>[
      // Batched balances (physicalBatchId != null)
      InventoryBalanceItem(
        id: 'bal_01',
        workspaceId: 'ws_apex',
        locationId: 'loc_a1',
        productId: 'prd_vial',
        physicalBatchId: 'bat_vial_a',
        quantityScaled: 96 * s,
        reservedQuantityScaled: 12 * s,
        updatedAt: now.subtract(const Duration(hours: 3)),
      ),
      InventoryBalanceItem(
        id: 'bal_02',
        workspaceId: 'ws_apex',
        locationId: 'loc_a1',
        productId: 'prd_vial',
        physicalBatchId: 'bat_vial_q',
        quantityScaled: 24 * s,
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      InventoryBalanceItem(
        id: 'bal_03',
        workspaceId: 'ws_apex',
        locationId: 'loc_a1',
        productId: 'prd_reagent',
        physicalBatchId: 'bat_rgt_01',
        quantityScaled: 1850 * s, // Below 2500g threshold -> Low stock alert
        updatedAt: now.subtract(const Duration(hours: 5)),
      ),
      // Non-batched balances (physicalBatchId == null — Group A Option A)
      InventoryBalanceItem(
        id: 'bal_04',
        workspaceId: 'ws_apex',
        locationId: 'loc_b2',
        productId: 'prd_labels',
        physicalBatchId: null,
        quantityScaled: 32 * s, // Below 50 EA threshold -> Low stock alert
        updatedAt: now.subtract(const Duration(hours: 6)),
      ),
      InventoryBalanceItem(
        id: 'bal_05',
        workspaceId: 'ws_apex',
        locationId: 'loc_e1',
        productId: 'prd_ethanol',
        physicalBatchId: null,
        quantityScaled: 42500000, // 42.5 L
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
      // Archived workspace balance
      InventoryBalanceItem(
        id: 'bal_legacy_01',
        workspaceId: 'ws_legacy',
        locationId: 'loc_arc1',
        productId: 'prd_legacy_crate',
        physicalBatchId: null,
        quantityScaled: 18 * s,
        updatedAt: now.subtract(const Duration(days: 90)),
      ),
    ];

    final transactions = <StockTransactionRecord>[
      StockTransactionRecord(
        id: 'tx_seed_01',
        workspaceId: 'ws_apex',
        type: StockTransactionType.stockIn,
        status: StockTransactionStatus.posted,
        locationId: 'loc_a1',
        productId: 'prd_vial',
        physicalBatchId: 'bat_vial_a',
        canonicalQuantityDeltaScaled: 96 * s,
        absoluteCanonicalQuantityScaled: 96 * s,
        unitSnapshot: TransactionUnitSnapshotItem(
          id: 'snap_01',
          stockTransactionLineId: 'tx_seed_01',
          packagingConfigId: 'pkg_vial_box',
          inputUnitCode: 'BOX',
          isPackagingUnit: true,
          baseUomCode: 'EA',
          appliedRatio: RationalRatio(numerator: 24, denominator: 1),
          enteredQuantityScaled: 4 * s,
          canonicalQuantityScaled: 96 * s,
        ),
        actorUserId: 'usr_mgr_03',
        actorDisplayName: 'Marcus Vance',
        reason: 'Supplier cold-chain receipt PO-2026-441',
        occurredAt: now.subtract(const Duration(hours: 8)),
      ),
      StockTransactionRecord(
        id: 'tx_seed_02_disposal',
        workspaceId: 'ws_apex',
        type: StockTransactionType.disposalRequest,
        status: StockTransactionStatus.pendingApproval,
        locationId: 'loc_a1',
        productId: 'prd_vial',
        physicalBatchId: 'bat_vial_q',
        canonicalQuantityDeltaScaled: -24 * s,
        absoluteCanonicalQuantityScaled: 24 * s,
        unitSnapshot: TransactionUnitSnapshotItem(
          id: 'snap_02',
          stockTransactionLineId: 'tx_seed_02_disposal',
          packagingConfigId: 'pkg_vial_box',
          inputUnitCode: 'BOX',
          isPackagingUnit: true,
          baseUomCode: 'EA',
          appliedRatio: RationalRatio(numerator: 24, denominator: 1),
          enteredQuantityScaled: 1 * s,
          canonicalQuantityScaled: 24 * s,
        ),
        actorUserId: 'usr_staff_04',
        actorDisplayName: 'Lin Wei',
        reason: 'Temperature excursion on quarantined lot LOT-2026-Q099',
        occurredAt: now.subtract(const Duration(hours: 2)),
      ),
    ];

    final transfers = <StockTransferRecord>[
      StockTransferRecord(
        id: 'tr_seed_01',
        workspaceId: 'ws_apex',
        referenceCode: 'TRF-2026-019',
        sourceLocationId: 'loc_b2',
        destinationLocationId: 'loc_e1',
        productId: 'prd_labels',
        physicalBatchId: null,
        requestedQuantityScaled: 20 * s,
        shippedQuantityScaled: 20 * s,
        receivedQuantityScaled: 0,
        status: TransferLifecycleStatus.inTransit,
        initiatedByDisplayName: 'Marcus Vance',
        createdAt: now.subtract(const Duration(hours: 4)),
      ),
    ];

    final auditLogs = <AuditLogEntry>[
      AuditLogEntry(
        id: 'aud_01',
        workspaceId: 'ws_apex',
        actorDisplayName: 'Priya Nair',
        actorRoleSnapshot: 'ADMIN',
        action: 'BATCH_QUARANTINED',
        targetEntityType: 'PhysicalBatch',
        targetEntityId: 'bat_vial_q',
        summary: 'Quarantined LOT-2026-Q099 due to sensor threshold alert (D05).',
        occurredAt: now.subtract(const Duration(hours: 18)),
      ),
      AuditLogEntry(
        id: 'aud_02',
        workspaceId: 'ws_apex',
        actorDisplayName: 'Alex Chen',
        actorRoleSnapshot: 'OWNER',
        action: 'MEMBERSHIP_REVOKED',
        targetEntityType: 'WorkspaceMembership',
        targetEntityId: 'mem_05_revoked',
        summary: 'Revoked membership for Devon Brooks; audit history retained (D02).',
        occurredAt: now.subtract(const Duration(days: 12)),
      ),
      AuditLogEntry(
        id: 'aud_legacy_01',
        workspaceId: 'ws_legacy',
        actorDisplayName: 'Alex Chen',
        actorRoleSnapshot: 'OWNER',
        action: 'WORKSPACE_ARCHIVED',
        targetEntityType: 'Workspace',
        targetEntityId: 'ws_legacy',
        summary: 'Archived Harbor Depot workspace; AuditLog independently retained (D02/D08).',
        occurredAt: now.subtract(const Duration(days: 88)),
      ),
    ];

    final notifications = <NotificationRecord>[
      NotificationRecord(
        id: 'ntf_01',
        workspaceId: 'ws_apex',
        title: 'Disposal Approval Needed (RBAC-02)',
        body: 'Lin Wei submitted a 1 BOX (24 EA) disposal request for quarantined lot LOT-2026-Q099.',
        category: 'APPROVAL',
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      NotificationRecord(
        id: 'ntf_02',
        workspaceId: 'ws_apex',
        title: 'Batch Expiring Within 14 Days',
        body: 'LOT-2026-A104 (Sterile Saline Ampoule 10mL) expires in 9 days.',
        category: 'EXPIRY',
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      NotificationRecord(
        id: 'ntf_03',
        workspaceId: 'ws_apex',
        title: 'Low Stock Threshold Alert',
        body: 'Phosphate Buffer Powder (1850 g) and Thermal Shipping Labels (32 EA) are below threshold.',
        category: 'LOW_STOCK',
        isReadByCurrentUser: true,
        createdAt: now.subtract(const Duration(hours: 7)),
      ),
    ];

    final syncQueue = <SyncQueueItemSnapshot>[
      SyncQueueItemSnapshot(
        operationId: 'op_seed_01',
        workspaceId: 'ws_apex',
        aggregateType: 'StockTransaction',
        aggregateId: 'tx_seed_02_disposal',
        idempotencyKey: 'idem_seed_02_disposal',
        payloadHash: 'sha256_seed_disposal_02',
        sequenceOrder: 1,
        createdAt: now.subtract(const Duration(hours: 2)),
        status: SyncOperationStatus.pending,
        expectedVersionOrEtag: 'v1',
      ),
    ];

    return RepositorySeedBundle(
      currentUser: currentUser,
      globalUnits: globalUnits,
      workspaces: workspaces,
      warehouses: warehouses,
      locations: locations,
      memberships: memberships,
      categories: categories,
      products: products,
      batches: batches,
      balances: balances,
      transactions: transactions,
      reversals: const [],
      transfers: transfers,
      auditLogs: auditLogs,
      notifications: notifications,
      syncQueue: syncQueue,
    );
  }
}
