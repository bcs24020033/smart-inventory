/// Liquid Glass Authentication Screen with Adaptive Light/Dark Mode support.
/// Provides all three mandatory authentication entry paths:
/// 1. User Login (Email + Password)
/// 2. User Registration (Full Name + Email + Password + Confirm Password)
/// 3. Guest Access (Continue as Guest into isolated Read-Only Demo Workspace)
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

enum _AuthEntryMode { login, register }

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  _AuthEntryMode _mode = _AuthEntryMode.login;
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _localValidationError;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _switchMode(_AuthEntryMode next, AuthWorkspaceViewModel authVm) {
    authVm.clearError();
    setState(() {
      _mode = next;
      _localValidationError = null;
    });
  }

  Future<void> _submit(AuthWorkspaceViewModel authVm) async {
    setState(() => _localValidationError = null);

    if (_mode == _AuthEntryMode.register) {
      final name = _fullNameController.text.trim();
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      final confirm = _confirmPasswordController.text;

      if (name.length < 2) {
        setState(
          () => _localValidationError = 'Full name must be at least 2 characters.',
        );
        return;
      }
      if (!email.contains('@')) {
        setState(
          () => _localValidationError = 'Please enter a valid email address.',
        );
        return;
      }
      if (password.length < 8) {
        setState(
          () => _localValidationError =
              'Password must be at least 8 characters long.',
        );
        return;
      }
      if (password.length > 128) {
        setState(
          () => _localValidationError =
              'Password must be at most 128 characters.',
        );
        return;
      }
      if (password != confirm) {
        setState(
          () => _localValidationError =
              'Password and Confirm Password must match.',
        );
        return;
      }

      await authVm.register(
        fullName: name,
        email: email,
        password: password,
        confirmPassword: confirm,
      );
      return;
    }

    await authVm.signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  Future<void> _continueAsGuest(AuthWorkspaceViewModel authVm) async {
    setState(() => _localValidationError = null);
    await authVm.continueAsGuest();
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthWorkspaceViewModel>();
    final syncVm = context.watch<SyncViewModel>();
    final themeVm = context.watch<ThemeViewModel>();
    final brightness = Theme.of(context).brightness;
    final primary = AppColors.primaryFor(brightness);
    final activeError = _localValidationError ?? authVm.errorMessage;
    final isRegister = _mode == _AuthEntryMode.register;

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
                                  isRegister
                                      ? 'Create Account'
                                      : 'Welcome Back',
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
                      const SizedBox(height: AppSpacing.md),
                      SegmentedButton<_AuthEntryMode>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: _AuthEntryMode.login,
                            label: Text('Sign In'),
                            icon: Icon(Icons.login_rounded, size: 16),
                          ),
                          ButtonSegment(
                            value: _AuthEntryMode.register,
                            label: Text('Register'),
                            icon: Icon(Icons.person_add_outlined, size: 16),
                          ),
                        ],
                        selected: {_mode},
                        onSelectionChanged: (s) => _switchMode(s.first, authVm),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (activeError != null) ...[
                        GlassErrorBanner(
                          message: activeError,
                          onDismiss: () {
                            setState(() => _localValidationError = null);
                            authVm.clearError();
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (isRegister) ...[
                        GlassTextField(
                          controller: _fullNameController,
                          label: 'Full Name',
                          hint: 'Jordan Lee',
                          prefixIcon: Icons.badge_outlined,
                          keyboardType: TextInputType.name,
                          textInputAction: TextInputAction.next,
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
                        hint: isRegister
                            ? 'Minimum 8 characters'
                            : 'Enter your password',
                        prefixIcon: Icons.lock_outline,
                        obscureText: _obscurePassword,
                        textInputAction: isRegister
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onSubmitted: isRegister ? null : (_) => _submit(authVm),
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
                      if (isRegister) ...[
                        const SizedBox(height: AppSpacing.md),
                        GlassTextField(
                          controller: _confirmPasswordController,
                          label: 'Confirm Password',
                          hint: 'Re-enter your password',
                          prefixIcon: Icons.lock_reset_outlined,
                          obscureText: _obscureConfirm,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(authVm),
                          suffixIcon: IconButton(
                            tooltip: _obscureConfirm
                                ? 'Show confirm password'
                                : 'Hide confirm password',
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      GlassButton(
                        label: isRegister
                            ? 'Create Account'
                            : 'Sign In Securely',
                        icon: isRegister
                            ? Icons.person_add_alt_1_rounded
                            : Icons.login_rounded,
                        isLoading: authVm.isLoading,
                        onPressed: () => _submit(authVm),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const Divider(),
                      const SizedBox(height: AppSpacing.xs),
                      GlassButton(
                        label: 'Continue as Guest',
                        icon: Icons.explore_outlined,
                        isPrimary: false,
                        isLoading: authVm.isLoading,
                        onPressed: () => _continueAsGuest(authVm),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Guest Mode opens an isolated, read-only Demo Workspace with sample inventory data. No account required.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Endpoint: ${syncVm.configuredApiBaseUrl}\n'
                        'Session tokens persist via FlutterSecureStorage.',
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
