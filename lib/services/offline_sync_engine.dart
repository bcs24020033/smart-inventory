/// Concrete Offline-First Sync Engine & Connectivity Monitor.
/// Remediates AUD-CRIT-04 & AUD-MED-03:
/// - Dispatches real operation payloads to `/sync/mutations` (D24)
/// - Enforces `nextRetryAt` and HTTP `Retry-After` backoff windows
/// - Handles HTTP 401 via `IAuthService.refreshSession()` + single retry
/// - Auto-subscribes to `IConnectivityService.connectivityChanges`
/// - Supports inbound pull sync (`pullWorkspaceFromServer`)
library;

import 'dart:async';

import '../core/domain/lifecycle_models.dart';
import '../core/domain/sync_queue_scheduler.dart';
import '../data/repositories/inventory_repository_contract.dart';
import 'api_exceptions.dart';
import 'service_contracts.dart';

/// Toggleable connectivity monitor implementing [IConnectivityService].
class ConnectivityServiceImpl implements IConnectivityService {
  bool _online;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  ConnectivityServiceImpl({bool initialOnline = true})
    : _online = initialOnline;

  bool get currentOnline => _online;

  void setOnline(bool online) {
    if (_online == online) return;
    _online = online;
    _controller.add(_online);
  }

  @override
  Future<bool> isOnline() async => _online;

  @override
  Stream<bool> get connectivityChanges => _controller.stream;

  void dispose() {
    _controller.close();
  }
}

/// Metadata attached to a sync operation's latest diagnostic error/retry count.
class SyncOperationDiagnostic {
  final int attemptCount;
  final String? lastErrorMessage;
  final int? lastStatusCode;
  final DateTime? nextRetryAt;

  const SyncOperationDiagnostic({
    this.attemptCount = 0,
    this.lastErrorMessage,
    this.lastStatusCode,
    this.nextRetryAt,
  });
}

/// Single-worker offline synchronization engine implementing [ISyncService].
class OfflineSyncEngine implements ISyncService {
  final IInventoryRepository _repository;
  final IRestApiService _apiService;
  final IConnectivityService _connectivityService;
  final IAuthService? _authService;
  final SingleWorkerSyncMutex _mutex = SingleWorkerSyncMutex();
  final Duration staleProcessingTimeout;

  final Set<String> _pausedWorkspaces = {};
  final Set<String> _stoppedWorkspaces = {};
  final Map<String, SyncOperationDiagnostic> _diagnostics = {};
  StreamSubscription<bool>? _connectivitySub;

  bool _isSyncing = false;

  OfflineSyncEngine({
    required IInventoryRepository repository,
    required IRestApiService apiService,
    required IConnectivityService connectivityService,
    IAuthService? authService,
    this.staleProcessingTimeout = const Duration(minutes: 2),
    bool autoSyncOnReconnect = true,
  }) : _repository = repository,
       _apiService = apiService,
       _connectivityService = connectivityService,
       _authService = authService {
    if (autoSyncOnReconnect) {
      _connectivitySub = _connectivityService.connectivityChanges.listen((online) {
        if (online && !_isSyncing) {
          unawaited(runSyncCycle());
        }
      });
    }
  }

  @override
  bool get isSyncing => _isSyncing;

  Set<String> get pausedWorkspaces => Set.unmodifiable(_pausedWorkspaces);
  Set<String> get stoppedWorkspaces => Set.unmodifiable(_stoppedWorkspaces);

  SyncOperationDiagnostic diagnosticFor(String operationId) =>
      _diagnostics[operationId] ?? const SyncOperationDiagnostic();

  void clearWorkspacePause(String workspaceId) {
    _pausedWorkspaces.remove(workspaceId);
  }

  void dispose() {
    _connectivitySub?.cancel();
  }

  /// Inbound pull sync from live backend `GET /sync/pull` into local repository.
  Future<bool> pullWorkspaceFromServer(String workspaceId) async {
    if (!await _connectivityService.isOnline()) return false;
    final snapshot = await _apiService.get(
      workspaceId: workspaceId,
      path: '/sync/pull',
    );
    if (snapshot.containsKey('workspace')) {
      await _repository.applyServerPullSnapshot(snapshot);
      return true;
    }
    return false;
  }

