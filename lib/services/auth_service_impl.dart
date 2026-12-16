/// Concrete Authentication & Session Persistence Service.
/// Remediates AUD-CRIT-03 & AUD-MED-06: authenticates against live backend
/// `/api/v1/auth/login`, `/refresh`, `/logout` when [httpApi] is provided,
/// logs secure-storage failures via [debugPrint], and keeps explicit offline
/// test fallback cleanly separated for isolated widget tests.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'api_exceptions.dart';
import 'http_rest_api_service.dart';
import 'secure_storage_service.dart';
import 'service_contracts.dart';

/// In-memory [ISecureStorageService] suitable for unit/widget tests.
class InMemorySecureStorageService implements ISecureStorageService {
  final Map<String, String> _store = {};

  @override
  Future<void> write(String key, String value) async => _store[key] = value;

  @override
  Future<String?> read(String key) async => _store[key];

  @override
  Future<void> delete(String key) async => _store.remove(key);

  @override
  Future<void> clearAll() async => _store.clear();
}

class AuthServiceImpl implements IAuthService {
  static const String _sessionStorageKey = 'smart_inventory_auth_session_v1';

  final ISecureStorageService _secureStorage;
  final HttpRestApiService? _httpApi;
  final bool _allowLocalFallback;
  final String _defaultUserId;
  AuthSession? _cachedSession;
  String? _lastDisplayName;
  String? _lastEmail;
  List<Map<String, dynamic>> _lastServerWorkspaces = const [];

  AuthServiceImpl({
    required ISecureStorageService secureStorage,
    HttpRestApiService? httpApi,
    bool allowLocalFallback = false,
    String defaultUserId = 'usr_owner_01',
  }) : _secureStorage = secureStorage,
       _httpApi = httpApi,
       _allowLocalFallback = allowLocalFallback,
       _defaultUserId = defaultUserId;

  String? get lastDisplayName => _lastDisplayName;
  String? get lastEmail => _lastEmail;
  List<Map<String, dynamic>> get lastServerWorkspaces =>
      List.unmodifiable(_lastServerWorkspaces);

  /// Hydrates current user & authoritative server workspace memberships via `/auth/me`.
  Future<bool> refreshAccountFromServer() async {
    if (_httpApi == null) return false;
    final session = await getCurrentSession();
    if (session == null) return false;
    final json = await _httpApi.get(
      workspaceId: session.activeWorkspaceId ?? '',
      path: '/auth/me',
    );
    final userMap = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : const <String, dynamic>{};
    if (userMap.isNotEmpty) {
      _lastDisplayName = userMap['displayName'] as String?;
      _lastEmail = userMap['email'] as String?;
    }
    if (json['workspaces'] is List) {
      _lastServerWorkspaces = (json['workspaces'] as List)
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
      return true;
    }
    return false;
  }

