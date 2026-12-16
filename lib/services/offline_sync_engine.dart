/// Concrete Offline-First Sync Engine & Connectivity Monitor.
/// Remediates AUD-CRIT-04 & AUD-MED-03:
/// - Dispatches real operation payloads to `/sync/mutations` (D24)
/// - Enforces `nextRetryAt` and HTTP `Retry-After` backoff windows
/// - Handles HTTP 401 via `IAuthService.refreshSession()` + single retry
/// - Auto-subscribes to `IConnectivityService.connectivityChanges`
/// - Supports inbound pull sync (`pullWorkspaceFromServer`)
library;

import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../core/domain/lifecycle_models.dart';
import '../core/domain/sync_queue_scheduler.dart';
import '../data/local/app_database.dart';
import '../data/repositories/drift_inventory_repository.dart';
import '../data/repositories/inventory_repository_contract.dart';
import 'api_exceptions.dart';
import 'service_contracts.dart';

/// Toggleable connectivity monitor implementing [IConnectivityService].
/// Supports binding to Android's native `NetworkCallback` stream (DEF-02)
/// with automatic deduplication so repeated identical states never spam syncs.
class ConnectivityServiceImpl implements IConnectivityService {
  bool _online;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  StreamSubscription<bool>? _externalSub;

  ConnectivityServiceImpl({
    bool initialOnline = true,
    Stream<bool>? externalConnectivityStream,
  }) : _online = initialOnline {
    if (externalConnectivityStream != null) {
      bindExternalStream(externalConnectivityStream);
    }
  }

  bool get currentOnline => _online;

  void bindExternalStream(Stream<bool> stream) {
    _externalSub?.cancel();
    _externalSub = stream.listen(
      setOnline,
      onError: (_) {
        // Ignore platform stream errors in headless environments.
      },
    );
  }

  void setOnline(bool online) {
    if (_online == online) return;
    _online = online;
    if (!_controller.isClosed) {
      _controller.add(_online);
    }
  }

  @override
  Future<bool> isOnline() async => _online;

  @override
  Stream<bool> get connectivityChanges => _controller.stream;

