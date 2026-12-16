/// Offline-First Sync Queue & Transport Monitor ViewModel (D22-D30).
/// Remediates AUD-HIGH-09 (wires API Base URL directly to [HttpRestApiService])
/// and AUD-CRIT-02 (async repository cache + server pull sync).
/// Continuation F-01 / F-03: persists custom API base URL across app restarts,
/// exposes [lastSyncedAt] telemetry, and adds batch retry for blocked queue items.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/domain/lifecycle_models.dart';
import '../core/domain/sync_queue_scheduler.dart';
import '../data/repositories/inventory_repository_contract.dart';
import '../services/csv_export_service.dart';
import '../services/device_features_service.dart';
import '../services/http_rest_api_service.dart';
import '../services/offline_sync_engine.dart';
import '../services/secure_storage_service.dart';
import '../services/service_contracts.dart';
import 'error_formatter.dart';

class SyncNotificationEvent {
  final String title;
  final String body;
  final bool isWarning;
  final DateTime timestamp;

  SyncNotificationEvent({
    required this.title,
    required this.body,
    this.isWarning = false,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now().toUtc();
}

class SyncViewModel extends ChangeNotifier {
  static const String apiBaseUrlStorageKey = 'smart_inventory_api_base_url_v1';
  static const String adminApiBaseUrlStorageKey =
      'smart_inventory_admin_api_base_url_v1';

  final IInventoryRepository _repository;
  final OfflineSyncEngine _syncEngine;
  final ConnectivityServiceImpl _connectivity;
  final HttpRestApiService? _httpApi;
  final HttpRestApiService? _adminHttpApi;
  final SimulatedOfflineRestApiService? _simulatedApi;
  final DeviceFeaturesService? _deviceFeatures;
  final ISecureStorageService? _secureStorage;

  String? _workspaceId;
  SyncBatchSummary? _lastSummary;
  DateTime? _lastSyncedAt;
  int _lastRecoveredCount = 0;
  String? _statusMessage;
  String _configuredApiBaseUrl;
  String _configuredAdminApiBaseUrl;
  List<SyncQueueItemSnapshot> _queueItems = const [];
  List<SyncQueueItemSnapshot> _allQueueItems = const [];
  StreamSubscription<bool>? _connectivitySub;
  final StreamController<SyncNotificationEvent> _notificationController =
      StreamController<SyncNotificationEvent>.broadcast();

  Stream<SyncNotificationEvent> get notificationEvents =>
      _notificationController.stream;

  /// Asynchronously dispatches an operational alert to both the in-app reactive
  /// notification stream (toast/snackbar) and Android's native NotificationManager.
  void dispatchAsyncNotification({
    required String title,
    required String body,
    bool isWarning = false,
  }) {
    if (!_notificationController.isClosed) {
      _notificationController.add(
        SyncNotificationEvent(title: title, body: body, isWarning: isWarning),
      );
    }
    final df = _deviceFeatures;
    if (df != null) {
      unawaited(
        df.showLocalNotification(title: title, body: body).catchError((_) => false),
      );
    }
  }

  SyncViewModel({
    required this._repository,
    required this._syncEngine,
    required this._connectivity,
    HttpRestApiService? httpApi,
    HttpRestApiService? adminHttpApi,
    this._simulatedApi,
    this._deviceFeatures,
    this._secureStorage,
  }) : _httpApi = httpApi,
       _adminHttpApi = adminHttpApi,
       _configuredApiBaseUrl =
           httpApi?.baseUri.toString() ?? kDefaultApiBaseUrl,
       _configuredAdminApiBaseUrl =
           adminHttpApi?.baseUri.toString() ?? kDefaultAdminApiBaseUrl {
    _connectivitySub = _connectivity.connectivityChanges.listen((online) {
      _statusMessage = online
          ? 'Network restored — syncing queued mutations.'
          : 'Network lost — offline mode active (writes continue queuing safely).';
      notifyListeners();
      if (online) {
        dispatchAsyncNotification(
          title: 'Network Restored',
          body: 'Back online — automatically synchronizing queued inventory changes.',
        );
        unawaited(runSyncNow());
      } else {
        dispatchAsyncNotification(
          title: 'Offline Mode Active',
          body: 'Changes are cached locally and will sync automatically on reconnection.',
          isWarning: true,
        );
        unawaited(refresh());
      }
    });
    if (_secureStorage != null) {
      unawaited(loadPersistedApiBaseUrl());
    }
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    _notificationController.close();
    super.dispose();
  }

  /// Restores previously saved custom User & Admin REST API base URLs from secure storage.
  Future<void> loadPersistedApiBaseUrl() async {
    final storage = _secureStorage;
    if (storage == null) return;
    var changed = false;
    try {
      final stored = await storage.read(apiBaseUrlStorageKey);
      if (stored != null && stored.trim().isNotEmpty) {
        final parsed = Uri.tryParse(stored.trim());
        if (parsed != null &&
            parsed.hasScheme &&
            (parsed.scheme == 'http' || parsed.scheme == 'https') &&
            parsed.host.isEmpty == false) {
          _configuredApiBaseUrl = stored.trim();
          if (_httpApi != null) {
            _httpApi.baseUri = parsed;
          }
          changed = true;
        }
      }
      final storedAdmin = await storage.read(adminApiBaseUrlStorageKey);
      if (storedAdmin != null && storedAdmin.trim().isNotEmpty) {
        final parsedAdmin = Uri.tryParse(storedAdmin.trim());
        if (parsedAdmin != null &&
            parsedAdmin.hasScheme &&
            (parsedAdmin.scheme == 'http' || parsedAdmin.scheme == 'https') &&
            parsedAdmin.host.isNotEmpty) {
          _configuredAdminApiBaseUrl = storedAdmin.trim();
          if (_adminHttpApi != null) {
            _adminHttpApi.baseUri = parsedAdmin;
          }
          changed = true;
        }
      }
      if (changed) notifyListeners();
    } catch (_) {
      // Ignore storage read errors in headless/test environments.
    }
  }

  Future<void> bindWorkspace(String? workspaceId) async {
    if (_workspaceId == workspaceId) return;
    _workspaceId = workspaceId;
    await refresh();
  }

  Future<void> refresh() async {
    await _syncEngine.hydrateDiagnosticsFromRepository();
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
  DateTime? get lastSyncedAt => _lastSyncedAt;
  int get lastRecoveredCount => _lastRecoveredCount;
  String? get statusMessage => _statusMessage;
  String get configuredApiBaseUrl => _configuredApiBaseUrl;
  String get configuredAdminApiBaseUrl => _configuredAdminApiBaseUrl;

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
        (parsed.scheme != 'http' && parsed.scheme != 'https') ||
        parsed.host.isEmpty) {
      return 'Enter a valid http:// or https:// API base URL.';
    }
    _configuredApiBaseUrl = trimmed;
    if (_httpApi != null) {
      _httpApi.baseUri = parsed;
    }
    if (_secureStorage != null) {
      unawaited(
        _secureStorage
            .write(apiBaseUrlStorageKey, trimmed)
            .catchError((_) {}),
      );
    }
    _statusMessage = 'Active API endpoint updated to $trimmed.';
    notifyListeners();
    return null;
  }

  Future<void> resetApiBaseUrlToDefault() async {
    final parsed = Uri.parse(kDefaultApiBaseUrl);
    _configuredApiBaseUrl = kDefaultApiBaseUrl;
    if (_httpApi != null) {
      _httpApi.baseUri = parsed;
    }
    if (_secureStorage != null) {
      try {
        await _secureStorage.delete(apiBaseUrlStorageKey);
      } catch (_) {}
    }
    _statusMessage = 'Active API endpoint reset to $kDefaultApiBaseUrl.';
    notifyListeners();
  }

  String? updateAdminApiBaseUrl(String url) {
    final trimmed = url.trim();
    final parsed = Uri.tryParse(trimmed);
    if (trimmed.isEmpty ||
        parsed == null ||
        !parsed.hasScheme ||
        (parsed.scheme != 'http' && parsed.scheme != 'https') ||
        parsed.host.isEmpty) {
      return 'Enter a valid http:// or https:// Admin API base URL.';
    }
    _configuredAdminApiBaseUrl = trimmed;
    if (_adminHttpApi != null) {
      _adminHttpApi.baseUri = parsed;
    }
    if (_secureStorage != null) {
      unawaited(
        _secureStorage
            .write(adminApiBaseUrlStorageKey, trimmed)
            .catchError((_) {}),
      );
    }
    _statusMessage = 'Admin API endpoint updated to $trimmed.';
    notifyListeners();
    return null;
  }

  Future<void> resetAdminApiBaseUrlToDefault() async {
    final parsed = Uri.parse(kDefaultAdminApiBaseUrl);
    _configuredAdminApiBaseUrl = kDefaultAdminApiBaseUrl;
    if (_adminHttpApi != null) {
      _adminHttpApi.baseUri = parsed;
    }
    if (_secureStorage != null) {
      try {
        await _secureStorage.delete(adminApiBaseUrlStorageKey);
      } catch (_) {}
    }
    _statusMessage = 'Admin API endpoint reset to $kDefaultAdminApiBaseUrl.';
    notifyListeners();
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
      _lastSyncedAt = DateTime.now();
      _statusMessage = 'No dispatchable PENDING operations in queue.';
    } else {
      _lastSyncedAt = DateTime.now();
      _statusMessage =
          'Sync cycle complete: ${summary.acknowledgedCount} ACK, '
          '${summary.retriedCount} retry, ${summary.conflictCount} conflict, '
          '${summary.failedCount} failed.';
      if (summary.conflictCount > 0 || summary.failedCount > 0) {
        dispatchAsyncNotification(
          title: 'Sync Attention Required',
          body:
              '${summary.conflictCount} conflict(s) and ${summary.failedCount} failed item(s) need review in Sync Queue.',
          isWarning: true,
        );
      } else if (summary.acknowledgedCount > 0) {
        dispatchAsyncNotification(
          title: 'Offline Sync Complete',
          body:
              '${summary.acknowledgedCount} queued inventory operation(s) acknowledged by server.',
        );
      }
    }
    await refresh();
    return summary;
  }

