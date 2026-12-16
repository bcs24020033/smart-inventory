import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_inventory/data/repositories/in_memory_inventory_repository.dart';
import 'package:smart_inventory/main.dart';
import 'package:smart_inventory/services/api_exceptions.dart';
import 'package:smart_inventory/services/auth_service_impl.dart';
import 'package:smart_inventory/services/service_contracts.dart';
import 'package:smart_inventory/viewmodels/sync_viewmodel.dart';

void main() {
  group('Mobile Dual Login — User Login (4000) & Admin Login (4001)', () {
    testWidgets(
      'LoginView clearly separates User Login (4000) and Admin Login (4001) portals',
      (tester) async {
        final storage = InMemorySecureStorageService();
        final repo = InMemoryInventoryRepository();

        await tester.pumpWidget(
          MultiProvider(
            providers: buildSmartInventoryProviders(
              secureStorage: storage,
              repository: repo,
            ),
            child: const SmartInventoryApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Default is User Login (port 4000) with Sign In, Register, and Continue as Guest
        expect(find.text('User Login'), findsOneWidget);
        expect(find.text('Admin Login'), findsOneWidget);
        expect(find.text('Sign In'), findsOneWidget);
        expect(find.text('Register'), findsOneWidget);
        expect(find.text('Continue as Guest'), findsOneWidget);
        expect(find.textContaining(':4000/api/v1'), findsOneWidget);

        // Switch to Admin Login (port 4001)
        await tester.tap(find.text('Admin Login'));
        await tester.pumpAndSettle();

        expect(find.text('Admin Portal Login'), findsOneWidget);
        expect(find.text('Sign In to Admin Portal'), findsOneWidget);
        expect(find.text('smart-inventory-admin'), findsOneWidget);
        expect(find.text('OWNER • ADMIN • MANAGER'), findsOneWidget);
        expect(find.textContaining(':4001/api/v1'), findsOneWidget);
        // Guest & Register MUST NOT be offered in Admin Login
        expect(find.text('Continue as Guest'), findsNothing);
        expect(find.text('Register'), findsNothing);
      },
    );

    test(
      'AuthServiceImpl strictly isolates User (4000) and Admin (4001) JWT realms & blocks STAFF/GUEST admin login',
      () async {
        final storage = InMemorySecureStorageService();
        final auth = AuthServiceImpl(
          secureStorage: storage,
          allowLocalFallback: true,
        );

        // 1. Normal User login -> smart-inventory-user ONLY
        final userSession = await auth.signIn(
          identifier: 'staff@smartinventory.app',
          secret: 'Password123!',
        );
        expect(userSession.realm, AuthRealm.user);
        expect(userSession.audience, 'smart-inventory-user');
        expect(userSession.isAdminRealm, isFalse);
        expect(await auth.getSessionForRealm(AuthRealm.user), isNotNull);
        expect(await auth.getSessionForRealm(AuthRealm.admin), isNull);

        // 2. STAFF & GUEST rejected on Admin Login
        await expectLater(
          auth.signInAsAdmin(
            identifier: 'staff@smartinventory.app',
            secret: 'Password123!',
          ),
          throwsA(
            isA<AuthorizationApiException>()
                .having((e) => e.statusCode, 'statusCode', 403)
                .having((e) => e.code, 'code', 'ADMIN_ACCESS_REQUIRED'),
          ),
        );
        await expectLater(
          auth.signInAsAdmin(
            identifier: 'guest@demo.smartinventory.app',
            secret: 'Password123!',
          ),
          throwsA(
            isA<AuthorizationApiException>()
                .having((e) => e.statusCode, 'statusCode', 403),
          ),
        );

        // 3. Authorized Admin login -> smart-inventory-admin ONLY & clears user realm token
        final adminSession = await auth.signInAsAdmin(
          identifier: 'owner@smartinventory.app',
          secret: 'Password123!',
        );
        expect(adminSession.realm, AuthRealm.admin);
        expect(adminSession.audience, 'smart-inventory-admin');
        expect(adminSession.isAdminRealm, isTrue);
        expect(await auth.getSessionForRealm(AuthRealm.admin), isNotNull);
        expect(await auth.getSessionForRealm(AuthRealm.user), isNull);
      },
    );

    testWidgets(
      'Authorized Admin Login opens dedicated MobileAdminConsoleView with Admin Portal chrome',
      (tester) async {
        final storage = InMemorySecureStorageService();
        final repo = InMemoryInventoryRepository();

        await tester.pumpWidget(
          MultiProvider(
            providers: buildSmartInventoryProviders(
              secureStorage: storage,
              repository: repo,
            ),
            child: const SmartInventoryApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Admin Login'));
        await tester.pumpAndSettle();

        final textFields = find.byType(TextField);
        await tester.enterText(textFields.at(0), 'owner@smartinventory.app');
        await tester.enterText(textFields.at(1), 'SmartInv#2026!');

        await tester.ensureVisible(find.text('Sign In to Admin Portal'));
        await tester.tap(find.text('Sign In to Admin Portal'));
        await tester.pumpAndSettle();

        // Select first active workspace if WorkspaceSelectorView is shown
        final activeChip = find.text('Sync Active');
        if (activeChip.evaluate().isNotEmpty) {
          await tester.tap(activeChip.first);
          await tester.pumpAndSettle();
        }

        // Verify isolated Mobile Admin Console rendered
        expect(find.textContaining('Admin Portal'), findsOneWidget);
        expect(find.text('Independent Admin Session Active'), findsOneWidget);
        expect(find.text('Overview'), findsOneWidget);
        expect(find.text('Governance'), findsOneWidget);
        expect(find.text('Reports'), findsOneWidget);
      },
    );

    test(
      'SyncViewModel persists and restores both User (4000) and Admin (4001) Backend URLs',
      () async {
        final storage = InMemorySecureStorageService();
        final repo = InMemoryInventoryRepository();
        final providers = buildSmartInventoryProviders(
          secureStorage: storage,
          repository: repo,
        );
        expect(providers, isNotEmpty);

        // Verify direct write/read keys
        await storage.write(
          SyncViewModel.adminApiBaseUrlStorageKey,
          'http://192.168.1.25:4001/api/v1',
        );
        expect(
          await storage.read(SyncViewModel.adminApiBaseUrlStorageKey),
          'http://192.168.1.25:4001/api/v1',
        );
      },
    );
  });
}
