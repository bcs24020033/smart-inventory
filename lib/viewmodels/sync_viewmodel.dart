/// Offline-First Sync Queue & Transport Monitor ViewModel (D22-D30).
/// Remediates AUD-HIGH-09 (wires API Base URL directly to [HttpRestApiService])
/// and AUD-CRIT-02 (async repository cache + server pull sync).
library;

import 'package:flutter/foundation.dart';

import '../core/domain/lifecycle_models.dart';
import '../core/domain/sync_queue_scheduler.dart';
import '../data/repositories/inventory_repository_contract.dart';
import '../services/device_features_service.dart';
import '../services/http_rest_api_service.dart';
import '../services/offline_sync_engine.dart';
import '../services/service_contracts.dart';
import 'error_formatter.dart';

class SyncViewModel extends ChangeNotifier {
  final IInventoryRepository _repository;
  final OfflineSyncEngine _syncEngine;
  final ConnectivityServiceImpl _connectivity;
  final HttpRestApiService? _httpApi;
  final SimulatedOfflineRestApiService? _simulatedApi;
  final DeviceFeaturesService? _deviceFeatures;

  String? _workspaceId;
  SyncBatchSummary? _lastSummary;
  int _lastRecoveredCount = 0;
  String? _statusMessage;
  String _configuredApiBaseUrl;
  List<SyncQueueItemSnapshot> _queueItems = const [];
  List<SyncQueueItemSnapshot> _allQueueItems = const [];

  SyncViewModel({
    required IInventoryRepository repository,
    required OfflineSyncEngine syncEngine,
    required ConnectivityServiceImpl connectivity,
    HttpRestApiService? httpApi,
    SimulatedOfflineRestApiService? simulatedApi,
    DeviceFeaturesService? deviceFeatures,
  }) : _repository = repository,
       _syncEngine = syncEngine,
       _connectivity = connectivity,
       _httpApi = httpApi,
       _simulatedApi = simulatedApi,
       _deviceFeatures = deviceFeatures,
       _configuredApiBaseUrl =
           httpApi?.baseUri.toString() ?? kDefaultApiBaseUrl;

  Future<void> bindWorkspace(String? workspaceId) async {
    if (_workspaceId == workspaceId) return;
    _workspaceId = workspaceId;
    await refresh();
  }

  Future<void> refresh() async {
    _allQueueItems = await _repository.getSyncQueue();
    _queueItems = _workspaceId == null
        ? _allQueueItems
        : await _repository.getSyncQueue(workspaceId: _workspaceId);
    notifyListeners();
  }

  bool get isOnline => _connectivity.currentOnline;
  bool get isSyncing => _syncEngine.isSyncing;
  bool get hasSimulatedTransport => _simulatedApi != null;
  SyncBatchSummary? get lastSummary => _lastSummary;
  int get lastRecoveredCount => _lastRecoveredCount;
  String? get statusMessage => _statusMessage;
  String get configuredApiBaseUrl => _configuredApiBaseUrl;

  SimulatedTransportMode get transportMode =>
      _simulatedApi?.mode ?? SimulatedTransportMode.healthyAck;

  Set<String> get pausedWorkspaces => _syncEngine.pausedWorkspaces;
  Set<String> get stoppedWorkspaces => _syncEngine.stoppedWorkspaces;

  List<SyncQueueItemSnapshot> get queueItems => _queueItems;
  List<SyncQueueItemSnapshot> get allQueueItems => _allQueueItems;

  int get pendingCount => _queueItems
      .where(
        (i) =>
            i.status == SyncOperationStatus.pending ||
            i.status == SyncOperationStatus.processing,
      )
      .length;

  int get issueCount => _queueItems
      .where(
        (i) =>
            i.status == SyncOperationStatus.failed ||
            i.status == SyncOperationStatus.quarantined,
      )
      .length;

  int get acknowledgedCount => _queueItems
      .where((i) => i.status == SyncOperationStatus.acknowledged)
      .length;

  SyncOperationDiagnostic diagnosticFor(String operationId) =>
      _syncEngine.diagnosticFor(operationId);