  @override
  Future<int> recoverStaleOperationsOnStartup({DateTime? now}) async {
    return _mutex.runExclusive(() async {
      final current = await _repository.getSyncQueue();
      final recovered = SyncQueueScheduler.recoverStaleProcessing(
        current,
        now: now ?? DateTime.now().toUtc(),
        staleTimeout: staleProcessingTimeout,
      );
      int recoveredCount = 0;
      for (var i = 0; i < current.length; i++) {
        if (current[i].status == SyncOperationStatus.processing &&
            recovered[i].status == SyncOperationStatus.pending) {
          recoveredCount++;
        }
      }
      if (recoveredCount > 0) {
        await _repository.replaceSyncQueue(recovered);
      }
      return recoveredCount;
    });
  }

  @override
  Future<SyncBatchSummary> runSyncCycle({DateTime? nowOverride}) async {
    return _mutex.runExclusive(() async {
      if (!await _connectivityService.isOnline()) {
        return SyncBatchSummary(
          pausedWorkspaces: Set.unmodifiable(_pausedWorkspaces),
          stoppedWorkspaces: Set.unmodifiable(_stoppedWorkspaces),
        );
      }

      _isSyncing = true;
      int attempted = 0;
      int acknowledged = 0;
      int retried = 0;
      int failed = 0;
      int conflicts = 0;

      try {
        final retriedThisCycle = <String>{};

        while (true) {
          final now = nowOverride ?? DateTime.now().toUtc();
          final excludedWorkspaces = <String>{
            ..._pausedWorkspaces,
            ..._stoppedWorkspaces,
          };
          final queue = await _repository.getSyncQueue();
          final dispatchable = SyncQueueScheduler.selectNextDispatchable(
            queue,
            pausedOrStoppedWorkspaces: excludedWorkspaces,
          ).where((op) {
            if (retriedThisCycle.contains(op.operationId)) return false;
            final diag = diagnosticFor(op.operationId);
            // AUD-CRIT-04: Enforce nextRetryAt backoff window before re-dispatch
            if (diag.nextRetryAt != null && now.isBefore(diag.nextRetryAt!)) {
              return false;
            }
            return true;
          }).toList();

          if (dispatchable.isEmpty) {
            break;
          }

          for (final op in dispatchable) {
            if (_pausedWorkspaces.contains(op.workspaceId) ||
                _stoppedWorkspaces.contains(op.workspaceId)) {
              continue;
            }
            attempted++;
            final processingOp = op.copyWith(
              status: SyncOperationStatus.processing,
              processingStartedAt: now,
            );
            await _repository.updateSyncItem(processingOp);

            final prevDiag = diagnosticFor(op.operationId);
            final request = RestMutationRequest(
              workspaceId: op.workspaceId,
              path: op.endpointPath,
              method: op.httpMethod,
              idempotencyKey: op.idempotencyKey,
              payloadHash: op.payloadHash,
              expectedVersionOrEtag: op.expectedVersionOrEtag,
              body: <String, Object?>{
                'operationType': op.operationType,
                'payload': op.payload,
              },
            );

            try {
              final ack = await _sendWith401Refresh(request);
              await _repository.updateSyncItem(
                processingOp.copyWith(
                  status: SyncOperationStatus.acknowledged,
                  clearProcessingStartedAt: true,
                  embeddedAck: ack,
                ),
              );
              _diagnostics.remove(op.operationId);
              acknowledged++;
            } on ApiException catch (err) {
              final disposition = err.syncDisposition;
              final nextAttempt = prevDiag.attemptCount + 1;
              switch (disposition) {
                case SyncFailureDisposition.retryWithBackoff:
                case SyncFailureDisposition.refreshAuthAndRetry:
                  final retryAfter = err is TransientServerApiException
                      ? err.retryAfter
                      : null;
                  final backoff = retryAfter ??
                      Duration(seconds: (1 << nextAttempt.clamp(0, 6)) * 2);
                  await _repository.updateSyncItem(
                    processingOp.copyWith(
                      status: SyncOperationStatus.pending,
                      clearProcessingStartedAt: true,
                    ),
                  );
                  _diagnostics[op.operationId] = SyncOperationDiagnostic(
                    attemptCount: nextAttempt,
                    lastErrorMessage: err.message,
                    lastStatusCode: err.statusCode,
                    nextRetryAt: now.add(backoff),
                  );
                  retriedThisCycle.add(op.operationId);
                  retried++;
                case SyncFailureDisposition.conflictRequiresResolution:
                  await _repository.updateSyncItem(
                    processingOp.copyWith(
                      status: SyncOperationStatus.quarantined,
                      clearProcessingStartedAt: true,
                    ),
                  );
                  _diagnostics[op.operationId] = SyncOperationDiagnostic(
                    attemptCount: nextAttempt,
                    lastErrorMessage: err.message,
                    lastStatusCode: err.statusCode,
                  );
                  conflicts++;
                case SyncFailureDisposition.terminalFailure:
                  await _repository.updateSyncItem(
                    processingOp.copyWith(
                      status: SyncOperationStatus.failed,
                      clearProcessingStartedAt: true,
                    ),
                  );
                  _diagnostics[op.operationId] = SyncOperationDiagnostic(
                    attemptCount: nextAttempt,
                    lastErrorMessage: err.message,
                    lastStatusCode: err.statusCode,
                  );
                  failed++;
                case SyncFailureDisposition.pauseWorkspaceSync:
                  _pausedWorkspaces.add(op.workspaceId);
                  await _repository.updateSyncItem(
                    processingOp.copyWith(
                      status: SyncOperationStatus.pending,
                      clearProcessingStartedAt: true,
                    ),
                  );
                  _diagnostics[op.operationId] = SyncOperationDiagnostic(
                    attemptCount: nextAttempt,
                    lastErrorMessage: err.message,
                    lastStatusCode: err.statusCode,
                  );
                case SyncFailureDisposition.stopWorkspaceSync:
                  _stoppedWorkspaces.add(op.workspaceId);
                  await _repository.updateSyncItem(
                    processingOp.copyWith(
                      status: SyncOperationStatus.failed,
                      clearProcessingStartedAt: true,
                    ),
                  );
                  _diagnostics[op.operationId] = SyncOperationDiagnostic(
                    attemptCount: nextAttempt,
                    lastErrorMessage: err.message,
                    lastStatusCode: err.statusCode,
                  );
                  failed++;
              }
            }
          }
        }
      } finally {
        _isSyncing = false;
      }

      return SyncBatchSummary(
        attemptedCount: attempted,
        acknowledgedCount: acknowledged,
        retriedCount: retried,
        failedCount: failed,
        conflictCount: conflicts,
        pausedWorkspaces: Set.unmodifiable(_pausedWorkspaces),
        stoppedWorkspaces: Set.unmodifiable(_stoppedWorkspaces),
      );
    });
  }

