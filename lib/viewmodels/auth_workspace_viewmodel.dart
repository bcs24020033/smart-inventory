/// Authentication, Multi-Workspace Switching, Membership & RBAC ViewModel.
/// Coordinates [IAuthService], [IInventoryRepository] (async), and optional
/// [OfflineSyncEngine] pull hydration while enforcing D01-D08, RBAC-01..03,
/// and gating QA role simulation behind `kDebugMode && kEnableQaTools` (AUD-CRIT-03).
library;

import 'package:flutter/foundation.dart';

import '../core/domain/lifecycle_models.dart';
import '../core/domain/rbac_policy.dart';
import '../data/repositories/inventory_repository_contract.dart';
import '../models/domain_entities.dart';
import '../services/auth_service_impl.dart';
import '../services/http_rest_api_service.dart';
import '../services/offline_sync_engine.dart';
import '../services/service_contracts.dart';
import 'error_formatter.dart';

class AuthWorkspaceViewModel extends ChangeNotifier {
  final IAuthService _authService;
  final IInventoryRepository _repository;
  final OfflineSyncEngine? _syncEngine;
  final bool _allowQaRoleSimulation;

  AuthSession? _session;
  UserIdentity _currentUser = const UserIdentity(
    id: 'usr_owner_01',
    displayName: 'Alex Chen',
    email: 'owner@smartinventory.app',
  );
  WorkspaceSummary? _activeWorkspace;
  WorkspaceMembershipItem? _activeMembership;
  List<WorkspaceSummary> _availableWorkspaces = const [];
  List<WorkspaceMembershipItem> _memberships = const [];
  List<CustomRoleItem> _customRoles = const [];
  List<AuditLogEntry> _auditLogs = const [];
  List<NotificationRecord> _notifications = const [];

  WorkspaceRole? _simulatedRoleOverride;
  bool _isBootstrapping = true;
  bool _isLoading = false;
  String? _errorMessage;

  AuthWorkspaceViewModel({
    required this._authService,
    required this._repository,
    this._syncEngine,
    bool? allowQaRoleSimulation,
  }) : _allowQaRoleSimulation =
           allowQaRoleSimulation ?? (kDebugMode && kEnableQaTools);

  bool get isBootstrapping => _isBootstrapping;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _session != null;
  AuthSession? get session => _session;
  UserIdentity get currentUser => _currentUser;
  WorkspaceSummary? get activeWorkspace => _activeWorkspace;
  String? get activeWorkspaceId => _activeWorkspace?.id;
  String? get errorMessage => _errorMessage;
  bool get canSimulateRole => _allowQaRoleSimulation;

  List<WorkspaceSummary> get availableWorkspaces =>
      _session == null ? const [] : _availableWorkspaces;

  WorkspaceMembershipItem? get activeMembership => _activeMembership;

  WorkspaceRole get effectiveRole =>
      (_allowQaRoleSimulation ? _simulatedRoleOverride : null) ??
      _activeMembership?.role ??
      WorkspaceRole.staff;

  bool get isRoleSimulated =>
      _allowQaRoleSimulation && _simulatedRoleOverride != null;

  bool get isGuest => _session?.isGuest ?? false;

  /// True ONLY when authenticated via the Independent Admin Backend (port 4001)
  /// with an isolated `smart-inventory-admin` JWT audience and non-guest role.
  bool get isAdminSession => _session?.isAdminRealm ?? false;

  AuthRealm get authRealm => _session?.realm ?? AuthRealm.user;

  String get authAudience => _session?.audience ?? AuthRealm.user.audience;

  bool get isWorkspaceReadOnly =>
      isGuest || (_activeWorkspace?.operationalState.isReadOnly ?? false);

  RbacDecision checkPermission(ConfirmedPermission permission) {
    final ws = _activeWorkspace;
    if (ws == null) {
      return const RbacDecision.deny('No active workspace selected.');
    }
    if (isGuest) {
      if (permission == ConfirmedPermission.operationalRead) {
        return const RbacDecision.allow();
      }
      return const RbacDecision.deny(
        'Guest Demo Mode is read-only. Create an account or sign in to modify inventory.',
      );
    }
    return RbacPolicy.evaluate(
      role: effectiveRole,
      isMembershipActive: _activeMembership?.isActive ?? false,
      workspaceState: ws.operationalState,
      permission: permission,
    );
  }

  List<WorkspaceMembershipItem> get memberships =>
      _activeWorkspace == null ? const [] : _memberships;

  List<CustomRoleItem> get customRoles =>
      _activeWorkspace == null ? const [] : _customRoles;

  List<AuditLogEntry> get auditLogs {
    if (_activeWorkspace == null) return const [];
    if (!checkPermission(ConfirmedPermission.auditLogRead).allowed) {
      return const [];
    }
    return _auditLogs;
  }

  List<NotificationRecord> get notifications =>
      _activeWorkspace == null ? const [] : _notifications;

