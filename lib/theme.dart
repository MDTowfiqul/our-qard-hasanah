// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

/// ListKori look, as original approximations — no ListKori assets.
/// Cream background, deep teal primary, orange accent, mint cards.
class QardColors {
  static const Color cream = Color(0xFFF5F1E8);
  static const Color teal = Color(0xFF0F766E);
  static const Color tealDark = Color(0xFF115E59);
  static const Color orange = Color(0xFFEA580C);
  static const Color mint = Color(0xFFD1FAE5);
  static const Color mintDark = Color(0xFFA7F3D0);
  static const Color tickGreen = Color(0xFF16A34A);
  static const Color ink = Color(0xFF1F2937);
  static const Color darkBackground = Color(0xFF111827);
  static const Color darkCard = Color(0xFF1F2937);
}

class QardTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: QardColors.teal,
      brightness: Brightness.light,
    );
    return ThemeData(
      colorScheme: scheme.copyWith(
        primary: QardColors.teal,
        secondary: QardColors.orange,
      ),
      scaffoldBackgroundColor: QardColors.cream,
      useMaterial3: true,
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: QardColors.orange,
        foregroundColor: Colors.white,
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: QardColors.teal,
      brightness: Brightness.dark,
    );
    return ThemeData(
      colorScheme: scheme.copyWith(
        primary: QardColors.tealDark,
        secondary: QardColors.orange,
      ),
      scaffoldBackgroundColor: QardColors.darkBackground,
      useMaterial3: true,
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: QardColors.orange,
        foregroundColor: Colors.white,
      ),
    );
  }
}
