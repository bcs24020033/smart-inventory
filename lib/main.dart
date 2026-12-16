import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'core/theme/app_theme.dart';
import 'data/repositories/drift_inventory_repository.dart';
import 'data/repositories/in_memory_inventory_repository.dart';
import 'data/repositories/inventory_repository_contract.dart';
import 'features/shell/app_shell_view.dart';
import 'services/auth_service_impl.dart';
import 'services/database_service.dart';
import 'services/device_features_service.dart';
import 'services/http_rest_api_service.dart';
import 'services/offline_sync_engine.dart';
import 'services/secure_storage_service.dart';
import 'services/service_contracts.dart';
import 'viewmodels/admin_portal_viewmodel.dart';
import 'viewmodels/auth_workspace_viewmodel.dart';
import 'viewmodels/inventory_viewmodel.dart';
import 'viewmodels/operations_viewmodel.dart';
import 'viewmodels/sync_viewmodel.dart';
import 'viewmodels/theme_viewmodel.dart';

/// Builds the complete Provider dependency graph for Smart Inventory.
/// §7 Database Approval Gate: Uses [LocalFileInventoryRepository] in production
/// (or [InMemoryInventoryRepository] in isolated tests) until F2.1 Gate 1/2
/// sign-off unlocks F2.2 Drift DAOs — keeping `database_service.dart` untouched.
///
/// FAUD-CRIT-01: Production (`useLiveHttpTransport: true`) strictly disables
/// offline auth fallback (`allowLocalFallback: false`) so unreachable backend
/// NEVER mints synthetic OWNER sessions.
List<SingleChildWidget> buildSmartInventoryProviders({
  ISecureStorageService? secureStorage,
  IInventoryRepository? repository,
  IAuthService? authService,
  IRestApiService? apiService,
  HttpRestApiService? adminApiService,
  ConnectivityServiceImpl? connectivityService,
  DeviceFeaturesService? deviceFeaturesService,
  bool useLiveHttpTransport = false,
  bool? allowQaRoleSimulation,
}) {
  final storage = secureStorage ?? SecureStorageService();
  final repo = repository ?? InMemoryInventoryRepository();
  final deviceFeatures = deviceFeaturesService ?? DeviceFeaturesService();
  final connectivity =
      connectivityService ??
      ConnectivityServiceImpl(
        externalConnectivityStream: useLiveHttpTransport
            ? deviceFeatures.nativeConnectivityStream
            : null,
      );

  late final IAuthService auth;
  HttpRestApiService? httpApi;
  HttpRestApiService? adminHttpApi = adminApiService;
  SimulatedOfflineRestApiService? simulatedApi;
  late final IRestApiService effectiveApi;

  if (apiService != null) {
    effectiveApi = apiService;
    if (apiService is HttpRestApiService) {
      httpApi = apiService;
    } else if (apiService is SimulatedOfflineRestApiService) {
      simulatedApi = apiService;
    }
    auth =
        authService ??
        AuthServiceImpl(
          secureStorage: storage,
          httpApi: httpApi,
          adminHttpApi: adminHttpApi,
          allowLocalFallback: httpApi == null && adminHttpApi == null,
        );
  } else if (useLiveHttpTransport) {
    late AuthServiceImpl liveAuth;
    // Architecture A: User Backend (port 4000) receives ONLY `smart-inventory-user` tokens
    httpApi = HttpRestApiService(
      baseUri: Uri.parse(kDefaultApiBaseUrl),
      bearerTokenProvider: () async {
        final session = await liveAuth.getSessionForRealm(AuthRealm.user);
        return session?.accessToken;
      },
    );
    // Architecture A: Independent Admin Backend (port 4001) receives ONLY `smart-inventory-admin` tokens
    adminHttpApi ??= HttpRestApiService(
      baseUri: Uri.parse(kDefaultAdminApiBaseUrl),
      bearerTokenProvider: () async {
        final session = await liveAuth.getSessionForRealm(AuthRealm.admin);
        return session?.accessToken;
      },
    );
    liveAuth = AuthServiceImpl(
      secureStorage: storage,
      httpApi: httpApi,
      adminHttpApi: adminHttpApi,
      allowLocalFallback: false,
    );
    auth = authService ?? liveAuth;
    effectiveApi = httpApi;
  } else {
    simulatedApi = SimulatedOfflineRestApiService();
    effectiveApi = simulatedApi;
    auth =
        authService ??
        AuthServiceImpl(
          secureStorage: storage,
          adminHttpApi: adminHttpApi,
          allowLocalFallback: true,
        );
  }

  final syncEngine = OfflineSyncEngine(
    repository: repo,
    apiService: effectiveApi,
    connectivityService: connectivity,
    authService: auth,
    autoSyncOnReconnect: useLiveHttpTransport,
  );

  return [
    Provider<ISecureStorageService>.value(value: storage),
    Provider<IInventoryRepository>.value(value: repo),
    Provider<IAuthService>.value(value: auth),
    Provider<IRestApiService>.value(value: effectiveApi),
    Provider<IConnectivityService>.value(value: connectivity),
    Provider<ISyncService>.value(value: syncEngine),
    Provider<DeviceFeaturesService>.value(value: deviceFeatures),
    ChangeNotifierProvider<ThemeViewModel>(
      create: (_) => ThemeViewModel(secureStorage: storage),
    ),
    ChangeNotifierProvider<AuthWorkspaceViewModel>(
      create: (_) => AuthWorkspaceViewModel(
        authService: auth,
        repository: repo,
        syncEngine: (useLiveHttpTransport || httpApi != null)
            ? syncEngine
            : null,
        allowQaRoleSimulation: allowQaRoleSimulation,
      ),
    ),
    ChangeNotifierProvider<AdminPortalViewModel>(
      create: (_) => AdminPortalViewModel(adminHttpApi: adminHttpApi),
    ),
    ChangeNotifierProvider<InventoryViewModel>(
      create: (_) => InventoryViewModel(repository: repo),
    ),
    ChangeNotifierProvider<OperationsViewModel>(
      create: (_) => OperationsViewModel(repository: repo),
    ),
    ChangeNotifierProvider<SyncViewModel>(
      create: (_) => SyncViewModel(
        repository: repo,
        syncEngine: syncEngine,
        connectivity: connectivity,
        httpApi: httpApi,
        adminHttpApi: adminHttpApi,
        simulatedApi: simulatedApi,
        deviceFeatures: deviceFeatures,
        secureStorage: storage,
      ),
    ),
  ];
}

