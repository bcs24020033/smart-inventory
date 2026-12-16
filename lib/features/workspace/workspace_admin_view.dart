/// Workspace Administration, RBAC Roles & Memberships (OPEN-WS-03 Option A),
/// Custom Roles (D04/D18), 3-Axis Lifecycle (D08/RBAC-01), Audit Log (D02),
/// Per-User Notifications (D03/AUD-MED-04), Native Device Features & Theme Controls.
/// Remediates AUD-CRIT-03, AUD-HIGH-07, AUD-HIGH-08, AUD-MED-04, AUD-MED-05.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/domain/lifecycle_models.dart';
import '../../core/domain/rbac_policy.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/domain_entities.dart';
import '../../services/device_features_service.dart';
import '../../viewmodels/auth_workspace_viewmodel.dart';
import '../../viewmodels/sync_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../../views/components/glass_button.dart';
import '../../views/components/glass_card.dart';
import '../../views/components/glass_ui_kit.dart';
import '../../views/components/status_chip.dart';
import '../../views/home/foundation_home_view.dart';
import '../sync/sync_monitor_view.dart';

class WorkspaceAdminView extends StatefulWidget {
  const WorkspaceAdminView({super.key});

  @override
  State<WorkspaceAdminView> createState() => _WorkspaceAdminViewState();
}

class _WorkspaceAdminViewState extends State<WorkspaceAdminView> {
  int _sectionIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthWorkspaceViewModel>();
    final themeVm = context.watch<ThemeViewModel>();
    final syncVm = context.watch<SyncViewModel>();
    final ws = authVm.activeWorkspace;
    if (ws == null) return const SizedBox.shrink();

    final canViewAudit = authVm
        .checkPermission(ConfirmedPermission.auditLogRead)
        .allowed;

