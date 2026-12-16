import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/local/app_database.dart';

/// Database service abstraction interface for Foundation & Gate 4 layer.
abstract class IDatabaseService {
  Future<void> initialize();
  Future<void> close();
}

/// Gate 4 — Local SQLite + Drift Database Service.
/// Manages [SmartInventoryDatabase] lifecycle, WAL file storage, integrity
/// verification, and automatic backup-and-rebuild recovery if a corrupt
/// local database file is detected on startup.
class DatabaseService implements IDatabaseService {
  final File? _explicitFile;
  final bool _inMemory;
  SmartInventoryDatabase? _database;
  bool _isInitialized = false;
  bool _recoveredFromCorruption = false;

  DatabaseService({File? databaseFile, bool inMemory = false})
      : _explicitFile = databaseFile,
        _inMemory = inMemory;

  bool get isInitialized => _isInitialized;
  bool get recoveredFromCorruption => _recoveredFromCorruption;

  SmartInventoryDatabase get database {
    final db = _database;
    if (db == null || !_isInitialized) {
      throw StateError(
        'DatabaseService has not been initialized. Call initialize() first.',
      );
    }
    return db;
  }

  Future<File> _resolveDatabaseFile() async {
    if (_explicitFile != null) return _explicitFile;
    try {
      final dir = await getApplicationDocumentsDirectory();
      return File(p.join(dir.path, 'smart_inventory_drift_v2.sqlite'));
    } catch (_) {
      return File(
        p.join(Directory.systemTemp.path, 'smart_inventory_drift_v2.sqlite'),
      );
    }
  }

  @override
  Future<void> initialize() async {
    if (_isInitialized && _database != null) return;

    if (_inMemory) {
      _database = SmartInventoryDatabase.inMemory();
      await _database!.verifyIntegrity();
      _isInitialized = true;
      return;
    }

    final dbFile = await _resolveDatabaseFile();
    if (!await dbFile.parent.exists()) {
      await dbFile.parent.create(recursive: true);
    }

    SmartInventoryDatabase? candidate;
    try {
      candidate = SmartInventoryDatabase.openFile(dbFile);
      final healthy = await candidate.verifyIntegrity();
      if (!healthy) {
        await candidate.close();
        candidate = null;
        throw const FileSystemException('SQLite quick_check failed');
      }
      _database = candidate;
      _isInitialized = true;
    } catch (e) {
      try {
        await candidate?.close();
      } catch (_) {}
      debugPrint(
        'DatabaseService: corruption or open failure detected ($e). Quarantining corrupt file and rebuilding cleanly.',
      );
      if (await dbFile.exists()) {
        final quarantine = File(
          '${dbFile.path}.corrupt.${DateTime.now().millisecondsSinceEpoch}',
        );
        await dbFile.rename(quarantine.path);
      }
      final walFile = File('${dbFile.path}-wal');
      final shmFile = File('${dbFile.path}-shm');
      if (await walFile.exists()) await walFile.delete();
      if (await shmFile.exists()) await shmFile.delete();

      _database = SmartInventoryDatabase.openFile(dbFile);
      await _database!.verifyIntegrity();
      _recoveredFromCorruption = true;
      _isInitialized = true;
    }
  }

  @override
  Future<void> close() async {
    final db = _database;
    _database = null;
    _isInitialized = false;
    if (db != null) {
      await db.close();
    }
  }
}
