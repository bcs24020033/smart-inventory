/// Multi-Workspace Selector & Switcher Screen (D01, D08, OPEN-WS-03 Option A).
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/domain/lifecycle_models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/domain_entities.dart';
import '../../viewmodels/auth_workspace_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../../views/components/glass_button.dart';
import '../../views/components/glass_card.dart';
import '../../views/components/glass_ui_kit.dart';
import '../../views/components/status_chip.dart';

class WorkspaceSelectorView extends StatelessWidget {
  const WorkspaceSelectorView({super.key});

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthWorkspaceViewModel>();
    final themeVm = context.watch<ThemeViewModel>();
    final brightness = Theme.of(context).brightness;
    final workspaces = authVm.availableWorkspaces;

    return GlassScaffold(
      appBar: AppBar(
        title: const Text('Select Workspace'),
        actions: [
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
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: authVm.signOut,
          ),
        ],
      ),
      body: ListView(
        padding: AppSpacing.paddingMd,
        children: [
          GlassCard(
            padding: AppSpacing.paddingMd,
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primaryFor(brightness).withAlpha(45),
                  child: Icon(
                    Icons.person_outline,
                    color: AppColors.primaryFor(brightness),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        authVm.currentUser.displayName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        authVm.currentUser.email,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
                const StatusChip(
                  label: 'Verified',
                  type: StatusChipType.fresh,
                  icon: Icons.verified_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const GlassSectionHeader(
            title: 'Your Workspaces',
            subtitle:
                'Every inventory record, balance, and sync queue is tenant-scoped (D01).',
          ),
          const SizedBox(height: AppSpacing.sm),
          if (workspaces.isEmpty)
            GlassEmptyState(
              icon: Icons.domain_disabled_outlined,
              title: 'No Active Workspaces',
              message:
                  'Your account currently has no active Workspace memberships.',
              actionLabel: 'Sign Out',
              onAction: authVm.signOut,
            )
          else
            ...workspaces.map(
              (ws) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _WorkspaceCard(
                  workspace: ws,
                  onSelect: () => authVm.selectWorkspace(ws.id),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WorkspaceCard extends StatelessWidget {
  final WorkspaceSummary workspace;
  final VoidCallback onSelect;

  const _WorkspaceCard({
    required this.workspace,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isArchived =
        workspace.operationalState == WorkspaceOperationalState.archived;
    final stateChipType = isArchived
        ? StatusChipType.warning
        : StatusChipType.fresh;

    return GlassCard(
      onTap: onSelect,
      padding: AppSpacing.paddingMd,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  workspace.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusChip(
                label: workspace.operationalState.name.toUpperCase(),
                type: stateChipType,
                icon: isArchived
                    ? Icons.archive_outlined
                    : Icons.check_circle_outline,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              StatusChip(
                label: workspace.code,
                type: StatusChipType.info,
                icon: Icons.tag_outlined,
              ),
              StatusChip(
                label: workspace.currencyCode,
                type: StatusChipType.info,
                icon: Icons.payments_outlined,
              ),
              StatusChip(
                label: isArchived ? 'Read-Only (D08)' : 'Sync Active',
                type: isArchived ? StatusChipType.warning : StatusChipType.fresh,
                icon: isArchived ? Icons.lock_outline : Icons.sync_rounded,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerRight,
            child: GlassButton(
              label: isArchived ? 'Inspect Archive' : 'Enter Workspace',
              icon: Icons.arrow_forward_rounded,
              isPrimary: !isArchived,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              onPressed: onSelect,
            ),
          ),
        ],
      ),
    );
  }
}