    return RefreshIndicator(
      onRefresh: () async {
        await authVm.refresh();
        await syncVm.refresh();
      },
      child: ListView(
        padding: AppSpacing.paddingMd,
        children: [
          GlassSectionHeader(
            title: 'Workspace & Governance',
            subtitle: '${ws.name} (${ws.code})',
            trailing: GlassButton(
              label: authVm.isGuest ? 'Exit Guest' : 'Sign Out',
              icon: Icons.logout_rounded,
              isPrimary: false,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              onPressed: authVm.signOut,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              const ButtonSegment(
                value: 0,
                label: Text(
                  'Workspace',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                icon: Icon(Icons.settings_outlined, size: 16),
              ),
              ButtonSegment(
                value: 1,
                label: Text(
                  'Team (${authVm.memberships.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                icon: const Icon(Icons.group_outlined, size: 16),
              ),
              ButtonSegment(
                value: 2,
                label: Text(
                  'Audit & Alerts (${authVm.unreadNotificationCount})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                icon: const Icon(Icons.security_outlined, size: 16),
              ),
            ],
            selected: {_sectionIndex},
            onSelectionChanged: (s) => setState(() => _sectionIndex = s.first),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_sectionIndex == 0)
            _WorkspaceOverviewTab(
              ws: ws,
              authVm: authVm,
              themeVm: themeVm,
              syncVm: syncVm,
            )
          else if (_sectionIndex == 1)
            _TeamRbacTab(authVm: authVm, syncVm: syncVm)
          else
            _AuditAndNotificationsTab(
              authVm: authVm,
              canViewAudit: canViewAudit,
            ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _WorkspaceOverviewTab extends StatelessWidget {
  final WorkspaceSummary ws;
  final AuthWorkspaceViewModel authVm;
  final ThemeViewModel themeVm;
  final SyncViewModel syncVm;

  const _WorkspaceOverviewTab({
    required this.ws,
    required this.authVm,
    required this.themeVm,
    required this.syncVm,
  });

  @override
  Widget build(BuildContext context) {
    final isArchived =
        ws.operationalState == WorkspaceOperationalState.archived;
    final canArchiveOrRestore = !authVm.isGuest && authVm.effectiveRole.isOwner;
    final deviceFeatures = context.read<DeviceFeaturesService>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          padding: AppSpacing.paddingMd,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Account & Security Settings',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  StatusChip(
                    label: authVm.isGuest
                        ? 'GUEST (READ-ONLY)'
                        : authVm.effectiveRole.name.toUpperCase(),
                    type: authVm.isGuest
                        ? StatusChipType.warning
                        : StatusChipType.info,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${authVm.currentUser.displayName} • ${authVm.currentUser.email}\n'
                'API Endpoint: ${syncVm.configuredApiBaseUrl}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  if (!authVm.isGuest)
                    GlassButton(
                      label: 'Change Password',
                      icon: Icons.password_outlined,
                      isPrimary: false,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      onPressed: () => showGlassBottomSheet<void>(
                        context: context,
                        builder: (_) => _ChangePasswordSheet(authVm: authVm),
                      ),
                    ),
                  GlassButton(
                    label: 'Server URL',
                    icon: Icons.dns_outlined,
                    isPrimary: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onPressed: () => showApiUrlConfigSheet(context, syncVm),
                  ),
                  if (authVm.isGuest)
                    GlassButton(
                      label: 'Create Account / Sign In',
                      icon: Icons.login_rounded,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      onPressed: authVm.signOut,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GlassCard(
          padding: AppSpacing.paddingMd,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Three-Axis Lifecycle Status (D08)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  StatusChip(
                    label: 'Axis 1: ${ws.operationalState.name.toUpperCase()}',
                    type: isArchived
                        ? StatusChipType.warning
                        : StatusChipType.fresh,
                  ),
                  StatusChip(
                    label:
                        'Axis 2 Audit: ${ws.auditRetentionState.name.toUpperCase()}',
                    type: StatusChipType.info,
                  ),
                  StatusChip(
                    label: 'Axis 3 Local: ${ws.localLifecycleState.name}',
                    type: StatusChipType.info,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: GlassButton(
                      label: isArchived
                          ? 'Reactivate Workspace'
                          : 'Archive Workspace (RBAC-01)',
                      icon: isArchived
                          ? Icons.unarchive_outlined
                          : Icons.archive_outlined,
                      isPrimary: isArchived,
                      onPressed: canArchiveOrRestore
                          ? () async {
                              final next = isArchived
                                  ? WorkspaceOperationalState.active
                                  : WorkspaceOperationalState.archived;
                              if (!isArchived) {
                                final confirmed = await showGlassConfirmDialog(
                                  context: context,
                                  title: 'Archive Workspace?',
                                  message:
                                      'Archiving ${ws.name} locks operational writes and pauses outbound sync (HTTP 423). AuditLog remains retained.',
                                  confirmLabel: 'Archive',
                                  isDestructive: true,
                                );
                                if (!confirmed) return;
                              }
                              final err = await authVm
                                  .setWorkspaceOperationalState(next);
                              await syncVm.refresh();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    err ??
                                        'Workspace state updated to ${next.name.toUpperCase()} (AuditLog retained).',
                                  ),
                                ),
                              );
                            }
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GlassCard(
          padding: AppSpacing.paddingMd,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Appearance & Liquid Glass Theme',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Balanced Glass + Soft Blue Gradient verified across Light & Dark Mode.',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Light'),
                    icon: Icon(Icons.light_mode_outlined, size: 16),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Dark'),
                    icon: Icon(Icons.dark_mode_outlined, size: 16),
                  ),
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('System'),
                    icon: Icon(Icons.brightness_auto_outlined, size: 16),
                  ),
                ],
                selected: {themeVm.themeMode},
                onSelectionChanged: (s) => themeVm.setThemeMode(s.first),
              ),
              if (authVm.canSimulateRole) ...[
                const SizedBox(height: AppSpacing.sm),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const FoundationHomeView(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.palette_outlined, size: 18),
                  label: const Text('Inspect Liquid Glass Design System'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GlassCard(
          padding: AppSpacing.paddingMd,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Native Android Device Capabilities',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Hardware integrations via Kotlin MethodChannel (GPS, Connectivity, Local Notifications, Camera).',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  GlassButton(
                    label: 'Check Network',
                    icon: Icons.network_check_outlined,
                    isPrimary: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onPressed: () async {
                      await syncVm.checkDeviceConnectivity();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            syncVm.statusMessage ??
                                'Connectivity checked (${syncVm.isOnline ? "Online" : "Offline"}).',
                          ),
                        ),
                      );
                    },
                  ),
                  GlassButton(
                    label: 'Test Alert',
                    icon: Icons.notifications_active_outlined,
                    isPrimary: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onPressed: () async {
                      final sent = await deviceFeatures.showLocalNotification(
                        title: 'Smart Inventory Alert',
                        body:
                            '${ws.name}: ${authVm.unreadNotificationCount} unread operational alert(s).',
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            sent
                                ? 'Local Android notification posted.'
                                : 'Notification channel unavailable on this host/test runner.',
                          ),
                        ),
                      );
                    },
                  ),
                  GlassButton(
                    label: 'Capture GPS',
                    icon: Icons.my_location_outlined,
                    isPrimary: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onPressed: () async {
                      final loc = await deviceFeatures.getCurrentLocation();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            loc != null
                                ? 'GPS (${loc.provider}): ${loc.latitude.toStringAsFixed(5)}, ${loc.longitude.toStringAsFixed(5)}'
                                : 'GPS unavailable or location permission not granted.',
                          ),
                        ),
                      );
                    },
                  ),
                  GlassButton(
                    label: 'Capture Photo',
                    icon: Icons.camera_alt_outlined,
                    isPrimary: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onPressed: () async {
                      final base64Photo = await deviceFeatures
                          .capturePhotoBase64();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            base64Photo != null && base64Photo.isNotEmpty
                                ? 'Camera photo captured (${base64Photo.length} base64 chars).'
                                : 'Camera unavailable or capture cancelled on this device.',
                          ),
                        ),
                      );
                    },
                  ),
                  GlassButton(
                    label: 'Pick Gallery',
                    icon: Icons.photo_library_outlined,
                    isPrimary: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onPressed: () async {
                      final base64Photo = await deviceFeatures
                          .pickPhotoFromGalleryBase64();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            base64Photo != null && base64Photo.isNotEmpty
                                ? 'Gallery photo selected (${base64Photo.length} base64 chars).'
                                : 'Gallery unavailable or selection cancelled on this device.',
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        if (authVm.canSimulateRole) ...[
          const SizedBox(height: AppSpacing.md),
          GlassCard(
            padding: AppSpacing.paddingMd,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Live RBAC Role Preview (QA Flag Enabled)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Visible only when compiled with --dart-define=ENABLE_QA_TOOLS=true in debug builds (AUD-CRIT-03).',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: WorkspaceRole.values.map((role) {
                    return ChoiceChip(
                      label: Text(role.name.toUpperCase()),
                      selected: authVm.effectiveRole == role,
                      onSelected: (_) => authVm.setSimulatedRole(role),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _TeamRbacTab extends StatelessWidget {
  final AuthWorkspaceViewModel authVm;
  final SyncViewModel syncVm;

  const _TeamRbacTab({required this.authVm, required this.syncVm});

  @override
  Widget build(BuildContext context) {
    final activeMembers = authVm.memberships.where((m) => m.isActive).toList();
    final revokedMembers = authVm.memberships
        .where((m) => !m.isActive)
        .toList();
    final canManage =
        !authVm.isWorkspaceReadOnly && authVm.effectiveRole.isAdminOrHigher;
    final canCreateCustomRole =
        !authVm.isWorkspaceReadOnly && authVm.effectiveRole.isOwner;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassSectionHeader(
          title: 'Active Members (OPEN-WS-03 Option A)',
          subtitle:
              'Single role per active membership • Sole OWNER protected (OPEN-WS-08)',
          trailing: canManage
              ? GlassButton(
                  label: 'Invite',
                  icon: Icons.person_add_outlined,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  onPressed: () => showGlassBottomSheet<void>(
                    context: context,
                    builder: (_) => _InviteMemberSheet(
                      authVm: authVm,
                      syncVm: syncVm,
                    ),
                  ),
                )
              : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        ...activeMembers.map(
          (m) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: GlassCard(
              padding: AppSpacing.paddingSm,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.userDisplayName,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        Text(
                          m.userEmail,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                  StatusChip(
                    label: m.role.name.toUpperCase(),
                    type: m.role.isOwner
                        ? StatusChipType.fresh
                        : StatusChipType.info,
                  ),
                  if (canManage)
                    PopupMenuButton<String>(
                      onSelected: (action) async {
                        String? err;
                        if (action == 'revoke') {
                          final confirmed = await showGlassConfirmDialog(
                            context: context,
                            title: 'Revoke Membership?',
                            message:
                                'Soft-revoke ${m.userDisplayName} from this workspace? Historical audit entries remain intact (D02).',
                            confirmLabel: 'Revoke',
                            isDestructive: true,
                          );
                          if (!confirmed) return;
                          err = await authVm.revokeMember(m.id);
                        } else {
                          final role = WorkspaceRole.values.firstWhere(
                            (r) => r.name == action,
                          );
                          err = await authVm.updateMemberRole(
                            membershipId: m.id,
                            newRole: role,
                          );
                        }
                        await syncVm.refresh();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              err ?? 'Membership updated successfully.',
                            ),
                          ),
                        );
                      },
                      itemBuilder: (_) => [
                        ...WorkspaceRole.values.map(
                          (r) => PopupMenuItem(
                            value: r.name,
                            child: Text('Set Role: ${r.name.toUpperCase()}'),
                          ),
                        ),
                        const PopupMenuDivider(),
                        const PopupMenuItem(
                          value: 'revoke',
                          child: Text('Soft-Revoke Membership'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GlassSectionHeader(
          title: 'Custom Roles (D04 / D18 / OPEN-WS-07)',
          subtitle: 'Workspace-scoped permission templates (OWNER only)',
          trailing: canCreateCustomRole
              ? TextButton.icon(
                  onPressed: () => showGlassBottomSheet<void>(
                    context: context,
                    builder: (_) => _CreateCustomRoleSheet(
                      authVm: authVm,
                      syncVm: syncVm,
                    ),
                  ),
                  icon: const Icon(Icons.add_moderator_outlined, size: 18),
                  label: const Text('New Role'),
                )
              : null,
        ),
        const SizedBox(height: AppSpacing.xs),
        if (authVm.customRoles.isEmpty)
          GlassCard(
            padding: AppSpacing.paddingSm,
            child: Text(
              'No custom roles configured yet. Built-in roles (OWNER, ADMIN, MANAGER, STAFF) apply.',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          )
        else
          ...authVm.customRoles.map(
            (role) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: GlassCard(
                padding: AppSpacing.paddingSm,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      role.name,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    if (role.description.isNotEmpty)
                      Text(
                        role.description,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: role.permissions
                          .map(
                            (p) => StatusChip(
                              label: p,
                              type: StatusChipType.info,
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (revokedMembers.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          const GlassSectionHeader(
            title: 'Revoked Membership History (D02)',
            subtitle:
                'Soft-revoked records preserved for independent audit traceability',
          ),
          const SizedBox(height: AppSpacing.xs),
          ...revokedMembers.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: GlassCard(
                padding: AppSpacing.paddingSm,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.userDisplayName,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          Text(
                            '${m.userEmail} • Former ${m.role.name.toUpperCase()}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    const StatusChip(
                      label: 'REVOKED',
                      type: StatusChipType.danger,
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

class _InviteMemberSheet extends StatefulWidget {
  final AuthWorkspaceViewModel authVm;
  final SyncViewModel syncVm;

  const _InviteMemberSheet({required this.authVm, required this.syncVm});

  @override
  State<_InviteMemberSheet> createState() => _InviteMemberSheetState();
}

class _InviteMemberSheetState extends State<_InviteMemberSheet> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  WorkspaceRole _role = WorkspaceRole.staff;
  String? _errorText;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.paddingMd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Invite Member', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassTextField(
            controller: _nameCtrl,
            label: 'Full Name',
            prefixIcon: Icons.person_outline,
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _emailCtrl,
            label: 'Work Email',
            prefixIcon: Icons.email_outlined,
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<WorkspaceRole>(
            initialValue: _role,
            decoration: const InputDecoration(
              labelText: 'Built-In Role (D18)',
            ),
            items: WorkspaceRole.values
                .map(
                  (r) => DropdownMenuItem(
                    value: r,
                    child: Text(r.name.toUpperCase()),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _role = v);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: 'Add Member',
            icon: Icons.check_rounded,
            onPressed: () async {
              final err = await widget.authVm.inviteMember(
                displayName: _nameCtrl.text,
                email: _emailCtrl.text,
                role: _role,
              );
              if (!mounted) return;
              if (err != null) {
                setState(() => _errorText = err);
                return;
              }
              await widget.syncVm.refresh();
              if (!context.mounted) return;
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _CreateCustomRoleSheet extends StatefulWidget {
  final AuthWorkspaceViewModel authVm;
  final SyncViewModel syncVm;

  const _CreateCustomRoleSheet({required this.authVm, required this.syncVm});

  @override
  State<_CreateCustomRoleSheet> createState() => _CreateCustomRoleSheetState();
}

class _CreateCustomRoleSheetState extends State<_CreateCustomRoleSheet> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final Set<String> _selectedPerms = {'inventory:move', 'reports:read'};
  String? _errorText;

  static const _availablePerms = [
    'inventory:move',
    'inventory:reserve',
    'disposal:request',
    'disposal:approve',
    'reversal:post',
    'catalog:write',
    'warehouse:write',
    'batch:quarantine',
    'transfer:manage',
    'transfer:variance_approve',
    'audit:read',
    'reports:read',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: AppSpacing.paddingMd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'New Custom Role (D04)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassTextField(
            controller: _nameCtrl,
            label: 'Role Name',
            hint: 'e.g. Receiving Clerk',
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _descCtrl,
            label: 'Description',
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: _availablePerms.map((perm) {
              final selected = _selectedPerms.contains(perm);
              return FilterChip(
                label: Text(perm),
                selected: selected,
                onSelected: (v) => setState(() {
                  if (v) {
                    _selectedPerms.add(perm);
                  } else {
                    _selectedPerms.remove(perm);
                  }
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: 'Save Custom Role',
            icon: Icons.check_rounded,
            onPressed: () async {
              final err = await widget.authVm.createCustomRole(
                name: _nameCtrl.text,
                description: _descCtrl.text,
                permissions: _selectedPerms.toList(),
              );
              if (!mounted) return;
              if (err != null) {
                setState(() => _errorText = err);
                return;
              }
              await widget.syncVm.refresh();
              if (!context.mounted) return;
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _AuditAndNotificationsTab extends StatelessWidget {
  final AuthWorkspaceViewModel authVm;
  final bool canViewAudit;

  const _AuditAndNotificationsTab({
    required this.authVm,
    required this.canViewAudit,
  });

  @override
  Widget build(BuildContext context) {
    final notifications = authVm.notifications;
    final logs = authVm.auditLogs;
    final currentUserId = authVm.currentUser.id;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassSectionHeader(
          title: 'Notifications (D03)',
          subtitle: authVm.isGuest
              ? 'Read-only preview in Guest Demo Mode'
              : 'Per-user read state decoupled from Workspace lifecycle',
        ),
        const SizedBox(height: AppSpacing.xs),
        if (notifications.isEmpty)
          const GlassEmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'All Caught Up',
            message: 'No active workspace notifications.',
          )
        else
          ...notifications.map((n) {
            final isRead = n.isReadByUser(currentUserId);
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: GlassCard(
                padding: AppSpacing.paddingSm,
                onTap: authVm.isGuest
                    ? null
                    : () => authVm.markNotificationRead(n.id),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            n.title,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          Text(
                            n.body,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    StatusChip(
                      label: isRead ? 'READ' : 'UNREAD',
                      type: isRead
                          ? StatusChipType.info
                          : StatusChipType.warning,
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: AppSpacing.lg),
        const GlassSectionHeader(
          title: 'Independent Audit Log (D02)',
          subtitle:
              'Retained across Workspace archival; restricted to OWNER & ADMIN',
        ),
        const SizedBox(height: AppSpacing.xs),
        if (!canViewAudit)
          const GlassErrorBanner(
            isWarning: true,
            message:
                'Access Restricted (RBAC-03 / D02): AuditLog inspection requires OWNER or ADMIN role.',
          )
        else if (logs.isEmpty)
          const GlassEmptyState(
            icon: Icons.fact_check_outlined,
            title: 'No Audit Entries',
            message: 'Governance actions will be recorded here.',
          )
        else
          ...logs.map(
            (log) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: GlassCard(
                padding: AppSpacing.paddingSm,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            log.action,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ),
                        StatusChip(
                          label: log.actorRoleSnapshot,
                          type: StatusChipType.info,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      log.summary,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Text(
                      'Actor: ${log.actorDisplayName} • Target: ${log.targetEntityType}/${log.targetEntityId}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ChangePasswordSheet extends StatefulWidget {
  final AuthWorkspaceViewModel authVm;

  const _ChangePasswordSheet({required this.authVm});

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  String? _errorText;
  bool _submitting = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final currentPassword = _currentCtrl.text;
    final newPassword = _newCtrl.text;
    final confirmPassword = _confirmCtrl.text;

    if (currentPassword.isEmpty) {
      setState(() => _errorText = 'Please enter your current password.');
      return;
    }
    if (newPassword.length < 8) {
      setState(
        () => _errorText = 'New password must be at least 8 characters.',
      );
      return;
    }
    if (newPassword.length > 128) {
      setState(
        () => _errorText = 'New password must be at most 128 characters.',
      );
      return;
    }
    if (newPassword != confirmPassword) {
      setState(() => _errorText = 'New passwords do not match.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    final err = await widget.authVm.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _submitting = false;
        _errorText = err;
      });
      return;
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Password updated successfully.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: AppSpacing.paddingMd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Change Account Password',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Use at least 8 characters. Active refresh tokens on other sessions are revoked.',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassTextField(
            controller: _currentCtrl,
            label: 'Current Password',
            prefixIcon: Icons.lock_outline,
            obscureText: true,
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _newCtrl,
            label: 'New Password (min 8 chars)',
            prefixIcon: Icons.vpn_key_outlined,
            obscureText: true,
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _confirmCtrl,
            label: 'Confirm New Password',
            prefixIcon: Icons.verified_user_outlined,
            obscureText: true,
          ),
          const SizedBox(height: AppSpacing.md),
          GlassButton(
            label: _submitting ? 'Updating...' : 'Update Password',
            icon: Icons.check_rounded,
            isLoading: _submitting,
            onPressed: _submitting ? null : _submit,
          ),
        ],
      ),
    );
  }
}
