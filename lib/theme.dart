// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

/// Qard Hasanah design tokens — HisabBoi-adapted system (2026-12-12).
///
/// Adapted from HisabBoi's Play Store design language, not copied:
/// emerald green primary, white cards on a pale green-gray ground,
/// red reserved for overdue/due amounts, mint tint for the active
/// chip / nav pill, serif Bengali display headings over a clean sans
/// body. Screens use these tokens (Theme.of / colorScheme) — no
/// hardcoded surface or card colors.
class QardColors {
  /// Brand emerald. Everything in both themes derives from this.
  static const Color emerald = Color(0xFF0E9F6E);
  static const Color emeraldDeep = Color(0xFF0B8A5F);
  static const Color emeraldBright = Color(0xFF10B981);

  /// Pale green-gray ground the white cards sit on (light theme).
  static const Color ground = Color(0xFFF4F7F5);

  /// Mint tint: active filter chip, nav indicator pill, icon chips.
  static const Color mint = Color(0xFFD9F2E6);

  /// Semantic state colors. Red is only for overdue / due amounts.
  static const Color success = Color(0xFF0E9F6E);
  static const Color danger = Color(0xFFE5484D);
  static const Color warning = Color(0xFFD97706);

  /// Card badges: yellow = large loans stopped, red = all loans stopped.
  static const Color cardYellow = Color(0xFFF9A825);
  static const Color cardRed = Color(0xFFE5484D);

  /// Dark theme surfaces: deep green-charcoal, emerald accents.
  static const Color darkBackground = Color(0xFF0E1512);
  static const Color darkContainer = Color(0xFF17211C);
}

/// Bundled font families (assets/fonts/, downloaded in CI from
/// google/fonts — see tools/make_assets.py and the workflow).
/// Serif carries display headings and big numbers; sans carries body.
class QardFonts {
  static const String serif = 'NotoSerifBengali';
  static const String sans = 'NotoSansBengali';
}

/// One radius scale: cards 20, hero 24, sheets/dialogs 24, FAB
/// squircle 18, inputs 14, avatar squares ~28% of size, chips pill.
class QardRadii {
  static const double card = 20;
  static const double hero = 24;
  static const double sheet = 24;
  static const double fab = 18;
  static const double input = 14;
  static const double tile = 16;
  static const double chip = 999;
}

/// One spacing scale: screen padding 16, section gap 24, item gap 12,
/// tight gap 8, hairline divider indent 68 (ledger rows).
class QardSpacing {
  static const double screen = 16;
  static const double section = 24;
  static const double item = 12;
  static const double tight = 8;
  static const double dividerIndent = 68;
}

class QardTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: QardColors.emerald,
      brightness: Brightness.light,
    ).copyWith(
      primary: QardColors.emerald,
      onPrimary: Colors.white,
      secondary: QardColors.emeraldDeep,
      error: QardColors.danger,
      surface: QardColors.ground,
      surfaceContainerLowest: Colors.white,
      surfaceContainer: Colors.white,
      surfaceContainerHighest: Colors.white,
      primaryContainer: QardColors.mint,
      onPrimaryContainer: QardColors.emeraldDeep,
    );
    return _build(scheme, Brightness.light);
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: QardColors.emerald,
      brightness: Brightness.dark,
    ).copyWith(
      primary: QardColors.emeraldBright,
      onPrimary: const Color(0xFF052E1F),
      secondary: QardColors.emerald,
      error: const Color(0xFFFF8A8E),
      surface: QardColors.darkBackground,
      surfaceContainerLowest: QardColors.darkContainer,
      surfaceContainer: QardColors.darkContainer,
      surfaceContainerHighest: QardColors.darkContainer,
      primaryContainer: const Color(0xFF123B2A),
      onPrimaryContainer: QardColors.mint,
    );
    return _build(scheme, Brightness.dark);
  }

  static ThemeData _build(ColorScheme scheme, Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final cardBorder = BorderSide(
      color: scheme.outlineVariant.withAlpha(isLight ? 140 : 90),
    );
    const serif = QardFonts.serif;
    return ThemeData(
      colorScheme: scheme,
      brightness: brightness,
      useMaterial3: true,
      fontFamily: QardFonts.sans,
      scaffoldBackgroundColor: scheme.surface,
      // Serif display headings + big numbers (HisabBoi), sans body.
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
            fontFamily: serif, fontWeight: FontWeight.w700, letterSpacing: -0.3),
        titleLarge: TextStyle(
            fontFamily: serif, fontWeight: FontWeight.w700, letterSpacing: -0.2),
        titleMedium: TextStyle(
            fontFamily: serif, fontWeight: FontWeight.w700),
        titleSmall: TextStyle(fontWeight: FontWeight.w700),
        labelSmall: TextStyle(
            fontWeight: FontWeight.w700, letterSpacing: 0.6, fontSize: 11),
        bodyMedium: TextStyle(height: 1.4),
      ),
      // White cards on the pale ground, hairline border, no shadow.
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(QardRadii.card),
          side: cardBorder,
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: serif,
          fontSize: 21,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: scheme.onSurface,
        ),
      ),
      // Bottom nav WITH Bengali labels (HisabBoi): short labels
      // (হোম / ঋণগ্রহীতা / ঋণদাতা / ইতিহাস / কার্যকলাপ) fit 360px —
      // proven by the widget test. Active tab: emerald icon+label on
      // a mint pill indicator.
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: scheme.surfaceContainerLowest,
        elevation: 0,
        indicatorColor: scheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? scheme.primary
                : scheme.onSurface.withAlpha(166),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected
                ? scheme.primary
                : scheme.onSurface.withAlpha(166),
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: QardColors.emerald,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(QardRadii.fab),
        ),
      ),
      // Pill primary buttons (HisabBoi "+ Add" / save actions).
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: QardColors.emerald,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(QardRadii.input),
          borderSide: cardBorder,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(QardRadii.input),
          borderSide: cardBorder,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(QardRadii.input),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      // Filter chips: pill, active = mint tint with emerald text
      // (HisabBoi Transactions filters), no checkmark.
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(QardRadii.chip),
          side: BorderSide(color: scheme.outlineVariant.withAlpha(140)),
        ),
        backgroundColor: scheme.surfaceContainerLowest,
        selectedColor: scheme.primaryContainer,
        showCheckmark: false,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: scheme.onSurface.withAlpha(204),
        ),
        secondaryLabelStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: scheme.onPrimaryContainer,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(QardRadii.tile),
        ),
        titleTextStyle: TextStyle(
          fontFamily: QardFonts.sans,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        subtitleTextStyle: TextStyle(
          fontFamily: QardFonts.sans,
          fontSize: 12.5,
          color: scheme.onSurface.withAlpha(153),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withAlpha(120),
        space: 1,
        thickness: 1,
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(QardRadii.sheet),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(QardRadii.sheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}
