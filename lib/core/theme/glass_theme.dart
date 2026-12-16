import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Data class specifying Balanced Glass strength parameters.
class GlassThemeData {
  final double blurSigmaX;
  final double blurSigmaY;
  final Color surfaceColor;
  final Color borderColor;
  final Color highlightColor;
  final double borderWidth;
  final List<Color> gradientColors;

  const GlassThemeData({
    required this.blurSigmaX,
    required this.blurSigmaY,
    required this.surfaceColor,
    required this.borderColor,
    required this.highlightColor,
    this.borderWidth = 1.2,
    required this.gradientColors,
  });

  /// Light Mode Balanced Glass Configuration
  static const GlassThemeData light = GlassThemeData(
    blurSigmaX: 14.0,
    blurSigmaY: 14.0,
    surfaceColor: AppColors.lightGlassSurface,
    borderColor: AppColors.lightGlassBorder,
    highlightColor: AppColors.lightGlassHighlight,
    borderWidth: 1.2,
    gradientColors: [Color(0x80FFFFFF), Color(0x40FFFFFF)],
  );

  /// Dark Mode Balanced Glass Configuration
  static const GlassThemeData dark = GlassThemeData(
    blurSigmaX: 16.0,
    blurSigmaY: 16.0,
    surfaceColor: AppColors.darkGlassSurface,
    borderColor: AppColors.darkGlassBorder,
    highlightColor: AppColors.darkGlassHighlight,
    borderWidth: 1.2,
    gradientColors: [Color(0x401E293B), Color(0x200F172A)],
  );

  /// Resolves the GlassThemeData for a given Brightness.
  static GlassThemeData ofBrightness(Brightness brightness) {
    return brightness == Brightness.dark ? dark : light;
  }
}
