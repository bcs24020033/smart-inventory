/// Concrete Workspace-Scoped REST API Transport Layer (D24, D26, D27).
/// Remediates AUD-CRIT-04: fixes URI path joining (no `/v1/v1/` or dropped
/// `/api/v1` prefix), fails fast on missing bearer token, parses backend
/// `error`/`message` JSON fields, and provides unauthenticated JSON POST for auth.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../core/domain/sync_queue_scheduler.dart';
import 'api_exceptions.dart';
import 'service_contracts.dart';

typedef BearerTokenProvider = Future<String?> Function();

/// Compile-time configurable User Backend URL (defaults to Android emulator host port 4000).
const String kDefaultApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:4000/api/v1',
);

/// Compile-time configurable Independent Admin Backend URL (defaults to Android emulator host port 4001).
const String kDefaultAdminApiBaseUrl = String.fromEnvironment(
  'ADMIN_API_BASE_URL',
  defaultValue: 'http://10.0.2.2:4001/api/v1',
);

/// Explicit debug-only flag for QA simulation tools (AUD-CRIT-03: default false).
const bool kEnableQaTools = bool.fromEnvironment(
  'ENABLE_QA_TOOLS',
  defaultValue: false,
);

class HttpRestApiService implements IRestApiService {
  Uri baseUri;
  final BearerTokenProvider bearerTokenProvider;
  final Duration timeout;
  final HttpClient _client;

  HttpRestApiService({
    required this.baseUri,
    required this.bearerTokenProvider,
    this.timeout = const Duration(seconds: 12),
    HttpClient? httpClient,
  }) : _client = httpClient ?? HttpClient();

  /// Safely joins [baseUri] and [path] without dropping base path segments
  /// or duplicating version prefixes (AUD-CRIT-04).
  Uri resolveEndpointUri(String path, [Map<String, String>? query]) {
    final baseStr = baseUri.toString().replaceAll(RegExp(r'/+$'), '');
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final joined = Uri.parse('$baseStr$cleanPath');
    if (query == null || query.isEmpty) return joined;
    return joined.replace(queryParameters: query);
  }

  /// Sends a JSON POST (used for `/auth/login`, `/auth/refresh`, `/uploads/images`).
  Future<Map<String, Object?>> postJson({
    required String path,
    required Map<String, Object?> body,
    String? workspaceId,
    bool requireAuth = false,
  }) => _sendJson(
    method: 'POST',
    path: path,
    body: body,
    workspaceId: workspaceId,
    requireAuth: requireAuth,
  );

  /// Sends a JSON PATCH (used by Admin Portal for member role updates & workspace status).
  Future<Map<String, Object?>> patchJson({
    required String path,
    required Map<String, Object?> body,
    String? workspaceId,
    bool requireAuth = true,
  }) => _sendJson(
    method: 'PATCH',
    path: path,
    body: body,
    workspaceId: workspaceId,
    requireAuth: requireAuth,
  );

  Future<Map<String, Object?>> _sendJson({
    required String method,
    required String path,
    required Map<String, Object?> body,
    String? workspaceId,
    bool requireAuth = false,
  }) async {
    final token = requireAuth ? await bearerTokenProvider() : null;
    if (requireAuth && (token == null || token.isEmpty)) {
      throw const AuthorizationApiException(
        statusCode: 401,
        code: 'MISSING_TOKEN',
        message: 'Bearer access token is required for authenticated requests.',
      );
    }
    final uri = resolveEndpointUri(path);
    try {
      final req = await _client.openUrl(method, uri).timeout(timeout);
      if (token != null && token.isNotEmpty) {
        req.headers.set('Authorization', 'Bearer $token');
      }
      if (workspaceId != null && workspaceId.isNotEmpty) {
        req.headers.set('X-Workspace-Id', workspaceId);
      }
      req.headers.contentType = ContentType.json;
      req.headers.set('Accept', 'application/json');
      req.write(jsonEncode(body));
      final res = await req.close().timeout(timeout);
      final raw = await res.transform(utf8.decoder).join();
      _throwIfError(
        statusCode: res.statusCode,
        rawBody: raw,
        workspaceId: workspaceId ?? '',
        retryAfterHeader: res.headers.value('retry-after'),
      );
      if (raw.trim().isEmpty) return const {};
      final decoded = jsonDecode(raw);
      return decoded is Map<String, Object?>
          ? decoded
          : <String, Object?>{'data': decoded};
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const NetworkApiException(message: 'API request timed out.');
    } on SocketException catch (e) {
      throw NetworkApiException(message: 'Network error: ${e.message}');
    } on HttpException catch (e) {
      throw NetworkApiException(message: 'HTTP transport error: ${e.message}');
    }
  }

