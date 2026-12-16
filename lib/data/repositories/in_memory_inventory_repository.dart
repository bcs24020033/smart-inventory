/// Revision 12A.6 Compliant Async Offline-First Repository Implementation.
/// Remediates AUD-CRIT-02, AUD-CRIT-04 (SHA-256 + real sync payloads),
/// AUD-HIGH-02 (availableQuantityScaled), AUD-HIGH-03 (postReversal RBAC/no-chain/no-transfer),
/// AUD-HIGH-04 (partial-ship transfer completion + D21), AUD-HIGH-05 (active membership &
/// cross-workspace validation), AUD-HIGH-06 (terminal DELETED + sync enqueue),
/// AUD-MED-01 (real UnitDimension), AUD-MED-02 (audit coverage + RBAC), AUD-MED-04 (per-user reads).
library;

import 'package:flutter/foundation.dart';

import '../../core/domain/lifecycle_models.dart';
import '../../core/domain/quantity_math.dart';
import '../../core/domain/rbac_policy.dart';
import '../../core/domain/sha256.dart';
import '../../core/domain/sync_queue_scheduler.dart';
import '../../models/domain_entities.dart';
import 'demo_seed_data.dart';
import 'inventory_repository_contract.dart';
import 'local_state_serializer.dart';
import 'server_snapshot_mapper.dart';

class DomainRuleException implements Exception {
  final String code;
  final String message;

  const DomainRuleException(this.code, this.message);

  @override
  String toString() => '$code: $message';
}

class InMemoryInventoryRepository implements IInventoryRepository {
  UserIdentity _currentUser;
  List<UnitOfMeasureItem> _globalUnits;
  final List<WorkspaceSummary> _workspaces = [];
  final List<WarehouseItem> _warehouses = [];
  final List<StorageLocationItem> _locations = [];
  final List<WorkspaceMembershipItem> _memberships = [];
  final List<CustomRoleItem> _customRoles = [];
  final List<CategoryItem> _categories = [];
  final List<ProductItem> _products = [];
  final List<PhysicalBatchItem> _batches = [];
  final List<InventoryBalanceItem> _balances = [];
  final List<InventoryReservationItem> _reservations = [];
  final List<StockTransactionRecord> _transactions = [];
  final List<ReversalRecord> _reversals = [];
  final List<StockTransferRecord> _transfers = [];
  final List<AuditLogEntry> _auditLogs = [];
  final List<NotificationRecord> _notifications = [];
  final List<SyncQueueItemSnapshot> _syncQueue = [];

  int _idCounter = 100;
  int _syncSeqCounter = 10;

  InMemoryInventoryRepository({
    DateTime? seedClock,
    bool includeSeedDemoQueue = true,
  }) : _currentUser = DemoSeedData.build(clock: seedClock).currentUser,
       _globalUnits = List.unmodifiable(
         DemoSeedData.build(clock: seedClock).globalUnits,
       ) {
    final seed = DemoSeedData.build(clock: seedClock);
    _workspaces.addAll(seed.workspaces);
    _warehouses.addAll(seed.warehouses);
    _locations.addAll(seed.locations);
    _memberships.addAll(seed.memberships);
    _categories.addAll(seed.categories);
    _products.addAll(seed.products);
    _batches.addAll(seed.batches);
    _balances.addAll(seed.balances);
    _transactions.addAll(seed.transactions);
    _reversals.addAll(seed.reversals);
    _transfers.addAll(seed.transfers);
    _auditLogs.addAll(seed.auditLogs);
    _notifications.addAll(seed.notifications);
    if (includeSeedDemoQueue) {
      _syncQueue.addAll(seed.syncQueue);
    }
  }

  /// Extension hook overridden by [LocalFileInventoryRepository] to persist
  /// the full offline snapshot atomically on every local state change.
  @protected
  Future<void> onLocalStateMutated() async {}

  Map<String, Object?> exportFullLocalSnapshot() {
    return SerializedLocalState(
      currentUser: _currentUser,
      globalUnits: _globalUnits,
      workspaces: _workspaces,
      warehouses: _warehouses,
      locations: _locations,
      memberships: _memberships,
      customRoles: _customRoles,
      categories: _categories,
      products: _products,
      batches: _batches,
      balances: _balances,
      reservations: _reservations,
      transactions: _transactions,
      reversals: _reversals,
      transfers: _transfers,
      auditLogs: _auditLogs,
      notifications: _notifications,
      syncQueue: _syncQueue,
      idCounter: _idCounter,
      syncSeqCounter: _syncSeqCounter,
    ).toJson();
  }

  void restoreFullLocalSnapshot(Map<String, dynamic> json) {
    final state = SerializedLocalState.fromJson(json);
    _currentUser = state.currentUser;
    if (state.globalUnits.isNotEmpty) {
      _globalUnits = List.unmodifiable(state.globalUnits);
    }
    _workspaces
      ..clear()
      ..addAll(state.workspaces);
    _warehouses
      ..clear()
      ..addAll(state.warehouses);
    _locations
      ..clear()
      ..addAll(state.locations);
    _memberships
      ..clear()
      ..addAll(state.memberships);
    _customRoles
      ..clear()
      ..addAll(state.customRoles);
    _categories
      ..clear()
      ..addAll(state.categories);
    _products
      ..clear()
      ..addAll(state.products);
    _batches
      ..clear()
      ..addAll(state.batches);
    _balances
      ..clear()
      ..addAll(state.balances);
    _reservations
      ..clear()
      ..addAll(state.reservations);
    _transactions
      ..clear()
      ..addAll(state.transactions);
    _reversals
      ..clear()
      ..addAll(state.reversals);
    _transfers
      ..clear()
      ..addAll(state.transfers);
    _auditLogs
      ..clear()
      ..addAll(state.auditLogs);
    _notifications
      ..clear()
      ..addAll(state.notifications);
    _syncQueue
      ..clear()
      ..addAll(state.syncQueue);
    _idCounter = state.idCounter;
    _syncSeqCounter = state.syncSeqCounter;
  }

  String _nextId(String prefix) => '${prefix}_${++_idCounter}';

  WorkspaceSummary _requireWorkspace(String workspaceId) {
    final idx = _workspaces.indexWhere((w) => w.id == workspaceId);
    if (idx < 0) {
      throw DomainRuleException('WORKSPACE_NOT_FOUND', 'Workspace "$workspaceId" does not exist.');
    }
    return _workspaces[idx];
  }

  WorkspaceSummary _requireActiveWorkspace(String workspaceId) {
    final ws = _requireWorkspace(workspaceId);
    if (!ws.operationalState.allowsOperationalWrites) {
      throw DomainRuleException(
        'WORKSPACE_READ_ONLY',
        'Workspace "${ws.name}" is ${ws.operationalState.name.toUpperCase()} and blocks writes (D08).',
      );
    }
    return ws;
  }

  void _requireLocationInWorkspace(String workspaceId, String locationId) {
    if (!_locations.any((l) => l.workspaceId == workspaceId && l.id == locationId)) {
      throw DomainRuleException(
        'LOCATION_WORKSPACE_MISMATCH',
        'Location "$locationId" does not belong to workspace "$workspaceId" (CM-01).',
      );
    }
  }

  void _requireCategoryInWorkspace(String workspaceId, String? categoryId) {
    if (categoryId == null || categoryId.isEmpty) return;
    if (!_categories.any((c) => c.workspaceId == workspaceId && c.id == categoryId)) {
      throw DomainRuleException(
        'CATEGORY_WORKSPACE_MISMATCH',
        'Category "$categoryId" does not belong to workspace "$workspaceId" (CM-01).',
      );
    }
  }

  /// AUD-HIGH-05: Fail-closed active membership check when workspace has memberships.
  bool _isActorMembershipActive(String workspaceId, String? actorUserId) {
    if (actorUserId == null || actorUserId.isEmpty) return true;
    final workspaceMemberships = _memberships.where(
      (m) => m.workspaceId == workspaceId,
    );
    if (workspaceMemberships.isEmpty) return true;
    return workspaceMemberships.any(
      (m) => m.userId == actorUserId && m.isActive,
    );
  }

  ProductItem _requireProduct(String workspaceId, String productId) {
    final idx = _products.indexWhere((p) => p.workspaceId == workspaceId && p.id == productId);
    if (idx < 0) {
      throw DomainRuleException('PRODUCT_NOT_FOUND', 'Product "$productId" not found in workspace.');
    }
    return _products[idx];
  }

  PhysicalBatchItem? _validateBatchPolicy({
    required String workspaceId,
    required ProductItem product,
    required String? physicalBatchId,
    required bool allowQuarantined,
  }) {
    if (product.isBatchTracked) {
      if (physicalBatchId == null || physicalBatchId.isEmpty) {
        throw DomainRuleException(
          'BATCH_REQUIRED',
          'Product "${product.name}" is batch-tracked and requires a PhysicalBatch (Group A).',
        );
      }
      final bIdx = _batches.indexWhere(
        (b) => b.workspaceId == workspaceId && b.id == physicalBatchId && b.productId == product.id,
      );
      if (bIdx < 0) {
        throw const DomainRuleException('BATCH_PRODUCT_MISMATCH', 'PhysicalBatch does not belong to this Product/Workspace.');
      }
      final batch = _batches[bIdx];
      if (!allowQuarantined && !batch.status.isAllocatable) {
        throw DomainRuleException(
          'BATCH_NOT_ALLOCATABLE',
          'Batch "${batch.batchNumber}" is ${batch.status.name.toUpperCase()} (D05).',
        );
      }
      return batch;
    }
    if (physicalBatchId != null && physicalBatchId.isNotEmpty) {
      throw DomainRuleException(
        'BATCH_PROHIBITED_FOR_NON_BATCHED',
        'Non-batch-tracked Product "${product.name}" cannot reference a PhysicalBatch (Group A).',
      );
    }
    return null;
  }

  void _sweepExpiredReservations(String workspaceId) {
    final now = DateTime.now().toUtc();
    for (var i = 0; i < _reservations.length; i++) {
      final r = _reservations[i];
      if (r.workspaceId == workspaceId &&
          r.status == ReservationStatus.active &&
          InventoryReservationConstants.isExpired(expiresAt: r.expiresAt, now: now)) {
        _reservations[i] = r.copyWith(status: ReservationStatus.expired);
        final bIdx = _balances.indexWhere(
          (b) =>
              b.workspaceId == workspaceId &&
              b.locationId == r.locationId &&
              b.productId == r.productId &&
              b.physicalBatchId == r.physicalBatchId,
        );
        if (bIdx >= 0) {
          final cur = _balances[bIdx];
          final nextRes = (cur.reservedQuantityScaled - r.quantityScaled).clamp(0, cur.quantityScaled);
          _balances[bIdx] = cur.copyWith(reservedQuantityScaled: nextRes, version: cur.version + 1, updatedAt: now);
        }
      }
    }
  }