  int get unreadNotificationCount =>
      notifications.where((n) => !n.isReadByUser(_currentUser.id)).length;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> _hydrateState() async {
    _currentUser = await _repository.getCurrentUser();
    if (_session != null) {
      _availableWorkspaces = await _repository.getWorkspacesForUser(
        _session!.userId,
      );
      if (_activeWorkspace != null) {
        final wsId = _activeWorkspace!.id;
        _activeWorkspace = await _repository.getWorkspaceById(wsId);
        _activeMembership = await _repository.getActiveMembership(
          wsId,
          _session!.userId,
        );
        _memberships = await _repository.getMemberships(wsId);
        _customRoles = await _repository.getCustomRoles(wsId);
        _auditLogs = await _repository.getAuditLogs(wsId);
        _notifications = await _repository.getNotifications(wsId);
      } else {
        _activeMembership = null;
        _memberships = const [];
        _customRoles = const [];
        _auditLogs = const [];
        _notifications = const [];
      }
    } else {
      _availableWorkspaces = const [];
      _activeMembership = null;
      _memberships = const [];
      _customRoles = const [];
      _auditLogs = const [];
      _notifications = const [];
    }
  }

  Future<void> bootstrapSession() async {
    _isBootstrapping = true;
    notifyListeners();
    try {
      _session = await _authService.getCurrentSession();
      if (_session != null && _authService is AuthServiceImpl) {
        try {
          final refreshed = await _authService.refreshAccountFromServer();
          if (refreshed) {
            final serverEmail = _authService.lastEmail;
            final serverName = _authService.lastDisplayName;
            await _repository.hydrateServerWorkspaces(
              user: UserIdentity(
                id: _session!.userId,
                displayName: serverName ?? _currentUser.displayName,
                email: serverEmail ?? _currentUser.email,
              ),
              serverWorkspaces: _authService.lastServerWorkspaces,
            );
          }
        } catch (e) {
          debugPrint(
            'AuthWorkspaceViewModel: offline bootstrap uses cached local workspaces ($e)',
          );
        }
      }
      if (_session?.activeWorkspaceId != null) {
        _activeWorkspace = await _repository.getWorkspaceById(
          _session!.activeWorkspaceId!,
        );
      }
      await _hydrateState();
    } finally {
      _isBootstrapping = false;
      notifyListeners();
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _session = await _authService.signIn(
        identifier: email,
        secret: password,
      );
      if (_authService is AuthServiceImpl) {
        final name = _authService.lastDisplayName;
        final serverEmail = _authService.lastEmail;
        final serverWorkspaces = _authService.lastServerWorkspaces;
        if (name != null && serverEmail != null) {
          final identity = UserIdentity(
            id: _session!.userId,
            displayName: name,
            email: serverEmail,
          );
          if (serverWorkspaces.isNotEmpty) {
            // FAUD-CRIT-03: Hydrate real server workspaces & memberships into local repository
            await _repository.hydrateServerWorkspaces(
              user: identity,
              serverWorkspaces: serverWorkspaces,
            );
          } else {
            await _repository.setCurrentUser(identity);
          }
        }
      }
      _activeWorkspace = null;
      _simulatedRoleOverride = null;
      await _hydrateState();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = formatUserError(e);
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Authenticates an administrator (`OWNER`, `ADMIN`, or `MANAGER`) exclusively
  /// against the Independent Admin Backend (port 4001, `smart-inventory-admin`).
  Future<bool> signInAsAdmin({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final authImpl = _authService;
      if (authImpl is! AuthServiceImpl) {
        throw StateError('Admin Login requires AuthServiceImpl.');
      }
      _session = await authImpl.signInAsAdmin(
        identifier: email,
        secret: password,
      );
      await _syncUserWorkspacesFromAuthImpl(authImpl);
      _activeWorkspace = null;
      _simulatedRoleOverride = null;
      await _hydrateState();
      // Filter available workspaces in Admin mode to admin-eligible roles only.
      if (_availableWorkspaces.length == 1) {
        await selectWorkspace(_availableWorkspaces.first.id);
      } else {
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = formatUserError(e);
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final authImpl = _authService;
      if (authImpl is! AuthServiceImpl) {
        throw StateError('Registration requires AuthServiceImpl.');
      }
      _session = await authImpl.register(
        fullName: fullName,
        email: email,
        password: password,
        confirmPassword: confirmPassword,
      );
      await _syncUserWorkspacesFromAuthImpl(authImpl);
      _activeWorkspace = null;
      _simulatedRoleOverride = null;
      await _hydrateState();
      // Auto-enter newly provisioned personal workspace for frictionless onboarding
      if (_availableWorkspaces.isNotEmpty) {
        await selectWorkspace(_availableWorkspaces.first.id);
      } else {
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = formatUserError(e);
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> continueAsGuest() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final authImpl = _authService;
      if (authImpl is! AuthServiceImpl) {
        throw StateError('Guest Demo Mode requires AuthServiceImpl.');
      }
      _session = await authImpl.continueAsGuest();
      await _syncUserWorkspacesFromAuthImpl(authImpl);
      _activeWorkspace = null;
      _simulatedRoleOverride = null;
      await _hydrateState();
      final demoWsId = _availableWorkspaces.isNotEmpty
          ? _availableWorkspaces.first.id
          : AuthServiceImpl.guestDemoWorkspaceId;
      await selectWorkspace(demoWsId);
      return true;
    } catch (e) {
      _errorMessage = formatUserError(e);
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final authImpl = _authService;
    if (authImpl is! AuthServiceImpl) {
      return 'Password updates are unavailable in this test stub.';
    }
    try {
      _session = await authImpl.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      notifyListeners();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<void> _syncUserWorkspacesFromAuthImpl(AuthServiceImpl authImpl) async {
    final name = authImpl.lastDisplayName;
    final serverEmail = authImpl.lastEmail;
    final serverWorkspaces = authImpl.lastServerWorkspaces;
    if (name != null && serverEmail != null && _session != null) {
      final identity = UserIdentity(
        id: _session!.userId,
        displayName: name,
        email: serverEmail,
      );
      if (serverWorkspaces.isNotEmpty) {
        await _repository.hydrateServerWorkspaces(
          user: identity,
          serverWorkspaces: serverWorkspaces,
        );
      } else {
        await _repository.setCurrentUser(identity);
      }
    }
  }

  Future<void> selectWorkspace(String workspaceId) async {
    _session = await _authService.switchActiveWorkspace(workspaceId);
    // In Admin realm (port 4001), AdminPortalViewModel fetches live data from
    // Independent Admin Backend; User Backend /sync/pull is excluded on port 4001.
    if (_syncEngine != null && !isAdminSession) {
      try {
        await _syncEngine.pullWorkspaceFromServer(workspaceId);
      } catch (e) {
        debugPrint('AuthWorkspaceViewModel: pull sync skipped ($e)');
      }
    }
    final ws = await _repository.getWorkspaceById(workspaceId);
    if (ws == null) return;
    _activeWorkspace = ws;
    _simulatedRoleOverride = null;
    _errorMessage = null;
    await _hydrateState();
    notifyListeners();
  }

  void clearActiveWorkspace() {
    _activeWorkspace = null;
    _activeMembership = null;
    _simulatedRoleOverride = null;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _session = null;
    _activeWorkspace = null;
    _activeMembership = null;
    _availableWorkspaces = const [];
    _memberships = const [];
    _customRoles = const [];
    _auditLogs = const [];
    _notifications = const [];
    _simulatedRoleOverride = null;
    _errorMessage = null;
    notifyListeners();
  }

  void setSimulatedRole(WorkspaceRole? role) {
    if (!_allowQaRoleSimulation) return;
    _simulatedRoleOverride = role;
    notifyListeners();
  }

  Future<String?> inviteMember({
    required String displayName,
    required String email,
    required WorkspaceRole role,
  }) async {
    final ws = _activeWorkspace;
    if (ws == null) return 'No active workspace.';
    try {
      await _repository.inviteMember(
        workspaceId: ws.id,
        displayName: displayName,
        email: email,
        role: role,
        actorDisplayName: _currentUser.displayName,
        actorRole: effectiveRole,
      );
      await _hydrateState();
      notifyListeners();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> updateMemberRole({
    required String membershipId,
    required WorkspaceRole newRole,
  }) async {
    final ws = _activeWorkspace;
    if (ws == null) return 'No active workspace.';
    try {
      await _repository.updateMemberRole(
        workspaceId: ws.id,
        membershipId: membershipId,
        newRole: newRole,
        actorDisplayName: _currentUser.displayName,
        actorRole: effectiveRole,
      );
      await _hydrateState();
      notifyListeners();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> revokeMember(String membershipId) async {
    final ws = _activeWorkspace;
    if (ws == null) return 'No active workspace.';
    try {
      await _repository.revokeMember(
        workspaceId: ws.id,
        membershipId: membershipId,
        actorDisplayName: _currentUser.displayName,
        actorRole: effectiveRole,
      );
      await _hydrateState();
      notifyListeners();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> setWorkspaceOperationalState(
    WorkspaceOperationalState newState,
  ) async {
    final ws = _activeWorkspace;
    if (ws == null) return 'No active workspace.';
    try {
      _activeWorkspace = await _repository.updateWorkspaceOperationalState(
        workspaceId: ws.id,
        newState: newState,
        actorDisplayName: _currentUser.displayName,
        actorRole: effectiveRole,
      );
      await _hydrateState();
      notifyListeners();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> createCustomRole({
    required String name,
    required String description,
    required List<String> permissions,
  }) async {
    final ws = _activeWorkspace;
    if (ws == null) return 'No active workspace.';
    try {
      await _repository.createCustomRole(
        workspaceId: ws.id,
        name: name,
        description: description,
        permissions: permissions,
        actorDisplayName: _currentUser.displayName,
        actorRole: effectiveRole,
      );
      await _hydrateState();
      notifyListeners();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<void> markNotificationRead(String notificationId) async {
    if (isGuest) return;
    await _repository.markNotificationRead(
      notificationId,
      userId: _currentUser.id,
    );
    await _hydrateState();
    notifyListeners();
  }

  Future<void> refresh() async {
    await _hydrateState();
    notifyListeners();
  }
}
