import 'package:material_ui/material_ui.dart';

/// The website's three families (`--font-sans`, `--font-display`, `--font-latin`).
abstract final class AppFonts {
  static const body = 'packages/durra_ui/PlexArabic';
  static const latin = 'packages/durra_ui/PlexLatin';
  static const display = 'packages/durra_ui/Alexandria';

  static const tabular = [FontFeature.tabularFigures()];

  /// Alexandria is variable: weight goes in as a variation, not just `fontWeight`.
  static List<FontVariation> weight(double w) => [FontVariation('wght', w)];
}

/// The type scale (website rem × 16, tightened for phones). See BUILD-PLAN §5.2.
abstract final class AppText {
  static TextStyle display(double size, {double weight = 600, Color? color, double? height}) => TextStyle(
    fontFamily: AppFonts.display,
    fontSize: size,
    fontWeight: FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)],
    fontVariations: AppFonts.weight(weight),
    height: height ?? 1.3,
    color: color,
  );

  static TextStyle latin(double size, {FontWeight weight = FontWeight.w400, Color? color, double? letterSpacing}) =>
      TextStyle(
        fontFamily: AppFonts.latin,
        // `ج.م` and Arabic names inside Latin runs.
        fontFamilyFallback: const [AppFonts.body],
        fontSize: size,
        fontWeight: weight,
        fontFeatures: AppFonts.tabular,
        letterSpacing: letterSpacing,
        height: 1.35,
        color: color,
      );

  static TextTheme textTheme(Color heading, Color body, Color muted) => TextTheme(
    displayLarge: display(32, color: heading, height: 1.28),
    displayMedium: display(28, color: heading),
    displaySmall: display(26, color: heading),
    headlineLarge: display(26, color: heading),
    headlineMedium: display(24, color: heading),
    headlineSmall: display(20, color: heading),
    titleLarge: display(18, color: heading),
    titleMedium: display(16.5, color: heading),
    titleSmall: TextStyle(
      fontFamily: AppFonts.body,
      fontSize: 14.5,
      fontWeight: FontWeight.w500,
      height: 1.5,
      color: heading,
    ),
    bodyLarge: TextStyle(fontFamily: AppFonts.body, fontSize: 15.5, height: 1.7, color: body),
    bodyMedium: TextStyle(fontFamily: AppFonts.body, fontSize: 14.5, height: 1.65, color: body),
    bodySmall: TextStyle(fontFamily: AppFonts.body, fontSize: 13, height: 1.55, color: muted),
    labelLarge: TextStyle(
      fontFamily: AppFonts.body,
      fontSize: 14,
      fontWeight: FontWeight.w500,
      height: 1.3,
      color: heading,
    ),
    labelMedium: TextStyle(
      fontFamily: AppFonts.body,
      fontSize: 13,
      fontWeight: FontWeight.w500,
      height: 1.3,
      color: heading,
    ),
    labelSmall: TextStyle(
      fontFamily: AppFonts.body,
      fontSize: 11.5,
      fontWeight: FontWeight.w500,
      height: 1.3,
      color: muted,
    ),
  );
}
