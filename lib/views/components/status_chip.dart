import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';

enum StatusChipType { fresh, warning, danger, info }

/// Liquid Glass Status Chip component with adaptive Light & Dark mode contrast.
class StatusChip extends StatelessWidget {
  final String label;
  final StatusChipType type;
  final IconData? icon;

  const StatusChip({
    super.key,
    required this.label,
    required this.type,
    this.icon,
  });

  Color _getBgColor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    switch (type) {
      case StatusChipType.fresh:
        return isDark ? const Color(0x3310B981) : const Color(0x2E047857);
      case StatusChipType.warning:
        return isDark ? const Color(0x33F59E0B) : const Color(0x33D97706);
      case StatusChipType.danger:
        return isDark ? const Color(0x33EF4444) : const Color(0x2EB91C1C);
      case StatusChipType.info:
        return isDark ? const Color(0x3338BDF8) : const Color(0x2E1D4ED8);
    }
  }

  Color _getFgColor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    switch (type) {
      case StatusChipType.fresh:
        return isDark ? AppColors.darkSuccessText : AppColors.lightSuccessText;
      case StatusChipType.warning:
        return isDark ? AppColors.darkWarningText : AppColors.lightWarningText;
      case StatusChipType.danger:
        return isDark ? AppColors.darkDangerText : AppColors.lightDangerText;
      case StatusChipType.info:
        return isDark ? AppColors.darkInfoText : AppColors.lightInfoText;
    }
  }

  IconData _getDefaultIcon() {
    switch (type) {
      case StatusChipType.fresh:
        return Icons.check_circle_outline;
      case StatusChipType.warning:
        return Icons.access_time;
      case StatusChipType.danger:
        return Icons.error_outline;
      case StatusChipType.info:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final fgColor = _getFgColor(brightness);
    final bgColor = _getBgColor(brightness);
    final chipIcon = icon ?? _getDefaultIcon();

    return Semantics(
      label: label,
      child: ClipRRect(
        borderRadius: AppRadius.borderRadiusFull,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: AppRadius.borderRadiusFull,
              border: Border.all(color: fgColor.withAlpha(140), width: 1.0),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(chipIcon, size: 14, color: fgColor),
                const SizedBox(width: AppSpacing.xxs),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fgColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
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
