/// Dedicated Mobile Administrator Console (Port 4001 • `smart-inventory-admin`).
/// Rendered exclusively when authenticated through Admin Login on the
/// Independent Admin Backend with an authorized OWNER, ADMIN, or MANAGER role.
/// Preserves the Liquid Glass UI kit, Light/Dark mode, and Phone/Tablet layout.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/domain/lifecycle_models.dart';
import '../../core/domain/rbac_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/glass_theme.dart';
import '../../models/domain_entities.dart';
import '../../viewmodels/admin_portal_viewmodel.dart';
import '../../viewmodels/auth_workspace_viewmodel.dart';
import '../../viewmodels/sync_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../../views/components/glass_button.dart';
import '../../views/components/glass_card.dart';
import '../../views/components/glass_ui_kit.dart';
import '../../views/components/status_chip.dart';
import '../sync/sync_monitor_view.dart';

class MobileAdminConsoleView extends StatefulWidget {
  const MobileAdminConsoleView({super.key});

  @override
  State<MobileAdminConsoleView> createState() => _MobileAdminConsoleViewState();
}

class _MobileAdminConsoleViewState extends State<MobileAdminConsoleView> {
  int _tabIndex = 0;
  String? _boundWorkspaceId;
  String _auditFilter = '';
  String? _lastCsvPreview;
  String? _lastCsvPath;

