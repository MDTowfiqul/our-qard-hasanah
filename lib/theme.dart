// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

/// Qard Hasanah design tokens — Expensy-adapted Material 3 system.
///
/// Brand kept from the approved ListKori look: deep teal seed, orange
/// accent, warm cream light surface. Expensy's contribution: everything
/// derives from one seed per brightness (no hand-picked surface per
/// screen), flat tinted cards with hairline borders instead of shadows,
/// one type scale, one radius scale. Screens must use these tokens
/// (Theme.of / colorScheme) — no hardcoded surface or card colors.
class QardColors {
  /// Brand seed. Everything in both themes derives from this.
  static const Color teal = Color(0xFF0F766E);
  static const Color tealDark = Color(0xFF115E59);
  static const Color orange = Color(0xFFEA580C);
  static const Color cream = Color(0xFFF5F1E8);
  static const Color tickGreen = Color(0xFF16A34A);

  /// Semantic state colors (Expensy-style constants).
  static const Color success = Color(0xFF2E7D32);
  static const Color danger = Color(0xFFC62828);
  static const Color warning = Color(0xFFE65100);

  /// Card badges: yellow = large loans stopped, red = all loans stopped.
  static const Color cardYellow = Color(0xFFF9A825);
  static const Color cardRed = Color(0xFFC62828);

  /// Dark theme surfaces (AMOLED-leaning, Expensy-style).
  static const Color darkBackground = Color(0xFF0F0F0F);
  static const Color darkContainer = Color(0xFF1C1C1C);
}

/// One radius scale (Expensy): cards 20, hero 24, sheets/dialogs 24,
/// nav bar 22, FAB squircle 20, inputs 12, list tiles 16.
class QardRadii {
  static const double card = 20;
  static const double hero = 24;
  static const double sheet = 24;
  static const double navBar = 22;
  static const double fab = 20;
  static const double input = 12;
  static const double tile = 16;
  static const double chip = 12;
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
      seedColor: QardColors.teal,
      brightness: Brightness.light,
    ).copyWith(
      primary: QardColors.teal,
      secondary: QardColors.orange,
      // Warm cream surface keeps the ListKori identity; containers
      // come from the seed so cards stay in the same family.
      surface: const Color(0xFFFAF7EF),
    );
    return _build(scheme, Brightness.light);
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: QardColors.teal,
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF2DD4BF),
      secondary: QardColors.orange,
      surface: QardColors.darkBackground,
      surfaceContainerHighest: QardColors.darkContainer,
    );
    return _build(scheme, Brightness.dark);
  }

  static ThemeData _build(ColorScheme scheme, Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final cardBorder = BorderSide(
      color: scheme.outlineVariant.withAlpha(isLight ? 102 : 77),
    );
    return ThemeData(
      colorScheme: scheme,
      brightness: brightness,
      useMaterial3: true,
      scaffoldBackgroundColor: scheme.surface,
      // Type scale: one scale, two weights. Headings w800 with tight
      // tracking (Expensy); amounts use titleLarge/headlineSmall.
      textTheme: const TextTheme(
        headlineSmall: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4),
        titleLarge: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.3),
        titleMedium: TextStyle(fontWeight: FontWeight.w700),
        titleSmall: TextStyle(fontWeight: FontWeight.w700),
        labelSmall: TextStyle(
            fontWeight: FontWeight.w700, letterSpacing: 1.2, fontSize: 11),
        bodyMedium: TextStyle(height: 1.4),
      ),
      // Flat tinted cards with a hairline border, no shadow (Expensy).
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerHighest,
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
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: scheme.onSurface,
        ),
      ),
      // Floating nav bar (Expensy MainShell): 64 high, radius 22,
      // labels hidden — icons + the selected indicator carry the
      // navigation (Bengali labels overflow at 360px wide). Labels
      // still feed screen-reader semantics.
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: scheme.surfaceContainer,
        elevation: 0,
        indicatorColor: scheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: QardColors.orange,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(QardRadii.fab),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(QardRadii.input),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(QardRadii.input),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(QardRadii.input),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(QardRadii.chip),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        selectedColor: scheme.primaryContainer,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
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
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withAlpha(102),
        space: 1,
        thickness: 1,
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(QardRadii.sheet),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainer,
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
