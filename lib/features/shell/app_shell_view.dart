/// Responsive Application Root Shell with Auth/Workspace Gate, Adaptive
/// Bottom Navigation Bar (Compact) & Navigation Rail (Tablet/Desktop).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/glass_theme.dart';
import '../../viewmodels/auth_workspace_viewmodel.dart';
import '../../viewmodels/inventory_viewmodel.dart';
import '../../viewmodels/operations_viewmodel.dart';
import '../../viewmodels/sync_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../../views/components/glass_ui_kit.dart';
import '../admin/mobile_admin_console_view.dart';
import '../auth/login_view.dart';
import '../dashboard/dashboard_view.dart';
import '../inventory/inventory_view.dart';
import '../operations/operations_view.dart';
import '../sync/sync_monitor_view.dart';
import '../workspace/workspace_admin_view.dart';
import '../workspace/workspace_selector_view.dart';

class AppShellView extends StatefulWidget {
  const AppShellView({super.key});

  @override
  State<AppShellView> createState() => _AppShellViewState();
}

class _AppShellViewState extends State<AppShellView> {
  int _selectedIndex = 0;
  String? _lastBoundWorkspaceId;
  StreamSubscription<SyncNotificationEvent>? _notifSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthWorkspaceViewModel>().bootstrapSession();
      final syncVm = context.read<SyncViewModel>();
      // D25: Recover stale PROCESSING sync ops on startup (never resets FAILED)
      syncVm.recoverStaleOnStartup();
      _notifSub = syncVm.notificationEvents.listen((event) {
        if (!mounted) return;
        final messenger = ScaffoldMessenger.maybeOf(context);
        if (messenger == null) return;
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: event.isWarning
                ? AppColors.warningOrange
                : AppColors.primaryBlue,
            content: Text('${event.title}: ${event.body}'),
            duration: const Duration(seconds: 3),
          ),
        );
      });
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
  }

  void _syncWorkspaceBindings(String? workspaceId) {
    if (_lastBoundWorkspaceId == workspaceId) return;
    _lastBoundWorkspaceId = workspaceId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<InventoryViewModel>().bindWorkspace(workspaceId);
      context.read<OperationsViewModel>().bindWorkspace(workspaceId);
      context.read<SyncViewModel>().bindWorkspace(workspaceId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthWorkspaceViewModel>();
    final syncVm = context.watch<SyncViewModel>();
    final themeVm = context.watch<ThemeViewModel>();

    if (authVm.isBootstrapping) {
      return const GlassScaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!authVm.isAuthenticated) {
      _syncWorkspaceBindings(null);
      return const LoginView();
    }

    final ws = authVm.activeWorkspace;
    if (ws == null) {
      _syncWorkspaceBindings(null);
      return const WorkspaceSelectorView();
    }

    // Architecture A: Dedicated Admin Login (port 4001 / smart-inventory-admin)
    // renders the isolated, role-gated Mobile Administrator Console.
    if (authVm.isAdminSession) {
      _syncWorkspaceBindings(null);
      return const MobileAdminConsoleView();
    }

    _syncWorkspaceBindings(ws.id);

    final destinations = <GlassNavDestination>[
      const GlassNavDestination(
        label: 'Home',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
      ),
      const GlassNavDestination(
        label: 'Inventory',
        icon: Icons.inventory_2_outlined,
        selectedIcon: Icons.inventory_2_rounded,
      ),
      const GlassNavDestination(
        label: 'Ops',
        icon: Icons.swap_horiz_outlined,
        selectedIcon: Icons.swap_horiz_rounded,
      ),
      GlassNavDestination(
        label: 'Sync',
        icon: Icons.sync_outlined,
        selectedIcon: Icons.sync_rounded,
        badgeCount: syncVm.pendingCount + syncVm.issueCount,
      ),
      GlassNavDestination(
        label: 'Admin',
        icon: Icons.admin_panel_settings_outlined,
        selectedIcon: Icons.admin_panel_settings_rounded,
        badgeCount: authVm.unreadNotificationCount,
      ),
    ];

    final pages = <Widget>[
      DashboardView(onNavigateTab: (i) => setState(() => _selectedIndex = i)),
      const InventoryView(),
      const OperationsView(),
      const SyncMonitorView(),
      const WorkspaceAdminView(),
    ];

    final brightness = Theme.of(context).brightness;
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 720;
    final isGuest = authVm.isGuest;

    final activePage = Column(
      children: [
        if (isGuest)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: GlassErrorBanner(
              isWarning: true,
              message:
                  'Guest Demo Mode (Read-Only): Exploring isolated sample inventory.',
              onRetry: authVm.signOut,
              retryLabel: 'Sign In',
            ),
          ),
        Expanded(
          child: IndexedStack(index: _selectedIndex, children: pages),
        ),
      ],
    );

    return GlassScaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ws.name, overflow: TextOverflow.ellipsis),
            Text(
              isGuest
                  ? '${ws.code} • GUEST (READ-ONLY)'
                  : '${ws.code} • ${authVm.effectiveRole.name.toUpperCase()}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
        actions: [
          if (isGuest)
            TextButton.icon(
              onPressed: authVm.signOut,
              icon: const Icon(Icons.login_rounded, size: 16),
              label: const Text('Sign In'),
            )
          else
            IconButton(
              tooltip: 'Switch Workspace',
              icon: const Icon(Icons.apartment_rounded),
              onPressed: authVm.clearActiveWorkspace,
            ),
          IconButton(
            tooltip: 'Toggle Light / Dark Mode',
            icon: Icon(
              brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            onPressed: () => themeVm.toggleLightDark(brightness),
          ),
        ],
      ),
      body: useRail
          ? Row(
              children: [
                Container(
                  color: GlassThemeData.ofBrightness(brightness).surfaceColor,
                  child: NavigationRail(
                    backgroundColor: Colors.transparent,
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: (i) =>
                        setState(() => _selectedIndex = i),
                    labelType: NavigationRailLabelType.all,
                    selectedIconTheme: IconThemeData(
                      color: AppColors.primaryFor(brightness),
                    ),
                    destinations: destinations
                        .map(
                          (d) => NavigationRailDestination(
                            icon: d.badgeCount > 0
                                ? Badge.count(
                                    count: d.badgeCount,
                                    child: Icon(d.icon),
                                  )
                                : Icon(d.icon),
                            selectedIcon: d.badgeCount > 0
                                ? Badge.count(
                                    count: d.badgeCount,
                                    child: Icon(d.selectedIcon),
                                  )
                                : Icon(d.selectedIcon),
                            label: Text(d.label),
                          ),
                        )
                        .toList(),
                  ),
                ),
                Expanded(child: activePage),
              ],
            )
          : activePage,
      bottomNavigationBar: useRail
          ? null
          : GlassBottomNavBar(
              currentIndex: _selectedIndex,
              onTap: (i) => setState(() => _selectedIndex = i),
              destinations: destinations,
            ),
    );
  }
}
