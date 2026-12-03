import 'package:material_ui/material_ui.dart';

/// Semantic color tokens shared by every screen.
///
/// Screens must not use raw hex values: they pick a token so the visual system
/// stays consistent and contrast is reviewed in one place.
abstract final class DockColors {
  // Foundations.
  static const Color background = Color(0xFF07090D);
  static const Color backgroundLift = Color(0xFF0B0F15);
  static const Color shadow = Color(0xFF04060A);
  static const Color surface = Color(0xFF151A22);
  static const Color surfaceStrong = Color(0xFF1C2430);
  static const Color surfaceMuted = Color(0xFF10151C);
  static const Color hairline = Color(0x1FFFFFFF);
  static const Color hairlineStrong = Color(0x33FFFFFF);

  // Ambient accents.
  static const Color accent = Color(0xFF83D8FF);
  static const Color accentDeep = Color(0xFF2F8FBF);
  static const Color mint = Color(0xFF82E6B0);
  static const Color amber = Color(0xFFF2C46B);
  static const Color rose = Color(0xFFFF8F9B);
  static const Color violet = Color(0xFFB9A5FF);

  // Text.
  static const Color textPrimary = Color(0xFFF2F6FA);
  static const Color textSecondary = Color(0xFFB3C0CD);
  static const Color textTertiary = Color(0xFF7C8A99);
  static const Color textOnAccent = Color(0xFF04222E);
}

/// Radii and spacing steps; keeps surfaces nested rather than arbitrary.
abstract final class DockRadii {
  static const double card = 28;
  static const double tile = 22;
  static const double pill = 999;
}

abstract final class DockSpacing {
  static const double screen = 20;
  static const double section = 24;
  static const double card = 20;
  static const double gap = 12;
}

/// Text styles. Numerals use tabular figures so live readings do not jitter.
abstract final class DockTextStyles {
  static const List<FontFeature> _tabular = <FontFeature>[FontFeature.tabularFigures()];

  static const TextStyle clock = TextStyle(
    fontSize: 76,
    height: 1,
    fontWeight: FontWeight.w300,
    letterSpacing: -3,
    fontFeatures: _tabular,
    color: DockColors.textPrimary,
  );

  static const TextStyle reading = TextStyle(
    fontSize: 44,
    height: 1.05,
    fontWeight: FontWeight.w600,
    letterSpacing: -1.2,
    fontFeatures: _tabular,
    color: DockColors.textPrimary,
  );

  static const TextStyle readingSmall = TextStyle(
    fontSize: 28,
    height: 1.1,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
    fontFeatures: _tabular,
    color: DockColors.textPrimary,
  );

  static const TextStyle title = TextStyle(
    fontSize: 21,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: DockColors.textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontSize: 15,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: DockColors.textSecondary,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 13,
    height: 1.4,
    fontWeight: FontWeight.w400,
    color: DockColors.textTertiary,
  );

  static const TextStyle metaLabel = TextStyle(
    fontSize: 11,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.8,
    color: DockColors.textTertiary,
  );
}

ThemeData buildDockTheme() {
  const ColorScheme scheme = ColorScheme.dark(
    primary: DockColors.accent,
    onPrimary: DockColors.textOnAccent,
    secondary: DockColors.mint,
    onSecondary: DockColors.textOnAccent,
    surface: DockColors.surface,
    onSurface: DockColors.textPrimary,
    surfaceContainerHighest: DockColors.surfaceStrong,
    error: DockColors.rose,
    onError: Color(0xFF2A0A0F),
    outline: DockColors.hairlineStrong,
  );

  final ThemeData base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    colorScheme: scheme,
    splashFactory: InkSparkle.splashFactory,
  );

  return base.copyWith(
    scaffoldBackgroundColor: DockColors.background,
    canvasColor: DockColors.background,
    dividerColor: DockColors.hairline,
    textTheme: base.textTheme.copyWith(
      displayLarge: DockTextStyles.clock,
      displayMedium: DockTextStyles.reading,
      headlineSmall: DockTextStyles.title,
      titleLarge: DockTextStyles.title,
      titleMedium: DockTextStyles.body.copyWith(
        color: DockColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: DockTextStyles.body,
      bodyMedium: DockTextStyles.body.copyWith(fontSize: 14),
      labelLarge: DockTextStyles.metaLabel,
      labelMedium: DockTextStyles.metaLabel.copyWith(letterSpacing: 1.2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: DockColors.accent,
        foregroundColor: DockColors.textOnAccent,
        minimumSize: const Size(96, 48),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: DockColors.textPrimary,
        minimumSize: const Size(96, 48),
        side: const BorderSide(color: DockColors.hairlineStrong),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: DockColors.accent,
        minimumSize: const Size(48, 48),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) =>
            states.contains(WidgetState.selected) ? DockColors.background : DockColors.textTertiary,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) =>
            states.contains(WidgetState.selected) ? DockColors.accent : DockColors.surfaceStrong,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: DockColors.surfaceStrong,
      contentTextStyle: TextStyle(color: DockColors.textPrimary),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