  void _ensureBound(
    AuthWorkspaceViewModel authVm,
    AdminPortalViewModel adminVm,
  ) {
    final wsId = authVm.activeWorkspace?.id;
    if (_boundWorkspaceId == wsId) return;
    _boundWorkspaceId = wsId;
    final canReadGov =
        authVm.effectiveRole == WorkspaceRole.owner ||
        authVm.effectiveRole == WorkspaceRole.admin;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      adminVm.bindWorkspace(wsId, canReadGovernance: canReadGov);
    });
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthWorkspaceViewModel>();
    final adminVm = context.watch<AdminPortalViewModel>();
    final syncVm = context.watch<SyncViewModel>();
    final themeVm = context.watch<ThemeViewModel>();
    final ws = authVm.activeWorkspace;
    if (ws == null) return const SizedBox.shrink();

    _ensureBound(authVm, adminVm);

    final role = authVm.effectiveRole;
    final isOwner = role == WorkspaceRole.owner;
    final isOwnerOrAdmin =
        role == WorkspaceRole.owner || role == WorkspaceRole.admin;
    final brightness = Theme.of(context).brightness;
    final useRail = MediaQuery.sizeOf(context).width >= 720;

    // Role-gated destinations: MANAGER sees Overview + Inventory/FEFO + Reports;
    // OWNER & ADMIN additionally see Governance (Users/Roles/Status) and Audit Logs.
    final destinations = <GlassNavDestination>[
      const GlassNavDestination(
        label: 'Overview',
        icon: Icons.admin_panel_settings_outlined,
        selectedIcon: Icons.admin_panel_settings_rounded,
      ),
      const GlassNavDestination(
        label: 'Inventory',
        icon: Icons.inventory_2_outlined,
        selectedIcon: Icons.inventory_2_rounded,
      ),
      if (isOwnerOrAdmin)
        const GlassNavDestination(
          label: 'Governance',
          icon: Icons.manage_accounts_outlined,
          selectedIcon: Icons.manage_accounts_rounded,
        ),
      const GlassNavDestination(
        label: 'Reports',
        icon: Icons.fact_check_outlined,
        selectedIcon: Icons.fact_check_rounded,
      ),
    ];

    final safeIndex = _tabIndex.clamp(0, destinations.length - 1);

    final pages = <Widget>[
      _AdminOverviewTab(
        ws: ws,
        role: role,
        authVm: authVm,
        adminVm: adminVm,
        syncVm: syncVm,
        isOwnerOrAdmin: isOwnerOrAdmin,
      ),
      _AdminInventoryAndCatalogTab(
        adminVm: adminVm,
        canManageCatalog: isOwnerOrAdmin || role == WorkspaceRole.manager,
      ),
      if (isOwnerOrAdmin)
        _AdminGovernanceTab(
          ws: ws,
          adminVm: adminVm,
          isOwner: isOwner,
          isOwnerOrAdmin: isOwnerOrAdmin,
        ),
      _AdminAuditAndReportsTab(
        adminVm: adminVm,
        isOwnerOrAdmin: isOwnerOrAdmin,
        auditFilter: _auditFilter,
        onAuditFilterChanged: (v) => setState(() => _auditFilter = v),
        lastCsvPath: _lastCsvPath,
        lastCsvPreview: _lastCsvPreview,
        onExportResult: (path, preview) => setState(() {
          _lastCsvPath = path;
          _lastCsvPreview = preview;
        }),
      ),
    ];

    final bodyContent = Column(
      children: [
        if (adminVm.errorMessage != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: GlassErrorBanner(
              message: adminVm.errorMessage!,
              onDismiss: adminVm.clearMessages,
              onRetry: () =>
                  adminVm.refreshAll(canReadGovernance: isOwnerOrAdmin),
            ),
          ),
        if (adminVm.statusMessage != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: GlassErrorBanner(
              isWarning: false,
              message: adminVm.statusMessage!,
              onDismiss: adminVm.clearMessages,
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () =>
                adminVm.refreshAll(canReadGovernance: isOwnerOrAdmin),
            child: IndexedStack(index: safeIndex, children: pages),
          ),
        ),
      ],
    );

    return GlassScaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Admin Portal • ${ws.name}', overflow: TextOverflow.ellipsis),
            Text(
              '${role.name.toUpperCase()} • ${authVm.authAudience} • Port 4001',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Admin Data',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                adminVm.refreshAll(canReadGovernance: isOwnerOrAdmin),
          ),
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
          IconButton(
            tooltip: 'Sign Out Admin',
            icon: const Icon(Icons.logout_rounded),
            onPressed: authVm.signOut,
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
                    selectedIndex: safeIndex,
                    onDestinationSelected: (i) =>
                        setState(() => _tabIndex = i),
                    labelType: NavigationRailLabelType.all,
                    selectedIconTheme: IconThemeData(
                      color: AppColors.primaryFor(brightness),
                    ),
                    destinations: destinations
                        .map(
                          (d) => NavigationRailDestination(
                            icon: Icon(d.icon),
                            selectedIcon: Icon(d.selectedIcon),
                            label: Text(d.label),
                          ),
                        )
                        .toList(),
                  ),
                ),
                Expanded(child: bodyContent),
              ],
            )
          : bodyContent,
      bottomNavigationBar: useRail
          ? null
          : GlassBottomNavBar(
              currentIndex: safeIndex,
              onTap: (i) => setState(() => _tabIndex = i),
              destinations: destinations,
            ),
    );
  }
}

class _AdminOverviewTab extends StatelessWidget {
  final WorkspaceSummary ws;
  final WorkspaceRole role;
  final AuthWorkspaceViewModel authVm;
  final AdminPortalViewModel adminVm;
  final SyncViewModel syncVm;
  final bool isOwnerOrAdmin;

  const _AdminOverviewTab({
    required this.ws,
    required this.role,
    required this.authVm,
    required this.adminVm,
    required this.syncVm,
    required this.isOwnerOrAdmin,
  });

