/// Confirmed SyncQueue Scheduler (FIFO + Skip), Single-Worker Mutex,
/// Stale-Processing Recovery & Ledger/Transfer Conservation Validators.
/// Aligned to Smart Inventory Revision 12A.3 Decisions D07, D19, D20,
/// D22, D23, D24, D25, and D26.
library;

import 'dart:async';
import 'dart:collection';

import 'lifecycle_models.dart';
import 'quantity_math.dart';

/// Identifies the aggregate FIFO ordering scope for offline sync (D22).
class AggregateScopeKey {
  final String workspaceId;
  final String aggregateType;
  final String aggregateId;

  const AggregateScopeKey({
    required this.workspaceId,
    required this.aggregateType,
    required this.aggregateId,
  });

  @override
  bool operator ==(Object other) =>
      other is AggregateScopeKey &&
      other.workspaceId == workspaceId &&
      other.aggregateType == aggregateType &&
      other.aggregateId == aggregateId;

  @override
  int get hashCode => Object.hash(workspaceId, aggregateType, aggregateId);

  @override
  String toString() => '$workspaceId::$aggregateType::$aggregateId';
}

/// Server acknowledgement embedded directly in the sync response (D26).
///
/// Replaces any standalone `ClientAcknowledgementRecord` entity.
class EmbeddedSyncAck {
  final String operationId;
  final String idempotencyKey;
  final DateTime acknowledgedAt;
  final String? serverVersionOrEtag;

  const EmbeddedSyncAck({
    required this.operationId,
    required this.idempotencyKey,
    required this.acknowledgedAt,
    this.serverVersionOrEtag,
  });

  Map<String, Object?> toJson() => <String, Object?>{
    'operationId': operationId,
    'idempotencyKey': idempotencyKey,
    'acknowledgedAt': acknowledgedAt.toIso8601String(),
    'serverVersionOrEtag': serverVersionOrEtag,
  };

  factory EmbeddedSyncAck.fromJson(Map<String, dynamic> json) => EmbeddedSyncAck(
    operationId: json['operationId'] as String,
    idempotencyKey: json['idempotencyKey'] as String,
    acknowledgedAt: DateTime.parse(json['acknowledgedAt'] as String),
    serverVersionOrEtag: json['serverVersionOrEtag'] as String?,
  );
}

/// Immutable snapshot of a queued offline mutation (D22, D24, D25, D26).
///
/// Concurrency control relies strictly on [idempotencyKey], [payloadHash], and
/// [expectedVersionOrEtag] — no `X-Fencing-Token` is used in v1 (D24).
class SyncQueueItemSnapshot {
  final String operationId;
  final String workspaceId;
  final String aggregateType;
  final String aggregateId;
  final String idempotencyKey;
  final String payloadHash;
  final int sequenceOrder;
  final DateTime createdAt;
  final SyncOperationStatus status;
  final DateTime? processingStartedAt;
  final String? expectedVersionOrEtag;
  final EmbeddedSyncAck? embeddedAck;
  final String httpMethod;
  final String endpointPath;
  final String operationType;
  final Map<String, Object?> payload;
  // DEF-02: Persisted retry & backoff diagnostics surviving app restarts.
  final int attemptCount;
  final String? lastErrorMessage;
  final int? lastStatusCode;
  final DateTime? nextRetryAt;

  const SyncQueueItemSnapshot({
    required this.operationId,
    required this.workspaceId,
    required this.aggregateType,
    required this.aggregateId,
    required this.idempotencyKey,
    required this.payloadHash,
    required this.sequenceOrder,
    required this.createdAt,
    required this.status,
    this.processingStartedAt,
    this.expectedVersionOrEtag,
    this.embeddedAck,
    this.httpMethod = 'POST',
    this.endpointPath = '/sync/mutations',
    this.operationType = 'STOCK_MOVEMENT',
    this.payload = const <String, Object?>{},
    this.attemptCount = 0,
    this.lastErrorMessage,
    this.lastStatusCode,
    this.nextRetryAt,
  });

  AggregateScopeKey get aggregateKey => AggregateScopeKey(
    workspaceId: workspaceId,
    aggregateType: aggregateType,
    aggregateId: aggregateId,
  );

