import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/domain/rbac_policy.dart';
import 'package:smart_inventory/data/repositories/in_memory_inventory_repository.dart';
import 'package:smart_inventory/features/dashboard/dashboard_view.dart';
import 'package:smart_inventory/features/inventory/product_detail_sheet.dart';
import 'package:smart_inventory/main.dart';
import 'package:smart_inventory/services/api_exceptions.dart';
import 'package:smart_inventory/services/auth_service_impl.dart';
import 'package:smart_inventory/services/csv_export_service.dart';
import 'package:smart_inventory/services/http_rest_api_service.dart';
import 'package:smart_inventory/viewmodels/auth_workspace_viewmodel.dart';
import 'package:smart_inventory/viewmodels/inventory_viewmodel.dart';

Future<void> _seedExpiredPersistedSession(
  InMemorySecureStorageService storage, {
  String userId = 'usr_owner_01',
  String accessToken = 'expired_jwt',
  String? refreshToken = 'valid_refresh_tok',
  String? workspaceId = 'ws_apex',
  bool isGuest = false,
}) async {
  await storage.write(
    'smart_inventory_auth_session_v1',
    jsonEncode(<String, Object?>{
      'userId': userId,
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'activeWorkspaceId': workspaceId,
      'expiresAt': DateTime.now()
          .toUtc()
          .subtract(const Duration(minutes: 30))
          .toIso8601String(),
      'isGuest': isGuest,
    }),
  );
}