  @override
  Widget build(BuildContext context) {
    final kpis = adminVm.dashboard['kpis'] is Map
        ? Map<String, dynamic>.from(adminVm.dashboard['kpis'] as Map)
        : const <String, dynamic>{};
    final gov = adminVm.overview['governance'] is Map
        ? Map<String, dynamic>.from(adminVm.overview['governance'] as Map)
        : const <String, dynamic>{};

    return ListView(
      padding: AppSpacing.paddingMd,
      children: [
        GlassCard(
          padding: AppSpacing.paddingMd,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified_user_rounded),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Independent Admin Session Active',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  StatusChip(
                    label: role.name.toUpperCase(),
                    type: StatusChipType.info,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Administrator: ${authVm.currentUser.displayName} (${authVm.currentUser.email})\n'
                'Audience: ${authVm.authAudience}\n'
                'Admin Endpoint: ${syncVm.configuredAdminApiBaseUrl}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  const StatusChip(
                    label: 'JWT Isolated',
                    type: StatusChipType.fresh,
                    icon: Icons.shield_outlined,
                  ),
                  StatusChip(
                    label: 'Workspace: ${ws.operationalState.name.toUpperCase()}',
                    type: ws.operationalState == WorkspaceOperationalState.active
                        ? StatusChipType.fresh
                        : StatusChipType.warning,
                  ),
                  TextButton.icon(
                    onPressed: () => showApiUrlConfigSheet(context, syncVm),
                    icon: const Icon(Icons.dns_outlined, size: 16),
                    label: const Text('Server Endpoints'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const GlassSectionHeader(
          title: 'Administrative Oversight KPIs',
          subtitle: 'Live metrics from Independent Admin Backend (Port 4001)',
        ),
        const SizedBox(height: AppSpacing.sm),
        if (adminVm.isLoading && kpis.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          )
        else
          Builder(
            builder: (context) {
              final rawExpiring = adminVm.dashboard['expiringBatches'];
              final todayUtc = DateTime.now().toUtc();
              final todayStr = todayUtc.toIso8601String().substring(0, 10);
              var expiredCount = 0;
              var expiringSoonCount = 0;
              if (rawExpiring is List) {
                for (final item in rawExpiring.whereType<Map>()) {
                  final exp = item['expiry_date']?.toString() ?? '';
                  if (exp.isNotEmpty && exp.compareTo(todayStr) < 0) {
                    expiredCount++;
                  } else if (exp.isNotEmpty) {
                    expiringSoonCount++;
                  }
                }
              } else {
                expiringSoonCount =
                    (kpis['expiringBatchCount'] as num?)?.toInt() ?? 0;
              }
              final lowStockCount =
                  (kpis['lowStockCount'] as num?)?.toInt() ?? 0;
              return Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _AdminKpiTile(
                    label: 'Products (SKUs)',
                    value: '${kpis['totalProducts'] ?? adminVm.products.length}',
                    icon: Icons.category_outlined,
                  ),
                  _AdminKpiTile(
                    label: 'Warehouses',
                    value:
                        '${kpis['totalWarehouses'] ?? adminVm.warehouses.length}',
                    icon: Icons.warehouse_outlined,
                  ),
                  _AdminKpiTile(
                    label: 'Low Stock',
                    value: '$lowStockCount',
                    icon: Icons.inventory_outlined,
                    highlightWarning: lowStockCount > 0,
                  ),
                  _AdminKpiTile(
                    label: 'Expiring Soon',
                    value: '$expiringSoonCount',
                    icon: Icons.schedule_rounded,
                    highlightWarning: expiringSoonCount > 0,
                  ),
                  _AdminKpiTile(
                    label: 'Expired Batches',
                    value: '$expiredCount',
                    icon: Icons.warning_amber_rounded,
                    highlightWarning: expiredCount > 0,
                  ),
                  if (isOwnerOrAdmin) ...[
                    _AdminKpiTile(
                      label: 'Active Members',
                      value:
                          '${gov['activeMembers'] ?? adminVm.members.length}',
                      icon: Icons.group_outlined,
                    ),
                    _AdminKpiTile(
                      label: 'Audit Events',
                      value:
                          '${gov['auditLogCount'] ?? adminVm.auditLogs.length}',
                      icon: Icons.history_edu_outlined,
                    ),
                  ],
                ],
              );
            },
          ),
      ],
    );
  }
}

