import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/domain/rbac_policy.dart';
import 'package:smart_inventory/data/repositories/in_memory_inventory_repository.dart';
import 'package:smart_inventory/main.dart';
import 'package:smart_inventory/services/auth_service_impl.dart';
import 'package:smart_inventory/services/http_rest_api_service.dart';
import 'package:smart_inventory/viewmodels/inventory_viewmodel.dart';

void main() {
  test(
    'InventoryViewModel Expiring/QA filter isolates batch-alerted products and prioritizes Expired > Quarantined > Soonest',
    () async {
      final repo = InMemoryInventoryRepository();
      final invVm = InventoryViewModel(repository: repo);
      await invVm.bindWorkspace('ws_apex');

      final alertedProducts = invVm.productsWithBatchAlerts;
      expect(alertedProducts, isNotEmpty);

      invVm.setFilterMode(InventoryFilterMode.expiringSoon);
      expect(
        invVm.filteredProducts.map((p) => p.id).toSet(),
        equals(alertedProducts.map((p) => p.id).toSet()),
      );

      // Add an already-expired batch to verify Expired outranks Quarantined & Expiring Soon
      final targetProductId = alertedProducts.first.id;
      await repo.createBatch(
        workspaceId: 'ws_apex',
        productId: targetProductId,
        batchNumber: 'LOT-EXPIRED-TEST',
        expiryDate: DateTime.now().toUtc().subtract(const Duration(days: 5)),
        actorDisplayName: 'Owner',
        actorRole: WorkspaceRole.owner,
      );
      await invVm.refresh();

      final mostUrgent = invVm.mostUrgentAlertBatch(targetProductId);
      expect(mostUrgent, isNotNull);
      expect(mostUrgent!.batchNumber, 'LOT-EXPIRED-TEST');
      expect(mostUrgent.isExpired(DateTime.now().toUtc()), isTrue);
    },
  );

  testWidgets(
    'Dashboard batch alert click-through & InventoryView Expiring/QA filter show FEFO urgency badges with zero overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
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

      // Sign into ws_apex (seeded with expiring & quarantined batches)
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'owner@smartinventory.app');
      await tester.enterText(fields.at(1), 'SmartInv2026!');
      await tester.tap(find.text('Sign In Securely'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enter Workspace'));
      await tester.pumpAndSettle();

      // Verify Dashboard renders urgency copy (Expired / Expires today / Expires in / Quarantined)
      final dashboardBatchAlert = find.textContaining(
        RegExp(r'Expired \(|Expires today|Expires in \d+d|Quarantined'),
      );
      await tester.scrollUntilVisible(
        dashboardBatchAlert,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      // Scroll a bit further so the alert card sits well above the floating glass nav bar
      await tester.drag(
        find.byType(Scrollable).first,
        const Offset(0, -260),
      );
      await tester.pumpAndSettle();
      expect(dashboardBatchAlert, findsWidgets);

      // Tapping a Dashboard batch alert navigates to Inventory with Expiring/QA filter active
      await tester.tap(dashboardBatchAlert.first);
      await tester.pumpAndSettle();

      final invVm = Provider.of<InventoryViewModel>(
        tester.element(find.text('Products & Inventory')),
        listen: false,
      );
      expect(invVm.filterMode, InventoryFilterMode.expiringSoon);

      // Ensure the horizontal Expiring / QA filter chip is visible and tappable
      final expiringFilter = find.textContaining('Expiring / QA');
      expect(expiringFilter, findsOneWidget);
      await tester.ensureVisible(expiringFilter);
      await tester.pumpAndSettle();
      await tester.tap(expiringFilter);
      await tester.pumpAndSettle();

      // At least one product with an expiration/QA alert chip should be shown
      expect(find.byType(ChoiceChip), findsWidgets);
      expect(
        find.textContaining(
          RegExp(r'Expired Lot|Quarantined|Exp in|Expires Today'),
        ),
        findsWidgets,
      );
    },
  );
}
