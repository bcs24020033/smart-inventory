/// Confirmed Lifecycle Axes, Batch Quarantine, Reservation Lease & Sync Classification.
/// Aligned to Smart Inventory Revision 12A.3 Decisions D02, D05, D06, D08,
/// D22, D25, D26, D27, D29, D30, and the Three Independent Lifecycle Axes model.
library;

/// Axis 1: Workspace Operational State (D08).
///
/// Explicitly decoupled from Axis 2 ([AuditRetentionState]) and
/// Axis 3 ([LocalDeviceLifecycleState]). `AUDIT_RETAINED` is NOT an
/// operational workspace state.
enum WorkspaceOperationalState {
  active,
  archived,
  deleted;

  /// Only ACTIVE workspaces accept operational write mutations (D08).
  bool get allowsOperationalWrites => this == WorkspaceOperationalState.active;

  /// ACTIVE and ARCHIVED workspaces allow read-only inspection (D08).
  bool get allowsOperationalReads =>
      this == WorkspaceOperationalState.active ||
      this == WorkspaceOperationalState.archived;

  /// ARCHIVED workspaces are strictly read-only (D08).
  bool get isReadOnly => this == WorkspaceOperationalState.archived;

  /// Operational access is denied once DELETED (D08).
  bool get isOperationallyAccessible =>
      this != WorkspaceOperationalState.deleted;
}

/// Axis 2: Independent Audit Retention State (D02, D08).
///
/// Audit logs remain retained independently even after the parent Workspace
/// transitions to [WorkspaceOperationalState.archived] or
/// [WorkspaceOperationalState.deleted].
enum AuditRetentionState {
  retained,
  eligibleForPurge,
  purged;

  bool get isAuditAccessible => this != AuditRetentionState.purged;
}

/// Axis 3: Local Device Lifecycle State for offline SQLite storage (D08, D29, D30).
enum LocalDeviceLifecycleState {
  syncedActive,
  pausedReadOnly,
  stoppedPendingDrain,
  eligibleForLocalPurge,
  locallyPurged;

  /// Whether outbound sync mutations may be dispatched for this workspace.
  bool get allowsSyncDispatch => this == LocalDeviceLifecycleState.syncedActive;
}

/// Confirmed PhysicalBatch status field (D05).
///
/// Quarantine is modeled as a status on PhysicalBatch rather than a separate
/// Quarantine entity (D05).
enum PhysicalBatchStatus {
  active,
  quarantined,
  depleted,
  disposed;

  /// Only ACTIVE batches may be allocated for normal fulfillment/transfers (D05).
  bool get isAllocatable => this == PhysicalBatchStatus.active;

  bool get isQuarantined => this == PhysicalBatchStatus.quarantined;
}

/// Confirmed reservation lease timing invariants (D06).
abstract class InventoryReservationConstants {
  /// Confirmed default short-lived reservation lease timeout: 5 minutes (D06).
  static const Duration leaseTimeout = Duration(minutes: 5);

  /// Computes the default expiry timestamp for a reservation created at [createdAt].
  static DateTime computeDefaultExpiry(DateTime createdAt) =>
      createdAt.add(leaseTimeout);

  /// Returns true when the reservation lease has reached or passed [expiresAt].
  static bool isExpired({
    required DateTime expiresAt,
    required DateTime now,
  }) => !now.isBefore(expiresAt);
}

/// Outbound SyncQueue operation lifecycle states (D22, D25, D26, D27).
enum SyncOperationStatus {
  pending,
  processing,
  acknowledged,
  failed,
  quarantined,
  cancelled;

  /// Operations that have not yet been durably acknowledged by the server
  /// or explicitly cancelled.
  bool get isUnsynchronized =>
      this == SyncOperationStatus.pending ||
      this == SyncOperationStatus.processing ||
      this == SyncOperationStatus.failed ||
      this == SyncOperationStatus.quarantined;

  /// Whether a failed/quarantined operation blocks subsequent operations
  /// targeting the same aggregate scope (D22).
  bool get blocksSameAggregateFifo =>
      this == SyncOperationStatus.processing ||
      this == SyncOperationStatus.failed ||
      this == SyncOperationStatus.quarantined;
}

/// Deterministic HTTP/network failure classification for outbound sync (D27).
enum SyncFailureDisposition {
  /// Transient network error, HTTP 429, or HTTP 5xx -> retry with backoff (D27).
  retryWithBackoff,

  /// HTTP 400, 403, or 422 -> terminal failure; do not blindly retry (D27).
  terminalFailure,

  /// HTTP 423 -> workspace is locked/archived; pause workspace sync (D27).
  pauseWorkspaceSync,

  /// HTTP 410 -> workspace/resource gone/deleted; stop workspace sync (D27).
  stopWorkspaceSync,

  /// HTTP 401 -> access token expired/rejected; refresh session then retry once (AUD-CRIT-04).
  refreshAuthAndRetry,

  /// HTTP 409 -> optimistic concurrency or idempotency payload hash conflict (D24, D27).
  conflictRequiresResolution,
}

/// Authoritative HTTP status classifier aligned to Revision 12A.3 D24 & D27.
abstract class SyncHttpClassifier {
  static SyncFailureDisposition classify({
    int? statusCode,
    bool isNetworkError = false,
  }) {
    if (isNetworkError || statusCode == null) {
      return SyncFailureDisposition.retryWithBackoff;
    }
    if (statusCode == 401) {
      return SyncFailureDisposition.refreshAuthAndRetry;
    }
    if (statusCode == 429 || (statusCode >= 500 && statusCode <= 599)) {
      return SyncFailureDisposition.retryWithBackoff;
    }
    if (statusCode == 423) {
      return SyncFailureDisposition.pauseWorkspaceSync;
    }
    if (statusCode == 410) {
      return SyncFailureDisposition.stopWorkspaceSync;
    }
    if (statusCode == 409) {
      return SyncFailureDisposition.conflictRequiresResolution;
    }
    if (statusCode == 400 || statusCode == 403 || statusCode == 422) {
      return SyncFailureDisposition.terminalFailure;
    }
    if (statusCode >= 400 && statusCode <= 499) {
      return SyncFailureDisposition.terminalFailure;
    }
    return SyncFailureDisposition.retryWithBackoff;
  }
}

/// Confirmed safe cleanup guardrails for SyncQueue and local workspace purge
/// (D26, D29, D30).
abstract class SyncCleanupPolicy {
  /// A SyncQueue record may only be cleaned up after durable server
  /// acknowledgement embedded in the response (D26) or explicit cancellation.
  static bool canDeleteSyncQueueItem({
    required SyncOperationStatus status,
    required bool hasEmbeddedServerAck,
  }) {
    if (status == SyncOperationStatus.cancelled) {
      return true;
    }
    return status == SyncOperationStatus.acknowledged && hasEmbeddedServerAck;
  }

  /// Local device workspace purge is strictly blocked while unsynchronized
  /// mutations remain pending/failed/processing (D29, D30).
  static bool canPurgeLocalWorkspace({
    required WorkspaceOperationalState operationalState,
    required LocalDeviceLifecycleState localState,
    required int unsynchronizedOperationCount,
    required bool isServerDeletionConfirmed,
  }) {
    if (unsynchronizedOperationCount > 0) {
      return false;
    }
    if (operationalState != WorkspaceOperationalState.deleted ||
        !isServerDeletionConfirmed) {
      return false;
    }
    return localState == LocalDeviceLifecycleState.stoppedPendingDrain ||
        localState == LocalDeviceLifecycleState.eligibleForLocalPurge;
  }
}
