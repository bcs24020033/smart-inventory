import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/main.dart';
import 'package:smart_inventory/services/auth_service_impl.dart';
import 'package:smart_inventory/services/secure_storage_service.dart';
import 'package:smart_inventory/viewmodels/theme_viewmodel.dart';
import 'package:smart_inventory/views/home/foundation_home_view.dart';

void main() {
  testWidgets('FoundationHomeView renders Liquid Glass design system cleanly', (
    WidgetTester tester,
  ) async {
    final mockStorage = InMemorySecureStorageService();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ISecureStorageService>.value(value: mockStorage),
          ChangeNotifierProvider<ThemeViewModel>(
            create: (_) => ThemeViewModel(secureStorage: mockStorage),
          ),
        ],
        child: const SmartInventoryApp(home: FoundationHomeView()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Smart Inventory Foundation'), findsOneWidget);
    expect(find.text('Liquid Glass UI System'), findsOneWidget);
  });

  testWidgets('SmartInventoryApp boots into Liquid Glass LoginView when unauthenticated', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: buildSmartInventoryProviders(
          secureStorage: InMemorySecureStorageService(),
        ),
        child: const SmartInventoryApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Sign In Securely'), findsOneWidget);
  });
}
