/// Database service abstraction interface for Foundation layer.
abstract class IDatabaseService {
  Future<void> initialize();
  Future<void> close();
}

/// Local SQLite + Drift Database Service Shell.
class DatabaseService implements IDatabaseService {
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  @override
  Future<void> initialize() async {
    // Foundation database initialization shell
    _isInitialized = true;
  }

  @override
  Future<void> close() async {
    _isInitialized = false;
  }
}
