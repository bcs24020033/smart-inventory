import 'package:flutter/material.dart';

/// Centralized color palette for Smart Inventory Liquid Glass UI design system.
/// Provides WCAG-friendly adaptive tints for both Light Mode and Dark Mode.
abstract class AppColors {
  // Soft Blue Gradient Background Palette - Light Mode
  static const Color lightGradientStart = Color(0xFFF0F9FF);
  static const Color lightGradientMiddle = Color(0xFFBAE6FD);
  static const Color lightGradientEnd = Color(0xFF7DD3FC);

  // Soft Blue Gradient Background Palette - Dark Mode
  static const Color darkGradientStart = Color(0xFF0F172A);
  static const Color darkGradientMiddle = Color(0xFF1E293B);
  static const Color darkGradientEnd = Color(0xFF0C4A6E);

  // Liquid Glass Surface Tints - Light Mode
  static const Color lightGlassSurface = Color(0x73FFFFFF); // ~45% White
  static const Color lightGlassBorder = Color(0xCCFFFFFF); // ~80% White
  static const Color lightGlassHighlight = Color(0x99FFFFFF);
  static const Color lightModalSurface = Color(0xF2F8FCFF);
  static const Color lightInputFill = Color(0xB3FFFFFF);
  static const Color lightDivider = Color(0x330F172A);

  // Liquid Glass Surface Tints - Dark Mode
  static const Color darkGlassSurface = Color(0x401E293B); // ~25% Slate
  static const Color darkGlassBorder = Color(0x4D38BDF8); // ~30% Cyan Accent
  static const Color darkGlassHighlight = Color(0x3338BDF8);
  static const Color darkModalSurface = Color(0xF0152236);
  static const Color darkInputFill = Color(0x660F172A);
  static const Color darkDivider = Color(0x33CBD5E1);

  // Primary & Accent Colors
  static const Color primaryBlue = Color(0xFF0284C7);
  static const Color primaryBlueDark = Color(0xFF38BDF8);
  static const Color accentCyan = Color(0xFF06B6D4);

  // Neutral Colors - Light Mode
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF64748B);

  // Neutral Colors - Dark Mode
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  // Base Status & Indicator Colors (preserved for backwards compatibility)
  static const Color successGreen = Color(0xFF10B981);
  static const Color successGreenBg = Color(0x3310B981);

  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color warningOrangeBg = Color(0x33F59E0B);

  static const Color dangerRed = Color(0xFFEF4444);
  static const Color dangerRedBg = Color(0x33EF4444);

  static const Color infoBlue = Color(0xFF3B82F6);
  static const Color infoBlueBg = Color(0x333B82F6);

  // High-Contrast Adaptive Status Foregrounds (DEF-UI-02)
  static const Color lightSuccessText = Color(0xFF047857);
  static const Color darkSuccessText = Color(0xFF34D399);

  static const Color lightWarningText = Color(0xFFB45309);
  static const Color darkWarningText = Color(0xFFFBBF24);

  static const Color lightDangerText = Color(0xFFB91C1C);
  static const Color darkDangerText = Color(0xFFF87171);

  static const Color lightInfoText = Color(0xFF1D4ED8);
  static const Color darkInfoText = Color(0xFF60A5FA);

  static Color textPrimary(Brightness brightness) =>
      brightness == Brightness.dark ? darkTextPrimary : lightTextPrimary;

  static Color textSecondary(Brightness brightness) =>
      brightness == Brightness.dark ? darkTextSecondary : lightTextSecondary;

  static Color textMuted(Brightness brightness) =>
      brightness == Brightness.dark ? darkTextMuted : lightTextMuted;

  static Color primaryFor(Brightness brightness) =>
      brightness == Brightness.dark ? primaryBlueDark : primaryBlue;

  static Color modalSurface(Brightness brightness) =>
      brightness == Brightness.dark ? darkModalSurface : lightModalSurface;

  static Color inputFill(Brightness brightness) =>
      brightness == Brightness.dark ? darkInputFill : lightInputFill;

  static Color dividerFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkDivider : lightDivider;
}