  @override
  Future<Map<String, Object?>> get({
    required String workspaceId,
    required String path,
    Map<String, String> queryParameters = const {},
  }) async {
    final token = await bearerTokenProvider();
    if (token == null || token.isEmpty) {
      throw const AuthorizationApiException(
        statusCode: 401,
        code: 'MISSING_TOKEN',
        message: 'Authentication required before calling workspace API.',
      );
    }
    final uri = resolveEndpointUri(path, queryParameters);
    try {
      final request = await _client.getUrl(uri).timeout(timeout);
      request.headers.set('Authorization', 'Bearer $token');
      request.headers.set('X-Workspace-Id', workspaceId);
      request.headers.set('Accept', 'application/json');
      final response = await request.close().timeout(timeout);
      final rawBody = await response.transform(utf8.decoder).join();
      _throwIfError(
        statusCode: response.statusCode,
        rawBody: rawBody,
        workspaceId: workspaceId,
        retryAfterHeader: response.headers.value('retry-after'),
      );
      if (rawBody.trim().isEmpty) return const {};
      final decoded = jsonDecode(rawBody);
      return decoded is Map<String, Object?>
          ? decoded
          : <String, Object?>{'data': decoded};
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const NetworkApiException(message: 'API request timed out.');
    } on SocketException catch (e) {
      throw NetworkApiException(message: 'Network error: ${e.message}');
    } on HttpException catch (e) {
      throw NetworkApiException(message: 'HTTP transport error: ${e.message}');
    }
  }

  /// Downloads a workspace-scoped CSV export (`balances`, `transactions`, or `audit`)
  /// from `/api/v1/reports/export` (DEF-04).
  Future<({String csv, String filename})> downloadCsv({
    required String workspaceId,
    required String type,
  }) async {
    final token = await bearerTokenProvider();
    if (token == null || token.isEmpty) {
      throw const AuthorizationApiException(
        statusCode: 401,
        code: 'MISSING_TOKEN',
        message: 'Authentication required before exporting reports.',
      );
    }
    final uri = resolveEndpointUri('/reports/export', {'type': type});
    try {
      final request = await _client.getUrl(uri).timeout(timeout);
      request.headers.set('Authorization', 'Bearer $token');
      request.headers.set('X-Workspace-Id', workspaceId);
      request.headers.set('Accept', 'text/csv');
      final response = await request.close().timeout(timeout);
      final rawBody = await response.transform(utf8.decoder).join();
      _throwIfError(
        statusCode: response.statusCode,
        rawBody: rawBody,
        workspaceId: workspaceId,
        retryAfterHeader: response.headers.value('retry-after'),
      );
      final cd = response.headers.value('content-disposition') ?? '';
      final match = RegExp(r'filename="([^"]+)"').firstMatch(cd);
      final filename = match?.group(1) ?? 'smart_inventory_${workspaceId}_$type.csv';
      return (csv: rawBody, filename: filename);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const NetworkApiException(message: 'CSV export request timed out.');
    } on SocketException catch (e) {
      throw NetworkApiException(message: 'Network error: ${e.message}');
    } on HttpException catch (e) {
      throw NetworkApiException(message: 'HTTP transport error: ${e.message}');
    }
  }

