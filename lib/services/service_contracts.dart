/// Core service boundary contracts for Smart Inventory Flutter client.
/// Aligned to Revision 12A.3 Decisions D01, D08, D22, D23, D24, D25, D26, D27.
///
/// NOTE: Concrete HTTP/SQLite/Drift implementations depend on Gate-1 resolution
/// of Tier-1 F2.1 structural OPEN questions and backend runtime selection.
library;

import '../core/domain/sync_queue_scheduler.dart';

/// Architecture A authentication realm isolating User (port 4000) and Admin (port 4001) sessions.
enum AuthRealm {
  user,
  admin;

  String get audience =>
      this == AuthRealm.admin ? 'smart-inventory-admin' : 'smart-inventory-user';
}

/// Authenticated user session bound to an active Workspace context and isolated realm (D01).
class AuthSession {
  final String userId;
  final String accessToken;
  final String? refreshToken;
  final String? activeWorkspaceId;
  final DateTime expiresAt;
  final bool isGuest;
  final AuthRealm realm;
  final String audience;

  const AuthSession({
    required this.userId,
    required this.accessToken,
    required this.expiresAt,
    this.refreshToken,
    this.activeWorkspaceId,
    this.isGuest = false,
    this.realm = AuthRealm.user,
    String? audience,
  }) : audience =
           audience ??
           (realm == AuthRealm.admin
               ? 'smart-inventory-admin'
               : 'smart-inventory-user');

  bool get isAdminRealm => realm == AuthRealm.admin && !isGuest;

  bool isExpired(DateTime now) => !now.isBefore(expiresAt);
}

/// Authentication & session lifecycle service contract.
abstract class IAuthService {
  Future<AuthSession?> getCurrentSession();

  Future<AuthSession> signIn({
    required String identifier,
    required String secret,
  });

  Future<AuthSession> refreshSession();

  Future<AuthSession> switchActiveWorkspace(String workspaceId);

  Future<void> signOut();
}

/// Network reachability observation contract for offline-first dispatch.
abstract class IConnectivityService {
  Future<bool> isOnline();

  Stream<bool> get connectivityChanges;
}

/// Idempotent remote mutation envelope aligned strictly to D24.
///
/// Uses [idempotencyKey], [payloadHash], and optional [expectedVersionOrEtag].
/// Intentionally omits `X-Fencing-Token`, which is excluded from v1 (D24).
class RestMutationRequest {
  final String workspaceId;
  final String path;
  final String method;
  final String idempotencyKey;
  final String payloadHash;
  final String? expectedVersionOrEtag;
  final Map<String, Object?> body;

  const RestMutationRequest({
    required this.workspaceId,
    required this.path,
    required this.method,
    required this.idempotencyKey,
    required this.payloadHash,
    required this.body,
    this.expectedVersionOrEtag,
  });

  /// Canonical v1 request headers enforcing D24 without `X-Fencing-Token`.
  Map<String, String> buildHeaders({required String bearerToken}) {
    final headers = <String, String>{
      'Authorization': 'Bearer $bearerToken',
      'X-Workspace-Id': workspaceId,
      'Idempotency-Key': idempotencyKey,
      'X-Payload-Hash': payloadHash,
    };
    if (expectedVersionOrEtag != null && expectedVersionOrEtag!.isNotEmpty) {
      headers['If-Match'] = expectedVersionOrEtag!;
    }
    return Map.unmodifiable(headers);
  }
}

/// Workspace-scoped REST API transport contract.
abstract class IRestApiService {
  Future<Map<String, Object?>> get({
    required String workspaceId,
    required String path,
    Map<String, String> queryParameters = const {},
  });

  /// Dispatches an idempotent mutation and returns the embedded server
  /// acknowledgement (D24, D26).
  Future<EmbeddedSyncAck> sendMutation(RestMutationRequest request);
}

/// Summary metrics for a single-worker synchronization cycle (D22, D23, D27).
class SyncBatchSummary {
  final int attemptedCount;
  final int acknowledgedCount;
  final int retriedCount;
  final int failedCount;
  final int conflictCount;
  final Set<String> pausedWorkspaces;
  final Set<String> stoppedWorkspaces;

  const SyncBatchSummary({
    this.attemptedCount = 0,
    this.acknowledgedCount = 0,
    this.retriedCount = 0,
    this.failedCount = 0,
    this.conflictCount = 0,
    this.pausedWorkspaces = const {},
    this.stoppedWorkspaces = const {},
  });
}

/// Offline-first synchronization orchestrator contract (D22, D23, D25, D26, D27).
abstract class ISyncService {
  bool get isSyncing;

  /// Recovers stale `PROCESSING` operations on startup without resetting
  /// `FAILED` records (D25).
  Future<int> recoverStaleOperationsOnStartup();

  /// Runs one serialized sync pass under [SingleWorkerSyncMutex] (D23).
  Future<SyncBatchSummary> runSyncCycle();
}