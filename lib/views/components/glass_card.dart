import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/glass_theme.dart';

/// Reusable Liquid Glass Card Container built using native Flutter widgets and [BackdropFilter].
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;
  final double? blurSigma;
  final Color? customSurfaceColor;
  final Color? customBorderColor;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.paddingMd,
    this.margin = EdgeInsets.zero,
    this.borderRadius,
    this.onTap,
    this.blurSigma,
    this.customSurfaceColor,
    this.customBorderColor,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final glassTheme = GlassThemeData.ofBrightness(brightness);
    final effectiveRadius = borderRadius ?? AppRadius.borderRadiusLg;

    final sigma = blurSigma ?? glassTheme.blurSigmaX;
    final surfaceColor = customSurfaceColor ?? glassTheme.surfaceColor;
    final borderColor = customBorderColor ?? glassTheme.borderColor;

    Widget cardContent = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: effectiveRadius,
        gradient: customSurfaceColor == null
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: glassTheme.gradientColors,
              )
            : null,
        color: surfaceColor,
        border: Border.all(color: borderColor, width: glassTheme.borderWidth),
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );

    if (onTap != null) {
      cardContent = Material(
        color: Colors.transparent,
        borderRadius: effectiveRadius,
        child: InkWell(
          borderRadius: effectiveRadius,
          onTap: onTap,
          child: cardContent,
        ),
      );
    }

    final card = Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: effectiveRadius,
          boxShadow: [
            BoxShadow(
              color: brightness == Brightness.dark
                  ? const Color(0x47020617)
                  : const Color(0x160F172A),
              blurRadius: brightness == Brightness.dark ? 20 : 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: effectiveRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: cardContent,
          ),
        ),
      ),
    );
    if (onTap == null) return card;
    return Semantics(button: true, child: card);
  }
}