  @override
  Future<EmbeddedSyncAck> sendMutation(RestMutationRequest request) async {
    final token = await bearerTokenProvider();
    if (token == null || token.isEmpty) {
      throw const AuthorizationApiException(
        statusCode: 401,
        code: 'MISSING_TOKEN',
        message: 'Missing Bearer token; cannot dispatch authenticated mutation.',
      );
    }
    final uri = resolveEndpointUri(request.path);
    try {
      final httpReq = await _client
          .openUrl(request.method.toUpperCase(), uri)
          .timeout(timeout);
      final d24Headers = request.buildHeaders(bearerToken: token);
      d24Headers.forEach((key, value) {
        httpReq.headers.set(key, value);
      });
      httpReq.headers.contentType = ContentType.json;
      httpReq.headers.set('Accept', 'application/json');
      httpReq.write(jsonEncode(request.body));

      final response = await httpReq.close().timeout(timeout);
      final rawBody = await response.transform(utf8.decoder).join();
      _throwIfError(
        statusCode: response.statusCode,
        rawBody: rawBody,
        workspaceId: request.workspaceId,
        retryAfterHeader: response.headers.value('retry-after'),
      );

      Map<String, dynamic> jsonMap = const {};
      if (rawBody.trim().isNotEmpty) {
        final decoded = jsonDecode(rawBody);
        if (decoded is Map<String, dynamic>) {
          jsonMap = decoded;
        }
      }

      final ackMap = jsonMap['syncAck'] is Map<String, dynamic>
          ? jsonMap['syncAck'] as Map<String, dynamic>
          : jsonMap;
      final ackTimestamp = ackMap['serverTimestamp'] is String
          ? DateTime.tryParse(ackMap['serverTimestamp'] as String) ?? DateTime.now().toUtc()
          : ackMap['acknowledgedAt'] is String
          ? DateTime.tryParse(ackMap['acknowledgedAt'] as String) ?? DateTime.now().toUtc()
          : DateTime.now().toUtc();

      return EmbeddedSyncAck(
        operationId:
            (ackMap['operationId'] as String?) ??
            (request.body['operationId'] as String?) ??
            request.idempotencyKey,
        idempotencyKey:
            (ackMap['idempotencyKey'] as String?) ?? request.idempotencyKey,
        acknowledgedAt: ackTimestamp,
        serverVersionOrEtag:
            (ackMap['serverVersionOrEtag'] as String?) ??
            ackMap['entityVersion']?.toString() ??
            response.headers.value('etag'),
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const NetworkApiException(message: 'Mutation request timed out.');
    } on SocketException catch (e) {
      throw NetworkApiException(message: 'Network error: ${e.message}');
    } on HttpException catch (e) {
      throw NetworkApiException(message: 'HTTP transport error: ${e.message}');
    }
  }

  void _throwIfError({
    required int statusCode,
    required String rawBody,
    required String workspaceId,
    String? retryAfterHeader,
  }) {
    if (statusCode >= 200 && statusCode < 300) return;

    String message = 'Server returned HTTP $statusCode.';
    String? code;
    String? requestId;
    String? serverEtag;

    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is Map<String, dynamic>) {
        message = (decoded['message'] as String?) ?? message;
        code = (decoded['code'] as String?) ?? (decoded['error'] as String?);
        requestId = decoded['requestId'] as String?;
        serverEtag =
            (decoded['serverVersionOrEtag'] as String?) ??
            decoded['serverVersion']?.toString();
      }
    } catch (_) {
      if (rawBody.trim().isNotEmpty) {
        message = rawBody.trim();
      }
    }

    if (statusCode == 400 || statusCode == 422) {
      throw ValidationApiException(
        message: message,
        statusCode: statusCode,
        code: code ?? 'VALIDATION_ERROR',
        requestId: requestId,
      );
    }
    if (statusCode == 401 || statusCode == 403) {
      throw AuthorizationApiException(
        message: message,
        statusCode: statusCode,
        code: code ?? (statusCode == 401 ? 'UNAUTHORIZED' : 'FORBIDDEN'),
        requestId: requestId,
      );
    }
    if (statusCode == 409) {
      throw ConflictApiException(
        message: message,
        code: code ?? 'CONFLICT',
        requestId: requestId,
        serverVersionOrEtag: serverEtag,
      );
    }
    if (statusCode == 423) {
      throw WorkspaceLockedApiException(
        workspaceId: workspaceId,
        message: message,
        code: code ?? 'WORKSPACE_LOCKED',
        requestId: requestId,
      );
    }
    if (statusCode == 410) {
      throw WorkspacePurgedApiException(
        workspaceId: workspaceId,
        message: message,
        code: code ?? 'WORKSPACE_GONE',
        requestId: requestId,
      );
    }
    if (statusCode == 429 || statusCode >= 500) {
      final seconds = int.tryParse(retryAfterHeader ?? '');
      throw TransientServerApiException(
        statusCode: statusCode,
        message: message,
        code: code ?? 'TRANSIENT_SERVER_ERROR',
        requestId: requestId,
        retryAfter: seconds != null ? Duration(seconds: seconds) : null,
      );
    }
    throw ApiException(
      statusCode: statusCode,
      code: code ?? 'HTTP_$statusCode',
      message: message,
      requestId: requestId,
    );
  }

  void close() => _client.close();
}

