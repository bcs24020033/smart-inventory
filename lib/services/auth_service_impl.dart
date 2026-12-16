/// Concrete Authentication & Session Persistence Service.
/// Supports Login (`/auth/login`), Registration (`/auth/register`),
/// Isolated Guest Demo Access (`/auth/guest`), Password Change (`/auth/change-password`),
/// Token Refresh (`/auth/refresh`), and Logout (`/auth/logout`).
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
  static const String guestDemoWorkspaceId = 'ws_guest_demo';
  static const String guestDemoUserId = 'usr_guest_demo';

  final ISecureStorageService _secureStorage;
  final HttpRestApiService? _httpApi;
  final bool _allowLocalFallback;
  final String _defaultUserId;
  AuthSession? _cachedSession;
  String? _lastDisplayName;
  String? _lastEmail;
  List<Map<String, dynamic>> _lastServerWorkspaces = const [];

  AuthServiceImpl({
    required this._secureStorage,
    this._httpApi,
    this._allowLocalFallback = false,
    this._defaultUserId = 'usr_owner_01',
  });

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
        isGuest: decoded['isGuest'] == true,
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
        return await _hydrateAndPersistAuthResponse(json, isGuestDefault: false);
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
      isGuest: false,
    );
    await _persistSession(session);
    return session;
  }

  /// Registers a brand new Smart Inventory user and provisions their personal workspace.
  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final trimmedName = fullName.trim();
    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedName.length < 2) {
      throw const ValidationApiException(
        message: 'Full name must be at least 2 characters.',
        code: 'INVALID_NAME',
      );
    }
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      throw const ValidationApiException(
        message: 'Please enter a valid email address.',
        code: 'INVALID_EMAIL',
      );
    }
    if (password.length < 8) {
      throw const ValidationApiException(
        message: 'Password must be at least 8 characters long.',
        code: 'WEAK_PASSWORD',
      );
    }
    if (password != confirmPassword) {
      throw const ValidationApiException(
        message: 'Password and Confirm Password must match.',
        code: 'PASSWORD_MISMATCH',
      );
    }

    if (_httpApi != null) {
      final json = await _httpApi.postJson(
        path: '/auth/register',
        body: {
          'fullName': trimmedName,
          'email': trimmedEmail,
          'password': password,
          'confirmPassword': confirmPassword,
        },
      );
      return await _hydrateAndPersistAuthResponse(json, isGuestDefault: false);
    }

    if (!_allowLocalFallback) {
      throw const AuthorizationApiException(
        statusCode: 401,
        code: 'LIVE_AUTH_REQUIRED',
        message: 'Live backend connection is required to create an account.',
      );
    }

    final now = DateTime.now().toUtc();
    final wsId = 'ws_reg_${now.millisecondsSinceEpoch}';
    final userId = 'usr_reg_${now.millisecondsSinceEpoch}';
    _lastDisplayName = trimmedName;
    _lastEmail = trimmedEmail;
    _lastServerWorkspaces = [
      {
        'id': wsId,
        'name': "$trimmedName's Workspace",
        'description': 'Personal Smart Inventory workspace',
        'status': 'ACTIVE',
        'role': 'OWNER',
      },
    ];
    final session = AuthSession(
      userId: userId,
      accessToken: 'si_reg_${now.millisecondsSinceEpoch}',
      refreshToken: 'si_reg_ref_${now.millisecondsSinceEpoch}',
      activeWorkspaceId: wsId,
      expiresAt: now.add(const Duration(hours: 12)),
      isGuest: false,
    );
    await _persistSession(session);
    return session;
  }

  /// Enters isolated read-only Guest Demo Mode via `/api/v1/auth/guest`.
  Future<AuthSession> continueAsGuest() async {
    if (_httpApi != null) {
      final json = await _httpApi.postJson(
        path: '/auth/guest',
        body: const <String, Object?>{},
      );
      return await _hydrateAndPersistAuthResponse(
        json,
        isGuestDefault: true,
        defaultWorkspaceId: guestDemoWorkspaceId,
      );
    }

    if (!_allowLocalFallback) {
      throw const AuthorizationApiException(
        statusCode: 401,
        code: 'LIVE_AUTH_REQUIRED',
        message: 'Live backend connection is required for Guest Demo Mode.',
      );
    }

    final now = DateTime.now().toUtc();
    _lastDisplayName = 'Guest Explorer';
    _lastEmail = 'guest@demo.smartinventory.app';
    _lastServerWorkspaces = [
      {
        'id': guestDemoWorkspaceId,
        'name': 'Demo Logistics Sandbox',
        'description': 'Isolated read-only public demo workspace',
        'status': 'ACTIVE',
        'role': 'STAFF',
      },
    ];
    final session = AuthSession(
      userId: guestDemoUserId,
      accessToken: 'si_guest_${now.millisecondsSinceEpoch}',
      refreshToken: 'si_guest_ref_${now.millisecondsSinceEpoch}',
      activeWorkspaceId: guestDemoWorkspaceId,
      expiresAt: now.add(const Duration(hours: 1)),
      isGuest: true,
    );
    await _persistSession(session);
    return session;
  }

  /// Rotates the authenticated non-guest user's password via `/api/v1/auth/change-password`.
  Future<AuthSession> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final current = await getCurrentSession();
    if (current == null) {
      throw const AuthorizationApiException(
        statusCode: 401,
        code: 'UNAUTHENTICATED',
        message: 'Sign in required before changing password.',
      );
    }
    if (current.isGuest) {
      throw const AuthorizationApiException(
        statusCode: 403,
        code: 'GUEST_READ_ONLY',
        message: 'Guest Demo Mode is read-only.',
      );
    }
    if (newPassword.length < 8) {
      throw const ValidationApiException(
        message: 'New password must be at least 8 characters long.',
        code: 'WEAK_PASSWORD',
      );
    }

    if (_httpApi != null) {
      final json = await _httpApi.postJson(
        path: '/auth/change-password',
        body: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
        requireAuth: true,
      );
      final expiresAtStr = json['expiresAt'] as String?;
      final updated = AuthSession(
        userId: current.userId,
        accessToken: json['accessToken'] as String,
        refreshToken: (json['refreshToken'] as String?) ?? current.refreshToken,
        activeWorkspaceId: current.activeWorkspaceId,
        expiresAt: expiresAtStr != null
            ? DateTime.parse(expiresAtStr)
            : DateTime.now().toUtc().add(const Duration(hours: 1)),
        isGuest: false,
      );
      await _persistSession(updated);
      return updated;
    }

    return current;
  }

  Future<AuthSession> _hydrateAndPersistAuthResponse(
    Map<String, Object?> json, {
    required bool isGuestDefault,
    String? defaultWorkspaceId,
  }) async {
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
    final isGuest = userMap['isGuest'] == true || isGuestDefault;
    final expiresAtStr = json['expiresAt'] as String?;
    final session = AuthSession(
      userId: (userMap['id'] as String?) ?? _defaultUserId,
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String?,
      activeWorkspaceId: defaultWorkspaceId,
      expiresAt: expiresAtStr != null
          ? DateTime.parse(expiresAtStr)
          : DateTime.now().toUtc().add(const Duration(hours: 1)),
      isGuest: isGuest,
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
        isGuest: current.isGuest,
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
      isGuest: current.isGuest,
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
      isGuest: current.isGuest,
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
      'isGuest': session.isGuest,
    });
    try {
      await _secureStorage.write(_sessionStorageKey, payload);
    } catch (e) {
      debugPrint('AuthServiceImpl: secure storage write failed: $e');
    }
  }
}
