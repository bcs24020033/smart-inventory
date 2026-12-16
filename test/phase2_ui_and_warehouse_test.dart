import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/main.dart';
import 'package:smart_inventory/services/auth_service_impl.dart';
import 'package:smart_inventory/services/http_rest_api_service.dart';
import 'package:smart_inventory/viewmodels/inventory_viewmodel.dart';
import 'package:smart_inventory/views/components/glass_button.dart';

void main() {
  Future<void> pumpAppAtSize(WidgetTester tester, Size surfaceSize) async {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: buildSmartInventoryProviders(
          secureStorage: InMemorySecureStorageService(),
          apiService: SimulatedOfflineRestApiService(
            simulatedLatency: Duration.zero,
          ),
        ),
        child: const SmartInventoryApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> signInAndEnterWorkspace(WidgetTester tester) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'owner@smartinventory.app');
    await tester.enterText(fields.at(1), 'SmartInv2026!');
    await tester.tap(find.text('Sign In Securely'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enter Workspace'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Small Android phone (360x640) renders all 5 tabs in Light & Dark Mode with zero overflow',
    (WidgetTester tester) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        errors.add(details);
      };
      addTearDown(() => FlutterError.onError = oldHandler);

      await pumpAppAtSize(tester, const Size(360, 640));
      await signInAndEnterWorkspace(tester);

      // Walk all 5 tabs in Light Mode
      for (final tab in ['Inventory', 'Ops', 'Sync', 'Admin', 'Home']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
      }

      // Toggle Dark Mode and walk all 5 tabs + segmented views
      await tester.tap(find.byTooltip('Toggle Light / Dark Mode'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Inventory'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ops'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transfers (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('History (2)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sync'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Admin'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Team (5)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Audit & Alerts (2)'));
      await tester.pumpAndSettle();

      final overflowErrors = errors
          .where((e) => e.exceptionAsString().contains('overflowed'))
          .toList();
      expect(overflowErrors, isEmpty);
    },
  );

  testWidgets(
    'Large tablet (1024x768) renders NavigationRail with notification/sync badges',
    (WidgetTester tester) async {
      await pumpAppAtSize(tester, const Size(1024, 768));
      await signInAndEnterWorkspace(tester);

      expect(find.byType(NavigationRail), findsOneWidget);
      // Seeded workspace has pending sync/unread notifications reflected as Badge widgets
      expect(find.byType(Badge), findsAtLeastNWidgets(1));
    },
  );

  testWidgets(
    'InventoryView Warehouse creation sheet creates warehouse and updates state',
    (WidgetTester tester) async {
      await pumpAppAtSize(tester, const Size(412, 915));
      await signInAndEnterWorkspace(tester);

      await tester.tap(find.text('Inventory'));
      await tester.pumpAndSettle();

      final invVm = Provider.of<InventoryViewModel>(
        tester.element(find.text('Products & Inventory')),
        listen: false,
      );
      final beforeCount = invVm.warehouses.length;

      await tester.tap(find.text('Warehouse'));
      await tester.pumpAndSettle();
      expect(find.text('New Warehouse'), findsOneWidget);

      final sheetFields = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      );
      await tester.enterText(sheetFields.at(0), 'WH-P2');
      await tester.enterText(sheetFields.at(1), 'Phase 2 Cold Hub');

      await tester.tap(find.text('Create Warehouse'));
      await tester.pumpAndSettle();

      expect(invVm.warehouses.length, beforeCount + 1);
      expect(
        invVm.warehouses.any((w) => w.code == 'WH-P2' && w.name == 'Phase 2 Cold Hub'),
        isTrue,
      );
    },
  );

  testWidgets('GlassButton disabled state renders cleanly in Light and Dark Mode', (
    WidgetTester tester,
  ) async {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness, useMaterial3: true),
          home: const Scaffold(
            body: GlassButton(
              label: 'Locked Action',
              icon: Icons.lock_outline,
              onPressed: null,
            ),
          ),
        ),
      );
      expect(find.text('Locked Action'), findsOneWidget);
    }
  });
}
