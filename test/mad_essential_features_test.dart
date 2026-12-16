import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/domain/geo_distance.dart';
import 'package:smart_inventory/core/domain/lifecycle_models.dart';
import 'package:smart_inventory/core/domain/quantity_math.dart';
import 'package:smart_inventory/core/domain/rbac_policy.dart';
import 'package:smart_inventory/data/repositories/local_file_inventory_repository.dart';
import 'package:smart_inventory/main.dart';
import 'package:smart_inventory/models/domain_entities.dart';
import 'package:smart_inventory/services/auth_service_impl.dart';
import 'package:smart_inventory/services/device_features_service.dart';
import 'package:smart_inventory/services/http_rest_api_service.dart';
import 'package:smart_inventory/services/offline_sync_engine.dart';
import 'package:smart_inventory/viewmodels/sync_viewmodel.dart';

/// Deterministic test double for native Android DeviceFeaturesService
/// (GPS, Camera, Gallery, Local Notifications).
class _FakeDeviceFeaturesService extends DeviceFeaturesService {
  final DeviceLocationSnapshot? mockLocation;
  final String? mockCameraBase64;
  final String? mockGalleryBase64;
  final List<Map<String, String>> postedNotifications = [];
  int cameraCallCount = 0;
  int galleryCallCount = 0;
  int locationCallCount = 0;

  _FakeDeviceFeaturesService({
    this.mockLocation,
    this.mockCameraBase64,
    this.mockGalleryBase64,
  });

  @override
  Stream<bool> get nativeConnectivityStream => const Stream<bool>.empty();

  @override
  Future<DeviceLocationSnapshot?> getCurrentLocation() async {
    locationCallCount += 1;
    return mockLocation;
  }

  @override
  Future<String?> capturePhotoBase64() async {
    cameraCallCount += 1;
    return mockCameraBase64;
  }

  @override
  Future<String?> pickPhotoFromGalleryBase64() async {
    galleryCallCount += 1;
    return mockGalleryBase64;
  }

  @override
  Future<bool> showLocalNotification({
    required String title,
    required String body,
  }) async {
    postedNotifications.add({'title': title, 'body': body});
    return true;
  }
}