  Future<EmbeddedSyncAck> _sendWith401Refresh(RestMutationRequest request) async {
    try {
      return await _apiService.sendMutation(request);
    } on ApiException catch (err) {
      if (err.syncDisposition == SyncFailureDisposition.refreshAuthAndRetry &&
          _authService != null) {
        await _authService.refreshSession();
        return await _apiService.sendMutation(request);
      }
      rethrow;
    }
  }

  /// Explicitly retries a FAILED, QUARANTINED, or backoff-waiting PENDING operation
  /// (user action, not D25 auto-reset).
  Future<void> retryOperation(String operationId) async {
    final queue = await _repository.getSyncQueue();
    for (final item in queue) {
      if (item.operationId == operationId &&
          (item.status == SyncOperationStatus.failed ||
              item.status == SyncOperationStatus.quarantined ||
              item.status == SyncOperationStatus.pending)) {
        await _repository.updateSyncItem(
          item.copyWith(
            status: SyncOperationStatus.pending,
            clearProcessingStartedAt: true,
          ),
        );
        _diagnostics.remove(operationId);
        return;
      }
    }
  }

  /// Explicitly cancels a queued operation so it no longer blocks aggregate FIFO (D22/D26).
  Future<void> cancelOperation(String operationId) async {
    final queue = await _repository.getSyncQueue();
    for (final item in queue) {
      if (item.operationId == operationId &&
          item.status != SyncOperationStatus.acknowledged) {
        await _repository.updateSyncItem(
          item.copyWith(
            status: SyncOperationStatus.cancelled,
            clearProcessingStartedAt: true,
          ),
        );
        return;
      }
    }
  }

  /// Purges durably acknowledged / cancelled records strictly per D26.
  Future<int> purgeAcknowledged() => _repository.purgeAcknowledgedSyncItems();
}