  void setOnline(bool online) {
    _connectivity.setOnline(online);
    _statusMessage = online
        ? 'Network online — queued mutations ready for dispatch.'
        : 'Offline mode active — local writes continue queuing safely (D22).';
    notifyListeners();
  }

  Future<void> checkDeviceConnectivity() async {
    final nativeOnline = await _deviceFeatures?.checkNativeConnectivity();
    if (nativeOnline != null) {
      setOnline(nativeOnline);
      _statusMessage = nativeOnline
          ? 'Android ConnectivityManager confirmed active internet connection.'
          : 'Android ConnectivityManager reports device is offline.';
      notifyListeners();
    }
  }

  void setTransportMode(SimulatedTransportMode mode) {
    if (_simulatedApi != null) {
      _simulatedApi.mode = mode;
      _statusMessage = 'Transport simulation set to ${mode.name}.';
      notifyListeners();
    }
  }

  String? updateApiBaseUrl(String url) {
    final trimmed = url.trim();
    final parsed = Uri.tryParse(trimmed);
    if (trimmed.isEmpty ||
        parsed == null ||
        !parsed.hasScheme ||
        (parsed.scheme != 'http' && parsed.scheme != 'https')) {
      return 'Enter a valid http:// or https:// API base URL.';
    }
    _configuredApiBaseUrl = trimmed;
    if (_httpApi != null) {
      _httpApi.baseUri = parsed;
    }
    _statusMessage = 'Active API endpoint updated to $trimmed.';
    notifyListeners();
    return null;
  }

  void resumePausedWorkspace(String workspaceId) {
    _syncEngine.clearWorkspacePause(workspaceId);
    _statusMessage = 'Resumed paused workspace sync for $workspaceId.';
    notifyListeners();
  }

  Future<int> recoverStaleOnStartup() async {
    _lastRecoveredCount = await _syncEngine.recoverStaleOperationsOnStartup();
    _statusMessage = _lastRecoveredCount > 0
        ? 'Recovered $_lastRecoveredCount stale PROCESSING item(s) to PENDING (D25).'
        : 'No stale PROCESSING operations detected (FAILED items preserved per D25).';
    await refresh();
    return _lastRecoveredCount;
  }

  Future<SyncBatchSummary> runSyncNow() async {
    notifyListeners();
    final summary = await _syncEngine.runSyncCycle();
    _lastSummary = summary;
    if (!isOnline) {
      _statusMessage = 'Device is offline. Queued items remain local (D22).';
    } else if (summary.attemptedCount == 0) {
      _statusMessage = 'No dispatchable PENDING operations in queue.';
    } else {
      _statusMessage =
          'Sync cycle complete: ${summary.acknowledgedCount} ACK, '
          '${summary.retriedCount} retry, ${summary.conflictCount} conflict, '
          '${summary.failedCount} failed.';
    }
    await refresh();
    return summary;
  }

  Future<String?> pullLatestFromServer() async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace selected.';
    try {
      final pulled = await _syncEngine.pullWorkspaceFromServer(wsId);
      _statusMessage = pulled
          ? 'Pulled latest authoritative snapshot from server for $wsId.'
          : 'Server pull skipped (offline or simulated transport).';
      await refresh();
      return null;
    } catch (e) {
      final msg = formatUserError(e);
      _statusMessage = 'Server pull failed: $msg';
      notifyListeners();
      return msg;
    }
  }

  Future<void> retryOperation(String operationId) async {
    await _syncEngine.retryOperation(operationId);
    _statusMessage = 'Re-queued $operationId for next sync dispatch.';
    await refresh();
  }

  Future<void> cancelOperation(String operationId) async {
    await _syncEngine.cancelOperation(operationId);
    _statusMessage = 'Cancelled $operationId (aggregate FIFO unblocked).';
    await refresh();
  }

  Future<int> purgeAcknowledged() async {
    final removed = await _syncEngine.purgeAcknowledged();
    _statusMessage =
        'Cleaned up $removed acknowledged/cancelled operation(s) (D26).';
    await refresh();
    return removed;
  }
}