  SyncQueueItemSnapshot copyWith({
    SyncOperationStatus? status,
    DateTime? processingStartedAt,
    bool clearProcessingStartedAt = false,
    String? expectedVersionOrEtag,
    Map<String, Object?>? payload,
    String? idempotencyKey,
    String? payloadHash,
    EmbeddedSyncAck? embeddedAck,
    int? attemptCount,
    String? lastErrorMessage,
    int? lastStatusCode,
    DateTime? nextRetryAt,
    bool clearNextRetryAt = false,
    bool clearDiagnostics = false,
  }) {
    return SyncQueueItemSnapshot(
      operationId: operationId,
      workspaceId: workspaceId,
      aggregateType: aggregateType,
      aggregateId: aggregateId,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      payloadHash: payloadHash ?? this.payloadHash,
      sequenceOrder: sequenceOrder,
      createdAt: createdAt,
      status: status ?? this.status,
      processingStartedAt: clearProcessingStartedAt
          ? null
          : (processingStartedAt ?? this.processingStartedAt),
      expectedVersionOrEtag:
          expectedVersionOrEtag ?? this.expectedVersionOrEtag,
      embeddedAck: embeddedAck ?? this.embeddedAck,
      httpMethod: httpMethod,
      endpointPath: endpointPath,
      operationType: operationType,
      payload: payload ?? this.payload,
      attemptCount: clearDiagnostics ? 0 : (attemptCount ?? this.attemptCount),
      lastErrorMessage: clearDiagnostics
          ? null
          : (lastErrorMessage ?? this.lastErrorMessage),
      lastStatusCode: clearDiagnostics
          ? null
          : (lastStatusCode ?? this.lastStatusCode),
      nextRetryAt: (clearDiagnostics || clearNextRetryAt)
          ? null
          : (nextRetryAt ?? this.nextRetryAt),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'operationId': operationId,
    'workspaceId': workspaceId,
    'aggregateType': aggregateType,
    'aggregateId': aggregateId,
    'idempotencyKey': idempotencyKey,
    'payloadHash': payloadHash,
    'sequenceOrder': sequenceOrder,
    'createdAt': createdAt.toIso8601String(),
    'status': status.name,
    'processingStartedAt': processingStartedAt?.toIso8601String(),
    'expectedVersionOrEtag': expectedVersionOrEtag,
    'embeddedAck': embeddedAck?.toJson(),
    'httpMethod': httpMethod,
    'endpointPath': endpointPath,
    'operationType': operationType,
    'payload': payload,
    'attemptCount': attemptCount,
    'lastErrorMessage': lastErrorMessage,
    'lastStatusCode': lastStatusCode,
    'nextRetryAt': nextRetryAt?.toIso8601String(),
  };

  factory SyncQueueItemSnapshot.fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String? ?? 'pending';
    final status = SyncOperationStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => SyncOperationStatus.pending,
    );
    return SyncQueueItemSnapshot(
      operationId: json['operationId'] as String,
      workspaceId: json['workspaceId'] as String,
      aggregateType: json['aggregateType'] as String,
      aggregateId: json['aggregateId'] as String,
      idempotencyKey: json['idempotencyKey'] as String,
      payloadHash: json['payloadHash'] as String,
      sequenceOrder: (json['sequenceOrder'] as num).toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      status: status,
      processingStartedAt: json['processingStartedAt'] is String
          ? DateTime.parse(json['processingStartedAt'] as String)
          : null,
      expectedVersionOrEtag: json['expectedVersionOrEtag'] as String?,
      embeddedAck: json['embeddedAck'] is Map<String, dynamic>
          ? EmbeddedSyncAck.fromJson(
              json['embeddedAck'] as Map<String, dynamic>,
            )
          : null,
      httpMethod: json['httpMethod'] as String? ?? 'POST',
      endpointPath: json['endpointPath'] as String? ?? '/sync/mutations',
      operationType: json['operationType'] as String? ?? 'STOCK_MOVEMENT',
      payload: json['payload'] is Map<String, dynamic>
          ? Map<String, Object?>.from(json['payload'] as Map<String, dynamic>)
          : const <String, Object?>{},
      attemptCount: (json['attemptCount'] as num?)?.toInt() ?? 0,
      lastErrorMessage: json['lastErrorMessage'] as String?,
      lastStatusCode: (json['lastStatusCode'] as num?)?.toInt(),
      nextRetryAt: json['nextRetryAt'] is String
          ? DateTime.tryParse(json['nextRetryAt'] as String)
          : null,
    );
  }
}

/// Aggregate-scoped FIFO + Skip scheduler and crash-recovery engine (D22, D25).
abstract class SyncQueueScheduler {
  /// Selects the next dispatchable `PENDING` items while enforcing:
  /// 1. Strict FIFO ordering within each [AggregateScopeKey] (D22).
  /// 2. Blocking a specific aggregate when an earlier item for that aggregate
  ///    is `PROCESSING`, `FAILED`, or `QUARANTINED` (D22).
  /// 3. Skipping blocked aggregates so unrelated aggregates proceed (D22).
  /// 4. Excluding workspaces that are paused or stopped (D08, D27).
  static List<SyncQueueItemSnapshot> selectNextDispatchable(
    List<SyncQueueItemSnapshot> queue, {
    Set<String> pausedOrStoppedWorkspaces = const {},
    int? maxBatchSize,
  }) {
    final ordered = List<SyncQueueItemSnapshot>.from(queue)
      ..sort((a, b) {
        final seqCmp = a.sequenceOrder.compareTo(b.sequenceOrder);
        if (seqCmp != 0) return seqCmp;
        final timeCmp = a.createdAt.compareTo(b.createdAt);
        if (timeCmp != 0) return timeCmp;
        return a.operationId.compareTo(b.operationId);
      });

    final blockedAggregates = <AggregateScopeKey>{};
    final selected = <SyncQueueItemSnapshot>[];

    for (final item in ordered) {
      if (pausedOrStoppedWorkspaces.contains(item.workspaceId)) {
        continue;
      }

      if (item.status.blocksSameAggregateFifo) {
        blockedAggregates.add(item.aggregateKey);
        continue;
      }

      if (item.status != SyncOperationStatus.pending) {
        continue;
      }

      if (blockedAggregates.contains(item.aggregateKey)) {
        continue;
      }

      selected.add(item);
      // Only one head operation per aggregate may be in flight at once (D22).
      blockedAggregates.add(item.aggregateKey);

      if (maxBatchSize != null && selected.length >= maxBatchSize) {
        break;
      }
    }

    return List.unmodifiable(selected);
  }