/// Fault-injection modes for isolated QA & unit-test verification (D24/D27).
enum SimulatedTransportMode {
  healthyAck,
  conflict409,
  workspaceLocked423,
  workspacePurged410,
  transient503,
  validation422,
  unauthorized401Once,
}

/// Offline-first test transport adapter implementing [IRestApiService].
class SimulatedOfflineRestApiService implements IRestApiService {
  SimulatedTransportMode mode;
  final Duration simulatedLatency;
  bool _emitted401 = false;

  SimulatedOfflineRestApiService({
    this.mode = SimulatedTransportMode.healthyAck,
    this.simulatedLatency = const Duration(milliseconds: 20),
  });

  @override
  Future<Map<String, Object?>> get({
    required String workspaceId,
    required String path,
    Map<String, String> queryParameters = const {},
  }) async {
    if (simulatedLatency > Duration.zero) {
      await Future<void>.delayed(simulatedLatency);
    }
    return <String, Object?>{'workspaceId': workspaceId, 'path': path, 'status': 'ok'};
  }

  @override
  Future<EmbeddedSyncAck> sendMutation(RestMutationRequest request) async {
    if (simulatedLatency > Duration.zero) {
      await Future<void>.delayed(simulatedLatency);
    }
    switch (mode) {
      case SimulatedTransportMode.unauthorized401Once:
        if (!_emitted401) {
          _emitted401 = true;
          throw const AuthorizationApiException(
            statusCode: 401,
            code: 'TOKEN_EXPIRED',
            message: 'HTTP 401: Access token expired; refresh required.',
          );
        }
        return EmbeddedSyncAck(
          operationId: (request.body['operationId'] as String?) ?? request.idempotencyKey,
          idempotencyKey: request.idempotencyKey,
          acknowledgedAt: DateTime.now().toUtc(),
          serverVersionOrEtag: 'etag_after_refresh',
        );
      case SimulatedTransportMode.healthyAck:
        return EmbeddedSyncAck(
          operationId: (request.body['operationId'] as String?) ?? request.idempotencyKey,
          idempotencyKey: request.idempotencyKey,
          acknowledgedAt: DateTime.now().toUtc(),
          serverVersionOrEtag: 'etag_${DateTime.now().millisecondsSinceEpoch}',
        );
      case SimulatedTransportMode.conflict409:
        throw const ConflictApiException(
          message: 'HTTP 409: Optimistic version mismatch or payload hash conflict (D24/D27).',
          serverVersionOrEtag: 'v99',
        );
      case SimulatedTransportMode.workspaceLocked423:
        throw WorkspaceLockedApiException(
          workspaceId: request.workspaceId,
          message: 'HTTP 423: Workspace archived/locked; outbound sync paused (D08/D27).',
        );
      case SimulatedTransportMode.workspacePurged410:
        throw WorkspacePurgedApiException(
          workspaceId: request.workspaceId,
          message: 'HTTP 410: Workspace deleted/purged on server; sync stopped (D08/D27).',
        );
      case SimulatedTransportMode.transient503:
        throw const TransientServerApiException(
          statusCode: 503,
          message: 'HTTP 503: Backend unavailable; scheduled for backoff retry (D27).',
          retryAfter: Duration(seconds: 15),
        );
      case SimulatedTransportMode.validation422:
        throw const ValidationApiException(
          message: 'HTTP 422: Server domain validation rejected mutation; terminal failure (D27).',
        );
    }
  }
}
