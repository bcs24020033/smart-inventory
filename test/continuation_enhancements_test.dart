import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_inventory/data/repositories/in_memory_inventory_repository.dart';
import 'package:smart_inventory/features/auth/login_view.dart';
import 'package:smart_inventory/features/sync/sync_monitor_view.dart';
import 'package:smart_inventory/main.dart';
import 'package:smart_inventory/services/auth_service_impl.dart';
import 'package:smart_inventory/services/http_rest_api_service.dart';
import 'package:smart_inventory/services/offline_sync_engine.dart';
import 'package:smart_inventory/viewmodels/auth_workspace_viewmodel.dart';
import 'package:smart_inventory/viewmodels/sync_viewmodel.dart';
import 'package:smart_inventory/viewmodels/theme_viewmodel.dart';

void main() {
  group('Autonomous Continuation Enhancements (F-01..F-03)', () {
    test(
      'F-01: persists custom API base URL via secure storage and restores across SyncViewModel restarts',
      () async {
        final storage = InMemorySecureStorageService();
        final repo = InMemoryInventoryRepository();
        final connectivity = ConnectivityServiceImpl();
        final httpApi1 = HttpRestApiService(
          baseUri: Uri.parse(kDefaultApiBaseUrl),
          bearerTokenProvider: () async => null,
        );
        final engine1 = OfflineSyncEngine(
          repository: repo,
          apiService: httpApi1,
          connectivityService: connectivity,
          autoSyncOnReconnect: false,
        );

        final vm1 = SyncViewModel(
          repository: repo,
          syncEngine: engine1,
          connectivity: connectivity,
          httpApi: httpApi1,
          secureStorage: storage,
        );

        // Invalid URLs are rejected
        expect(vm1.updateApiBaseUrl('ftp://bad-host/api'), isNotNull);
        expect(vm1.updateApiBaseUrl('http://'), isNotNull);
        expect(vm1.configuredApiBaseUrl, kDefaultApiBaseUrl);

        // Valid LAN URL is accepted, applied to live HttpRestApiService, and persisted
        const lanUrl = 'http://192.168.1.42:4000/api/v1';
        expect(vm1.updateApiBaseUrl(lanUrl), isNull);
        expect(vm1.configuredApiBaseUrl, lanUrl);
        expect(httpApi1.baseUri.toString(), lanUrl);

        await Future<void>.delayed(Duration.zero);
        expect(await storage.read(SyncViewModel.apiBaseUrlStorageKey), lanUrl);

        // Simulated cold restart with fresh HttpRestApiService and SyncViewModel
        final httpApi2 = HttpRestApiService(
          baseUri: Uri.parse(kDefaultApiBaseUrl),
          bearerTokenProvider: () async => null,
        );
        final engine2 = OfflineSyncEngine(
          repository: repo,
          apiService: httpApi2,
          connectivityService: connectivity,
          autoSyncOnReconnect: false,
        );
        final vm2 = SyncViewModel(
          repository: repo,
          syncEngine: engine2,
          connectivity: connectivity,
          httpApi: httpApi2,
          secureStorage: storage,
        );
        await vm2.loadPersistedApiBaseUrl();

        expect(vm2.configuredApiBaseUrl, lanUrl);
        expect(httpApi2.baseUri.toString(), lanUrl);

        // Reset restores default and clears persisted override
        await vm2.resetApiBaseUrlToDefault();
        expect(vm2.configuredApiBaseUrl, kDefaultApiBaseUrl);
        expect(httpApi2.baseUri.toString(), kDefaultApiBaseUrl);
        expect(await storage.read(SyncViewModel.apiBaseUrlStorageKey), isNull);
      },
    );

    test(
      'F-03: retryAllBlockedOperations re-queues failed/quarantined items and runSyncNow records lastSyncedAt',
      () async {
        final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
        final connectivity = ConnectivityServiceImpl()..setOnline(true);
        final simulatedApi = SimulatedOfflineRestApiService()
          ..mode = SimulatedTransportMode.validation422;
        final engine = OfflineSyncEngine(
          repository: repo,
          apiService: simulatedApi,
          connectivityService: connectivity,
          autoSyncOnReconnect: false,
        );
        final vm = SyncViewModel(
          repository: repo,
          syncEngine: engine,
          connectivity: connectivity,
          simulatedApi: simulatedApi,
        );

        await vm.bindWorkspace('ws_apex');
        await repo.enqueueSyncOperation(
          workspaceId: 'ws_apex',
          aggregateType: 'product',
          aggregateId: 'prod_retry_test',
          payloadSummary: 'Create SKU-RETRY-1',
          operationType: 'CREATE_PRODUCT',
          payload: const {'sku': 'SKU-RETRY-1'},
        );
        await vm.refresh();
        expect(vm.pendingCount, 1);

        // First cycle fails with 422 -> operation becomes FAILED
        await vm.runSyncNow();
        expect(vm.lastSyncedAt, isNotNull);
        expect(vm.issueCount, 1);

        // Batch retry re-queues blocked item back to PENDING
        final requeued = await vm.retryAllBlockedOperations();
        expect(requeued, 1);
        expect(vm.issueCount, 0);
        expect(vm.pendingCount, 1);

        // Second cycle succeeds with healthy ACK
        vm.setTransportMode(SimulatedTransportMode.healthyAck);
        final summary = await vm.runSyncNow();
        expect(summary.acknowledgedCount, 1);
      },
    );

    testWidgets(
      'F-01 & F-02: LoginView Configure Server URL sheet updates endpoint and keyboard submit signs in',
      (tester) async {
        final storage = InMemorySecureStorageService();
        final repo = InMemoryInventoryRepository();

        await tester.pumpWidget(
          MultiProvider(
            providers: buildSmartInventoryProviders(
              secureStorage: storage,
              repository: repo,
              useLiveHttpTransport: false,
            ),
            child: const SmartInventoryApp(home: LoginView()),
          ),
        );
        await tester.pumpAndSettle();

        // Open Configure Server URL bottom sheet from LoginView
        expect(find.text('Configure Server URL'), findsOneWidget);
        await tester.ensureVisible(find.text('Configure Server URL'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Configure Server URL'));
        await tester.pumpAndSettle();

        expect(find.text('Configure API Base URL'), findsOneWidget);
        final urlField = find.widgetWithText(TextField, 'REST API Base URL');
        await tester.enterText(urlField, 'http://10.0.0.55:4000/api/v1');
        await tester.tap(find.text('Save Endpoint'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('http://10.0.0.55:4000/api/v1'),
          findsOneWidget,
        );

        // Verify keyboard done submit triggers signIn
        final emailField = find.widgetWithText(TextField, 'Work Email');
        final passField = find.widgetWithText(TextField, 'Password');
        await tester.enterText(emailField, 'owner@smartinventory.app');
        await tester.enterText(passField, 'test-local-secret');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        final ctx = tester.element(find.byType(LoginView));
        final authVm = Provider.of<AuthWorkspaceViewModel>(ctx, listen: false);
        expect(authVm.isAuthenticated, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'F-03 UI: SyncMonitorView renders Last synced telemetry and Retry All Blocked button cleanly in Light & Dark modes',
      (tester) async {
        final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);
        await repo.enqueueSyncOperation(
          workspaceId: 'ws_apex',
          aggregateType: 'product',
          aggregateId: 'prod_dark_1',
          payloadSummary: 'Update Demo Product',
          operationType: 'UPDATE_PRODUCT',
          payload: const {'name': 'Demo'},
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: buildSmartInventoryProviders(
              secureStorage: InMemorySecureStorageService(),
              repository: repo,
              useLiveHttpTransport: false,
            ),
            child: const SmartInventoryApp(
              home: Scaffold(body: SyncMonitorView()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final ctx = tester.element(find.byType(SyncMonitorView));
        final syncVm = Provider.of<SyncViewModel>(ctx, listen: false);
        await tester.runAsync(() async {
          await syncVm.bindWorkspace('ws_apex');
          syncVm.setTransportMode(SimulatedTransportMode.validation422);
          await syncVm.runSyncNow();
        });
        await tester.pumpAndSettle();

        expect(find.textContaining('Last synced:'), findsOneWidget);
        expect(find.text('Retry All Blocked (1)'), findsOneWidget);

        // Switch to Dark mode and verify zero layout overflow
        final themeVm = Provider.of<ThemeViewModel>(ctx, listen: false);
        themeVm.setThemeMode(ThemeMode.dark);
        await tester.pumpAndSettle();
        expect(find.text('Retry All Blocked (1)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
