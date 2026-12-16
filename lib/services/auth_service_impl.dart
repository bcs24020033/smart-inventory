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
  static const String _adminSessionStorageKey =
      'smart_inventory_admin_session_v1';
  static const String _activeRealmStorageKey =
      'smart_inventory_active_auth_realm_v1';
  static const String guestDemoWorkspaceId = 'ws_guest_demo';
  static const String guestDemoUserId = 'usr_guest_demo';
  static const Set<String> _adminEligibleRoles = {'OWNER', 'ADMIN', 'MANAGER'};

  final ISecureStorageService _secureStorage;
  final HttpRestApiService? _httpApi;
  final HttpRestApiService? _adminHttpApi;
  final bool _allowLocalFallback;
  final String _defaultUserId;
  final DateTime Function() _now;
  AuthSession? _cachedSession;
  Future<AuthSession?>? _refreshInFlight;
  DateTime? _lastNetworkRefreshFailureAt;
  String? _lastDisplayName;
  String? _lastEmail;
  List<Map<String, dynamic>> _lastServerWorkspaces = const [];

  AuthServiceImpl({
    required this._secureStorage,
    this._httpApi,
    this._adminHttpApi,
    this._allowLocalFallback = false,
    this._defaultUserId = 'usr_owner_01',
    DateTime Function()? clock,
  }) : _now = clock ?? (() => DateTime.now().toUtc());

  String? get lastDisplayName => _lastDisplayName;
  String? get lastEmail => _lastEmail;
  List<Map<String, dynamic>> get lastServerWorkspaces =>
      List.unmodifiable(_lastServerWorkspaces);

  HttpRestApiService? _apiForRealm(AuthRealm realm) =>
      realm == AuthRealm.admin ? _adminHttpApi : _httpApi;

  /// Returns the current session ONLY if it belongs to [requiredRealm].
  /// Prevents User JWTs from being sent to Port 4001 and Admin JWTs from being sent to Port 4000.
  Future<AuthSession?> getSessionForRealm(AuthRealm requiredRealm) async {
    final session = await getCurrentSession();
    if (session == null || session.realm != requiredRealm) return null;
    if (requiredRealm == AuthRealm.admin && session.isGuest) return null;
    return session;
  }

  /// Hydrates current user & authoritative server workspace memberships via `/auth/me`
  /// on the realm-appropriate backend (Port 4000 for user, Port 4001 for admin).
  Future<bool> refreshAccountFromServer() async {
    final session = await getCurrentSession();
    if (session == null) return false;
    final api = _apiForRealm(session.realm);
    if (api == null) return false;
    final json = await api.get(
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
      final parsed = (json['workspaces'] as List)
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
      _lastServerWorkspaces = session.realm == AuthRealm.admin
          ? parsed
                .where(
                  (w) => _adminEligibleRoles.contains(
                    (w['role'] as String? ?? '').toUpperCase(),
                  ),
                )
                .toList()
          : parsed;
      return true;
    }
    return false;
  }

  Future<AuthSession?> _readPersistedSession() async {
    try {
      final activeRealmRaw = await _secureStorage.read(_activeRealmStorageKey);
      final preferredAdmin = activeRealmRaw == 'admin';
      final raw = await _secureStorage.read(
        preferredAdmin ? _adminSessionStorageKey : _sessionStorageKey,
      );
      if (raw == null || raw.isEmpty) {
        // Fallback to the legacy user session key if active realm pointer wasn't stored yet.
        if (preferredAdmin) return null;
        return null;
      }
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final realm = decoded['realm'] == 'admin'
          ? AuthRealm.admin
          : AuthRealm.user;
      final isGuest = decoded['isGuest'] == true;
      if (realm == AuthRealm.admin && isGuest) {
        await _clearLocalSessionOnly();
        return null;
      }
      return AuthSession(
        userId: decoded['userId'] as String,
        accessToken: decoded['accessToken'] as String,
        refreshToken: decoded['refreshToken'] as String?,
        activeWorkspaceId: decoded['activeWorkspaceId'] as String?,
        expiresAt: DateTime.parse(decoded['expiresAt'] as String),
        isGuest: isGuest,
        realm: realm,
        audience: decoded['audience'] as String?,
      );
    } catch (_) {
      // Do not log raw storage contents/credentials on parse failure.
      debugPrint('AuthServiceImpl: persisted session unreadable; ignoring.');
      return null;
    }
  }

  Future<void> _clearLocalSessionOnly() async {
    _cachedSession = null;
    _lastNetworkRefreshFailureAt = null;
    try {
      await _secureStorage.delete(_sessionStorageKey);
      await _secureStorage.delete(_adminSessionStorageKey);
      await _secureStorage.delete(_activeRealmStorageKey);
    } catch (_) {
      debugPrint('AuthServiceImpl: failed to clear persisted session.');
    }
  }

  @override
  Future<AuthSession?> getCurrentSession() async {
    final now = _now();
    final candidate = _cachedSession ?? await _readPersistedSession();
    if (candidate == null) return null;

    if (!candidate.isExpired(now)) {
      _cachedSession = candidate;
      return candidate;
    }

    // DEF-01: Access token is expired — attempt refresh before clearing session.
    final refreshTok = candidate.refreshToken?.trim();
    if (refreshTok == null || refreshTok.isEmpty) {
      await _clearLocalSessionOnly();
      return null;
    }

    // Prevent infinite refresh loops when offline or repeatedly invoked during bootstrap.
    if (_lastNetworkRefreshFailureAt != null &&
        now.difference(_lastNetworkRefreshFailureAt!) <
            const Duration(seconds: 5)) {
      _cachedSession = candidate;
      return candidate;
    }

    try {
      return await _performSingleFlightRefresh(
        candidate,
        preserveOnNetworkFailure: true,
      );
    } on ApiException {
      // Expired, revoked, or invalid refresh token — session already cleared safely.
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
      realm: AuthRealm.user,
    );
    await _persistSession(session);
    return session;
  }

  /// Authenticates an authorized administrator (`OWNER`, `ADMIN`, or `MANAGER`)
  /// exclusively against the Independent Admin Backend (port 4001, `smart-inventory-admin`).
  /// Normal users (`STAFF`) and `GUEST` accounts are strictly rejected.
  Future<AuthSession> signInAsAdmin({
    required String identifier,
    required String secret,
  }) async {
    final trimmedId = identifier.trim().toLowerCase();
    if (trimmedId.isEmpty || !trimmedId.contains('@')) {
      throw const ValidationApiException(
        message: 'Please enter a valid administrator email address.',
        code: 'INVALID_EMAIL',
      );
    }
    if (secret.trim().length < 6) {
      throw const ValidationApiException(
        message: 'Password must be at least 6 characters.',
        code: 'INVALID_PASSWORD',
      );
    }

    if (_adminHttpApi != null) {
      final json = await _adminHttpApi.postJson(
        path: '/auth/login',
        body: {'email': trimmedId, 'password': secret},
      );
      return await _hydrateAndPersistAuthResponse(
        json,
        isGuestDefault: false,
        realm: AuthRealm.admin,
      );
    }

    if (!_allowLocalFallback) {
      throw const AuthorizationApiException(
        statusCode: 401,
        code: 'ADMIN_BACKEND_REQUIRED',
        message:
            'Independent Admin Backend (port 4001) connection is required for Admin Login.',
      );
    }

    // Offline unit-test fallback: never grant admin access to staff or guest identifiers.
    if (trimmedId.contains('staff') || trimmedId.contains('guest')) {
      throw const AuthorizationApiException(
        statusCode: 403,
        code: 'ADMIN_ACCESS_REQUIRED',
        message:
            'Admin Backend login requires an active OWNER, ADMIN, or MANAGER workspace membership.',
      );
    }

    final now = DateTime.now().toUtc();
    final session = AuthSession(
      userId: _defaultUserId,
      accessToken: 'si_admin_offline_${now.millisecondsSinceEpoch}',
      refreshToken: 'si_admin_ref_${now.millisecondsSinceEpoch}',
      activeWorkspaceId: null,
      expiresAt: now.add(const Duration(hours: 12)),
      isGuest: false,
      realm: AuthRealm.admin,
      audience: AuthRealm.admin.audience,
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
    if (password.length > 128) {
      throw const ValidationApiException(
        message: 'Password must be at most 128 characters.',
        code: 'PASSWORD_TOO_LONG',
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
    if (newPassword.length > 128) {
      throw const ValidationApiException(
        message: 'New password must be at most 128 characters.',
        code: 'PASSWORD_TOO_LONG',
      );
    }

    final api = _apiForRealm(current.realm);
    if (api != null) {
      final json = await api.postJson(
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
        realm: current.realm,
        audience: current.audience,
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
    AuthRealm realm = AuthRealm.user,
  }) async {
    final userMap = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : const <String, dynamic>{};
    final isGuest = userMap['isGuest'] == true || isGuestDefault;
    if (realm == AuthRealm.admin && isGuest) {
      throw const AuthorizationApiException(
        statusCode: 403,
        code: 'ADMIN_GUEST_FORBIDDEN',
        message: 'Guest accounts cannot sign in to the Admin Portal.',
      );
    }

    final rawWorkspaces = json['workspaces'] is List
        ? (json['workspaces'] as List)
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m))
              .toList()
        : const <Map<String, dynamic>>[];

    final filteredWorkspaces = realm == AuthRealm.admin
        ? rawWorkspaces
              .where(
                (w) => _adminEligibleRoles.contains(
                  (w['role'] as String? ?? '').toUpperCase(),
                ),
              )
              .toList()
        : rawWorkspaces;

    if (realm == AuthRealm.admin && filteredWorkspaces.isEmpty) {
      throw const AuthorizationApiException(
        statusCode: 403,
        code: 'ADMIN_ACCESS_REQUIRED',
        message:
            'Admin Login requires an active OWNER, ADMIN, or MANAGER role verified by the Admin Backend.',
      );
    }

    _lastDisplayName = userMap['displayName'] as String?;
    _lastEmail = userMap['email'] as String?;
    _lastServerWorkspaces = filteredWorkspaces;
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
      realm: realm,
      audience: realm.audience,
    );
    await _persistSession(session);
    return session;
  }

  Future<AuthSession?> _performSingleFlightRefresh(
    AuthSession baseSession, {
    required bool preserveOnNetworkFailure,
  }) async {
    final existingInFlight = _refreshInFlight;
    if (existingInFlight != null) {
      return existingInFlight;
    }

    final future = _executeRefresh(
      baseSession,
      preserveOnNetworkFailure: preserveOnNetworkFailure,
    );
    _refreshInFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    }
  }

  Future<AuthSession?> _executeRefresh(
    AuthSession current, {
    required bool preserveOnNetworkFailure,
  }) async {
    final refreshTok = current.refreshToken?.trim();
    final api = _apiForRealm(current.realm);
    if (api != null) {
      if (refreshTok == null || refreshTok.isEmpty) {
        await _clearLocalSessionOnly();
        throw const AuthorizationApiException(
          message: 'Refresh token is unavailable. Please sign in again.',
          statusCode: 401,
          code: 'MISSING_REFRESH_TOKEN',
        );
      }
      try {
        final json = await api.postJson(
          path: '/auth/refresh',
          body: {'refreshToken': refreshTok},
          requireAuth: false,
        );
        final nextAccess = json['accessToken'] as String?;
        if (nextAccess == null || nextAccess.trim().isEmpty) {
          await _clearLocalSessionOnly();
          throw const AuthorizationApiException(
            message: 'Malformed refresh response.',
            statusCode: 401,
            code: 'INVALID_REFRESH_RESPONSE',
          );
        }
        final expiresAtStr = json['expiresAt'] as String?;
        final refreshed = AuthSession(
          userId: current.userId,
          accessToken: nextAccess,
          refreshToken: (json['refreshToken'] as String?) ?? current.refreshToken,
          activeWorkspaceId: current.activeWorkspaceId,
          expiresAt: expiresAtStr != null
              ? DateTime.parse(expiresAtStr)
              : _now().add(const Duration(hours: 1)),
          isGuest: current.isGuest,
          realm: current.realm,
          audience: current.audience,
        );
        _lastNetworkRefreshFailureAt = null;
        await _persistSession(refreshed);
        return refreshed;
      } on AuthorizationApiException {
        // Expired, revoked, or invalid refresh token -> safe logout
        await _clearLocalSessionOnly();
        rethrow;
      } on ValidationApiException {
        await _clearLocalSessionOnly();
        rethrow;
      } on NetworkApiException {
        // Network unavailable -> preserve valid refresh token on disk for later recovery
        _lastNetworkRefreshFailureAt = _now();
        if (preserveOnNetworkFailure) {
          _cachedSession = current;
          return current;
        }
        rethrow;
      }
    }

    if (!_allowLocalFallback) {
      await _clearLocalSessionOnly();
      throw const AuthorizationApiException(
        message: 'Live backend connection is required to refresh session.',
        statusCode: 401,
        code: 'LIVE_AUTH_REQUIRED',
      );
    }

    final now = _now();
    final refreshed = AuthSession(
      userId: current.userId,
      accessToken: 'si_refreshed_${now.millisecondsSinceEpoch}',
      refreshToken: current.refreshToken,
      activeWorkspaceId: current.activeWorkspaceId,
      expiresAt: now.add(const Duration(hours: 12)),
      isGuest: current.isGuest,
      realm: current.realm,
      audience: current.audience,
    );
    _lastNetworkRefreshFailureAt = null;
    await _persistSession(refreshed);
    return refreshed;
  }

  @override
  Future<AuthSession> refreshSession() async {
    final current = _cachedSession ?? await _readPersistedSession();
    if (current == null) {
      throw const AuthorizationApiException(
        message: 'No active session to refresh.',
        statusCode: 401,
        code: 'UNAUTHENTICATED',
      );
    }
    final refreshed = await _performSingleFlightRefresh(
      current,
      preserveOnNetworkFailure: false,
    );
    if (refreshed == null) {
      throw const AuthorizationApiException(
        message: 'Session could not be refreshed.',
        statusCode: 401,
        code: 'REFRESH_FAILED',
      );
    }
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
      realm: current.realm,
      audience: current.audience,
    );
    await _persistSession(updated);
    return updated;
  }

  @override
  Future<void> signOut() async {
    final existing = _cachedSession ?? await _readPersistedSession();
    final refreshTok = existing?.refreshToken?.trim();
    final accessTok = existing?.accessToken.trim();
    final hasRefresh = refreshTok != null && refreshTok.isNotEmpty;
    final hasAccess = accessTok != null && accessTok.isNotEmpty;
    final api = existing != null ? _apiForRealm(existing.realm) : _httpApi;
    try {
      if (api != null && (hasRefresh || hasAccess)) {
        await api.postJson(
          path: '/auth/logout',
          body: hasRefresh ? {'refreshToken': refreshTok} : const <String, Object?>{},
          requireAuth: hasAccess,
        );
      }
    } catch (_) {
      debugPrint('AuthServiceImpl: remote logout skipped (offline/unreachable).');
    } finally {
      await _clearLocalSessionOnly();
    }
  }

  Future<void> _persistSession(AuthSession session) async {
    _cachedSession = session;
    final isAdmin = session.realm == AuthRealm.admin;
    final targetKey = isAdmin ? _adminSessionStorageKey : _sessionStorageKey;
    final oppositeKey = isAdmin ? _sessionStorageKey : _adminSessionStorageKey;
    final payload = jsonEncode(<String, Object?>{
      'userId': session.userId,
      'accessToken': session.accessToken,
      'refreshToken': session.refreshToken,
      'activeWorkspaceId': session.activeWorkspaceId,
      'expiresAt': session.expiresAt.toIso8601String(),
      'isGuest': session.isGuest,
      'realm': isAdmin ? 'admin' : 'user',
      'audience': session.audience,
    });
    try {
      await _secureStorage.delete(oppositeKey);
      await _secureStorage.write(targetKey, payload);
      await _secureStorage.write(
        _activeRealmStorageKey,
        isAdmin ? 'admin' : 'user',
      );
    } catch (_) {
      debugPrint('AuthServiceImpl: secure storage write failed.');
    }
  }
}
