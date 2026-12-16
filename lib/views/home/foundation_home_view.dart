import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../components/glass_button.dart';
import '../components/glass_card.dart';
import '../components/status_chip.dart';

/// Foundation Demo View displaying Liquid Glass UI components and Adaptive Theme controls.
class FoundationHomeView extends StatelessWidget {
  const FoundationHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final themeViewModel = context.watch<ThemeViewModel>();
    final brightness = Theme.of(context).brightness;

    return Container(
      decoration: AppTheme.backgroundGradient(brightness),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Smart Inventory Foundation'),
          actions: [
            IconButton(
              icon: Icon(
                themeViewModel.isDarkMode
                    ? Icons.dark_mode
                    : (themeViewModel.isLightMode
                          ? Icons.light_mode
                          : Icons.brightness_auto),
              ),
              tooltip: 'Toggle Theme',
              onPressed: () => themeViewModel.toggleTheme(),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: AppSpacing.paddingMd,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Glass Card
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: AppSpacing.paddingXs,
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withAlpha(50),
                              borderRadius: AppRadius.borderRadiusSm,
                            ),
                            child: const Icon(
                              Icons.inventory_2_outlined,
                              color: AppColors.primaryBlue,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Liquid Glass UI System',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  'Balanced Glass Strength • Soft Blue Gradient',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Status Chips Section
                Text(
                  'Status Indicators',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                const GlassCard(
                  child: Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      StatusChip(
                        label: 'Fresh & Optimal',
                        type: StatusChipType.fresh,
                      ),
                      StatusChip(
                        label: 'Expiring Soon (3 days)',
                        type: StatusChipType.warning,
                      ),
                      StatusChip(label: 'Expired', type: StatusChipType.danger),
                      StatusChip(
                        label: 'System Active',
                        type: StatusChipType.info,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Theme Mode Selector Card
                Text(
                  'Adaptive Theme Control',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Current Mode: ${themeViewModel.themeMode.name.toUpperCase()}',
                        style: Theme.of(context).textTheme.bodyLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Expanded(
                            child: GlassButton(
                              label: 'Light',
                              icon: Icons.light_mode,
                              isPrimary: themeViewModel.isLightMode,
                              onPressed: () =>
                                  themeViewModel.setThemeMode(ThemeMode.light),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: GlassButton(
                              label: 'Dark',
                              icon: Icons.dark_mode,
                              isPrimary: themeViewModel.isDarkMode,
                              onPressed: () =>
                                  themeViewModel.setThemeMode(ThemeMode.dark),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: GlassButton(
                              label: 'System',
                              icon: Icons.brightness_auto,
                              isPrimary: themeViewModel.isSystemMode,
                              onPressed: () =>
                                  themeViewModel.setThemeMode(ThemeMode.system),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Component Sandbox
                Text(
                  'Glass Components Sandbox',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                GlassCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: GlassButton(
                              label: 'Primary Glass',
                              icon: Icons.check,
                              isPrimary: true,
                              onPressed: () {},
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: GlassButton(
                              label: 'Secondary Glass',
                              icon: Icons.layers,
                              isPrimary: false,
                              onPressed: () {},
                            ),
                          ),
                        ],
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