/// Resolves a durable, non-evictable application documents directory for
/// pre-F2.2 local offline persistence (FAUD-HIGH-01), with safe fallback
/// if the path_provider platform plugin is unavailable in headless tests.
Future<Directory> resolveDurableStateDirectory() async {
  try {
    return await getApplicationDocumentsDirectory();
  } catch (e) {
    debugPrint(
      'SmartInventory: path_provider unavailable ($e); falling back to system temp directory.',
    );
    return Directory.systemTemp;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final appDir = await resolveDurableStateDirectory();
  final legacyStateFile = File(
    '${appDir.path}${Platform.pathSeparator}smart_inventory_offline_state_v2.json',
  );
  final driftDbFile = File(
    '${appDir.path}${Platform.pathSeparator}smart_inventory_drift_v2.sqlite',
  );
  final databaseService = DatabaseService(databaseFile: driftDbFile);
  await databaseService.initialize();

  final driftRepo = DriftInventoryRepository(
    database: databaseService.database,
  );
  await driftRepo.initializeFromDatabase(legacyJsonFile: legacyStateFile);

  runApp(
    MultiProvider(
      providers: buildSmartInventoryProviders(
        repository: driftRepo,
        useLiveHttpTransport: true,
      ),
      child: const SmartInventoryApp(),
    ),
  );
}

class SmartInventoryApp extends StatelessWidget {
  final Widget? home;

  const SmartInventoryApp({super.key, this.home});

  @override
  Widget build(BuildContext context) {
    final themeViewModel = context.watch<ThemeViewModel>();

    return MaterialApp(
      title: 'Smart Inventory',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeViewModel.themeMode,
      home: home ?? const AppShellView(),
    );
  }
}
