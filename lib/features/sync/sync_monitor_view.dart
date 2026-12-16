/// Offline-First Sync Queue, Conflict Resolution & REST API Monitor View
/// (D22 FIFO+Skip, D23 Mutex, D24 Headers, D25 Recovery, D26 ACK Cleanup, D27 HTTP).
/// Remediates AUD-CRIT-03, AUD-HIGH-09, AUD-MED-05, AUD-LOW-02.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/domain/lifecycle_models.dart';
import '../../core/domain/sync_queue_scheduler.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../services/http_rest_api_service.dart';
import '../../viewmodels/auth_workspace_viewmodel.dart';
import '../../viewmodels/inventory_viewmodel.dart';
import '../../viewmodels/operations_viewmodel.dart';
import '../../viewmodels/sync_viewmodel.dart';
import '../../views/components/glass_button.dart';
import '../../views/components/glass_card.dart';
import '../../views/components/glass_ui_kit.dart';
import '../../views/components/status_chip.dart';

class SyncMonitorView extends StatelessWidget {
  const SyncMonitorView({super.key});

  @override
  Widget build(BuildContext context) {
    final syncVm = context.watch<SyncViewModel>();
    final authVm = context.watch<AuthWorkspaceViewModel>();
    final invVm = context.read<InventoryViewModel>();
    final opsVm = context.read<OperationsViewModel>();
    final wsId = authVm.activeWorkspaceId;
    final items = syncVm.queueItems;
    final summary = syncVm.lastSummary;
    final isPaused = wsId != null && syncVm.pausedWorkspaces.contains(wsId);
    final isStopped = wsId != null && syncVm.stoppedWorkspaces.contains(wsId);

    return RefreshIndicator(
      onRefresh: () async {
        await syncVm.pullLatestFromServer();
        await invVm.refresh();
        await opsVm.refresh();
        await authVm.refresh();
      },
      child: ListView(
        padding: AppSpacing.paddingMd,
        children: [
          GlassSectionHeader(
            title: 'Offline Sync & API Monitor',
            subtitle:
                'D22 FIFO+Skip • D23 Single-Worker Mutex • D24 Idempotent REST',
            trailing: StatusChip(
              label: syncVm.isOnline ? 'ONLINE' : 'OFFLINE',
              type: syncVm.isOnline
                  ? StatusChipType.fresh
                  : StatusChipType.warning,
              icon: syncVm.isOnline
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_off_outlined,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (syncVm.statusMessage != null) ...[
            GlassCard(
              padding: AppSpacing.paddingSm,
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 18),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      syncVm.statusMessage!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (isPaused) ...[
            GlassErrorBanner(
              isWarning: true,
              message:
                  'Workspace sync is PAUSED (HTTP 423 Locked — D27). Resume once unlocked.',
              onRetry: () => syncVm.resumePausedWorkspace(wsId),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (isStopped) ...[
            const GlassErrorBanner(
              message:
                  'Workspace sync STOPPED (HTTP 410 Gone — D27). Local purge remains gated by D29/D30.',
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassCard(
            padding: AppSpacing.paddingMd,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Network Connectivity'),
                  subtitle: Text(
                    syncVm.isOnline
                        ? 'Ready to dispatch queued mutations to backend REST API'
                        : 'Offline-first mode: mutations queue locally without data loss',
                  ),
                  value: syncVm.isOnline,
                  onChanged: syncVm.setOnline,
                ),
                const Divider(),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Backend REST Transport (D24)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => showApiUrlConfigSheet(context, syncVm),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit URL'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Endpoint: ${syncVm.configuredApiBaseUrl}\n'
                  'Last synced: ${syncVm.lastSyncedAt != null ? syncVm.lastSyncedAt!.toLocal().toString().substring(11, 19) : "Not yet synced"}\n'
                  'Headers: Authorization, X-Workspace-Id, Idempotency-Key, X-Payload-Hash, If-Match (no X-Fencing-Token)',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                if (authVm.canSimulateRole && syncVm.hasSimulatedTransport) ...[
                  const SizedBox(height: AppSpacing.sm),
                  DropdownButtonFormField<SimulatedTransportMode>(
                    isExpanded: true,
                    initialValue: syncVm.transportMode,
                    decoration: const InputDecoration(
                      labelText: 'Transport Response Mode (QA Flag Only)',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: SimulatedTransportMode.healthyAck,
                        child: Text('200 OK — Healthy Embedded Sync ACK (D26)'),
                      ),
                      DropdownMenuItem(
                        value: SimulatedTransportMode.conflict409,
                        child: Text(
                          '409 Conflict — Quarantine Aggregate (D24/D27)',
                        ),
                      ),
                      DropdownMenuItem(
                        value: SimulatedTransportMode.transient503,
                        child: Text(
                          '503 Unavailable — Retry with Backoff (D27)',
                        ),
                      ),
                      DropdownMenuItem(
                        value: SimulatedTransportMode.workspaceLocked423,
                        child: Text(
                          '423 Locked — Pause Workspace Sync (D08/D27)',
                        ),
                      ),
                      DropdownMenuItem(
                        value: SimulatedTransportMode.workspacePurged410,
                        child: Text(
                          '410 Gone — Stop Workspace Sync (D08/D27)',
                        ),
                      ),
                      DropdownMenuItem(
                        value: SimulatedTransportMode.validation422,
                        child: Text('422 Unprocessable — Terminal Failure (D27)'),
                      ),
                    ],
                    onChanged: (mode) {
                      if (mode != null) syncVm.setTransportMode(mode);
                    },
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    GlassButton(
                      label: 'Sync Now',
                      icon: Icons.sync_rounded,
                      isLoading: syncVm.isSyncing,
                      onPressed: syncVm.runSyncNow,
                    ),
                    GlassButton(
                      label: 'Pull Latest',
                      icon: Icons.cloud_download_outlined,
                      isPrimary: false,
                      onPressed: () async {
                        await syncVm.pullLatestFromServer();
                        await invVm.refresh();
                        await opsVm.refresh();
                        await authVm.refresh();
                      },
                    ),
                    GlassButton(
                      label: 'Recover Stale (D25)',
                      icon: Icons.restore_rounded,
                      isPrimary: false,
                      onPressed: syncVm.recoverStaleOnStartup,
                    ),
                    GlassButton(
                      label: 'Purge ACK\'d (D26)',
                      icon: Icons.cleaning_services_outlined,
                      isPrimary: false,
                      onPressed: syncVm.purgeAcknowledged,
                    ),
                    if (syncVm.issueCount > 0)
                      GlassButton(
                        label: 'Retry All Blocked (${syncVm.issueCount})',
                        icon: Icons.replay_rounded,
                        isPrimary: false,
                        onPressed: syncVm.retryAllBlockedOperations,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (summary != null) ...[
            const SizedBox(height: AppSpacing.md),
            GlassCard(
              padding: AppSpacing.paddingSm,
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  StatusChip(
                    label: 'Attempted: ${summary.attemptedCount}',
                    type: StatusChipType.info,
                  ),
                  StatusChip(
                    label: 'ACK: ${summary.acknowledgedCount}',
                    type: StatusChipType.fresh,
                  ),
                  StatusChip(
                    label: 'Retry: ${summary.retriedCount}',
                    type: StatusChipType.warning,
                  ),
                  StatusChip(
                    label: 'Conflict: ${summary.conflictCount}',
                    type: StatusChipType.danger,
                  ),
                  StatusChip(
                    label: 'Failed: ${summary.failedCount}',
                    type: StatusChipType.danger,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          GlassSectionHeader(
            title: 'Outbound Sync Queue (${items.length})',
            subtitle:
                '${syncVm.pendingCount} pending • ${syncVm.issueCount} blocked • ${syncVm.acknowledgedCount} acknowledged',
          ),
          const SizedBox(height: AppSpacing.sm),
          if (items.isEmpty)
            const GlassEmptyState(
              icon: Icons.cloud_done_outlined,
              title: 'Sync Queue Clean',
              message:
                  'All local mutations have been acknowledged and purged safely per D26.',
            )
          else
            ...items.map((op) => _SyncQueueCard(op: op, syncVm: syncVm)),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

/// Shared Liquid Glass bottom sheet to configure or reset the active REST API base URL.
Future<void> showApiUrlConfigSheet(
  BuildContext context,
  SyncViewModel syncVm,
) {
  return showGlassBottomSheet<void>(
    context: context,
    builder: (_) => _EditApiUrlSheet(syncVm: syncVm),
  );
}

class _EditApiUrlSheet extends StatefulWidget {
  final SyncViewModel syncVm;

  const _EditApiUrlSheet({required this.syncVm});

  @override
  State<_EditApiUrlSheet> createState() => _EditApiUrlSheetState();
}

class _EditApiUrlSheetState extends State<_EditApiUrlSheet> {
  late final TextEditingController _urlCtrl;
  late final TextEditingController _adminUrlCtrl;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.syncVm.configuredApiBaseUrl);
    _adminUrlCtrl = TextEditingController(
      text: widget.syncVm.configuredAdminApiBaseUrl,
    );
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _adminUrlCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final userErr = widget.syncVm.updateApiBaseUrl(_urlCtrl.text);
    if (userErr != null) {
      setState(() => _errorText = userErr);
      return;
    }
    final adminErr = widget.syncVm.updateAdminApiBaseUrl(_adminUrlCtrl.text);
    if (adminErr != null) {
      setState(() => _errorText = adminErr);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.paddingMd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Configure API Base URL',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'User Backend (Port 4000) & Independent Admin Backend (Port 4001). '
            'Persists across restarts.',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorText != null) ...[
            GlassErrorBanner(message: _errorText!),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassTextField(
            controller: _urlCtrl,
            label: 'REST API Base URL',
            hint: 'http://10.0.2.2:4000/api/v1 (User Backend)',
            prefixIcon: Icons.link_rounded,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _adminUrlCtrl,
            label: 'Admin Backend URL (Port 4001)',
            hint: 'http://10.0.2.2:4001/api/v1 (Admin Backend)',
            prefixIcon: Icons.admin_panel_settings_outlined,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: GlassButton(
                  label: 'Reset Defaults',
                  icon: Icons.restart_alt_rounded,
                  isPrimary: false,
                  onPressed: () async {
                    await widget.syncVm.resetApiBaseUrlToDefault();
                    await widget.syncVm.resetAdminApiBaseUrlToDefault();
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: GlassButton(
                  label: 'Save Endpoint',
                  icon: Icons.check_rounded,
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SyncQueueCard extends StatelessWidget {
  final SyncQueueItemSnapshot op;
  final SyncViewModel syncVm;

  const _SyncQueueCard({required this.op, required this.syncVm});

  StatusChipType _chipType(SyncOperationStatus status) {
    switch (status) {
      case SyncOperationStatus.acknowledged:
        return StatusChipType.fresh;
      case SyncOperationStatus.pending:
      case SyncOperationStatus.processing:
        return StatusChipType.info;
      case SyncOperationStatus.failed:
      case SyncOperationStatus.quarantined:
        return StatusChipType.danger;
      case SyncOperationStatus.cancelled:
        return StatusChipType.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final diag = syncVm.diagnosticFor(op.operationId);
    final isBlocked =
        op.status == SyncOperationStatus.failed ||
        op.status == SyncOperationStatus.quarantined;

    return Padding(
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
                    '#${op.sequenceOrder} • ${op.aggregateType}/${op.aggregateId}',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                StatusChip(
                  label: op.status.name.toUpperCase(),
                  type: _chipType(op.status),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              'Op: ${op.operationType} • Key: ${op.idempotencyKey}\n'
              'SHA-256: ${op.payloadHash.length > 24 ? '${op.payloadHash.substring(0, 24)}…' : op.payloadHash}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            if (op.embeddedAck != null)
              Text(
                'Embedded ACK (D26): ${op.embeddedAck!.serverVersionOrEtag ?? "confirmed"}',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkSuccessText
                      : AppColors.lightSuccessText,
                ),
              ),
            if (diag.lastErrorMessage != null || diag.nextRetryAt != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  [
                    if (diag.lastErrorMessage != null)
                      'Attempt ${diag.attemptCount}'
                          '${diag.lastStatusCode != null ? ' (HTTP ${diag.lastStatusCode})' : ''}: '
                          '${diag.lastErrorMessage}',
                    if (op.status == SyncOperationStatus.pending &&
                        diag.nextRetryAt != null)
                      'Next backoff retry: ${diag.nextRetryAt!.toLocal().toIso8601String()}',
                  ].join('\n'),
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkDangerText
                        : AppColors.lightDangerText,
                  ),
                ),
              ),
            if (isBlocked || op.status == SyncOperationStatus.pending) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (isBlocked)
                    TextButton.icon(
                      onPressed: () => syncVm.retryOperation(op.operationId),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Retry'),
                    ),
                  TextButton.icon(
                    onPressed: () async {
                      final confirmed = await showGlassConfirmDialog(
                        context: context,
                        title: 'Cancel Sync Operation?',
                        message:
                            'Cancel ${op.operationType} (#${op.sequenceOrder})? It will not be sent to the server and will unblock subsequent FIFO operations on this aggregate.',
                        confirmLabel: 'Cancel Op',
                        isDestructive: true,
                      );
                      if (!confirmed) return;
                      await syncVm.cancelOperation(op.operationId);
                    },
                    icon: const Icon(Icons.cancel_outlined, size: 16),
                    label: const Text('Cancel'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
