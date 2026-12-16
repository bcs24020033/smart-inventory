import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_inventory/core/domain/rbac_policy.dart';
import 'package:smart_inventory/data/repositories/in_memory_inventory_repository.dart';
import 'package:smart_inventory/features/auth/login_view.dart';
import 'package:smart_inventory/features/shell/app_shell_view.dart';
import 'package:smart_inventory/features/workspace/workspace_admin_view.dart';
import 'package:smart_inventory/main.dart';
import 'package:smart_inventory/services/auth_service_impl.dart';
import 'package:smart_inventory/viewmodels/auth_workspace_viewmodel.dart';
import 'package:smart_inventory/viewmodels/theme_viewmodel.dart';

void main() {
  group('Flutter Mandatory Authentication: Registration & Guest Demo Mode', () {
    testWidgets(
      'LoginView Register tab validates mismatched passwords and creates a new account + workspace',
      (tester) async {
        final storage = InMemorySecureStorageService();
        final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);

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

        // Switch to Register mode
        await tester.tap(find.text('Register'));
        await tester.pumpAndSettle();

        expect(find.widgetWithText(TextField, 'Full Name'), findsOneWidget);
        expect(find.widgetWithText(TextField, 'Confirm Password'), findsOneWidget);

        // Mismatched passwords show inline error without authenticating
        await tester.enterText(
          find.widgetWithText(TextField, 'Full Name'),
          'Jordan Lee',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Work Email'),
          'jordan@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Password'),
          'SecurePass2026!',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Confirm Password'),
          'Different2026!',
        );

        await tester.ensureVisible(find.text('Create Account').last);
        await tester.tap(find.text('Create Account').last);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Password and Confirm Password must match'),
          findsOneWidget,
        );

        final ctx = tester.element(find.byType(LoginView));
        final authVm = Provider.of<AuthWorkspaceViewModel>(ctx, listen: false);
        expect(authVm.isAuthenticated, isFalse);

        // Matching passwords register and auto-enter personal workspace
        await tester.enterText(
          find.widgetWithText(TextField, 'Confirm Password'),
          'SecurePass2026!',
        );
        await tester.ensureVisible(find.text('Create Account').last);
        await tester.tap(find.text('Create Account').last);
        await tester.pumpAndSettle();

        expect(authVm.isAuthenticated, isTrue);
        expect(authVm.isGuest, isFalse);
        expect(authVm.activeWorkspace, isNotNull);
        expect(authVm.activeWorkspace!.name, "Jordan Lee's Workspace");
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Continue as Guest enters isolated read-only Demo Workspace, enforces RBAC read-only, and renders cleanly in Light & Dark modes',
      (tester) async {
        final storage = InMemorySecureStorageService();
        final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);

        await tester.pumpWidget(
          MultiProvider(
            providers: buildSmartInventoryProviders(
              secureStorage: storage,
              repository: repo,
              useLiveHttpTransport: false,
            ),
            child: const SmartInventoryApp(home: AppShellView()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Continue as Guest'), findsOneWidget);
        await tester.ensureVisible(find.text('Continue as Guest'));
        await tester.tap(find.text('Continue as Guest'));
        await tester.pumpAndSettle();

        final ctx = tester.element(find.byType(AppShellView));
        final authVm = Provider.of<AuthWorkspaceViewModel>(ctx, listen: false);
        expect(authVm.isAuthenticated, isTrue);
        expect(authVm.isGuest, isTrue);
        expect(authVm.isWorkspaceReadOnly, isTrue);
        expect(authVm.activeWorkspaceId, AuthServiceImpl.guestDemoWorkspaceId);

        // RBAC read-only enforcement for Guest
        expect(
          authVm.checkPermission(ConfirmedPermission.operationalRead).allowed,
          isTrue,
        );
        expect(
          authVm.checkPermission(ConfirmedPermission.disposalRequestSubmit).allowed,
          isFalse,
        );
        expect(
          authVm.checkPermission(ConfirmedPermission.auditLogRead).allowed,
          isFalse,
        );

        // Guest banner renders cleanly in Light & Dark modes
        expect(find.textContaining('Guest Demo Mode (Read-Only)'), findsOneWidget);

        final themeVm = Provider.of<ThemeViewModel>(ctx, listen: false);
        themeVm.setThemeMode(ThemeMode.dark);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'WorkspaceAdminView Account Settings hides Change Password for Guest and shows it for registered users',
      (tester) async {
        final storage = InMemorySecureStorageService();
        final repo = InMemoryInventoryRepository(includeSeedDemoQueue: false);

        await tester.pumpWidget(
          MultiProvider(
            providers: buildSmartInventoryProviders(
              secureStorage: storage,
              repository: repo,
              useLiveHttpTransport: false,
            ),
            child: const SmartInventoryApp(
              home: Scaffold(body: WorkspaceAdminView()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final ctx = tester.element(find.byType(WorkspaceAdminView));
        final authVm = Provider.of<AuthWorkspaceViewModel>(ctx, listen: false);

        // Guest sees Create Account / Sign In, NOT Change Password
        await authVm.continueAsGuest();
        await tester.pumpAndSettle();
        expect(find.text('Account & Security Settings'), findsOneWidget);
        expect(find.text('Change Password'), findsNothing);
        expect(find.text('Create Account / Sign In'), findsOneWidget);

        // Registered user sees Change Password
        await authVm.signOut();
        await authVm.register(
          fullName: 'Samira Patel',
          email: 'samira@example.com',
          password: 'Password2026!',
          confirmPassword: 'Password2026!',
        );
        await tester.pumpAndSettle();
        expect(find.text('Change Password'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