class _AdminKpiTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool highlightWarning;

  const _AdminKpiTile({
    required this.label,
    required this.value,
    required this.icon,
    this.highlightWarning = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 162,
      child: GlassCard(
        padding: AppSpacing.paddingMd,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 20,
              color: highlightWarning ? AppColors.warningOrange : null,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}

class _AdminInventoryAndCatalogTab extends StatefulWidget {
  final AdminPortalViewModel adminVm;
  final bool canManageCatalog;

  const _AdminInventoryAndCatalogTab({
    required this.adminVm,
    required this.canManageCatalog,
  });

  @override
  State<_AdminInventoryAndCatalogTab> createState() =>
      _AdminInventoryAndCatalogTabState();
}

class _AdminInventoryAndCatalogTabState
    extends State<_AdminInventoryAndCatalogTab> {
  int _subTab = 0;

  Future<void> _showCreateWarehouseDialog(BuildContext context) async {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Warehouse (Admin)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(labelText: 'Code (e.g. WH-02)'),
            ),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Warehouse Name'),
            ),
            TextField(
              controller: addrCtrl,
              decoration: const InputDecoration(labelText: 'Address'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final err = await widget.adminVm.createWarehouse(
                code: codeCtrl.text,
                name: nameCtrl.text,
                address: addrCtrl.text,
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                if (err != null) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(err)));
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
    codeCtrl.dispose();
    nameCtrl.dispose();
    addrCtrl.dispose();
  }

  Future<void> _showCreateProductDialog(BuildContext context) async {
    final skuCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final defaultUom = widget.adminVm.uoms.isNotEmpty
        ? (widget.adminVm.uoms.first['id'] as String? ?? 'uom_ea')
        : 'uom_ea';
    var expirable = true;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Add Product (Admin)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: skuCtrl,
                decoration: const InputDecoration(labelText: 'SKU'),
              ),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Product Name'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Track Expiration (FEFO)'),
                value: expirable,
                onChanged: (v) => setDlg(() => expirable = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final err = await widget.adminVm.createProduct(
                  sku: skuCtrl.text,
                  name: nameCtrl.text,
                  baseUnitId: defaultUom,
                  isExpirable: expirable,
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  if (err != null) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(err)));
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    skuCtrl.dispose();
    nameCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.adminVm;
    return ListView(
      padding: AppSpacing.paddingMd,
      children: [
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: 0,
              label: Text('Stock (${vm.balances.length})'),
            ),
            ButtonSegment(
              value: 1,
              label: Text('FEFO (${vm.batches.length})'),
            ),
            ButtonSegment(
              value: 2,
              label: Text('Catalog (${vm.products.length})'),
            ),
            ButtonSegment(
              value: 3,
              label: Text('Sites (${vm.warehouses.length})'),
            ),
          ],
          selected: {_subTab},
          onSelectionChanged: (s) => setState(() => _subTab = s.first),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_subTab == 0)
          ...vm.balances.isEmpty
              ? [
                  const GlassCard(
                    padding: AppSpacing.paddingMd,
                    child: Text('No stock balances recorded in this workspace.'),
                  ),
                ]
              : vm.balances.map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: GlassCard(
                      padding: AppSpacing.paddingMd,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${b['product_name'] ?? b['sku'] ?? 'Item'}',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  'SKU: ${b['sku'] ?? '-'} • Loc: ${b['location_name'] ?? b['location_id'] ?? '-'}',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                          StatusChip(
                            label:
                                'Avail: ${((num.tryParse('${b['available_quantity_scaled'] ?? b['on_hand_quantity_scaled'] ?? 0}') ?? 0) / 1000000).toStringAsFixed(2)} ${b['base_unit_code'] ?? ''}'.trim(),
                            type: StatusChipType.info,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        if (_subTab == 1)
          ...vm.batches.isEmpty
              ? [
                  const GlassCard(
                    padding: AppSpacing.paddingMd,
                    child: Text('No physical batches tracked yet.'),
                  ),
                ]
              : vm.batches.map((b) {
                  final expiryStr = b['expiry_date'] as String?;
                  final expiry = expiryStr != null
                      ? DateTime.tryParse(expiryStr)
                      : null;
                  final daysLeft = expiry
                      ?.difference(DateTime.now().toUtc())
                      .inDays;
                  final chipType = daysLeft == null
                      ? StatusChipType.info
                      : daysLeft < 0
                      ? StatusChipType.danger
                      : daysLeft <= 30
                      ? StatusChipType.warning
                      : StatusChipType.fresh;
                  final chipLabel = daysLeft == null
                      ? 'NO EXPIRY'
                      : daysLeft < 0
                      ? 'EXPIRED (${daysLeft.abs()}d ago)'
                      : 'FEFO ${daysLeft}d left';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: GlassCard(
                      padding: AppSpacing.paddingMd,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Lot ${b['batch_number'] ?? b['lot_number'] ?? b['id']}',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  'Product: ${b['product_name'] ?? b['product_id'] ?? '-'} • Exp: ${expiryStr ?? 'N/A'}',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                          StatusChip(label: chipLabel, type: chipType),
                        ],
                      ),
                    ),
                  );
                }),
        if (_subTab == 2) ...[
          if (widget.canManageCatalog)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: GlassButton(
                label: 'Add Product to Catalog',
                icon: Icons.add_box_outlined,
                onPressed: () => _showCreateProductDialog(context),
              ),
            ),
          if (vm.products.isEmpty)
            const GlassCard(
              padding: AppSpacing.paddingMd,
              child: Text('No products in catalog yet.'),
            )
          else
            ...vm.products.map(
              (p) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: GlassCard(
                  padding: AppSpacing.paddingMd,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${p['name'] ?? 'Product'}',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              'SKU: ${p['sku'] ?? '-'} • Status: ${p['status'] ?? 'ACTIVE'}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      StatusChip(
                        label: p['batch_tracking_enabled'] == 1 ||
                                p['batch_tracking_enabled'] == true
                            ? 'FEFO'
                            : 'STD',
                        type: StatusChipType.info,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
        if (_subTab == 3) ...[
          if (widget.canManageCatalog)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: GlassButton(
                label: 'Add Warehouse',
                icon: Icons.add_business_outlined,
                onPressed: () => _showCreateWarehouseDialog(context),
              ),
            ),
          if (vm.warehouses.isEmpty)
            const GlassCard(
              padding: AppSpacing.paddingMd,
              child: Text('No warehouses configured.'),
            )
          else
            ...vm.warehouses.map(
              (w) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: GlassCard(
                  padding: AppSpacing.paddingMd,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${w['name'] ?? 'Warehouse'} (${w['code'] ?? '-'})',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              '${w['address'] ?? 'No address set'}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      StatusChip(
                        label: '${w['status'] ?? 'ACTIVE'}',
                        type: StatusChipType.fresh,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _AdminGovernanceTab extends StatelessWidget {
  final WorkspaceSummary ws;
  final AdminPortalViewModel adminVm;
  final bool isOwner;
  final bool isOwnerOrAdmin;

  const _AdminGovernanceTab({
    required this.ws,
    required this.adminVm,
    required this.isOwner,
    required this.isOwnerOrAdmin,
  });

  Future<void> _showInviteDialog(BuildContext context) async {
    final emailCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    var role = 'STAFF';
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Invite Member (Audited)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Display Name'),
              ),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email Address'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: const [
                  DropdownMenuItem(value: 'STAFF', child: Text('STAFF')),
                  DropdownMenuItem(value: 'MANAGER', child: Text('MANAGER')),
                  DropdownMenuItem(value: 'ADMIN', child: Text('ADMIN')),
                ],
                onChanged: (v) => setDlg(() => role = v ?? 'STAFF'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final err = await adminVm.inviteMember(
                  email: emailCtrl.text,
                  displayName: nameCtrl.text,
                  role: role,
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  if (err != null) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(err)));
                  }
                }
              },
              child: const Text('Invite'),
            ),
          ],
        ),
      ),
    );
    emailCtrl.dispose();
    nameCtrl.dispose();
  }

  Future<void> _showCreateRoleDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Custom Role (OWNER Only)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Role Name'),
            ),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final err = await adminVm.createCustomRole(
                name: nameCtrl.text,
                description: descCtrl.text,
                permissions: const ['inventory:read', 'audit:read'],
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                if (err != null) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(err)));
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isArchived =
        ws.operationalState == WorkspaceOperationalState.archived;
    return ListView(
      padding: AppSpacing.paddingMd,
      children: [
        GlassSectionHeader(
          title: 'Users & Memberships',
          subtitle: 'All role changes and revocations are audited server-side',
          trailing: isOwnerOrAdmin
              ? GlassButton(
                  label: 'Invite',
                  icon: Icons.person_add_alt_1_outlined,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  onPressed: () => _showInviteDialog(context),
                )
              : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (adminVm.members.isEmpty)
          const GlassCard(
            padding: AppSpacing.paddingMd,
            child: Text('No workspace members loaded.'),
          )
        else
          ...adminVm.members.map((m) {
            final memId = '${m['id'] ?? ''}';
            final currentRole = '${m['role'] ?? 'STAFF'}';
            final status = '${m['status'] ?? 'ACTIVE'}';
            final canModify = isOwnerOrAdmin && currentRole != 'OWNER';
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: GlassCard(
                padding: AppSpacing.paddingMd,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${m['display_name'] ?? m['email'] ?? 'Member'}',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                '${m['email'] ?? ''}',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        StatusChip(
                          label: '$currentRole • $status',
                          type: status == 'ACTIVE'
                              ? StatusChipType.info
                              : StatusChipType.danger,
                        ),
                      ],
                    ),
                    if (canModify) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        children: [
                          if (currentRole != 'MANAGER')
                            TextButton(
                              onPressed: () => adminVm.updateMember(
                                membershipId: memId,
                                role: 'MANAGER',
                              ),
                              child: const Text('Set MANAGER'),
                            ),
                          if (currentRole != 'STAFF')
                            TextButton(
                              onPressed: () => adminVm.updateMember(
                                membershipId: memId,
                                role: 'STAFF',
                              ),
                              child: const Text('Set STAFF'),
                            ),
                          if (status == 'ACTIVE')
                            TextButton(
                              onPressed: () => adminVm.updateMember(
                                membershipId: memId,
                                status: 'REVOKED',
                              ),
                              child: const Text('Revoke Access'),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: AppSpacing.md),
        GlassSectionHeader(
          title: 'Custom Roles (RBAC)',
          subtitle: 'OWNER-only custom permission bundles',
          trailing: isOwner
              ? GlassButton(
                  label: 'New Role',
                  icon: Icons.add_moderator_outlined,
                  isPrimary: false,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  onPressed: () => _showCreateRoleDialog(context),
                )
              : null,
        ),
        const SizedBox(height: AppSpacing.xs),
        if (adminVm.customRoles.isEmpty)
          const GlassCard(
            padding: AppSpacing.paddingMd,
            child: Text('No custom roles defined yet.'),
          )
        else
          ...adminVm.customRoles.map(
            (r) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: GlassCard(
                padding: AppSpacing.paddingMd,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${r['name'] ?? 'Role'}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      '${r['description'] ?? ''} • ${r['permissions_json'] ?? ''}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (isOwner) ...[
          const SizedBox(height: AppSpacing.md),
          GlassCard(
            padding: AppSpacing.paddingMd,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Workspace Lifecycle Governance (OWNER Only)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Current status: ${ws.operationalState.name.toUpperCase()}. Archiving enforces HTTP 423 read-only protection across all users.',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                GlassButton(
                  label: isArchived
                      ? 'Reactivate Workspace'
                      : 'Archive Workspace (Read-Only)',
                  icon: isArchived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                  isPrimary: false,
                  onPressed: () => adminVm.updateWorkspaceStatus(
                    isArchived ? 'ACTIVE' : 'ARCHIVED',
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _AdminAuditAndReportsTab extends StatelessWidget {
  final AdminPortalViewModel adminVm;
  final bool isOwnerOrAdmin;
  final String auditFilter;
  final ValueChanged<String> onAuditFilterChanged;
  final String? lastCsvPath;
  final String? lastCsvPreview;
  final void Function(String? path, String? preview) onExportResult;

  const _AdminAuditAndReportsTab({
    required this.adminVm,
    required this.isOwnerOrAdmin,
    required this.auditFilter,
    required this.onAuditFilterChanged,
    required this.lastCsvPath,
    required this.lastCsvPreview,
    required this.onExportResult,
  });

  Future<void> _export(BuildContext context, String type) async {
    final res = await adminVm.exportCsv(type);
    if (res.error != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(res.error!)));
      return;
    }
    onExportResult(res.filePath, res.preview);
  }

  @override
  Widget build(BuildContext context) {
    final filteredAudits = adminVm.auditLogs.where((log) {
      if (auditFilter.trim().isEmpty) return true;
      final q = auditFilter.trim().toLowerCase();
      return '${log['action'] ?? ''} ${log['summary'] ?? ''} ${log['entity_type'] ?? ''}'
          .toLowerCase()
          .contains(q);
    }).toList();

    return ListView(
      padding: AppSpacing.paddingMd,
      children: [
        GlassCard(
          padding: AppSpacing.paddingMd,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CSV Report Exports (Port 4001)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Formula-injection neutralized CSV reports generated directly by the Independent Admin Backend.',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  GlassButton(
                    label: 'Balances CSV',
                    icon: Icons.download_outlined,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onPressed: () => _export(context, 'balances'),
                  ),
                  GlassButton(
                    label: 'Transactions CSV',
                    icon: Icons.download_outlined,
                    isPrimary: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onPressed: () => _export(context, 'transactions'),
                  ),
                  if (isOwnerOrAdmin)
                    GlassButton(
                      label: 'Audit CSV',
                      icon: Icons.security_outlined,
                      isPrimary: false,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      onPressed: () => _export(context, 'audit'),
                    ),
                ],
              ),
              if (lastCsvPath != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Saved to: $lastCsvPath',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                if (lastCsvPreview != null && lastCsvPreview!.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(24),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      lastCsvPreview!,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (isOwnerOrAdmin) ...[
          const GlassSectionHeader(
            title: 'Immutable Audit Trail',
            subtitle: 'Append-only governance & role-change records',
          ),
          const SizedBox(height: AppSpacing.xs),
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Filter by action, entity, or summary...',
              border: OutlineInputBorder(),
            ),
            onChanged: onAuditFilterChanged,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (filteredAudits.isEmpty)
            const GlassCard(
              padding: AppSpacing.paddingMd,
              child: Text('No matching audit log entries.'),
            )
          else
            ...filteredAudits.take(50).map(
              (a) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: GlassCard(
                  padding: AppSpacing.paddingMd,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${a['action'] ?? 'EVENT'}',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          StatusChip(
                            label: '${a['actor_role'] ?? '-'}',
                            type: StatusChipType.info,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${a['summary'] ?? ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        '${a['entity_type'] ?? ''}:${a['entity_id'] ?? ''} • ${a['created_at'] ?? ''}',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ] else
          const GlassCard(
            padding: AppSpacing.paddingMd,
            child: Text(
              'Audit logs and Governance controls require OWNER or ADMIN privileges. MANAGER role has operational oversight and Balances/Transactions CSV exports.',
            ),
          ),
      ],
    );
  }
}
