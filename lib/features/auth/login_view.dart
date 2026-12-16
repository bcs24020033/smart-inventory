/// Liquid Glass Authentication Screen with adaptive Light/Dark Mode support.
/// Remediates AUD-CRIT-03: zero hardcoded prefilled credentials in source/UI.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../viewmodels/auth_workspace_viewmodel.dart';
import '../../viewmodels/sync_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../../views/components/glass_button.dart';
import '../../views/components/glass_card.dart';
import '../../views/components/glass_ui_kit.dart';
import '../../views/components/status_chip.dart';
import '../sync/sync_monitor_view.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthWorkspaceViewModel authVm) async {
    await authVm.signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthWorkspaceViewModel>();
    final syncVm = context.watch<SyncViewModel>();
    final themeVm = context.watch<ThemeViewModel>();
    final brightness = Theme.of(context).brightness;
    final primary = AppColors.primaryFor(brightness);

    return GlassScaffold(
      appBar: AppBar(
        title: const Text('Smart Inventory'),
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
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: AppSpacing.paddingMd,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GlassCard(
                  padding: AppSpacing.paddingLg,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: primary.withAlpha(36),
                              borderRadius: AppRadius.borderRadiusMd,
                            ),
                            child: Icon(
                              Icons.inventory_2_rounded,
                              color: primary,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Welcome Back',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Multi-Workspace Offline-First Inventory',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          StatusChip(
                            label: 'Offline-First',
                            type: StatusChipType.fresh,
                            icon: Icons.cloud_done_outlined,
                          ),
                          StatusChip(
                            label: 'RBAC Enforced',
                            type: StatusChipType.info,
                            icon: Icons.verified_user_outlined,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (authVm.errorMessage != null) ...[
                        GlassErrorBanner(
                          message: authVm.errorMessage!,
                          onDismiss: authVm.clearError,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      GlassTextField(
                        controller: _emailController,
                        label: 'Work Email',
                        hint: 'owner@smartinventory.app',
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      GlassTextField(
                        controller: _passwordController,
                        label: 'Password',
                        hint: 'Enter your password',
                        prefixIcon: Icons.lock_outline,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(authVm),
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? 'Show password'
                              : 'Hide password',
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      GlassButton(
                        label: 'Sign In Securely',
                        icon: Icons.login_rounded,
                        isLoading: authVm.isLoading,
                        onPressed: () => _submit(authVm),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Endpoint: ${syncVm.configuredApiBaseUrl}\n'
                        'Session tokens persist via FlutterSecureStorage. '
                        'Select your active Workspace after sign-in (D01).',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Center(
                        child: TextButton.icon(
                          onPressed: () =>
                              showApiUrlConfigSheet(context, syncVm),
                          icon: const Icon(Icons.dns_outlined, size: 16),
                          label: const Text('Configure Server URL'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
