import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Offline Arabic typography hierarchy:
/// - UI font: 'IBMPlexSansArabic' (strictly bounded sizes & weights)
/// - Quran & vocalized Dhikr font: 'AmiriQuran'
class AppTypography {
  const AppTypography._();

  static const String uiFont = 'IBMPlexSansArabic';
  static const String quranFont = 'AmiriQuran';

  static TextTheme buildTextTheme(
    TarteelPalette palette, {
    required bool isSeniorMode,
  }) {
    final scale = isSeniorMode ? 1.32 : 1.0;

    return TextTheme(
      headlineLarge: TextStyle(
        fontFamily: uiFont,
        fontSize: (26 * scale).roundToDouble(),
        fontWeight: FontWeight.w700,
        height: 1.35,
        color: palette.textPrimary,
      ),
      headlineMedium: TextStyle(
        fontFamily: uiFont,
        fontSize: (20 * scale).roundToDouble(),
        fontWeight: FontWeight.w700,
        height: 1.4,
        color: palette.textPrimary,
      ),
      titleMedium: TextStyle(
        fontFamily: uiFont,
        fontSize: (16 * scale).roundToDouble(),
        fontWeight: FontWeight.w600,
        height: 1.45,
        color: palette.textPrimary,
      ),
      bodyLarge: TextStyle(
        fontFamily: uiFont,
        fontSize: (15 * scale).roundToDouble(),
        fontWeight: isSeniorMode ? FontWeight.w600 : FontWeight.w400,
        height: 1.65,
        color: palette.textBody,
      ),
      bodyMedium: TextStyle(
        fontFamily: uiFont,
        fontSize: (13.5 * scale).roundToDouble(),
        fontWeight: isSeniorMode ? FontWeight.w500 : FontWeight.w400,
        height: 1.55,
        color: palette.textSecondary,
      ),
      labelLarge: TextStyle(
        fontFamily: uiFont,
        fontSize: (14 * scale).roundToDouble(),
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: palette.textPrimary,
      ),
      labelSmall: TextStyle(
        fontFamily: uiFont,
        fontSize: (12 * scale).roundToDouble(),
        fontWeight: FontWeight.w500,
        height: 1.3,
        color: palette.textSecondary,
      ),
    );
  }

  /// Uthmani Quranic verse style with authentic Mushaf font & balanced line height.
  static TextStyle quranTextStyle(
    TarteelPalette palette, {
    double fontSize = 24,
    bool isSeniorMode = false,
    String fontFamily = 'KFGQPCHafs',
    double? height,
    Color? color,
  }) {
    final effectiveSize = isSeniorMode ? fontSize * 1.25 : fontSize;
    final defaultHeight = fontFamily == 'KFGQPCHafs' ? 1.92 : 2.1;
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: effectiveSize,
      fontWeight: FontWeight.w400,
      height: height ?? defaultHeight,
      color: color ?? palette.textPrimary,
    );
  }

  /// Vocalized Adhkar / Dua reading style.
  static TextStyle dhikrTextStyle(
    TarteelPalette palette, {
    double fontSize = 22,
    bool isSeniorMode = false,
  }) {
    final effectiveSize = isSeniorMode ? fontSize * 1.28 : fontSize;
    return TextStyle(
      fontFamily: quranFont,
      fontSize: effectiveSize,
      fontWeight: FontWeight.w400,
      height: 2.0,
      color: palette.textPrimary,
    );
  }
}
