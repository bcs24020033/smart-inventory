import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/main.dart';
import 'package:smart_inventory/services/auth_service_impl.dart';
import 'package:smart_inventory/services/http_rest_api_service.dart';
import 'package:smart_inventory/viewmodels/theme_viewmodel.dart';

void main() {
  Future<void> pumpFullApp(
    WidgetTester tester, {
    Size surfaceSize = const Size(412, 915),
  }) async {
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

  Future<void> enterCredentialsAndSignIn(WidgetTester tester) async {
    // AUD-CRIT-03: LoginView fields start empty — enter credentials explicitly
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), 'owner@smartinventory.app');
    await tester.enterText(fields.at(1), 'SmartInv2026!');
    await tester.tap(find.text('Sign In Securely'));
    await tester.pumpAndSettle();
  }

  testWidgets('Full mobile user journey works cleanly in BOTH Light and Dark Mode', (
    WidgetTester tester,
  ) async {
    await pumpFullApp(tester);

    // 1. Login screen -> Enter credentials & Sign In
    expect(find.text('Welcome Back'), findsOneWidget);
    await enterCredentialsAndSignIn(tester);

    // 2. Workspace Selector -> Enter ACTIVE workspace
    expect(find.text('Select Workspace'), findsOneWidget);
    expect(find.text('Apex Cold-Chain Logistics'), findsOneWidget);
    expect(find.text('Harbor Depot (2025 Archive)'), findsOneWidget);
    await tester.tap(find.text('Enter Workspace'));
    await tester.pumpAndSettle();

    // 3. Dashboard loads KPIs and Alerts in Light Mode
    expect(find.text('Catalog SKUs'), findsOneWidget);
    expect(find.text('Low Stock'), findsOneWidget);
    expect(find.text('Quick Actions'), findsOneWidget);

    // 4. Toggle to Dark Mode via AppBar action and verify ThemeViewModel updates
    final contextBefore = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(contextBefore).brightness, Brightness.light);
    await tester.tap(find.byTooltip('Toggle Light / Dark Mode'));
    await tester.pumpAndSettle();
    final contextAfter = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(contextAfter).brightness, Brightness.dark);

    // 5. Navigate to Inventory tab & inspect Product Detail Sheet in Dark Mode
    await tester.tap(find.text('Inventory'));
    await tester.pumpAndSettle();
    expect(find.text('Products & Inventory'), findsOneWidget);
    expect(find.text('Sterile Saline Ampoule 10mL'), findsOneWidget);
    expect(find.text('Phosphate Buffer Powder'), findsOneWidget);

    await tester.tap(find.text('Sterile Saline Ampoule 10mL'));
    await tester.pumpAndSettle();
    expect(find.text('Units & Packaging (Group B Option B)'), findsOneWidget);
    expect(find.text('Unified Inventory Balances (Group A)'), findsOneWidget);
    Navigator.of(
      tester.element(find.text('Units & Packaging (Group B Option B)')),
    ).pop();
    await tester.pumpAndSettle();

    // 6. Navigate to Operations tab -> Transfers & History segments
    await tester.tap(find.text('Ops'));
    await tester.pumpAndSettle();
    expect(find.text('Inventory Operations'), findsOneWidget);
    await tester.tap(find.text('Transfers (1)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('TRF-2026-019'), findsOneWidget);

    await tester.tap(find.text('History (2)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('STOCKIN'), findsOneWidget);

    // 7. Navigate to Sync Monitor -> Sync Now (QA transport mode hidden by default per AUD-CRIT-03)
    await tester.tap(find.text('Sync'));
    await tester.pumpAndSettle();
    expect(find.text('Offline Sync & API Monitor'), findsOneWidget);
    expect(find.text('Transport Response Mode (QA Flag Only)'), findsNothing);
    await tester.tap(find.text('Sync Now'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sync cycle complete: 1 ACK'), findsOneWidget);

    // 8. Navigate to Workspace Admin -> verify QA role preview is hidden by default (AUD-CRIT-03)
    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    expect(find.text('Workspace & Governance'), findsOneWidget);
    expect(find.text('Three-Axis Lifecycle Status (D08)'), findsOneWidget);
    expect(find.text('Live RBAC Role Preview (QA Flag Enabled)'), findsNothing);

    await tester.tap(find.text('Team (5)'));
    await tester.pumpAndSettle();
    expect(find.text('Active Members (OPEN-WS-03 Option A)'), findsOneWidget);
    expect(find.text('Revoked Membership History (D02)'), findsOneWidget);

    await tester.tap(find.text('Audit & Alerts (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Independent Audit Log (D02)'), findsOneWidget);

    final themeVm = Provider.of<ThemeViewModel>(
      tester.element(find.byType(Scaffold).first),
      listen: false,
    );
    expect(themeVm.themeMode, ThemeMode.dark);
  });

  testWidgets('Responsive tablet layout (>= 720dp) switches to NavigationRail cleanly', (
    WidgetTester tester,
  ) async {
    await pumpFullApp(tester, surfaceSize: const Size(900, 1024));

    await enterCredentialsAndSignIn(tester);
    await tester.tap(find.text('Enter Workspace'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
  });
}
