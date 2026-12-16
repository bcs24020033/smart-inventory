import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/glass_theme.dart';

/// Reusable Liquid Glass Action Button component with interactive feedback.
class GlassButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isPrimary;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;

  const GlassButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.isLoading = false,
    this.isPrimary = true,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    ),
    this.borderRadius,
  });

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final glassTheme = GlassThemeData.ofBrightness(brightness);
    final effectiveRadius = widget.borderRadius ?? AppRadius.borderRadiusMd;

    final isDisabled = widget.onPressed == null || widget.isLoading;
    final isDark = brightness == Brightness.dark;

    final baseSurface = widget.isPrimary
        ? (isDark
              ? AppColors.primaryBlue.withAlpha(208)
              : AppColors.primaryBlue.withAlpha(228))
        : glassTheme.surfaceColor;

    final activeSurface = isDisabled
        ? (isDark
              ? AppColors.darkGlassSurface.withAlpha(110)
              : AppColors.lightGlassSurface.withAlpha(140))
        : (_isPressed ? baseSurface.withAlpha(245) : baseSurface);

    final textColor = isDisabled
        ? AppColors.textMuted(brightness)
        : (widget.isPrimary
              ? Colors.white
              : AppColors.textPrimary(brightness));

    return Semantics(
      button: true,
      enabled: !isDisabled,
      label: widget.label,
      child: AnimatedScale(
      scale: _isPressed ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 100),
      child: ClipRRect(
        borderRadius: effectiveRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: glassTheme.blurSigmaX,
            sigmaY: glassTheme.blurSigmaY,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: effectiveRadius,
              onTapDown: isDisabled
                  ? null
                  : (_) => setState(() => _isPressed = true),
              onTapUp: isDisabled
                  ? null
                  : (_) => setState(() => _isPressed = false),
              onTapCancel: isDisabled
                  ? null
                  : () => setState(() => _isPressed = false),
              onTap: isDisabled ? null : widget.onPressed,
              child: Container(
                padding: widget.padding,
                decoration: BoxDecoration(
                  borderRadius: effectiveRadius,
                  color: activeSurface,
                  border: Border.all(
                    color: widget.isPrimary
                        ? Colors.white.withAlpha(100)
                        : glassTheme.borderColor,
                    width: glassTheme.borderWidth,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.isLoading) ...[
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(textColor),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ] else if (widget.icon != null) ...[
                      Icon(widget.icon, size: 18, color: textColor),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }
}