  void dispose() {
    _externalSub?.cancel();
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

  factory SyncOperationDiagnostic.fromSnapshot(SyncQueueItemSnapshot item) =>
      SyncOperationDiagnostic(
        attemptCount: item.attemptCount,
        lastErrorMessage: item.lastErrorMessage,
        lastStatusCode: item.lastStatusCode,
        nextRetryAt: item.nextRetryAt,
      );

  bool get hasData =>
      attemptCount > 0 ||
      lastErrorMessage != null ||
      lastStatusCode != null ||
      nextRetryAt != null;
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
  bool _autoSyncQueued = false;

  OfflineSyncEngine({
    required this._repository,
    required this._apiService,
    required this._connectivityService,
    this._authService,
    this.staleProcessingTimeout = const Duration(minutes: 2),
    bool autoSyncOnReconnect = true,
  }) {
    if (autoSyncOnReconnect) {
      _connectivitySub = _connectivityService.connectivityChanges.listen((
        online,
      ) {
        if (online && !_isSyncing && !_autoSyncQueued) {
          _autoSyncQueued = true;
          unawaited(
            _onNetworkReconnected().whenComplete(() {
              _autoSyncQueued = false;
            }),
          );
        }
      });
    }
  }

  /// On an offline-to-online transition, releases pure transport-error backoff
  /// timers (where `lastStatusCode == null`) so queued operations retry promptly
  /// upon network recovery while still respecting server HTTP 429/5xx backoff.
  Future<void> _onNetworkReconnected() async {
    await _mutex.runExclusive(() async {
      final queue = await _repository.getSyncQueue();
      for (final item in queue) {
        if (item.status == SyncOperationStatus.pending &&
            item.lastStatusCode == null &&
            item.nextRetryAt != null) {
          final updated = item.copyWith(clearNextRetryAt: true);
          await _repository.updateSyncItem(updated);
          _diagnostics[item.operationId] = SyncOperationDiagnostic.fromSnapshot(
            updated,
          );
        }
      }
    });
    await runSyncCycle();
  }

  @override
  bool get isSyncing => _isSyncing;

  Set<String> get pausedWorkspaces => Set.unmodifiable(_pausedWorkspaces);
  Set<String> get stoppedWorkspaces => Set.unmodifiable(_stoppedWorkspaces);

  SyncOperationDiagnostic diagnosticFor(String operationId) =>
      _diagnostics[operationId] ?? const SyncOperationDiagnostic();

  /// Hydrates in-memory diagnostic cache from persisted [SyncQueueItemSnapshot]
  /// records so retry/backoff telemetry survives cold restarts (DEF-02).
  void _syncDiagnosticsCache(List<SyncQueueItemSnapshot> queue) {
    for (final item in queue) {
      final persisted = SyncOperationDiagnostic.fromSnapshot(item);
      if (persisted.hasData) {
        _diagnostics[item.operationId] = persisted;
      } else if (item.status == SyncOperationStatus.acknowledged) {
        _diagnostics.remove(item.operationId);
      }
    }
  }

  Future<void> hydrateDiagnosticsFromRepository() async {
    final queue = await _repository.getSyncQueue();
    _syncDiagnosticsCache(queue);
  }

  void clearWorkspacePause(String workspaceId) {
    _pausedWorkspaces.remove(workspaceId);
  }

  void dispose() {
    _connectivitySub?.cancel();
  }

  /// Inbound pull sync from live backend `GET /sync/pull` into local repository.
  /// Supports both FULL initial hydration and INCREMENTAL delta sync using the
  /// Drift `sync_checkpoints` cursor when [incremental] is true.
  Future<bool> pullWorkspaceFromServer(
    String workspaceId, {
    bool incremental = false,
    String deviceId = 'flutter_mobile',
  }) async {
    if (!await _connectivityService.isOnline()) return false;

    final queryParams = <String, String>{'deviceId': deviceId};
    final repo = _repository;
    if (incremental && repo is DriftInventoryRepository) {
      final cp = await repo.getSyncCheckpoint(workspaceId);
      final cursor = cp?.lastCursor;
      if (cursor != null && cursor.isNotEmpty) {
        queryParams['since'] = cursor;
      }
    }

    final snapshot = await _apiService.get(
      workspaceId: workspaceId,
      path: '/sync/pull',
      queryParameters: queryParams,
    );
    if (snapshot.containsKey('workspace')) {
      await _repository.applyServerPullSnapshot(snapshot);
      if (repo is DriftInventoryRepository) {
        final nextCursor = snapshot['cursor']?.toString() ??
            snapshot['serverTimestamp']?.toString();
        final prevCp = await repo.getSyncCheckpoint(workspaceId);
        await repo.saveSyncCheckpoint(
          workspaceId: workspaceId,
          deviceId: deviceId,
          cursor: nextCursor,
          serverSequence: (prevCp?.serverSequence ?? 0) + 1,
        );
      }
      return true;
    }
    return false;
  }

  @override
  Future<int> recoverStaleOperationsOnStartup({DateTime? now}) async {
    return _mutex.runExclusive(() async {
      final current = await _repository.getSyncQueue();
      _syncDiagnosticsCache(current);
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
          if (!await _connectivityService.isOnline()) {
            break;
          }
          final now = nowOverride ?? DateTime.now().toUtc();
          final excludedWorkspaces = <String>{
            ..._pausedWorkspaces,
            ..._stoppedWorkspaces,
          };
          final queue = await _repository.getSyncQueue();
          _syncDiagnosticsCache(queue);
          final dispatchable = SyncQueueScheduler.selectNextDispatchable(
            queue,
            pausedOrStoppedWorkspaces: excludedWorkspaces,
          ).where((op) {
            if (retriedThisCycle.contains(op.operationId)) return false;
            final diag = _effectiveDiagnostic(op);
            // Enforce persisted nextRetryAt backoff window before re-dispatch
            if (diag.nextRetryAt != null && now.isBefore(diag.nextRetryAt!)) {
              return false;
            }
            return true;
          }).toList();

          if (dispatchable.isEmpty) {
            break;
          }

          for (final op in dispatchable) {
            if (!await _connectivityService.isOnline()) {
              break;
            }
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

            final prevDiag = _effectiveDiagnostic(op);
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
                  clearDiagnostics: true,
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
                  final retryAt = now.add(backoff);
                  await _repository.updateSyncItem(
                    processingOp.copyWith(
                      status: SyncOperationStatus.pending,
                      clearProcessingStartedAt: true,
                      attemptCount: nextAttempt,
                      lastErrorMessage: err.message,
                      lastStatusCode: err.statusCode,
                      nextRetryAt: retryAt,
                    ),
                  );
                  _diagnostics[op.operationId] = SyncOperationDiagnostic(
                    attemptCount: nextAttempt,
                    lastErrorMessage: err.message,
                    lastStatusCode: err.statusCode,
                    nextRetryAt: retryAt,
                  );
                  retriedThisCycle.add(op.operationId);
                  retried++;
                case SyncFailureDisposition.conflictRequiresResolution:
                  await _repository.updateSyncItem(
                    processingOp.copyWith(
                      status: SyncOperationStatus.quarantined,
                      clearProcessingStartedAt: true,
                      attemptCount: nextAttempt,
                      lastErrorMessage: err.message,
                      lastStatusCode: err.statusCode,
                      clearNextRetryAt: true,
                    ),
                  );
                  if (_repository is DriftInventoryRepository) {
                    final conflictPayload = jsonEncode({
                      'code': err.code,
                      'message': err.message,
                      'statusCode': err.statusCode,
                      'serverVersionOrEtag': err is ConflictApiException
                          ? err.serverVersionOrEtag
                          : null,
                      'detectedAt': now.toUtc().toIso8601String(),
                    });
                    await (_repository.database.update(
                      _repository.database.syncQueueItemsTable,
                    )..where((t) => t.operationId.equals(op.operationId)))
                        .write(
                      SyncQueueItemsTableCompanion(
                        conflictServerPayloadJson: Value(conflictPayload),
                      ),
                    );
                  }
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
                      attemptCount: nextAttempt,
                      lastErrorMessage: err.message,
                      lastStatusCode: err.statusCode,
                      clearNextRetryAt: true,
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
                      attemptCount: nextAttempt,
                      lastErrorMessage: err.message,
                      lastStatusCode: err.statusCode,
                      clearNextRetryAt: true,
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
                      attemptCount: nextAttempt,
                      lastErrorMessage: err.message,
                      lastStatusCode: err.statusCode,
                      clearNextRetryAt: true,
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

  SyncOperationDiagnostic _effectiveDiagnostic(SyncQueueItemSnapshot op) {
    final persisted = SyncOperationDiagnostic.fromSnapshot(op);
    if (persisted.hasData) return persisted;
    return diagnosticFor(op.operationId);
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
            clearDiagnostics: true,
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

  /// Explicit Conflict Resolution (Strategy A — Keep Authoritative Server State):
  /// Pulls the latest authoritative server state for the workspace and cancels
  /// the quarantined local operation so newer server data is NEVER silently overwritten.
  Future<bool> resolveConflictUseServer(
    String operationId, {
    String deviceId = 'flutter_mobile',
  }) async {
    final queue = await _repository.getSyncQueue();
    SyncQueueItemSnapshot? target;
    for (final item in queue) {
      if (item.operationId == operationId) {
        target = item;
        break;
      }
    }
    if (target == null) return false;
    final pulled = await pullWorkspaceFromServer(
      target.workspaceId,
      incremental: false,
      deviceId: deviceId,
    );
    await cancelOperation(operationId);
    _diagnostics.remove(operationId);
    return pulled;
  }

  /// Explicit Conflict Resolution (Strategy B — Rebase & Retry with Latest Version):
  /// Updates the queued mutation's optimistic lock (`expectedVersionOrEtag`) and
  /// optional merged payload, returning it to `PENDING` for safe re-submission.
  Future<bool> resolveConflictRetryWithLatestVersion(
    String operationId, {
    required String latestVersionOrEtag,
    Map<String, Object?>? mergedPayload,
  }) async {
    final queue = await _repository.getSyncQueue();
    for (final item in queue) {
      if (item.operationId == operationId &&
          item.status == SyncOperationStatus.quarantined) {
        final rebasedKey = mergedPayload != null
            ? '${item.idempotencyKey}_r${DateTime.now().millisecondsSinceEpoch}'
            : item.idempotencyKey;
        await _repository.updateSyncItem(
          item.copyWith(
            expectedVersionOrEtag: latestVersionOrEtag,
            payload: mergedPayload ?? item.payload,
            idempotencyKey: rebasedKey,
            status: SyncOperationStatus.pending,
            clearProcessingStartedAt: true,
            clearDiagnostics: true,
          ),
        );
        _diagnostics.remove(operationId);
        return true;
      }
    }
    return false;
  }

  /// Purges durably acknowledged / cancelled records strictly per D26.
  Future<int> purgeAcknowledged() => _repository.purgeAcknowledgedSyncItems();
}