void main() {
  // Valid 1x1 transparent PNG base64 for deterministic Image.memory decoding in tests.
  final sampleImageBase64 = base64Encode(const [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);

  Future<void> signInOwner(WidgetTester tester) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'owner@smartinventory.app');
    await tester.enterText(fields.at(1), 'SmartInv2026!');
    await tester.tap(find.text('Sign In Securely'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enter Workspace'));
    await tester.pumpAndSettle();
  }

  test(
    'MAD Feature 3 (Unit): GeoDistance Haversine calculation, compass bearing, and nearest-facility ranking',
    () {
      // Austin downtown to Dry Rack B2 (~0.18 km) vs East Staging E1 (~1.38 km)
      final distMeters =
          GeoDistance.haversineKm(
            lat1: 30.2672,
            lng1: -97.7431,
            lat2: 30.2685,
            lng2: -97.7419,
          ) *
          1000;
      expect(distMeters, greaterThan(150));
      expect(distMeters, lessThan(220));
      expect(GeoDistance.formatDistance(0.42), '420 m');
      expect(GeoDistance.formatDistance(2.345), '2.35 km');

      final bearing = GeoDistance.bearingDegrees(
        lat1: 30.2672,
        lng1: -97.7431,
        lat2: 30.2685,
        lng2: -97.7419,
      );
      expect(GeoDistance.compassDirection(bearing), 'NE');

      final ranked = GeoDistance.rankNearestFacilities(
        userLat: 30.2747,
        userLng: -97.7316,
        locations: const [
          StorageLocationItem(
            id: 'loc_a1',
            workspaceId: 'ws_apex',
            warehouseId: 'wh_central',
            name: 'Cold Room A1',
            code: 'CEN-A1',
            latitude: 30.2672,
            longitude: -97.7431,
          ),
          StorageLocationItem(
            id: 'loc_e1',
            workspaceId: 'ws_apex',
            warehouseId: 'wh_east',
            name: 'East Staging E1',
            code: 'EST-E1',
            latitude: 30.2748,
            longitude: -97.7315,
          ),
        ],
        warehouses: const [
          WarehouseItem(
            id: 'wh_central',
            workspaceId: 'ws_apex',
            name: 'Central Distribution Hub',
            code: 'WH-CEN',
          ),
          WarehouseItem(
            id: 'wh_east',
            workspaceId: 'ws_apex',
            name: 'East Retail Depot',
            code: 'WH-EST',
          ),
        ],
        balances: const [],
      );
      expect(ranked.length, 2);
      expect(ranked.first.location.id, 'loc_e1');
      expect(ranked.first.distanceKm, lessThan(0.05));
    },
  );

  testWidgets(
    'MAD Feature 3 (Widget): Dashboard Nearest Facility Locator acquires GPS fix and ranks closest facility on GPS map',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeDevice = _FakeDeviceFeaturesService(
        mockLocation: const DeviceLocationSnapshot(
          latitude: 30.2747,
          longitude: -97.7316,
          provider: 'gps',
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: buildSmartInventoryProviders(
            secureStorage: InMemorySecureStorageService(),
            apiService: SimulatedOfflineRestApiService(
              simulatedLatency: Duration.zero,
            ),
            deviceFeaturesService: fakeDevice,
          ),
          child: const SmartInventoryApp(),
        ),
      );
      await tester.pumpAndSettle();
      await signInOwner(tester);

      final nearestBtn = find.text('Nearest Facility');
      await tester.scrollUntilVisible(
        nearestBtn,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(nearestBtn);
      await tester.pumpAndSettle();
      await tester.tap(nearestBtn);
      await tester.pumpAndSettle();

      expect(fakeDevice.locationCallCount, greaterThanOrEqualTo(1));
      expect(find.text('GPS Facility Map & Nearest Locator'), findsOneWidget);
      expect(find.text('Live GPS (GPS)'), findsOneWidget);
      expect(find.text('#1 NEAREST'), findsOneWidget);
      expect(find.text('East Staging E1'), findsWidgets);
    },
  );

  testWidgets(
    'MAD Feature 4 (Widget): Product form validates inputs and supports both Camera & Gallery photo uploads',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeDevice = _FakeDeviceFeaturesService(
        mockCameraBase64: sampleImageBase64,
        mockGalleryBase64: sampleImageBase64,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: buildSmartInventoryProviders(
            secureStorage: InMemorySecureStorageService(),
            apiService: SimulatedOfflineRestApiService(
              simulatedLatency: Duration.zero,
            ),
            deviceFeaturesService: fakeDevice,
          ),
          child: const SmartInventoryApp(),
        ),
      );
      await tester.pumpAndSettle();
      await signInOwner(tester);

      await tester.tap(find.text('Inventory'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add SKU'));
      await tester.pumpAndSettle();

      // 1. Form validation blocks empty/invalid SKU
      final createBtn = find.text('Create Product');
      await tester.ensureVisible(createBtn);
      await tester.tap(createBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('SKU must be 2–32 characters'), findsOneWidget);

      // 2. Camera upload works
      final cameraBtn = find.text('Capture Photo');
      await tester.ensureVisible(cameraBtn);
      await tester.tap(cameraBtn);
      await tester.pumpAndSettle();
      expect(fakeDevice.cameraCallCount, 1);
      expect(find.textContaining('Camera photo attached locally'), findsOneWidget);

      // 3. Gallery upload works
      final galleryBtn = find.text('Gallery');
      await tester.ensureVisible(galleryBtn);
      await tester.tap(galleryBtn);
      await tester.pumpAndSettle();
      expect(fakeDevice.galleryCallCount, 1);
      expect(find.textContaining('Gallery image attached locally'), findsOneWidget);
    },
  );

  test(
    'MAD Features 5 & 6 (Integration): Offline data survives full app restart on disk, auto-syncs on reconnection, and dispatches async notifications',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('smart_inv_mad_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final storeFile = File('${tempDir.path}/state_v1.json');

      // --- Session 1: Go OFFLINE, create product, persist to disk ---
      final repo1 = LocalFileInventoryRepository(stateFile: storeFile);
      final created = await repo1.createProduct(
        workspaceId: 'ws_apex',
        sku: 'OFFLINE-RESTART-01',
        name: 'Offline Restart Proof Kit',
        categoryId: null,
        primaryBarcode: '8800123456',
        baseUomId: 'uom_ea',
        isBatchTracked: false,
        fractionalPolicy: const ProductFractionalPolicy(
          allowFractional: false,
          maxDecimalPlaces: 0,
        ),
        lowStockThresholdScaled: 50000,
        actorUserId: 'usr_owner_01',
        actorDisplayName: 'Owner',
        actorRole: WorkspaceRole.owner,
      );
      expect(created.sku, 'OFFLINE-RESTART-01');
      expect(await storeFile.exists(), isTrue);

      // --- Session 2: Simulate cold restart with brand-new repository & ViewModel ---
      final repo2 = LocalFileInventoryRepository(stateFile: storeFile);
      await repo2.initializeFromDisk();
      final restoredProducts = await repo2.getProducts('ws_apex');
      expect(
        restoredProducts.any((p) => p.sku == 'OFFLINE-RESTART-01'),
        isTrue,
        reason: 'Offline product must survive complete app restart via disk cache',
      );
      final restoredQueue = await repo2.getSyncQueue(workspaceId: 'ws_apex');
      expect(
        restoredQueue.any((q) => q.status == SyncOperationStatus.pending),
        isTrue,
        reason: 'Pending sync mutation must survive complete app restart',
      );

      // --- Network Reconnection Recovery + Asynchronous Notification Dispatch ---
      final connectivity = ConnectivityServiceImpl(initialOnline: false);
      final simApi = SimulatedOfflineRestApiService(
        simulatedLatency: Duration.zero,
      );
      final engine = OfflineSyncEngine(
        repository: repo2,
        apiService: simApi,
        connectivityService: connectivity,
      );
      final fakeDevice = _FakeDeviceFeaturesService();
      final syncVm = SyncViewModel(
        repository: repo2,
        syncEngine: engine,
        connectivity: connectivity,
        simulatedApi: simApi,
        deviceFeatures: fakeDevice,
      );
      addTearDown(syncVm.dispose);
      await syncVm.bindWorkspace('ws_apex');

      final emittedEvents = <SyncNotificationEvent>[];
      final sub = syncVm.notificationEvents.listen(emittedEvents.add);
      addTearDown(sub.cancel);

      // Reconnect network -> triggers automatic background sync + async notification
      connectivity.setOnline(true);
      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(
        emittedEvents.any((e) => e.title == 'Network Restored'),
        isTrue,
      );
      expect(
        emittedEvents.any((e) => e.title == 'Offline Sync Complete'),
        isTrue,
      );
      expect(
        fakeDevice.postedNotifications.any(
          (n) => n['title'] == 'Offline Sync Complete',
        ),
        isTrue,
        reason: 'Native Android local notification must fire asynchronously on sync',
      );
      expect(syncVm.pendingCount, 0);
      expect(syncVm.acknowledgedCount, greaterThan(0));
    },
  );
}