  /// Recovers stale `PROCESSING` operations back to `PENDING` on startup (D25).
  ///
  /// Strictly preserves `FAILED`, `QUARANTINED`, `ACKNOWLEDGED`, and `CANCELLED`
  /// statuses — startup recovery NEVER resets `FAILED` items (D25).
  static List<SyncQueueItemSnapshot> recoverStaleProcessing(
    List<SyncQueueItemSnapshot> queue, {
    required DateTime now,
    required Duration staleTimeout,
  }) {
    return queue.map((item) {
      if (item.status != SyncOperationStatus.processing) {
        return item;
      }
      final startedAt = item.processingStartedAt;
      if (startedAt == null || now.difference(startedAt) >= staleTimeout) {
        return item.copyWith(
          status: SyncOperationStatus.pending,
          clearProcessingStartedAt: true,
        );
      }
      return item;
    }).toList(growable: false);
  }
}

/// Process-local single-worker Mutex enforcing D23 without a `WorkerLease` table.
class SingleWorkerSyncMutex {
  bool _locked = false;
  final Queue<Completer<void>> _waiters = Queue<Completer<void>>();

  bool get isLocked => _locked;

  /// Executes [action] exclusively; concurrent callers queue in FIFO order.
  Future<T> runExclusive<T>(Future<T> Function() action) async {
    if (_locked) {
      final completer = Completer<void>();
      _waiters.addLast(completer);
      await completer.future;
    } else {
      _locked = true;
    }

    try {
      return await action();
    } finally {
      if (_waiters.isNotEmpty) {
        final next = _waiters.removeFirst();
        next.complete();
      } else {
        _locked = false;
      }
    }
  }
}

class LedgerInvariantException implements Exception {
  final String code;
  final String message;

  const LedgerInvariantException(this.code, this.message);

  @override
  String toString() => '$code: $message';
}

/// Enforces ledger reversal (D07) and multi-event transfer conservation (D19, D20).
abstract class LedgerConservationValidator {
  /// Validates a partial or full stock reversal (D07).
  ///
  /// Returns the remaining reversible scaled quantity after applying
  /// [requestedReversalScaled]. Throws [LedgerInvariantException] if cumulative
  /// reversed quantity would exceed [originalQuantityScaled].
  static int validateReversal({
    required int originalQuantityScaled,
    required int alreadyReversedScaled,
    required int requestedReversalScaled,
  }) {
    if (originalQuantityScaled <= 0) {
      throw const LedgerInvariantException(
        'INVALID_ORIGINAL_QUANTITY',
        'Original reversible stock quantity must be positive (D07).',
      );
    }
    if (alreadyReversedScaled < 0 || requestedReversalScaled <= 0) {
      throw const LedgerInvariantException(
        'INVALID_REVERSAL_QUANTITY',
        'Requested reversal quantity must be positive and prior reversed total '
            'must be non-negative (D07).',
      );
    }
    final cumulative = QuantityMath.addChecked(
      alreadyReversedScaled,
      requestedReversalScaled,
    );
    if (cumulative > originalQuantityScaled) {
      throw LedgerInvariantException(
        'CUMULATIVE_REVERSAL_EXCEEDS_ORIGINAL',
        'Cumulative reversed quantity ($cumulative) exceeds original '
            'reversible quantity ($originalQuantityScaled) (D07).',
      );
    }
    return QuantityMath.subtractChecked(originalQuantityScaled, cumulative);
  }

  /// Computes remaining in-transit scaled quantity for a multi-event transfer
  /// (D19, D20).
  static int computeTransferInTransitScaled({
    required int shippedScaled,
    required int receivedScaled,
    int resolvedVarianceScaled = 0,
  }) {
    if (shippedScaled < 0 ||
        receivedScaled < 0 ||
        resolvedVarianceScaled < 0) {
      throw const LedgerInvariantException(
        'NEGATIVE_TRANSFER_QUANTITY',
        'Transfer shipped, received, and resolved variance quantities must be '
            'non-negative (D19, D20).',
      );
    }
    final accountedFor = QuantityMath.addChecked(
      receivedScaled,
      resolvedVarianceScaled,
    );
    if (accountedFor > shippedScaled) {
      throw LedgerInvariantException(
        'TRANSFER_RECEIPT_EXCEEDS_SHIPPED',
        'Received + resolved variance ($accountedFor) cannot exceed shipped '
            'quantity ($shippedScaled) (D19, D20).',
      );
    }
    return QuantityMath.subtractChecked(shippedScaled, accountedFor);
  }
}
