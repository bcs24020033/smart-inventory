/// Standardized REST API exception hierarchy aligned to Revision 12A.3 D24 & D27.
library;

import '../core/domain/lifecycle_models.dart';

/// Base exception for all remote REST API failures.
class ApiException implements Exception {
  final int? statusCode;
  final String code;
  final String message;
  final String? requestId;
  final bool isNetworkError;

  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.requestId,
    this.isNetworkError = false,
  });

  /// Deterministic sync failure disposition derived strictly from D24 & D27.
  SyncFailureDisposition get syncDisposition => SyncHttpClassifier.classify(
    statusCode: statusCode,
    isNetworkError: isNetworkError,
  );

  bool get isRetryable =>
      syncDisposition == SyncFailureDisposition.retryWithBackoff;

  @override
  String toString() =>
      'ApiException(statusCode: $statusCode, code: $code, message: $message)';
}

/// Network / timeout / transport failure (retry with backoff, D27).
class NetworkApiException extends ApiException {
  const NetworkApiException({
    super.message = 'Network request failed.',
    super.code = 'NETWORK_ERROR',
  }) : super(statusCode: null, isNetworkError: true);
}

/// HTTP 400 or 422 validation / domain rejection (terminal failure, D27).
class ValidationApiException extends ApiException {
  final Map<String, List<String>> fieldErrors;

  const ValidationApiException({
    required super.message,
    super.statusCode = 422,
    super.code = 'VALIDATION_ERROR',
    super.requestId,
    this.fieldErrors = const {},
  });
}

/// HTTP 401/403 authentication or RBAC authorization failure (D27, RBAC-03).
class AuthorizationApiException extends ApiException {
  const AuthorizationApiException({
    required super.message,
    super.statusCode = 403,
    super.code = 'FORBIDDEN',
    super.requestId,
  });
}

/// HTTP 409 optimistic concurrency or idempotency payload hash mismatch (D24, D27).
class ConflictApiException extends ApiException {
  final String? serverVersionOrEtag;

  const ConflictApiException({
    required super.message,
    super.code = 'CONFLICT',
    super.requestId,
    this.serverVersionOrEtag,
  }) : super(statusCode: 409);
}

/// HTTP 423 workspace locked/archived — must pause workspace sync (D08, D27).
class WorkspaceLockedApiException extends ApiException {
  final String workspaceId;

  const WorkspaceLockedApiException({
    required this.workspaceId,
    super.message = 'Workspace is archived/locked for writes.',
    super.code = 'WORKSPACE_LOCKED',
    super.requestId,
  }) : super(statusCode: 423);
}

/// HTTP 410 workspace deleted/purged — must stop workspace sync (D08, D27).
class WorkspacePurgedApiException extends ApiException {
  final String workspaceId;

  const WorkspacePurgedApiException({
    required this.workspaceId,
    super.message = 'Workspace has been deleted or purged.',
    super.code = 'WORKSPACE_GONE',
    super.requestId,
  }) : super(statusCode: 410);
}

/// HTTP 429 or 5xx transient server error (retry with backoff, D27).
class TransientServerApiException extends ApiException {
  final Duration? retryAfter;

  const TransientServerApiException({
    required int statusCode,
    required super.message,
    super.code = 'TRANSIENT_SERVER_ERROR',
    super.requestId,
    this.retryAfter,
  }) : super(statusCode: statusCode);
}