/// Crash-Safe Pre-F2.2 Local File Persistence Repository (ADR-003).
///
/// Remediates FAUD-HIGH-01 & FAUD-CRIT-04:
/// - Defaults `includeSeedDemoQueue: false` so live sessions never start with
///   corrupted demo queue item `op_seed_01`.
/// - Persists the FULL local offline state (workspaces, memberships, catalog,
///   balances, reservations, transactions, transfers, audit logs, notifications,
///   and sync queue) atomically via temp-file + rename on every local mutation
///   so offline balances and queued mutations survive cold restarts while offline.
/// - Strictly preserves the F2.1 Database Approval Gate (zero Drift table
///   generation and `lib/services/database_service.dart` untouched).
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../core/domain/sync_queue_scheduler.dart';
import 'in_memory_inventory_repository.dart';

class LocalFileInventoryRepository extends InMemoryInventoryRepository {
  final File _stateFile;
  bool _loaded = false;
  bool _isRestoring = false;

  LocalFileInventoryRepository({
    required File stateFile,
    super.seedClock,
    super.includeSeedDemoQueue = false,
  }) : _stateFile = stateFile;

  /// Loads full persisted offline state (schemaVersion 2) or legacy v1 snapshot.
  Future<void> initializeFromDisk() async {
    if (_loaded) return;
    _loaded = true;
    _isRestoring = true;
    try {
      if (!await _stateFile.exists()) return;
      final raw = await _stateFile.readAsString();
      if (raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;

      final schemaVersion = (decoded['schemaVersion'] as num?)?.toInt() ?? 1;
      if (schemaVersion >= 2 && decoded['localState'] is Map) {
        restoreFullLocalSnapshot(
          Map<String, dynamic>.from(decoded['localState'] as Map),
        );
        return;
      }

      // Backward compatibility for v1 state files
      if (decoded['lastServerPull'] is Map<String, dynamic>) {
        await super.applyServerPullSnapshot(
          Map<String, Object?>.from(decoded['lastServerPull'] as Map),
        );
      }
      if (decoded['syncQueue'] is List) {
        final restored = (decoded['syncQueue'] as List)
            .whereType<Map>()
            .map(
              (m) => SyncQueueItemSnapshot.fromJson(
                Map<String, dynamic>.from(m),
              ),
            )
            .toList();
        await super.replaceSyncQueue(restored);
      }
    } catch (e) {
      debugPrint(
        'LocalFileInventoryRepository: failed to restore local state: $e',
      );
    } finally {
      _isRestoring = false;
    }
  }

  Future<void> _flushToDisk() async {
    if (_isRestoring) return;
    try {
      final parent = _stateFile.parent;
      if (!await parent.exists()) {
        await parent.create(recursive: true);
      }
      final payload = jsonEncode(<String, Object?>{
        'schemaVersion': 2,
        'savedAt': DateTime.now().toUtc().toIso8601String(),
        'localState': exportFullLocalSnapshot(),
      });
      final tmp = File('${_stateFile.path}.tmp');
      await tmp.writeAsString(payload, flush: true);
      await tmp.rename(_stateFile.path);
    } catch (e) {
      debugPrint('LocalFileInventoryRepository: atomic flush failed: $e');
    }
  }

  @override
  @protected
  Future<void> onLocalStateMutated() async {
    await _flushToDisk();
  }
}