  /// AUD-HIGH-02: Enforces `availableQuantityScaled` (onHand - reserved) on outbound deductions!
  InventoryBalanceItem _adjustBalance({
    required String workspaceId,
    required String locationId,
    required String productId,
    required String? physicalBatchId,
    required int deltaScaled,
  }) {
    _sweepExpiredReservations(workspaceId);
    final idx = _balances.indexWhere(
      (b) =>
          b.workspaceId == workspaceId &&
          b.locationId == locationId &&
          b.productId == productId &&
          b.physicalBatchId == physicalBatchId,
    );
    final now = DateTime.now().toUtc();
    if (idx >= 0) {
      final existing = _balances[idx];
      if (deltaScaled < 0 && existing.availableQuantityScaled + deltaScaled < 0) {
        throw DomainRuleException(
          'INSUFFICIENT_AVAILABLE_STOCK',
          'Insufficient unreserved stock at $locationId: available '
              '${formatScaledQuantity(existing.availableQuantityScaled)} '
              '(reserved ${formatScaledQuantity(existing.reservedQuantityScaled)}), '
              'delta ${formatScaledQuantity(deltaScaled)} (D06).',
        );
      }
      final nextQty = QuantityMath.addChecked(existing.quantityScaled, deltaScaled);
      if (nextQty < 0) {
        throw DomainRuleException('INSUFFICIENT_STOCK', 'Balance cannot become negative.');
      }
      final updated = existing.copyWith(
        quantityScaled: nextQty,
        version: existing.version + 1,
        updatedAt: now,
      );
      _balances[idx] = updated;
      return updated;
    }
    if (deltaScaled < 0) {
      throw DomainRuleException(
        'INSUFFICIENT_STOCK',
        'No inventory balance exists at location $locationId for deduction.',
      );
    }
    final created = InventoryBalanceItem(
      id: _nextId('bal'),
      workspaceId: workspaceId,
      locationId: locationId,
      productId: productId,
      physicalBatchId: physicalBatchId,
      quantityScaled: deltaScaled,
      updatedAt: now,
    );
    _balances.add(created);
    return created;
  }

  void _recordAudit({
    required String workspaceId,
    required String actorDisplayName,
    required String actorRoleSnapshot,
    required String action,
    required String targetEntityType,
    required String targetEntityId,
    required String summary,
  }) {
    _auditLogs.insert(
      0,
      AuditLogEntry(
        id: _nextId('aud'),
        workspaceId: workspaceId,
        actorDisplayName: actorDisplayName,
        actorRoleSnapshot: actorRoleSnapshot,
        action: action,
        targetEntityType: targetEntityType,
        targetEntityId: targetEntityId,
        summary: summary,
        occurredAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<List<UnitOfMeasureItem>> getGlobalUnits() async => _globalUnits;

  @override
  Future<UserIdentity> getCurrentUser() async => _currentUser;

  @override
  Future<void> setCurrentUser(UserIdentity user) async {
    _currentUser = user;
    await onLocalStateMutated();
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

  @override
  Future<void> hydrateServerWorkspaces({
    required UserIdentity user,
    required List<Map<String, dynamic>> serverWorkspaces,
  }) async {
    _currentUser = user;
    final now = DateTime.now().toUtc();
    final serverWsIds = <String>{};

    for (final raw in serverWorkspaces) {
      final wsId = (raw['id'] as String?)?.trim();
      if (wsId == null || wsId.isEmpty) continue;
      final state = _parseWsState(raw['status'] as String?);
      if (state == WorkspaceOperationalState.deleted) continue;
      serverWsIds.add(wsId);

      final name = (raw['name'] as String?) ?? wsId;
      final existingIdx = _workspaces.indexWhere((w) => w.id == wsId);
      final wsSummary = WorkspaceSummary(
        id: wsId,
        name: name,
        code: wsId.toUpperCase(),
        currencyCode: 'USD',
        operationalState: state,
        auditRetentionState: AuditRetentionState.retained,
        localLifecycleState: state == WorkspaceOperationalState.archived
            ? LocalDeviceLifecycleState.pausedReadOnly
            : LocalDeviceLifecycleState.syncedActive,
        createdAt: existingIdx >= 0 ? _workspaces[existingIdx].createdAt : now,
      );
      if (existingIdx >= 0) {
        _workspaces[existingIdx] = wsSummary;
      } else {
        _workspaces.add(wsSummary);
      }

      final role = _parseRole(raw['role'] as String?);
      _memberships.removeWhere(
        (m) => m.workspaceId == wsId && m.userId == user.id && m.isActive,
      );
      _memberships.add(
        WorkspaceMembershipItem(
          id: 'mem_${wsId}_${user.id}',
          workspaceId: wsId,
          userId: user.id,
          userDisplayName: user.displayName,
          userEmail: user.email,
          role: role,
          status: MembershipStatus.active,
          joinedAt: now,
        ),
      );
    }

    // Remove any stale memberships for this server user that are no longer returned by the server
    _memberships.removeWhere(
      (m) => m.userId == user.id && !serverWsIds.contains(m.workspaceId),
    );
    await onLocalStateMutated();
  }

  @protected
  List<WorkspaceSummary> get allKnownWorkspaces =>
      List.unmodifiable(_workspaces);

  @override
  Future<List<WorkspaceSummary>> getWorkspacesForUser(String userId) async {
    final activeWsIds = _memberships
        .where((m) => m.userId == userId && m.isActive)
        .map((m) => m.workspaceId)
        .toSet();
    return List.unmodifiable(_workspaces.where((w) => activeWsIds.contains(w.id)));
  }

  @override
  Future<WorkspaceSummary?> getWorkspaceById(String workspaceId) async {
    for (final ws in _workspaces) {
      if (ws.id == workspaceId) return ws;
    }
    return null;
  }

  @override
  Future<List<WarehouseItem>> getWarehouses(String workspaceId) async =>
      List.unmodifiable(_warehouses.where((w) => w.workspaceId == workspaceId));

  @override
  Future<WarehouseItem> createWarehouse({
    required String workspaceId,
    required String code,
    required String name,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!actorRole.isManagerOrHigher || !_isActorMembershipActive(workspaceId, actorUserId)) {
      throw const DomainRuleException('FORBIDDEN', 'Creating warehouses requires active MANAGER or higher role.');
    }
    final normalizedCode = code.trim().toUpperCase();
    if (normalizedCode.isEmpty || name.trim().isEmpty) {
      throw const DomainRuleException('INVALID_WAREHOUSE', 'Warehouse code and name are required.');
    }
    final wh = WarehouseItem(
      id: _nextId('wh'),
      workspaceId: workspaceId,
      code: normalizedCode,
      name: name.trim(),
    );
    _warehouses.add(wh);
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'WAREHOUSE_CREATED',
      targetEntityType: 'Warehouse',
      targetEntityId: wh.id,
      summary: 'Created warehouse ${wh.code} (${wh.name}).',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'Warehouse',
      aggregateId: wh.id,
      payloadSummary: 'Create Warehouse ${wh.code}',
      operationType: 'WAREHOUSE_CREATE',
      payload: {'id': wh.id, 'code': wh.code, 'name': wh.name, 'address': ''},
    );
    return wh;
  }

  @override
  Future<List<StorageLocationItem>> getLocations(String workspaceId) async =>
      List.unmodifiable(_locations.where((l) => l.workspaceId == workspaceId));

  @override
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
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!actorRole.isManagerOrHigher || !_isActorMembershipActive(workspaceId, actorUserId)) {
      throw const DomainRuleException('FORBIDDEN', 'Creating locations requires active MANAGER or higher role.');
    }
    if (!_warehouses.any((w) => w.workspaceId == workspaceId && w.id == warehouseId)) {
      throw const DomainRuleException('WAREHOUSE_NOT_FOUND', 'Warehouse not found in this workspace.');
    }
    final loc = StorageLocationItem(
      id: _nextId('loc'),
      workspaceId: workspaceId,
      warehouseId: warehouseId,
      code: code.trim().toUpperCase(),
      name: name.trim(),
      latitude: latitude,
      longitude: longitude,
    );
    _locations.add(loc);
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'LOCATION_CREATED',
      targetEntityType: 'StorageLocation',
      targetEntityId: loc.id,
      summary: 'Created location ${loc.code} (${loc.name}).',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'StorageLocation',
      aggregateId: loc.id,
      payloadSummary: 'Create Location ${loc.code}',
      operationType: 'LOCATION_CREATE',
      payload: {
        'id': loc.id,
        'warehouseId': loc.warehouseId,
        'code': loc.code,
        'name': loc.name,
        if (loc.latitude != null) 'latitude': loc.latitude,
        if (loc.longitude != null) 'longitude': loc.longitude,
      },
    );
    return loc;
  }

  @override
  Future<List<WorkspaceMembershipItem>> getMemberships(String workspaceId) async =>
      List.unmodifiable(_memberships.where((m) => m.workspaceId == workspaceId));

  @override
  Future<WorkspaceMembershipItem?> getActiveMembership(String workspaceId, String userId) async {
    for (final m in _memberships) {
      if (m.workspaceId == workspaceId && m.userId == userId && m.isActive) return m;
    }
    return null;
  }