void main() {
  group('DEF-01: Flutter Cold-Start Session Refresh & Loop Safety', () {
    setUp(() {
      final prev = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = prev);
    });
    test(
      'restores session when access token is expired and refresh token is valid (deduplicating concurrent calls)',
      () async {
        int refreshHits = 0;
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() async => server.close(force: true));

        server.listen((req) async {
          if (req.uri.path == '/api/v1/auth/refresh') {
            refreshHits += 1;
            await Future<void>.delayed(const Duration(milliseconds: 30));
            req.response
              ..statusCode = 200
              ..headers.contentType = ContentType.json
              ..write(
                jsonEncode({
                  'accessToken': 'fresh_access_jwt_123',
                  'refreshToken': 'rotated_refresh_tok_456',
                  'expiresAt': DateTime.now()
                      .toUtc()
                      .add(const Duration(hours: 1))
                      .toIso8601String(),
                }),
              );
            await req.response.close();
            return;
          }
          req.response.statusCode = 404;
          await req.response.close();
        });

        final storage = InMemorySecureStorageService();
        await _seedExpiredPersistedSession(storage);
        final httpApi = HttpRestApiService(
          baseUri: Uri.parse('http://127.0.0.1:${server.port}/api/v1'),
          bearerTokenProvider: () async => null,
        );
        addTearDown(httpApi.close);

        final auth = AuthServiceImpl(
          secureStorage: storage,
          httpApi: httpApi,
          allowLocalFallback: false,
        );

        // Concurrent cold-start calls share a single refresh request
        final results = await Future.wait([
          auth.getCurrentSession(),
          auth.getCurrentSession(),
        ]);

        expect(refreshHits, 1);
        expect(results[0], isNotNull);
        expect(results[0]!.accessToken, 'fresh_access_jwt_123');
        expect(results[0]!.refreshToken, 'rotated_refresh_tok_456');
        expect(results[0]!.activeWorkspaceId, 'ws_apex');
        expect(results[1]!.accessToken, 'fresh_access_jwt_123');

        // Persisted storage updated with rotated credentials
        final persisted = await storage.read('smart_inventory_auth_session_v1');
        expect(persisted, contains('fresh_access_jwt_123'));
        expect(persisted, contains('rotated_refresh_tok_456'));
      },
    );

    test('safely logs out and clears storage on expired refresh token (401)', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async => server.close(force: true));

      server.listen((req) async {
        req.response
          ..statusCode = 401
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode({
              'error': 'INVALID_REFRESH_TOKEN',
              'message': 'Refresh token is expired or revoked.',
            }),
          );
        await req.response.close();
      });

      final storage = InMemorySecureStorageService();
      await _seedExpiredPersistedSession(
        storage,
        refreshToken: 'expired_rft',
      );
      final httpApi = HttpRestApiService(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}/api/v1'),
        bearerTokenProvider: () async => null,
      );
      addTearDown(httpApi.close);

      final auth = AuthServiceImpl(
        secureStorage: storage,
        httpApi: httpApi,
        allowLocalFallback: false,
      );

      final restored = await auth.getCurrentSession();
      expect(restored, isNull);
      expect(await storage.read('smart_inventory_auth_session_v1'), isNull);
    });

    test('explicit refreshSession clears storage and throws on invalid refresh token', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async => server.close(force: true));

      server.listen((req) async {
        req.response
          ..statusCode = 401
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode({
              'error': 'INVALID_REFRESH_TOKEN',
              'message': 'Refresh token invalid.',
            }),
          );
        await req.response.close();
      });

      final storage = InMemorySecureStorageService();
      await _seedExpiredPersistedSession(
        storage,
        refreshToken: 'invalid_rft',
      );
      final httpApi = HttpRestApiService(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}/api/v1'),
        bearerTokenProvider: () async => null,
      );
      addTearDown(httpApi.close);

      final auth = AuthServiceImpl(
        secureStorage: storage,
        httpApi: httpApi,
        allowLocalFallback: false,
      );

      await expectLater(
        auth.refreshSession(),
        throwsA(isA<AuthorizationApiException>()),
      );
      expect(await storage.read('smart_inventory_auth_session_v1'), isNull);
    });

    test(
      'preserves valid refresh token on disk when network is unavailable during cold-start refresh and avoids infinite loops',
      () async {
        // Bind and immediately close a port so TCP connect fails immediately with SocketException.
        final probe = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        final closedPort = probe.port;
        await probe.close(force: true);

        final storage = InMemorySecureStorageService();
        await _seedExpiredPersistedSession(
          storage,
          refreshToken: 'valid_7day_rft_preserved',
        );
        final httpApi = HttpRestApiService(
          baseUri: Uri.parse('http://127.0.0.1:$closedPort/api/v1'),
          bearerTokenProvider: () async => null,
          timeout: const Duration(seconds: 2),
        );
        addTearDown(httpApi.close);

        final auth = AuthServiceImpl(
          secureStorage: storage,
          httpApi: httpApi,
          allowLocalFallback: false,
        );

        final session = await auth.getCurrentSession();
        // Offline session preserved so user can still inspect cached workspace & retry later
        expect(session, isNotNull);
        expect(session!.refreshToken, 'valid_7day_rft_preserved');
        expect(
          await storage.read('smart_inventory_auth_session_v1'),
          contains('valid_7day_rft_preserved'),
        );

        // Subsequent immediate call hits cooldown instead of hammering unreachable endpoint
        final second = await auth.getCurrentSession();
        expect(second?.refreshToken, 'valid_7day_rft_preserved');

        // Explicit refreshSession rethrows NetworkApiException without wiping storage
        await expectLater(
          auth.refreshSession(),
          throwsA(isA<NetworkApiException>()),
        );
        expect(
          await storage.read('smart_inventory_auth_session_v1'),
          contains('valid_7day_rft_preserved'),
        );
      },
    );

    test('clears session safely when access token is expired and refresh token is absent', () async {
      final storage = InMemorySecureStorageService();
      await _seedExpiredPersistedSession(storage, refreshToken: null);
      final auth = AuthServiceImpl(
        secureStorage: storage,
        allowLocalFallback: false,
      );

      final session = await auth.getCurrentSession();
      expect(session, isNull);
      expect(await storage.read('smart_inventory_auth_session_v1'), isNull);
    });
  });

  group('DEF-03: Guest Dashboard Badge & Sign In Action vs Authenticated Staff/Owner', () {
    testWidgets('Guest session shows GUEST (READ-ONLY) and Sign In (not STAFF or Switch)', (
      tester,
    ) async {
      final storage = InMemorySecureStorageService();
      final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
      final auth = AuthServiceImpl(
        secureStorage: storage,
        allowLocalFallback: true,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: buildSmartInventoryProviders(
            secureStorage: storage,
            repository: repo,
            authService: auth,
          ),
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => DashboardView(onNavigateTab: (_) {}),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final ctx = tester.element(find.byType(DashboardView));
      final authVm = ctx.read<AuthWorkspaceViewModel>();
      final ok = await authVm.continueAsGuest();
      expect(ok, isTrue);
      await tester.pumpAndSettle();

      expect(find.text('GUEST (READ-ONLY)'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Switch'), findsNothing);
      expect(find.text('STAFF'), findsNothing);
    });

    testWidgets('Authenticated session keeps role badge and Switch workspace button', (
      tester,
    ) async {
      final storage = InMemorySecureStorageService();
      final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
      final auth = AuthServiceImpl(
        secureStorage: storage,
        allowLocalFallback: true,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: buildSmartInventoryProviders(
            secureStorage: storage,
            repository: repo,
            authService: auth,
          ),
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => DashboardView(onNavigateTab: (_) {}),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final ctx = tester.element(find.byType(DashboardView));
      final authVm = ctx.read<AuthWorkspaceViewModel>();
      final ok = await authVm.signIn(
        email: 'owner@smartinventory.app',
        password: 'password123',
      );
      expect(ok, isTrue);
      await authVm.selectWorkspace(authVm.availableWorkspaces.first.id);
      await tester.pumpAndSettle();

      expect(find.text('OWNER'), findsOneWidget);
      expect(find.text('Switch'), findsOneWidget);
      expect(find.text('GUEST (READ-ONLY)'), findsNothing);
    });
  });

  group('DEF-04: Mobile Feature Parity — Product Soft-Archiving & CSV Export', () {
    testWidgets('Manager/Owner can soft-archive and restore product in ProductDetailSheet', (
      tester,
    ) async {
      final storage = InMemorySecureStorageService();
      final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
      final auth = AuthServiceImpl(
        secureStorage: storage,
        allowLocalFallback: true,
      );

      late String firstProductId;

      await tester.pumpWidget(
        MultiProvider(
          providers: buildSmartInventoryProviders(
            secureStorage: storage,
            repository: repo,
            authService: auth,
          ),
          child: MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => showProductDetailSheet(ctx, firstProductId),
                  child: const Text('Open Detail'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final ctx = tester.element(find.text('Open Detail'));
      final authVm = ctx.read<AuthWorkspaceViewModel>();
      final invVm = ctx.read<InventoryViewModel>();
      await authVm.signIn(
        email: 'owner@smartinventory.app',
        password: 'password123',
      );
      final wsId = authVm.availableWorkspaces.first.id;
      await authVm.selectWorkspace(wsId);
      await invVm.bindWorkspace(wsId);
      firstProductId = invVm.allProducts.first.id;
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Detail'));
      await tester.pumpAndSettle();

      expect(find.text('Archive Product'), findsOneWidget);
      await tester.tap(find.text('Archive Product'));
      await tester.pumpAndSettle();

      // Confirm soft-archive dialog
      expect(find.text('Archive Product?'), findsOneWidget);
      await tester.tap(find.text('Archive'));
      await tester.pumpAndSettle();

      // Product is soft-archived locally and queued as PRODUCT_UPDATE status=ARCHIVED
      expect(invVm.productById(firstProductId)!.isArchived, isTrue);
      expect(find.text('ARCHIVED'), findsOneWidget);
      expect(find.text('Restore Product'), findsOneWidget);

      final queue = await repo.getSyncQueue(workspaceId: wsId);
      expect(
        queue.any(
          (q) =>
              q.operationType == 'PRODUCT_UPDATE' &&
              q.payload['status'] == 'ARCHIVED',
        ),
        isTrue,
      );
    });

    test('CsvExportService neutralizes formula injection, supports live server & offline export, and enforces audit RBAC', () async {
      final prevOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = prevOverrides);
      expect(CsvExportService.sanitizeCsvCell('=SUM(A1)'), '"\'=SUM(A1)"');
      expect(CsvExportService.sanitizeCsvCell('+cmd'), '"\'+cmd"');
      expect(CsvExportService.sanitizeCsvCell('-1+1'), '"\'-1+1"');
      expect(CsvExportService.sanitizeCsvCell('@evil'), '"\'@evil"');
      expect(CsvExportService.sanitizeCsvCell('Safe "SKU"'), '"Safe ""SKU"""');

      final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
      final wsId = (await repo.getWorkspacesForUser('usr_owner_01')).first.id;
      final tmpDir = await Directory.systemTemp.createTemp('si_csv_test_');
      addTearDown(() async => tmpDir.delete(recursive: true));

      // 1. Offline local balances export succeeds and writes file
      final offlineRes = await CsvExportService.exportWorkspaceCsv(
        workspaceId: wsId,
        type: CsvExportType.balances,
        repository: repo,
        allowAuditExport: false,
        isOnline: false,
        exportDirectoryOverride: tmpDir,
      );
      expect(offlineRes.fromServer, isFalse);
      expect(offlineRes.csvContent, contains('"SKU","Product"'));
      expect(File(offlineRes.savedFilePath).existsSync(), isTrue);

      // 2. Audit export blocked when allowAuditExport is false (STAFF/GUEST RBAC)
      await expectLater(
        CsvExportService.exportWorkspaceCsv(
          workspaceId: wsId,
          type: CsvExportType.audit,
          repository: repo,
          allowAuditExport: false,
          exportDirectoryOverride: tmpDir,
        ),
        throwsA(isA<AuthorizationApiException>()),
      );

      // 3. Online server CSV export hits /reports/export?type=transactions
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async => server.close(force: true));
      server.listen((req) async {
        expect(req.uri.path, '/api/v1/reports/export');
        expect(req.uri.queryParameters['type'], 'transactions');
        expect(req.headers.value('x-workspace-id'), wsId);
        req.response
          ..statusCode = 200
          ..headers.set('content-type', 'text/csv; charset=utf-8')
          ..headers.set(
            'content-disposition',
            'attachment; filename="smart_inventory_server_tx.csv"',
          )
          ..write('"Transaction ID","Type"\r\n"tx_1","STOCK_IN"');
        await req.response.close();
      });

      final httpApi = HttpRestApiService(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}/api/v1'),
        bearerTokenProvider: () async => 'valid_jwt',
      );
      addTearDown(httpApi.close);

      final onlineRes = await CsvExportService.exportWorkspaceCsv(
        workspaceId: wsId,
        type: CsvExportType.transactions,
        repository: repo,
        allowAuditExport: true,
        httpApi: httpApi,
        isOnline: true,
        exportDirectoryOverride: tmpDir,
      );
      expect(onlineRes.fromServer, isTrue);
      expect(onlineRes.filename, 'smart_inventory_server_tx.csv');
      expect(onlineRes.rowCount, 1);
      expect(File(onlineRes.savedFilePath).readAsStringSync(), contains('tx_1'));
    });

    test('STAFF role cannot soft-archive products in repository (RBAC preserved)', () async {
      final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
      final wsId = (await repo.getWorkspacesForUser('usr_owner_01')).first.id;
      final prod = (await repo.getProducts(wsId)).first;

      await expectLater(
        repo.updateProduct(
          workspaceId: wsId,
          productId: prod.id,
          isArchived: true,
          actorDisplayName: 'Staff User',
          actorRole: WorkspaceRole.staff,
        ),
        throwsA(isA<Exception>()),
      );
    });

    test('Password max-length (>128 chars) rejected in AuthServiceImpl register & changePassword', () async {
      final storage = InMemorySecureStorageService();
      final auth = AuthServiceImpl(
        secureStorage: storage,
        allowLocalFallback: true,
      );
      final overlong = 'P' * 129;

      await expectLater(
        auth.register(
          fullName: 'Bounds User',
          email: 'bounds@smartinventory.app',
          password: overlong,
          confirmPassword: overlong,
        ),
        throwsA(
          isA<ValidationApiException>().having(
            (e) => e.code,
            'code',
            'PASSWORD_TOO_LONG',
          ),
        ),
      );

      await auth.register(
        fullName: 'Bounds User',
        email: 'bounds@smartinventory.app',
        password: 'ValidPassword123!',
        confirmPassword: 'ValidPassword123!',
      );

      await expectLater(
        auth.changePassword(
          currentPassword: 'ValidPassword123!',
          newPassword: overlong,
        ),
        throwsA(
          isA<ValidationApiException>().having(
            (e) => e.code,
            'code',
            'PASSWORD_TOO_LONG',
          ),
        ),
      );
    });

    test('AuthServiceImpl.signOut sends Bearer token to /auth/logout even without refreshToken', () async {
      final prevOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = prevOverrides);

      String? capturedAuthHeader;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async => server.close(force: true));
      server.listen((req) async {
        if (req.uri.path == '/api/v1/auth/logout') {
          capturedAuthHeader = req.headers.value('authorization');
          req.response
            ..statusCode = 200
            ..headers.set('content-type', 'application/json')
            ..write('{"ok":true}');
          await req.response.close();
          return;
        }
        req.response.statusCode = 404;
        await req.response.close();
      });

      final storage = InMemorySecureStorageService();
      late AuthServiceImpl auth;
      final httpApi = HttpRestApiService(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}/api/v1'),
        bearerTokenProvider: () async =>
            (await auth.getCurrentSession())?.accessToken,
      );
      addTearDown(httpApi.close);
      auth = AuthServiceImpl(
        secureStorage: storage,
        httpApi: httpApi,
        allowLocalFallback: false,
      );

      await storage.write(
        'smart_inventory_auth_session_v1',
        '{"userId":"usr_1","accessToken":"bearer_only_tok","refreshToken":null,"activeWorkspaceId":"ws_apex","expiresAt":"2099-01-01T00:00:00.000Z","isGuest":false}',
      );

      await auth.signOut();

      expect(capturedAuthHeader, 'Bearer bearer_only_tok');
      expect(await auth.getCurrentSession(), isNull);
    });

    test('AuthWorkspaceViewModel.markNotificationRead is a no-op in Guest Mode', () async {
      final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
      final auth = AuthServiceImpl(
        secureStorage: InMemorySecureStorageService(),
        allowLocalFallback: true,
      );
      final vm = AuthWorkspaceViewModel(authService: auth, repository: repo);
      final ok = await vm.continueAsGuest();
      expect(ok, isTrue);
      expect(vm.isGuest, isTrue);

      final beforeUnread = vm.unreadNotificationCount;
      if (vm.notifications.isNotEmpty) {
        await vm.markNotificationRead(vm.notifications.first.id);
      }
      expect(vm.unreadNotificationCount, beforeUnread);
    });
  });
}