  @override
  Future<AuthSession?> getCurrentSession() async {
    if (_cachedSession != null) {
      return _cachedSession;
    }
    try {
      final raw = await _secureStorage.read(_sessionStorageKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final session = AuthSession(
        userId: decoded['userId'] as String,
        accessToken: decoded['accessToken'] as String,
        refreshToken: decoded['refreshToken'] as String?,
        activeWorkspaceId: decoded['activeWorkspaceId'] as String?,
        expiresAt: DateTime.parse(decoded['expiresAt'] as String),
      );
      if (session.isExpired(DateTime.now().toUtc())) {
        await signOut();
        return null;
      }
      _cachedSession = session;
      return session;
    } catch (e) {
      debugPrint('AuthServiceImpl: failed to read persisted session: $e');
      return null;
    }
  }

  @override
  Future<AuthSession> signIn({
    required String identifier,
    required String secret,
  }) async {
    final trimmedId = identifier.trim().toLowerCase();
    if (trimmedId.isEmpty || !trimmedId.contains('@')) {
      throw const ValidationApiException(
        message: 'Please enter a valid work email address.',
        code: 'INVALID_EMAIL',
      );
    }
    if (secret.trim().length < 6) {
      throw const ValidationApiException(
        message: 'Password must be at least 6 characters.',
        code: 'INVALID_PASSWORD',
      );
    }

    if (_httpApi != null) {
      try {
        final json = await _httpApi.postJson(
          path: '/auth/login',
          body: {'email': trimmedId, 'password': secret},
        );
        final userMap = json['user'] is Map
            ? Map<String, dynamic>.from(json['user'] as Map)
            : const <String, dynamic>{};
        _lastDisplayName = userMap['displayName'] as String?;
        _lastEmail = userMap['email'] as String?;
        _lastServerWorkspaces = json['workspaces'] is List
            ? (json['workspaces'] as List)
                  .whereType<Map>()
                  .map((m) => Map<String, dynamic>.from(m))
                  .toList()
            : const [];
        final expiresAtStr = json['expiresAt'] as String?;
        final session = AuthSession(
          userId: (userMap['id'] as String?) ?? _defaultUserId,
          accessToken: json['accessToken'] as String,
          refreshToken: json['refreshToken'] as String?,
          activeWorkspaceId: null,
          expiresAt: expiresAtStr != null
              ? DateTime.parse(expiresAtStr)
              : DateTime.now().toUtc().add(const Duration(hours: 1)),
        );
        await _persistSession(session);
        return session;
      } on NetworkApiException {
        if (!_allowLocalFallback) rethrow;
        debugPrint(
          'AuthServiceImpl: backend unreachable; falling back to local offline session.',
        );
      }
    }

    if (!_allowLocalFallback) {
      throw const AuthorizationApiException(
        statusCode: 401,
        code: 'LIVE_AUTH_REQUIRED',
        message: 'Live backend authentication is required.',
      );
    }

    final now = DateTime.now().toUtc();
    final session = AuthSession(
      userId: _defaultUserId,
      accessToken: 'si_offline_${now.millisecondsSinceEpoch}',
      refreshToken: 'si_ref_${now.millisecondsSinceEpoch}',
      activeWorkspaceId: null,
      expiresAt: now.add(const Duration(hours: 12)),
    );
    await _persistSession(session);
    return session;
  }

  @override
  Future<AuthSession> refreshSession() async {
    final current = await getCurrentSession();
    if (current == null) {
      throw const AuthorizationApiException(
        message: 'No active session to refresh.',
        statusCode: 401,
        code: 'UNAUTHENTICATED',
      );
    }

    if (_httpApi != null && current.refreshToken != null) {
      final json = await _httpApi.postJson(
        path: '/auth/refresh',
        body: {'refreshToken': current.refreshToken},
      );
      final expiresAtStr = json['expiresAt'] as String?;
      final refreshed = AuthSession(
        userId: current.userId,
        accessToken: json['accessToken'] as String,
        refreshToken: (json['refreshToken'] as String?) ?? current.refreshToken,
        activeWorkspaceId: current.activeWorkspaceId,
        expiresAt: expiresAtStr != null
            ? DateTime.parse(expiresAtStr)
            : DateTime.now().toUtc().add(const Duration(hours: 1)),
      );
      await _persistSession(refreshed);
      return refreshed;
    }

    final now = DateTime.now().toUtc();
    final refreshed = AuthSession(
      userId: current.userId,
      accessToken: 'si_refreshed_${now.millisecondsSinceEpoch}',
      refreshToken: current.refreshToken,
      activeWorkspaceId: current.activeWorkspaceId,
      expiresAt: now.add(const Duration(hours: 12)),
    );
    await _persistSession(refreshed);
    return refreshed;
  }

  @override
  Future<AuthSession> switchActiveWorkspace(String workspaceId) async {
    final current = await getCurrentSession();
    if (current == null) {
      throw const AuthorizationApiException(
        message: 'Sign in required before selecting a Workspace.',
        statusCode: 401,
        code: 'UNAUTHENTICATED',
      );
    }
    final updated = AuthSession(
      userId: current.userId,
      accessToken: current.accessToken,
      refreshToken: current.refreshToken,
      activeWorkspaceId: workspaceId,
      expiresAt: current.expiresAt,
    );
    await _persistSession(updated);
    return updated;
  }

  @override
  Future<void> signOut() async {
    final refreshTok = _cachedSession?.refreshToken;
    _cachedSession = null;
    if (_httpApi != null && refreshTok != null) {
      try {
        await _httpApi.postJson(
          path: '/auth/logout',
          body: {'refreshToken': refreshTok},
        );
      } catch (e) {
        debugPrint('AuthServiceImpl: remote logout skipped ($e)');
      }
    }
    try {
      await _secureStorage.delete(_sessionStorageKey);
    } catch (e) {
      debugPrint('AuthServiceImpl: failed to clear secure storage: $e');
    }
  }

  Future<void> _persistSession(AuthSession session) async {
    _cachedSession = session;
    final payload = jsonEncode(<String, Object?>{
      'userId': session.userId,
      'accessToken': session.accessToken,
      'refreshToken': session.refreshToken,
      'activeWorkspaceId': session.activeWorkspaceId,
      'expiresAt': session.expiresAt.toIso8601String(),
    });
    try {
      await _secureStorage.write(_sessionStorageKey, payload);
    } catch (e) {
      debugPrint('AuthServiceImpl: secure storage write failed: $e');
    }
  }
}