  Future<String?> pullLatestFromServer() async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace selected.';
    try {
      final pulled = await _syncEngine.pullWorkspaceFromServer(wsId);
      if (pulled) {
        _lastSyncedAt = DateTime.now();
      }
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

  /// Re-queues every FAILED or QUARANTINED operation in the current workspace scope.
  Future<int> retryAllBlockedOperations() async {
    final blocked = _queueItems
        .where(
          (i) =>
              i.status == SyncOperationStatus.failed ||
              i.status == SyncOperationStatus.quarantined,
        )
        .toList();
    for (final op in blocked) {
      await _syncEngine.retryOperation(op.operationId);
    }
    _statusMessage = blocked.isEmpty
        ? 'No blocked operations to retry.'
        : 'Re-queued ${blocked.length} blocked operation(s) for dispatch.';
    await refresh();
    return blocked.length;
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

  /// Exports workspace-scoped CSV (`balances`, `transactions`, or `audit`)
  /// using the live backend `/reports/export` when online or a sanitized local
  /// read-only snapshot when offline (DEF-04).
  Future<CsvExportResult> exportWorkspaceCsv({
    required CsvExportType type,
    required bool allowAuditExport,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) {
      throw StateError('No active workspace selected.');
    }
    final result = await CsvExportService.exportWorkspaceCsv(
      workspaceId: wsId,
      type: type,
      repository: _repository,
      allowAuditExport: allowAuditExport,
      httpApi: _httpApi,
      isOnline: isOnline,
    );
    _statusMessage =
        'Exported ${result.filename} (${result.rowCount} rows, ${result.fromServer ? 'server' : 'local snapshot'}).';
    notifyListeners();
    return result;
  }
}