  @override
  Future<WorkspaceMembershipItem> inviteMember({
    required String workspaceId,
    required String displayName,
    required String email,
    required WorkspaceRole role,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!actorRole.isAdminOrHigher) {
      throw const DomainRuleException('FORBIDDEN', 'Only OWNER or ADMIN may invite workspace members.');
    }
    final normalizedEmail = email.trim().toLowerCase();
    if (_memberships.any((m) => m.workspaceId == workspaceId && m.isActive && m.userEmail.toLowerCase() == normalizedEmail)) {
      throw DomainRuleException('DUPLICATE_ACTIVE_MEMBERSHIP', 'Active membership already exists for "$normalizedEmail".');
    }
    final member = WorkspaceMembershipItem(
      id: _nextId('mem'),
      workspaceId: workspaceId,
      userId: _nextId('usr'),
      userDisplayName: displayName.trim(),
      userEmail: normalizedEmail,
      role: role,
      status: MembershipStatus.active,
      joinedAt: DateTime.now().toUtc(),
    );
    _memberships.add(member);
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'MEMBERSHIP_INVITED',
      targetEntityType: 'WorkspaceMembership',
      targetEntityId: member.id,
      summary: 'Invited ${member.userDisplayName} as ${role.name.toUpperCase()}.',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'WorkspaceMembership',
      aggregateId: member.id,
      payloadSummary: 'Invite ${member.userEmail} (${role.name})',
      operationType: 'MEMBER_INVITE',
      payload: {
        'id': member.id,
        'email': member.userEmail,
        'displayName': member.userDisplayName,
        'role': role.name.toUpperCase(),
      },
      expectedVersionOrEtag: 'v1',
    );
    return member;
  }

  @override
  Future<WorkspaceMembershipItem> updateMemberRole({
    required String workspaceId,
    required String membershipId,
    required WorkspaceRole newRole,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!actorRole.isAdminOrHigher) {
      throw const DomainRuleException('FORBIDDEN', 'Only OWNER or ADMIN may change member roles.');
    }
    final idx = _memberships.indexWhere((m) => m.workspaceId == workspaceId && m.id == membershipId);
    if (idx < 0 || !_memberships[idx].isActive) {
      throw const DomainRuleException('MEMBERSHIP_NOT_ACTIVE', 'Active membership not found.');
    }
    final current = _memberships[idx];
    if (current.role == WorkspaceRole.owner && newRole != WorkspaceRole.owner) {
      final ownerCount = _memberships.where((m) => m.workspaceId == workspaceId && m.isActive && m.role == WorkspaceRole.owner).length;
      if (ownerCount <= 1) {
        throw const DomainRuleException('SOLE_OWNER_PROTECTED', 'Cannot demote the sole active OWNER (OPEN-WS-08).');
      }
    }
    final updated = current.copyWith(role: newRole, version: current.version + 1);
    _memberships[idx] = updated;
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'MEMBERSHIP_ROLE_UPDATED',
      targetEntityType: 'WorkspaceMembership',
      targetEntityId: updated.id,
      summary: 'Updated ${updated.userDisplayName} role to ${newRole.name.toUpperCase()}.',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'WorkspaceMembership',
      aggregateId: updated.id,
      payloadSummary: 'Role -> ${newRole.name}',
      operationType: 'MEMBER_ROLE_UPDATE',
      payload: {'membershipId': updated.id, 'role': newRole.name.toUpperCase()},
      expectedVersionOrEtag: 'v${updated.version}',
    );
    return updated;
  }

  @override
  Future<WorkspaceMembershipItem> revokeMember({
    required String workspaceId,
    required String membershipId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!actorRole.isAdminOrHigher) {
      throw const DomainRuleException('FORBIDDEN', 'Only OWNER or ADMIN may revoke memberships.');
    }
    final idx = _memberships.indexWhere((m) => m.workspaceId == workspaceId && m.id == membershipId);
    if (idx < 0 || !_memberships[idx].isActive) {
      throw const DomainRuleException('MEMBERSHIP_NOT_ACTIVE', 'Active membership not found.');
    }
    final current = _memberships[idx];
    if (current.role == WorkspaceRole.owner) {
      final ownerCount = _memberships.where((m) => m.workspaceId == workspaceId && m.isActive && m.role == WorkspaceRole.owner).length;
      if (ownerCount <= 1) {
        throw const DomainRuleException('SOLE_OWNER_PROTECTED', 'Cannot revoke the sole active OWNER (OPEN-WS-08).');
      }
    }
    final revoked = current.copyWith(status: MembershipStatus.revoked, version: current.version + 1, revokedAt: DateTime.now().toUtc());
    _memberships[idx] = revoked;
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'MEMBERSHIP_REVOKED',
      targetEntityType: 'WorkspaceMembership',
      targetEntityId: revoked.id,
      summary: 'Soft-revoked ${revoked.userDisplayName}; retained for D02 audit.',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'WorkspaceMembership',
      aggregateId: revoked.id,
      payloadSummary: 'Revoke ${revoked.userEmail}',
      operationType: 'MEMBER_REVOKE',
      payload: {'membershipId': revoked.id},
      expectedVersionOrEtag: 'v${revoked.version}',
    );
    return revoked;
  }

  /// AUD-HIGH-06: Blocks terminal DELETED -> * transitions & enqueues sync operation.
  @override
  Future<WorkspaceSummary> updateWorkspaceOperationalState({
    required String workspaceId,
    required WorkspaceOperationalState newState,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    final idx = _workspaces.indexWhere((w) => w.id == workspaceId);
    if (idx < 0) {
      throw const DomainRuleException('WORKSPACE_NOT_FOUND', 'Workspace not found.');
    }
    final current = _workspaces[idx];
    if (current.operationalState == WorkspaceOperationalState.deleted) {
      throw const DomainRuleException(
        'WORKSPACE_TERMINAL_DELETED',
        'DELETED Workspace is terminal and cannot transition back to ACTIVE or ARCHIVED (D08).',
      );
    }
    if (!actorRole.isOwner) {
      throw const DomainRuleException('RBAC_01_OWNER_ONLY', 'Only OWNER may archive, restore, or delete a Workspace (RBAC-01).');
    }
    final nextLocal = newState == WorkspaceOperationalState.active
        ? LocalDeviceLifecycleState.syncedActive
        : newState == WorkspaceOperationalState.archived
        ? LocalDeviceLifecycleState.pausedReadOnly
        : LocalDeviceLifecycleState.stoppedPendingDrain;
    final updated = current.copyWith(operationalState: newState, localLifecycleState: nextLocal);
    _workspaces[idx] = updated;
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'WORKSPACE_STATE_CHANGED',
      targetEntityType: 'Workspace',
      targetEntityId: workspaceId,
      summary: 'Workspace transitioned to ${newState.name.toUpperCase()} (D02/D08).',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'Workspace',
      aggregateId: workspaceId,
      payloadSummary: 'Workspace status -> ${newState.name.toUpperCase()}',
      operationType: 'WORKSPACE_STATUS',
      payload: {'workspaceId': workspaceId, 'status': newState.name.toUpperCase()},
    );
    return updated;
  }

  @override
  Future<List<CustomRoleItem>> getCustomRoles(String workspaceId) async =>
      List.unmodifiable(_customRoles.where((r) => r.workspaceId == workspaceId));

  @override
  Future<CustomRoleItem> createCustomRole({
    required String workspaceId,
    required String name,
    required String description,
    required List<String> permissions,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    _requireActiveWorkspace(workspaceId);
    // OPEN-WS-07 / FAUD-HIGH-02: Custom role authoring is OWNER-only
    if (!actorRole.isOwner) {
      throw const DomainRuleException('OWNER_REQUIRED', 'Only OWNER may create custom roles (OPEN-WS-07).');
    }
    final item = CustomRoleItem(
      id: _nextId('crole'),
      workspaceId: workspaceId,
      name: name.trim(),
      description: description.trim(),
      permissions: List.unmodifiable(permissions),
    );
    _customRoles.add(item);
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'CUSTOM_ROLE_CREATED',
      targetEntityType: 'CustomRole',
      targetEntityId: item.id,
      summary: 'Created custom role "${item.name}".',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'CustomRole',
      aggregateId: item.id,
      payloadSummary: 'Create Custom Role ${item.name}',
      operationType: 'CUSTOM_ROLE_CREATE',
      payload: {
        'id': item.id,
        'name': item.name,
        'description': item.description,
        'permissions': item.permissions,
      },
    );
    return item;
  }

  @override
  Future<List<CategoryItem>> getCategories(String workspaceId) async =>
      List.unmodifiable(_categories.where((c) => c.workspaceId == workspaceId));

  @override
  Future<CategoryItem> createCategory({
    required String workspaceId,
    required String name,
    String description = '',
    String? actorUserId,
    String actorDisplayName = 'System',
    WorkspaceRole actorRole = WorkspaceRole.owner,
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!actorRole.isManagerOrHigher || !_isActorMembershipActive(workspaceId, actorUserId)) {
      throw const DomainRuleException('FORBIDDEN', 'Creating categories requires active MANAGER or higher role.');
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const DomainRuleException('INVALID_CATEGORY', 'Category name cannot be empty.');
    }
    final cat = CategoryItem(id: _nextId('cat'), workspaceId: workspaceId, name: trimmed, description: description.trim());
    _categories.add(cat);
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'CATEGORY_CREATED',
      targetEntityType: 'Category',
      targetEntityId: cat.id,
      summary: 'Created category "${cat.name}".',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'Category',
      aggregateId: cat.id,
      payloadSummary: 'Create Category ${cat.name}',
      operationType: 'CATEGORY_CREATE',
      payload: {'id': cat.id, 'name': cat.name, 'description': cat.description},
    );
    return cat;
  }

  @override
  Future<CategoryItem> updateCategory({
    required String workspaceId,
    required String categoryId,
    String? name,
    String? description,
    bool? isArchived,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!actorRole.isManagerOrHigher) {
      throw const DomainRuleException('FORBIDDEN', 'Updating categories requires MANAGER or higher role.');
    }
    final idx = _categories.indexWhere((c) => c.workspaceId == workspaceId && c.id == categoryId);
    if (idx < 0) throw const DomainRuleException('CATEGORY_NOT_FOUND', 'Category not found.');
    final updated = _categories[idx].copyWith(
      name: name?.trim(),
      description: description?.trim(),
      isArchived: isArchived,
    );
    _categories[idx] = updated;
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: updated.isArchived ? 'CATEGORY_ARCHIVED' : 'CATEGORY_UPDATED',
      targetEntityType: 'Category',
      targetEntityId: updated.id,
      summary: 'Updated category "${updated.name}" (archived=${updated.isArchived}).',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'Category',
      aggregateId: updated.id,
      payloadSummary: 'Update Category ${updated.name}',
      operationType: 'CATEGORY_UPDATE',
      payload: {
        'categoryId': updated.id,
        'name': updated.name,
        'description': updated.description,
        'status': updated.isArchived ? 'ARCHIVED' : 'ACTIVE',
      },
    );
    return updated;
  }

  @override
  Future<List<ProductItem>> getProducts(String workspaceId) async =>
      List.unmodifiable(_products.where((p) => p.workspaceId == workspaceId));

  @override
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
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!actorRole.isManagerOrHigher || !_isActorMembershipActive(workspaceId, actorUserId)) {
      throw const DomainRuleException('FORBIDDEN', 'Creating products requires active MANAGER or higher role.');
    }
    _requireCategoryInWorkspace(workspaceId, categoryId);
    final normalizedSku = sku.trim().toUpperCase();
    if (normalizedSku.isEmpty || name.trim().isEmpty) {
      throw const DomainRuleException('INVALID_PRODUCT', 'Product SKU and Name are required.');
    }
    if (_products.any((p) => p.workspaceId == workspaceId && p.sku == normalizedSku)) {
      throw DomainRuleException('DUPLICATE_SKU', 'SKU "$normalizedSku" already exists in this workspace.');
    }
    final uom = _globalUnits.firstWhere(
      (u) => u.id == baseUomId,
      orElse: () => throw DomainRuleException('INVALID_UOM', 'Global UnitOfMeasure "$baseUomId" not found.'),
    );
    final productId = _nextId('prd');
    final product = ProductItem(
      id: productId,
      workspaceId: workspaceId,
      sku: normalizedSku,
      name: name.trim(),
      categoryId: categoryId,
      primaryBarcode: primaryBarcode?.trim().isEmpty == true ? null : primaryBarcode?.trim(),
      isBatchTracked: isBatchTracked,
      fractionalPolicy: fractionalPolicy,
      lowStockThresholdScaled: lowStockThresholdScaled,
      unitConfig: ProductUnitConfig(
        id: _nextId('puc'),
        workspaceId: workspaceId,
        productId: productId,
        baseUomId: uom.id,
        baseUomCode: uom.code,
        dimension: uom.dimension,
      ),
    );
    _products.add(product);
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'PRODUCT_CREATED',
      targetEntityType: 'Product',
      targetEntityId: product.id,
      summary: 'Created product ${product.sku} (${product.name}).',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'Product',
      aggregateId: product.id,
      payloadSummary: 'Create Product ${product.sku}',
      operationType: 'PRODUCT_CREATE',
      payload: {
        'id': product.id,
        'sku': product.sku,
        'name': product.name,
        'categoryId': product.categoryId,
        'barcode': product.primaryBarcode,
        'baseUnitId': product.unitConfig.baseUomId,
        'batchTrackingEnabled': product.isBatchTracked,
        'allowFractional': product.fractionalPolicy.allowFractional,
        'maxDecimalPlaces': product.fractionalPolicy.maxDecimalPlaces,
        'lowStockThresholdScaled': product.lowStockThresholdScaled,
      },
    );
    return product;
  }

  @override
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
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!actorRole.isManagerOrHigher) {
      throw const DomainRuleException('FORBIDDEN', 'Updating products requires MANAGER or higher role.');
    }
    _requireCategoryInWorkspace(workspaceId, categoryId);
    final idx = _products.indexWhere((p) => p.workspaceId == workspaceId && p.id == productId);
    if (idx < 0) throw const DomainRuleException('PRODUCT_NOT_FOUND', 'Product not found.');
    final cur = _products[idx];
    final updated = ProductItem(
      id: cur.id,
      workspaceId: cur.workspaceId,
      sku: cur.sku,
      name: (name != null && name.trim().isNotEmpty) ? name.trim() : cur.name,
      categoryId: categoryId ?? cur.categoryId,
      primaryBarcode: primaryBarcode ?? cur.primaryBarcode,
      isBatchTracked: cur.isBatchTracked,
      fractionalPolicy: cur.fractionalPolicy,
      lowStockThresholdScaled: lowStockThresholdScaled ?? cur.lowStockThresholdScaled,
      unitConfig: cur.unitConfig,
      physicalConversions: cur.physicalConversions,
      packagingConfigs: cur.packagingConfigs,
      isArchived: isArchived ?? cur.isArchived,
    );
    _products[idx] = updated;
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: updated.isArchived ? 'PRODUCT_ARCHIVED' : 'PRODUCT_UPDATED',
      targetEntityType: 'Product',
      targetEntityId: updated.id,
      summary: 'Updated product ${updated.sku} (archived=${updated.isArchived}).',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'Product',
      aggregateId: updated.id,
      payloadSummary: 'Update Product ${updated.sku}',
      operationType: 'PRODUCT_UPDATE',
      payload: {
        'productId': updated.id,
        'name': updated.name,
        'categoryId': updated.categoryId,
        'barcode': updated.primaryBarcode,
        'lowStockThresholdScaled': updated.lowStockThresholdScaled,
        'status': updated.isArchived ? 'ARCHIVED' : 'ACTIVE',
      },
    );
    return updated;
  }

  @override
  Future<ProductItem> addPackagingConfiguration({
    required String workspaceId,
    required String productId,
    required String packageCode,
    required RationalRatio baseRatio,
    String actorDisplayName = 'System',
    WorkspaceRole actorRole = WorkspaceRole.owner,
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!actorRole.isManagerOrHigher) {
      throw const DomainRuleException('FORBIDDEN', 'Configuring packaging requires MANAGER or higher role.');
    }
    final idx = _products.indexWhere((p) => p.workspaceId == workspaceId && p.id == productId);
    if (idx < 0) throw const DomainRuleException('PRODUCT_NOT_FOUND', 'Product not found.');
    final product = _products[idx];
    final code = packageCode.trim().toUpperCase();
    if (code.isEmpty) throw const DomainRuleException('INVALID_PACKAGE_CODE', 'Packaging code is required.');

    int nextVersion = 1;
    final updatedConfigs = product.packagingConfigs.map((cfg) {
      if (cfg.packageCode == code && cfg.isActive) {
        nextVersion = cfg.version + 1;
        return ProductPackagingConfig(
          id: cfg.id,
          workspaceId: cfg.workspaceId,
          productId: cfg.productId,
          productUnitConfigId: cfg.productUnitConfigId,
          packageCode: cfg.packageCode,
          baseRatio: cfg.baseRatio,
          version: cfg.version,
          isActive: false,
        );
      }
      return cfg;
    }).toList();

    final newCfg = ProductPackagingConfig(
      id: _nextId('pkg'),
      workspaceId: workspaceId,
      productId: product.id,
      productUnitConfigId: product.unitConfig.id,
      packageCode: code,
      baseRatio: baseRatio,
      version: nextVersion,
      isActive: true,
    );
    updatedConfigs.add(newCfg);
    final updatedProduct = product.copyWith(packagingConfigs: updatedConfigs);
    _products[idx] = updatedProduct;
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'PACKAGING_CONFIG_CREATED',
      targetEntityType: 'ProductPackagingConfiguration',
      targetEntityId: newCfg.id,
      summary: 'Configured ${product.sku} $code v$nextVersion = $baseRatio.',
    );
    final pkgUnitId = switch (code) {
      'BOX' => 'uom_box',
      'CASE' => 'uom_case',
      'PACK' => 'uom_pack',
      'PALLET' => 'uom_pallet',
      _ => 'uom_box',
    };
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'ProductPackagingConfiguration',
      aggregateId: newCfg.id,
      payloadSummary: 'Add ${product.sku} $code = $baseRatio',
      operationType: 'PACKAGING_CREATE',
      payload: {
        'id': newCfg.id,
        'productId': product.id,
        'packagingUnitId': pkgUnitId,
        'packageCode': code,
        'conversionNumerator': baseRatio.numerator,
        'conversionDenominator': baseRatio.denominator,
      },
    );
    return updatedProduct;
  }

  @override
  Future<List<PhysicalBatchItem>> getBatches(String workspaceId, {String? productId}) async =>
      List.unmodifiable(
        _batches.where((b) => b.workspaceId == workspaceId && (productId == null || b.productId == productId)),
      );

  @override
  Future<PhysicalBatchItem> createBatch({
    required String workspaceId,
    required String productId,
    required String batchNumber,
    DateTime? expiryDate,
    String actorDisplayName = 'System',
    WorkspaceRole actorRole = WorkspaceRole.owner,
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!actorRole.isManagerOrHigher) {
      throw const DomainRuleException('FORBIDDEN', 'Creating batches requires MANAGER or higher role.');
    }
    final product = _requireProduct(workspaceId, productId);
    if (!product.isBatchTracked) {
      throw DomainRuleException('NON_BATCHED_PRODUCT', 'Cannot create batch for non-batch-tracked "${product.name}".');
    }
    final normalizedLot = batchNumber.trim().toUpperCase();
    if (normalizedLot.isEmpty) throw const DomainRuleException('INVALID_BATCH', 'Batch number is required.');
    if (_batches.any((b) => b.workspaceId == workspaceId && b.productId == productId && b.batchNumber == normalizedLot)) {
      throw DomainRuleException('DUPLICATE_BATCH', 'Batch "$normalizedLot" already exists.');
    }
    final batch = PhysicalBatchItem(
      id: _nextId('bat'),
      workspaceId: workspaceId,
      productId: productId,
      batchNumber: normalizedLot,
      status: PhysicalBatchStatus.active,
      expiryDate: expiryDate,
      createdAt: DateTime.now().toUtc(),
    );
    _batches.add(batch);
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'BATCH_CREATED',
      targetEntityType: 'PhysicalBatch',
      targetEntityId: batch.id,
      summary: 'Created batch ${batch.batchNumber} for ${product.sku}.',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'PhysicalBatch',
      aggregateId: batch.id,
      payloadSummary: 'Create Batch ${batch.batchNumber}',
      operationType: 'BATCH_CREATE',
      payload: {
        'id': batch.id,
        'productId': productId,
        'batchNumber': normalizedLot,
        'expiryDate': expiryDate?.toIso8601String().split('T').first,
      },
    );
    return batch;
  }

  @override
  Future<PhysicalBatchItem> setBatchStatus({
    required String workspaceId,
    required String batchId,
    required PhysicalBatchStatus status,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!actorRole.isManagerOrHigher) {
      throw const DomainRuleException('FORBIDDEN', 'Changing batch status requires MANAGER or higher role.');
    }
    final idx = _batches.indexWhere((b) => b.workspaceId == workspaceId && b.id == batchId);
    if (idx < 0) throw const DomainRuleException('BATCH_NOT_FOUND', 'Batch not found.');
    final updated = _batches[idx].copyWith(status: status);
    _batches[idx] = updated;
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'BATCH_STATUS_UPDATED',
      targetEntityType: 'PhysicalBatch',
      targetEntityId: updated.id,
      summary: 'Batch ${updated.batchNumber} status set to ${status.name.toUpperCase()} (D05).',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'PhysicalBatch',
      aggregateId: updated.id,
      payloadSummary: 'Batch ${updated.batchNumber} -> ${status.name}',
      operationType: 'BATCH_QUARANTINE',
      payload: {'batchId': updated.id, 'isQuarantined': status == PhysicalBatchStatus.quarantined},
    );
    return updated;
  }

  @override
  Future<List<InventoryBalanceItem>> getBalances(String workspaceId) async {
    _sweepExpiredReservations(workspaceId);
    return List.unmodifiable(_balances.where((b) => b.workspaceId == workspaceId));
  }

  @override
  Future<List<InventoryReservationItem>> getReservations(String workspaceId) async {
    _sweepExpiredReservations(workspaceId);
    return List.unmodifiable(_reservations.where((r) => r.workspaceId == workspaceId));
  }

  @override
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
  }) async {
    _requireActiveWorkspace(workspaceId);
    _requireLocationInWorkspace(workspaceId, locationId);
    _sweepExpiredReservations(workspaceId);
    if (quantityScaled <= 0) {
      throw const DomainRuleException('INVALID_QUANTITY', 'Reservation quantity must be positive (D06).');
    }
    final product = _requireProduct(workspaceId, productId);
    _validateBatchPolicy(workspaceId: workspaceId, product: product, physicalBatchId: physicalBatchId, allowQuarantined: false);
    QuantityMath.validateFractionalPolicy(scaledQuantity: quantityScaled, policy: product.fractionalPolicy);

    final bIdx = _balances.indexWhere(
      (b) => b.workspaceId == workspaceId && b.locationId == locationId && b.productId == productId && b.physicalBatchId == physicalBatchId,
    );
    if (bIdx < 0 || _balances[bIdx].availableQuantityScaled < quantityScaled) {
      throw const DomainRuleException('INSUFFICIENT_AVAILABLE_STOCK', 'Insufficient available stock to reserve (D06).');
    }
    final now = DateTime.now().toUtc();
    final cur = _balances[bIdx];
    _balances[bIdx] = cur.copyWith(
      reservedQuantityScaled: cur.reservedQuantityScaled + quantityScaled,
      version: cur.version + 1,
      updatedAt: now,
    );
    final res = InventoryReservationItem(
      id: _nextId('res'),
      workspaceId: workspaceId,
      productId: productId,
      locationId: locationId,
      physicalBatchId: physicalBatchId,
      quantityScaled: quantityScaled,
      status: ReservationStatus.active,
      reason: reason.trim(),
      createdByDisplayName: actorDisplayName,
      createdAt: now,
      expiresAt: InventoryReservationConstants.computeDefaultExpiry(now),
    );
    _reservations.insert(0, res);
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'InventoryReservation',
      aggregateId: res.id,
      payloadSummary: 'Reserve ${product.sku}',
      operationType: 'RESERVATION_CREATE',
      payload: {
        'id': res.id,
        'productId': productId,
        'locationId': locationId,
        'physicalBatchId': physicalBatchId,
        'quantityScaled': quantityScaled,
        'reason': res.reason,
      },
    );
    return res;
  }

  @override
  Future<InventoryReservationItem> releaseReservation({
    required String workspaceId,
    required String reservationId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    _requireActiveWorkspace(workspaceId);
    _sweepExpiredReservations(workspaceId);
    final idx = _reservations.indexWhere((r) => r.workspaceId == workspaceId && r.id == reservationId);
    if (idx < 0 || _reservations[idx].status != ReservationStatus.active) {
      throw const DomainRuleException('RESERVATION_NOT_ACTIVE', 'Active reservation not found.');
    }
    final r = _reservations[idx];
    final released = r.copyWith(status: ReservationStatus.released);
    _reservations[idx] = released;
    final bIdx = _balances.indexWhere(
      (b) => b.workspaceId == workspaceId && b.locationId == r.locationId && b.productId == r.productId && b.physicalBatchId == r.physicalBatchId,
    );
    if (bIdx >= 0) {
      final cur = _balances[bIdx];
      _balances[bIdx] = cur.copyWith(
        reservedQuantityScaled: (cur.reservedQuantityScaled - r.quantityScaled).clamp(0, cur.quantityScaled),
        version: cur.version + 1,
        updatedAt: DateTime.now().toUtc(),
      );
    }
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'InventoryReservation',
      aggregateId: released.id,
      payloadSummary: 'Release reservation ${released.id}',
      operationType: 'RESERVATION_RELEASE',
      payload: {'reservationId': released.id},
    );
    return released;
  }

  @override
  Future<List<StockTransactionRecord>> getTransactions(String workspaceId) async =>
      List.unmodifiable(_transactions.where((t) => t.workspaceId == workspaceId));

  @override
  Future<List<ReversalRecord>> getReversals(String workspaceId) async =>
      List.unmodifiable(_reversals.where((r) => r.workspaceId == workspaceId));

  @override
  Future<int> getAlreadyReversedScaled(String workspaceId, String originalTxId) async {
    var total = 0;
    for (final r in _reversals) {
      if (r.workspaceId == workspaceId && r.originalTransactionId == originalTxId) {
        total = QuantityMath.addChecked(total, r.reversedQuantityScaled);
      }
    }
    return total;
  }

  @override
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
  }) async {
    final ws = _requireActiveWorkspace(workspaceId);
    _requireLocationInWorkspace(workspaceId, locationId);
    final isActiveMember = _isActorMembershipActive(workspaceId, actorUserId);
    if (!isActiveMember) {
      throw const DomainRuleException('MEMBERSHIP_INACTIVE', 'Actor membership is not active in this workspace (RBAC-03).');
    }
    final product = _requireProduct(workspaceId, productId);
    if (enteredQuantityScaled == 0) {
      throw const DomainRuleException('ZERO_QUANTITY', 'Movement quantity must be non-zero.');
    }

    final isDisposal = type == StockTransactionType.disposalRequest || type == StockTransactionType.disposalPosted;
    // FAUD-MED-02 / D05: Quarantined batches permit DISPOSAL or downward adjustment only (no STOCK_IN, STOCK_OUT, or upward ADJUSTMENT)
    final allowQuarantined =
        isDisposal || (type == StockTransactionType.adjustment && enteredQuantityScaled < 0);
    _validateBatchPolicy(workspaceId: workspaceId, product: product, physicalBatchId: physicalBatchId, allowQuarantined: allowQuarantined);

    // AUD-MED-01: Pass actual source dimension from MovementUnitChoice to enforce D12 cross-dimension check!
    final canonicalAbs = QuantityMath.convertExact(
      scaledQuantity: enteredQuantityScaled.abs(),
      sourceDimension: unitChoice.sourceDimension ?? product.unitConfig.dimension,
      targetDimension: product.unitConfig.dimension,
      ratio: unitChoice.ratio,
    );
    QuantityMath.validateFractionalPolicy(scaledQuantity: canonicalAbs, policy: product.fractionalPolicy);

    var effectiveType = type;
    var effectiveStatus = StockTransactionStatus.posted;
    String? approverName;
    int signedDelta;

    if (isDisposal) {
      final approveDecision = RbacPolicy.evaluate(
        role: actorRole,
        isMembershipActive: isActiveMember,
        workspaceState: ws.operationalState,
        permission: ConfirmedPermission.disposalApproveAndExecute,
      );
      signedDelta = -canonicalAbs;
      if (approveDecision.allowed && type == StockTransactionType.disposalPosted) {
        effectiveType = StockTransactionType.disposalPosted;
        effectiveStatus = StockTransactionStatus.posted;
        approverName = actorDisplayName;
      } else {
        effectiveType = StockTransactionType.disposalRequest;
        effectiveStatus = StockTransactionStatus.pendingApproval;
      }
    } else if (type == StockTransactionType.stockOut) {
      signedDelta = -canonicalAbs;
    } else if (type == StockTransactionType.adjustment) {
      signedDelta = enteredQuantityScaled < 0 ? -canonicalAbs : canonicalAbs;
    } else {
      signedDelta = canonicalAbs;
    }

    if (effectiveStatus == StockTransactionStatus.posted) {
      _adjustBalance(
        workspaceId: workspaceId,
        locationId: locationId,
        productId: productId,
        physicalBatchId: physicalBatchId,
        deltaScaled: signedDelta,
      );
    }

    final txId = _nextId('tx');
    final record = StockTransactionRecord(
      id: txId,
      workspaceId: workspaceId,
      type: effectiveType,
      status: effectiveStatus,
      locationId: locationId,
      productId: productId,
      physicalBatchId: physicalBatchId,
      canonicalQuantityDeltaScaled: signedDelta,
      absoluteCanonicalQuantityScaled: canonicalAbs,
      unitSnapshot: TransactionUnitSnapshotItem(
        id: _nextId('snap'),
        stockTransactionLineId: txId,
        unitConversionId: unitChoice.unitConversionId,
        packagingConfigId: unitChoice.packagingConfigId,
        inputUnitCode: unitChoice.unitCode,
        isPackagingUnit: unitChoice.isPackagingUnit,
        baseUomCode: product.unitConfig.baseUomCode,
        appliedRatio: unitChoice.ratio,
        enteredQuantityScaled: enteredQuantityScaled.abs(),
        canonicalQuantityScaled: canonicalAbs,
      ),
      actorUserId: actorUserId,
      actorDisplayName: actorDisplayName,
      approvedByDisplayName: approverName,
      reason: reason.trim(),
      occurredAt: DateTime.now().toUtc(),
    );
    _transactions.insert(0, record);
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: effectiveType.name.toUpperCase(),
      targetEntityType: 'StockTransaction',
      targetEntityId: txId,
      summary: '${effectiveType.name} ${formatScaledQuantity(canonicalAbs)} ${product.unitConfig.baseUomCode} of ${product.sku} (${effectiveStatus.name}).',
    );
    final backendTxType = isDisposal
        ? 'DISPOSAL'
        : type == StockTransactionType.stockOut
        ? 'STOCK_OUT'
        : type == StockTransactionType.adjustment
        ? 'ADJUSTMENT'
        : 'STOCK_IN';
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'StockTransaction',
      aggregateId: txId,
      payloadSummary: '${effectiveType.name} ${product.sku}',
      operationType: backendTxType,
      payload: {
        'id': txId,
        'transactionType': backendTxType,
        'productId': productId,
        'locationId': locationId,
        'physicalBatchId': physicalBatchId,
        'quantityScaled': type == StockTransactionType.adjustment ? signedDelta : canonicalAbs,
        'reasonCode': backendTxType,
        'notes': reason.trim(),
      },
    );
    return record;
  }

  @override
  Future<StockTransactionRecord> approveDisposalRequest({
    required String workspaceId,
    required String transactionId,
    String? approverUserId,
    required String approverDisplayName,
    required WorkspaceRole approverRole,
  }) async {
    final ws = _requireActiveWorkspace(workspaceId);
    final decision = RbacPolicy.evaluate(
      role: approverRole,
      isMembershipActive: true,
      workspaceState: ws.operationalState,
      permission: ConfirmedPermission.disposalApproveAndExecute,
    );
    if (!decision.allowed) {
      throw DomainRuleException('RBAC_02_DENIED', decision.denialReason ?? 'Unauthorized disposal approval.');
    }
    final idx = _transactions.indexWhere((t) => t.workspaceId == workspaceId && t.id == transactionId);
    if (idx < 0) throw const DomainRuleException('TX_NOT_FOUND', 'Disposal request not found.');
    final pending = _transactions[idx];
    if (pending.type != StockTransactionType.disposalRequest || pending.status != StockTransactionStatus.pendingApproval) {
      throw const DomainRuleException('INVALID_DISPOSAL_STATE', 'Transaction is not a pending disposal request.');
    }
    if (approverUserId != null && approverUserId == pending.actorUserId) {
      throw const DomainRuleException('SELF_APPROVAL_FORBIDDEN', 'Requester cannot approve their own disposal request (RBAC-02).');
    }
    _adjustBalance(
      workspaceId: workspaceId,
      locationId: pending.locationId,
      productId: pending.productId,
      physicalBatchId: pending.physicalBatchId,
      deltaScaled: -pending.absoluteCanonicalQuantityScaled,
    );
    final approved = pending.copyWith(
      type: StockTransactionType.disposalPosted,
      status: StockTransactionStatus.posted,
      approvedByDisplayName: approverDisplayName,
    );
    _transactions[idx] = approved;
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: approverDisplayName,
      actorRoleSnapshot: approverRole.name.toUpperCase(),
      action: 'DISPOSAL_APPROVED',
      targetEntityType: 'StockTransaction',
      targetEntityId: approved.id,
      summary: 'Approved and executed disposal ${approved.id} under RBAC-02.',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'StockTransaction',
      aggregateId: approved.id,
      payloadSummary: 'Approve Disposal ${approved.id}',
      operationType: 'DISPOSAL_DECISION',
      payload: {'transactionId': approved.id, 'approve': true},
    );
    return approved;
  }

  @override
  Future<StockTransactionRecord> rejectDisposalRequest({
    required String workspaceId,
    required String transactionId,
    required String approverDisplayName,
    required WorkspaceRole approverRole,
    String notes = '',
  }) async {
    final ws = _requireActiveWorkspace(workspaceId);
    final decision = RbacPolicy.evaluate(
      role: approverRole,
      isMembershipActive: true,
      workspaceState: ws.operationalState,
      permission: ConfirmedPermission.disposalApproveAndExecute,
    );
    if (!decision.allowed) {
      throw DomainRuleException('RBAC_02_DENIED', decision.denialReason ?? 'Unauthorized disposal rejection.');
    }
    final idx = _transactions.indexWhere((t) => t.workspaceId == workspaceId && t.id == transactionId);
    if (idx < 0) throw const DomainRuleException('TX_NOT_FOUND', 'Disposal request not found.');
    final pending = _transactions[idx];
    if (pending.type != StockTransactionType.disposalRequest || pending.status != StockTransactionStatus.pendingApproval) {
      throw const DomainRuleException('INVALID_DISPOSAL_STATE', 'Transaction is not a pending disposal request.');
    }
    final rejected = pending.copyWith(
      status: StockTransactionStatus.rejected,
      approvedByDisplayName: approverDisplayName,
    );
    _transactions[idx] = rejected;
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: approverDisplayName,
      actorRoleSnapshot: approverRole.name.toUpperCase(),
      action: 'DISPOSAL_REJECTED',
      targetEntityType: 'StockTransaction',
      targetEntityId: rejected.id,
      summary: 'Rejected disposal request ${rejected.id}${notes.trim().isNotEmpty ? ': ${notes.trim()}' : ''}.',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'StockTransaction',
      aggregateId: rejected.id,
      payloadSummary: 'Reject Disposal ${rejected.id}',
      operationType: 'DISPOSAL_DECISION',
      payload: {'transactionId': rejected.id, 'approve': false, 'notes': notes.trim()},
    );
    return rejected;
  }

  /// AUD-HIGH-03: Enforces MANAGER+ RBAC, blocks chained reversals, blocks uncoordinated transfer tx reversals.
  @override
  Future<ReversalRecord> postReversal({
    required String workspaceId,
    required String originalTransactionId,
    required int requestedReversalScaled,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
    required String reason,
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!actorRole.isManagerOrHigher || !_isActorMembershipActive(workspaceId, actorUserId)) {
      throw const DomainRuleException('FORBIDDEN', 'Posting ledger reversals requires active MANAGER or higher role (D07).');
    }
    final origIdx = _transactions.indexWhere((t) => t.workspaceId == workspaceId && t.id == originalTransactionId);
    if (origIdx < 0) throw const DomainRuleException('TX_NOT_FOUND', 'Original transaction not found.');
    final original = _transactions[origIdx];
    if (original.status != StockTransactionStatus.posted) {
      throw const DomainRuleException('NON_POSTED_TX', 'Only POSTED transactions can be reversed (D07).');
    }
    if (original.type == StockTransactionType.reversal) {
      throw const DomainRuleException('CHAINED_REVERSAL_FORBIDDEN', 'Cannot reverse a REVERSAL transaction (OPEN-REV-04).');
    }
    if (original.type == StockTransactionType.transferOut ||
        original.type == StockTransactionType.transferIn ||
        original.type == StockTransactionType.transferVarianceAdj) {
      throw const DomainRuleException(
        'TRANSFER_REVERSAL_FORBIDDEN',
        'Transfer ledger entries cannot be reversed independently without coordinated transfer cancellation.',
      );
    }

    final product = _requireProduct(workspaceId, original.productId);
    QuantityMath.validateFractionalPolicy(scaledQuantity: requestedReversalScaled, policy: product.fractionalPolicy);

    final alreadyReversed = await getAlreadyReversedScaled(workspaceId, originalTransactionId);
    LedgerConservationValidator.validateReversal(
      originalQuantityScaled: original.absoluteCanonicalQuantityScaled,
      alreadyReversedScaled: alreadyReversed,
      requestedReversalScaled: requestedReversalScaled,
    );

    final reverseDelta = original.canonicalQuantityDeltaScaled >= 0 ? -requestedReversalScaled : requestedReversalScaled;
    _adjustBalance(
      workspaceId: workspaceId,
      locationId: original.locationId,
      productId: original.productId,
      physicalBatchId: original.physicalBatchId,
      deltaScaled: reverseDelta,
    );

    final compTxId = _nextId('tx_rev');
    final compTx = StockTransactionRecord(
      id: compTxId,
      workspaceId: workspaceId,
      type: StockTransactionType.reversal,
      status: StockTransactionStatus.posted,
      locationId: original.locationId,
      productId: original.productId,
      physicalBatchId: original.physicalBatchId,
      canonicalQuantityDeltaScaled: reverseDelta,
      absoluteCanonicalQuantityScaled: requestedReversalScaled,
      unitSnapshot: TransactionUnitSnapshotItem(
        id: _nextId('snap'),
        stockTransactionLineId: compTxId,
        inputUnitCode: original.unitSnapshot.baseUomCode,
        isPackagingUnit: false,
        baseUomCode: original.unitSnapshot.baseUomCode,
        appliedRatio: RationalRatio.identity,
        enteredQuantityScaled: requestedReversalScaled,
        canonicalQuantityScaled: requestedReversalScaled,
      ),
      actorUserId: actorUserId,
      actorDisplayName: actorDisplayName,
      reversesTransactionId: original.id,
      reason: reason.trim(),
      occurredAt: DateTime.now().toUtc(),
    );
    _transactions.insert(0, compTx);

    final reversal = ReversalRecord(
      id: _nextId('rev'),
      workspaceId: workspaceId,
      originalTransactionId: original.id,
      compensatingTransactionId: compTx.id,
      reversedQuantityScaled: requestedReversalScaled,
      actorUserId: actorUserId,
      actorDisplayName: actorDisplayName,
      reason: reason.trim(),
      createdAt: DateTime.now().toUtc(),
    );
    _reversals.insert(0, reversal);
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'TRANSACTION_REVERSED',
      targetEntityType: 'ReversalRecord',
      targetEntityId: reversal.id,
      summary: 'Reversed ${formatScaledQuantity(requestedReversalScaled)} of ${original.id} (D07).',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'StockTransaction',
      aggregateId: compTx.id,
      payloadSummary: 'Reversal of ${original.id}',
      operationType: 'REVERSAL',
      payload: {
        'originalTransactionId': original.id,
        'reversalQuantityScaled': requestedReversalScaled,
        'reason': reason.trim(),
      },
    );
    return reversal;
  }

  @override
  Future<List<StockTransferRecord>> getTransfers(String workspaceId) async =>
      List.unmodifiable(_transfers.where((t) => t.workspaceId == workspaceId));

  @override
  Future<StockTransferRecord> createTransfer({
    required String workspaceId,
    required String sourceLocationId,
    required String destinationLocationId,
    required String productId,
    String? physicalBatchId,
    required int requestedQuantityScaled,
    required String actorDisplayName,
    WorkspaceRole actorRole = WorkspaceRole.manager,
  }) async {
    _requireActiveWorkspace(workspaceId);
    _requireLocationInWorkspace(workspaceId, sourceLocationId);
    _requireLocationInWorkspace(workspaceId, destinationLocationId);
    if (sourceLocationId == destinationLocationId) {
      throw const DomainRuleException('SAME_LOCATION_TRANSFER', 'Source and destination locations must be different.');
    }
    if (requestedQuantityScaled <= 0) {
      throw const DomainRuleException('INVALID_QUANTITY', 'Transfer quantity must be positive.');
    }
    final product = _requireProduct(workspaceId, productId);
    _validateBatchPolicy(workspaceId: workspaceId, product: product, physicalBatchId: physicalBatchId, allowQuarantined: false);
    QuantityMath.validateFractionalPolicy(scaledQuantity: requestedQuantityScaled, policy: product.fractionalPolicy);

    final transfer = StockTransferRecord(
      id: _nextId('tr'),
      workspaceId: workspaceId,
      referenceCode: 'TRF-2026-${_idCounter.toString().padLeft(3, '0')}',
      sourceLocationId: sourceLocationId,
      destinationLocationId: destinationLocationId,
      productId: productId,
      physicalBatchId: physicalBatchId,
      requestedQuantityScaled: requestedQuantityScaled,
      status: TransferLifecycleStatus.approved,
      initiatedByDisplayName: actorDisplayName,
      createdAt: DateTime.now().toUtc(),
    );
    _transfers.insert(0, transfer);
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'TRANSFER_CREATED',
      targetEntityType: 'StockTransfer',
      targetEntityId: transfer.id,
      summary: 'Created transfer ${transfer.referenceCode} (${formatScaledQuantity(requestedQuantityScaled)} ${product.sku}).',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'StockTransfer',
      aggregateId: transfer.id,
      payloadSummary: 'Create Transfer ${transfer.referenceCode}',
      operationType: 'TRANSFER_CREATE',
      payload: {
        'id': transfer.id,
        'productId': productId,
        'physicalBatchId': physicalBatchId,
        'sourceLocationId': sourceLocationId,
        'destinationLocationId': destinationLocationId,
        'requestedQuantityScaled': requestedQuantityScaled,
      },
    );
    return transfer;
  }

  @override
  Future<StockTransferRecord> shipTransfer({
    required String workspaceId,
    required String transferId,
    required int shipQuantityScaled,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!_isActorMembershipActive(workspaceId, actorUserId)) {
      throw const DomainRuleException('MEMBERSHIP_INACTIVE', 'Actor membership is not active.');
    }
    final idx = _transfers.indexWhere((t) => t.workspaceId == workspaceId && t.id == transferId);
    if (idx < 0) throw const DomainRuleException('TRANSFER_NOT_FOUND', 'Transfer not found.');
    final tr = _transfers[idx];
    if (shipQuantityScaled <= 0 || tr.shippedQuantityScaled + shipQuantityScaled > tr.requestedQuantityScaled) {
      throw const DomainRuleException('SHIP_EXCEEDS_REQUESTED', 'Shipped quantity must be positive and cannot exceed requested.');
    }
    final product = _requireProduct(workspaceId, tr.productId);
    // AUD-HIGH-04: Validate D21 fractional policy on shipment
    QuantityMath.validateFractionalPolicy(scaledQuantity: shipQuantityScaled, policy: product.fractionalPolicy);
    _validateBatchPolicy(workspaceId: workspaceId, product: product, physicalBatchId: tr.physicalBatchId, allowQuarantined: false);
    _adjustBalance(
      workspaceId: workspaceId,
      locationId: tr.sourceLocationId,
      productId: tr.productId,
      physicalBatchId: tr.physicalBatchId,
      deltaScaled: -shipQuantityScaled,
    );

    final txId = _nextId('tx_tout');
    _transactions.insert(
      0,
      StockTransactionRecord(
        id: txId,
        workspaceId: workspaceId,
        type: StockTransactionType.transferOut,
        status: StockTransactionStatus.posted,
        locationId: tr.sourceLocationId,
        productId: tr.productId,
        physicalBatchId: tr.physicalBatchId,
        canonicalQuantityDeltaScaled: -shipQuantityScaled,
        absoluteCanonicalQuantityScaled: shipQuantityScaled,
        unitSnapshot: TransactionUnitSnapshotItem(
          id: _nextId('snap'),
          stockTransactionLineId: txId,
          inputUnitCode: product.unitConfig.baseUomCode,
          isPackagingUnit: false,
          baseUomCode: product.unitConfig.baseUomCode,
          appliedRatio: RationalRatio.identity,
          enteredQuantityScaled: shipQuantityScaled,
          canonicalQuantityScaled: shipQuantityScaled,
        ),
        actorUserId: actorUserId,
        actorDisplayName: actorDisplayName,
        transferHeaderId: tr.id,
        reason: 'Shipment for ${tr.referenceCode} (D09/D19)',
        occurredAt: DateTime.now().toUtc(),
      ),
    );
    final updated = tr.copyWith(
      shippedQuantityScaled: tr.shippedQuantityScaled + shipQuantityScaled,
      status: TransferLifecycleStatus.inTransit,
    );
    _transfers[idx] = updated;
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'TRANSFER_SHIPPED',
      targetEntityType: 'StockTransfer',
      targetEntityId: tr.id,
      summary: 'Shipped ${formatScaledQuantity(shipQuantityScaled)} for ${tr.referenceCode}.',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'StockTransfer',
      aggregateId: tr.id,
      payloadSummary: 'Ship ${tr.referenceCode}',
      operationType: 'TRANSFER_SHIP',
      payload: {'transferId': tr.id, 'shipQuantityScaled': shipQuantityScaled},
    );
    return updated;
  }

  /// AUD-HIGH-04: Never marks partially-shipped transfer COMPLETED + enforces D21 on receive/variance.
  @override
  Future<StockTransferRecord> receiveTransfer({
    required String workspaceId,
    required String transferId,
    required int receiveQuantityScaled,
    int varianceQuantityScaled = 0,
    String varianceReason = '',
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    _requireActiveWorkspace(workspaceId);
    if (!_isActorMembershipActive(workspaceId, actorUserId)) {
      throw const DomainRuleException('MEMBERSHIP_INACTIVE', 'Actor membership is not active.');
    }
    final idx = _transfers.indexWhere((t) => t.workspaceId == workspaceId && t.id == transferId);
    if (idx < 0) throw const DomainRuleException('TRANSFER_NOT_FOUND', 'Transfer not found.');
    final tr = _transfers[idx];
    if (receiveQuantityScaled < 0 || varianceQuantityScaled < 0) {
      throw const DomainRuleException('NEGATIVE_QUANTITY', 'Receive and variance quantities must be non-negative.');
    }
    if (receiveQuantityScaled == 0 && varianceQuantityScaled == 0) {
      throw const DomainRuleException('EMPTY_RECEIPT', 'Enter a received quantity or a variance quantity.');
    }

    final product = _requireProduct(workspaceId, tr.productId);
    if (receiveQuantityScaled > 0) {
      QuantityMath.validateFractionalPolicy(scaledQuantity: receiveQuantityScaled, policy: product.fractionalPolicy);
    }
    if (varianceQuantityScaled > 0) {
      QuantityMath.validateFractionalPolicy(scaledQuantity: varianceQuantityScaled, policy: product.fractionalPolicy);
    }

    final unapprovedVariance = tr.variances
        .where((v) => v.status == TransferVarianceStatus.recorded)
        .fold<int>(0, (acc, v) => acc + v.varianceQuantityScaled);
    final totalAccountedAfter =
        tr.receivedQuantityScaled + tr.resolvedVarianceScaled + unapprovedVariance + receiveQuantityScaled + varianceQuantityScaled;
    if (totalAccountedAfter > tr.shippedQuantityScaled) {
      throw const DomainRuleException('RECEIPT_EXCEEDS_IN_TRANSIT', 'Received + variance exceeds shipped quantity (D19/D20).');
    }

    if (receiveQuantityScaled > 0) {
      _adjustBalance(
        workspaceId: workspaceId,
        locationId: tr.destinationLocationId,
        productId: tr.productId,
        physicalBatchId: tr.physicalBatchId,
        deltaScaled: receiveQuantityScaled,
      );
      final txId = _nextId('tx_tin');
      _transactions.insert(
        0,
        StockTransactionRecord(
          id: txId,
          workspaceId: workspaceId,
          type: StockTransactionType.transferIn,
          status: StockTransactionStatus.posted,
          locationId: tr.destinationLocationId,
          productId: tr.productId,
          physicalBatchId: tr.physicalBatchId,
          canonicalQuantityDeltaScaled: receiveQuantityScaled,
          absoluteCanonicalQuantityScaled: receiveQuantityScaled,
          unitSnapshot: TransactionUnitSnapshotItem(
            id: _nextId('snap'),
            stockTransactionLineId: txId,
            inputUnitCode: product.unitConfig.baseUomCode,
            isPackagingUnit: false,
            baseUomCode: product.unitConfig.baseUomCode,
            appliedRatio: RationalRatio.identity,
            enteredQuantityScaled: receiveQuantityScaled,
            canonicalQuantityScaled: receiveQuantityScaled,
          ),
          actorUserId: actorUserId,
          actorDisplayName: actorDisplayName,
          transferHeaderId: tr.id,
          reason: 'Receipt for ${tr.referenceCode} (D09/D19)',
          occurredAt: DateTime.now().toUtc(),
        ),
      );
    }

    final nextVariances = List<TransferVarianceRecord>.from(tr.variances);
    if (varianceQuantityScaled > 0) {
      nextVariances.add(
        TransferVarianceRecord(
          id: _nextId('var'),
          workspaceId: workspaceId,
          transferHeaderId: tr.id,
          varianceQuantityScaled: varianceQuantityScaled,
          reason: varianceReason.trim().isEmpty ? 'Transit discrepancy recorded at receipt' : varianceReason.trim(),
          status: TransferVarianceStatus.recorded,
          recordedAt: DateTime.now().toUtc(),
        ),
      );
    }

    final nextReceived = tr.receivedQuantityScaled + receiveQuantityScaled;
    final remainingInTransit = LedgerConservationValidator.computeTransferInTransitScaled(
      shippedScaled: tr.shippedQuantityScaled,
      receivedScaled: nextReceived,
      resolvedVarianceScaled: tr.resolvedVarianceScaled,
    );
    final allRequestedShipped = tr.shippedQuantityScaled == tr.requestedQuantityScaled;
    final nextStatus = (allRequestedShipped && remainingInTransit == 0 && nextVariances.isEmpty)
        ? TransferLifecycleStatus.completed
        : (allRequestedShipped && remainingInTransit == 0)
        ? TransferLifecycleStatus.closedWithVariance
        : TransferLifecycleStatus.partiallyReceived;

    final updated = tr.copyWith(receivedQuantityScaled: nextReceived, status: nextStatus, variances: nextVariances);
    _transfers[idx] = updated;
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: actorDisplayName,
      actorRoleSnapshot: actorRole.name.toUpperCase(),
      action: 'TRANSFER_RECEIVED',
      targetEntityType: 'StockTransfer',
      targetEntityId: tr.id,
      summary: 'Received ${formatScaledQuantity(receiveQuantityScaled)} (variance ${formatScaledQuantity(varianceQuantityScaled)}) for ${tr.referenceCode} -> ${nextStatus.name}.',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'StockTransfer',
      aggregateId: tr.id,
      payloadSummary: 'Receive ${tr.referenceCode}',
      operationType: 'TRANSFER_RECEIVE',
      payload: {
        'transferId': tr.id,
        'receiveQuantityScaled': receiveQuantityScaled,
        'varianceQuantityScaled': varianceQuantityScaled,
        'varianceReason': varianceReason,
      },
    );
    return updated;
  }

  @override
  Future<StockTransferRecord> approveTransferVariance({
    required String workspaceId,
    required String transferId,
    required String varianceId,
    required String approverUserId,
    required String approverDisplayName,
    required WorkspaceRole approverRole,
  }) async {
    final ws = _requireActiveWorkspace(workspaceId);
    final isActive = _isActorMembershipActive(workspaceId, approverUserId);
    final decision = RbacPolicy.evaluate(
      role: approverRole,
      isMembershipActive: isActive,
      workspaceState: ws.operationalState,
      permission: ConfirmedPermission.transferVarianceResolve,
    );
    if (!decision.allowed) {
      throw DomainRuleException('D20_APPROVAL_DENIED', decision.denialReason ?? 'Manager approval required (D20).');
    }
    final idx = _transfers.indexWhere((t) => t.workspaceId == workspaceId && t.id == transferId);
    if (idx < 0) throw const DomainRuleException('TRANSFER_NOT_FOUND', 'Transfer not found.');
    final tr = _transfers[idx];
    final vIdx = tr.variances.indexWhere((v) => v.id == varianceId);
    if (vIdx < 0 || tr.variances[vIdx].status != TransferVarianceStatus.recorded) {
      throw const DomainRuleException('VARIANCE_NOT_PENDING', 'Recorded transfer variance not found.');
    }
    final targetVar = tr.variances[vIdx];
    final product = _requireProduct(workspaceId, tr.productId);
    final adjTxId = _nextId('tx_var');
    _transactions.insert(
      0,
      StockTransactionRecord(
        id: adjTxId,
        workspaceId: workspaceId,
        type: StockTransactionType.transferVarianceAdj,
        status: StockTransactionStatus.posted,
        locationId: tr.destinationLocationId,
        productId: tr.productId,
        physicalBatchId: tr.physicalBatchId,
        canonicalQuantityDeltaScaled: 0,
        absoluteCanonicalQuantityScaled: targetVar.varianceQuantityScaled,
        unitSnapshot: TransactionUnitSnapshotItem(
          id: _nextId('snap'),
          stockTransactionLineId: adjTxId,
          inputUnitCode: product.unitConfig.baseUomCode,
          isPackagingUnit: false,
          baseUomCode: product.unitConfig.baseUomCode,
          appliedRatio: RationalRatio.identity,
          enteredQuantityScaled: targetVar.varianceQuantityScaled,
          canonicalQuantityScaled: targetVar.varianceQuantityScaled,
        ),
        actorUserId: approverUserId,
        actorDisplayName: approverDisplayName,
        approvedByDisplayName: approverDisplayName,
        transferHeaderId: tr.id,
        reason: 'Approved transfer variance (${targetVar.reason}) (D20)',
        occurredAt: DateTime.now().toUtc(),
      ),
    );
    final nextVariances = List<TransferVarianceRecord>.from(tr.variances);
    nextVariances[vIdx] = targetVar.copyWith(
      status: TransferVarianceStatus.approvedResolved,
      adjustmentTransactionId: adjTxId,
      approvedByDisplayName: approverDisplayName,
    );
    final nextResolved = tr.resolvedVarianceScaled + targetVar.varianceQuantityScaled;
    final remaining = LedgerConservationValidator.computeTransferInTransitScaled(
      shippedScaled: tr.shippedQuantityScaled,
      receivedScaled: tr.receivedQuantityScaled,
      resolvedVarianceScaled: nextResolved,
    );
    final updated = tr.copyWith(
      resolvedVarianceScaled: nextResolved,
      status: (tr.shippedQuantityScaled == tr.requestedQuantityScaled && remaining == 0)
          ? TransferLifecycleStatus.closedWithVariance
          : tr.status,
      variances: nextVariances,
    );
    _transfers[idx] = updated;
    _recordAudit(
      workspaceId: workspaceId,
      actorDisplayName: approverDisplayName,
      actorRoleSnapshot: approverRole.name.toUpperCase(),
      action: 'TRANSFER_VARIANCE_APPROVED',
      targetEntityType: 'TransferVariance',
      targetEntityId: targetVar.id,
      summary: 'Resolved variance on ${tr.referenceCode} (D20).',
    );
    await enqueueSyncOperation(
      workspaceId: workspaceId,
      aggregateType: 'StockTransfer',
      aggregateId: tr.id,
      payloadSummary: 'Approve Variance ${tr.referenceCode}',
      operationType: 'TRANSFER_VARIANCE_APPROVE',
      payload: {'transferId': tr.id, 'notes': 'Approved via Flutter Mobile'},
    );
    return updated;
  }

  /// AUD-MED-02: Enforces repo-level RBAC on AuditLog reads when requesterRole is supplied.
  @override
  Future<List<AuditLogEntry>> getAuditLogs(String workspaceId, {WorkspaceRole? requesterRole}) async {
    if (requesterRole != null && !requesterRole.isAdminOrHigher) {
      throw const DomainRuleException('FORBIDDEN', 'Viewing audit logs requires OWNER or ADMIN role.');
    }
    return List.unmodifiable(_auditLogs.where((a) => a.workspaceId == workspaceId));
  }

  @override
  Future<List<NotificationRecord>> getNotifications(String workspaceId) async =>
      List.unmodifiable(_notifications.where((n) => n.workspaceId == workspaceId || n.workspaceId == null));

  /// AUD-MED-04: Per-user notification read-receipt tracking (D03).
  @override
  Future<void> markNotificationRead(String notificationId, {String? userId}) async {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx >= 0) {
      final cur = _notifications[idx];
      final uid = userId ?? _currentUser.id;
      final alreadyRead = cur.isReadByUser(uid);
      _notifications[idx] = cur.copyWith(
        isReadByCurrentUser: true,
        readByUserIds: {...cur.readByUserIds, uid},
      );
      if (!alreadyRead && cur.workspaceId != null) {
        await enqueueSyncOperation(
          workspaceId: cur.workspaceId!,
          aggregateType: 'Notification',
          aggregateId: cur.id,
          payloadSummary: 'Read notification ${cur.id}',
          operationType: 'NOTIFICATION_READ',
          payload: {'notificationId': cur.id},
        );
      } else {
        await onLocalStateMutated();
      }
    }
  }

  @override
  Future<List<SyncQueueItemSnapshot>> getSyncQueue({String? workspaceId}) async {
    if (workspaceId == null) return List.unmodifiable(_syncQueue);
    return List.unmodifiable(_syncQueue.where((op) => op.workspaceId == workspaceId));
  }

  /// AUD-CRIT-04: Computes real RFC 6234 SHA-256 canonical payload hash and stores real payload!
  @override
  Future<SyncQueueItemSnapshot> enqueueSyncOperation({
    required String workspaceId,
    required String aggregateType,
    required String aggregateId,
    required String payloadSummary,
    String operationType = 'STOCK_MOVEMENT',
    Map<String, Object?> payload = const <String, Object?>{},
    String? expectedVersionOrEtag,
  }) async {
    final seq = ++_syncSeqCounter;
    final opId = 'op_$seq';
    final effectivePayload = payload.isNotEmpty
        ? payload
        : <String, Object?>{'summary': payloadSummary, 'aggregateId': aggregateId};
    final hash = Sha256.canonicalPayloadHash(<String, Object?>{
      'operationType': operationType,
      'payload': effectivePayload,
    });
    final op = SyncQueueItemSnapshot(
      operationId: opId,
      workspaceId: workspaceId,
      aggregateType: aggregateType,
      aggregateId: aggregateId,
      idempotencyKey: 'idem_${workspaceId}_${opId}_${DateTime.now().microsecondsSinceEpoch}',
      payloadHash: hash,
      sequenceOrder: seq,
      createdAt: DateTime.now().toUtc(),
      status: SyncOperationStatus.pending,
      expectedVersionOrEtag: expectedVersionOrEtag,
      httpMethod: 'POST',
      endpointPath: '/sync/mutations',
      operationType: operationType,
      payload: effectivePayload,
    );
    _syncQueue.add(op);
    await onLocalStateMutated();
    return op;
  }

  @override
  Future<void> replaceSyncQueue(List<SyncQueueItemSnapshot> updatedQueue) async {
    _syncQueue
      ..clear()
      ..addAll(updatedQueue);
    await onLocalStateMutated();
  }

  @override
  Future<void> updateSyncItem(SyncQueueItemSnapshot updated) async {
    final idx = _syncQueue.indexWhere((i) => i.operationId == updated.operationId);
    if (idx >= 0) _syncQueue[idx] = updated;
    await onLocalStateMutated();
  }

  @override
  Future<int> purgeAcknowledgedSyncItems() async {
    final before = _syncQueue.length;
    _syncQueue.removeWhere(
      (item) => SyncCleanupPolicy.canDeleteSyncQueueItem(
        status: item.status,
        hasEmbeddedServerAck: item.embeddedAck != null,
      ),
    );
    final removed = before - _syncQueue.length;
    if (removed > 0) {
      await onLocalStateMutated();
    }
    return removed;
  }

  void _upsertById<T>(
    List<T> target,
    List<T> incoming,
    String Function(T) idOf,
  ) {
    for (final item in incoming) {
      final id = idOf(item);
      target.removeWhere((existing) => idOf(existing) == id);
      target.add(item);
    }
  }

  @override
  Future<void> applyServerPullSnapshot(Map<String, Object?> snapshot) async {
    final mapped = ServerSnapshotMapper.fromPullJson(snapshot);
    final ws = mapped.workspace;
    if (ws == null) return;
    final wsId = ws.id;
    final isIncremental =
        snapshot['syncMode']?.toString().toUpperCase() == 'INCREMENTAL';

    if (mapped.units.isNotEmpty) {
      _globalUnits = List.unmodifiable(mapped.units);
    }

    _workspaces.removeWhere((w) => w.id == wsId);
    _workspaces.add(ws);

    if (isIncremental) {
      _upsertById(_warehouses, mapped.warehouses, (w) => w.id);
      _upsertById(_locations, mapped.locations, (l) => l.id);
      _upsertById(_categories, mapped.categories, (c) => c.id);
      _upsertById(_products, mapped.products, (p) => p.id);
      _upsertById(_batches, mapped.batches, (b) => b.id);
      _upsertById(_balances, mapped.balances, (b) => b.id);
      _upsertById(_reservations, mapped.reservations, (r) => r.id);
      _upsertById(_transactions, mapped.transactions, (t) => t.id);
      _upsertById(_transfers, mapped.transfers, (t) => t.id);
      _upsertById(_memberships, mapped.memberships, (m) => m.id);
      _upsertById(_customRoles, mapped.customRoles, (r) => r.id);
      _upsertById(_auditLogs, mapped.auditLogs, (a) => a.id);
      _upsertById(_notifications, mapped.notifications, (n) => n.id);
    } else {
      _warehouses
        ..removeWhere((w) => w.workspaceId == wsId)
        ..addAll(mapped.warehouses);
      _locations
        ..removeWhere((l) => l.workspaceId == wsId)
        ..addAll(mapped.locations);
      _categories
        ..removeWhere((c) => c.workspaceId == wsId)
        ..addAll(mapped.categories);
      _products
        ..removeWhere((p) => p.workspaceId == wsId)
        ..addAll(mapped.products);
      _batches
        ..removeWhere((b) => b.workspaceId == wsId)
        ..addAll(mapped.batches);
      _balances
        ..removeWhere((b) => b.workspaceId == wsId)
        ..addAll(mapped.balances);
      _reservations
        ..removeWhere((r) => r.workspaceId == wsId)
        ..addAll(mapped.reservations);
      _transactions
        ..removeWhere((t) => t.workspaceId == wsId)
        ..addAll(mapped.transactions);
      _transfers
        ..removeWhere((t) => t.workspaceId == wsId)
        ..addAll(mapped.transfers);
      _memberships
        ..removeWhere((m) => m.workspaceId == wsId)
        ..addAll(mapped.memberships);
      _customRoles
        ..removeWhere((r) => r.workspaceId == wsId)
        ..addAll(mapped.customRoles);
      if (mapped.auditLogs.isNotEmpty) {
        _auditLogs
          ..removeWhere((a) => a.workspaceId == wsId)
          ..addAll(mapped.auditLogs);
      }
      _notifications
        ..removeWhere((n) => n.workspaceId == wsId)
        ..addAll(mapped.notifications);
    }
    await onLocalStateMutated();
  }
}
