import 'package:material_ui/material_ui.dart';

import 'color_manager.dart';

/// Spacing, radii and heights — the website's `--radius-*` and button sizes (technique §14.4).
abstract final class AppSize {
  // Spacing
  static const double s2 = 2;
  static const double s4 = 4;
  static const double s6 = 6;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s48 = 48;
  static const double s64 = 64;

  /// Side padding of every screen.
  static const double gutter = 16;

  // Radii (website: sm .25rem, md .5rem, lg .75rem, xl 1rem, 2xl 1.5rem)
  static const double radiusSm = 4;
  static const double radiusMd = 8; // buttons, inputs — never pill-shaped
  static const double radiusLg = 12; // product cards
  static const double radiusXl = 16; // category cards, sheets
  static const double radius2xl = 24;
  static const double radiusFull = 999;

  // Heights (website button sizes sm h-9, md h-11, lg h-12)
  static const double buttonSm = 36;
  static const double buttonMd = 44;
  static const double buttonLg = 48;
  static const double field = 48;
  static const double chip = 36;
  static const double topBar = 56;
  static const double swipeTrack = 56;

  static const double minTouchTarget = 44;
  static const double maxTextScale = 1.3;

  /// The gold rule before every eyebrow (`.gold-rule`: 1 × 48).
  static const double goldRuleWidth = 48;
}

/// The website's two shadows (`--shadow-card`, `--shadow-lift`). Static — shadows never animate.
abstract final class AppShadows {
  static List<BoxShadow> card(bool isDark) => isDark
      ? const []
      : [
          BoxShadow(color: ColorManager.shadowInk.withValues(alpha: 0.04), offset: const Offset(0, 1), blurRadius: 2),
          BoxShadow(
            color: ColorManager.shadowInk.withValues(alpha: 0.12),
            offset: const Offset(0, 8),
            blurRadius: 24,
            spreadRadius: -12,
          ),
        ];

  static List<BoxShadow> lift(bool isDark) => [
    BoxShadow(
      color: ColorManager.shadowInk.withValues(alpha: isDark ? 0.30 : 0.05),
      offset: const Offset(0, 2),
      blurRadius: 4,
    ),
    BoxShadow(
      color: (isDark ? Colors.black : ColorManager.shadowInk).withValues(alpha: isDark ? 0.55 : 0.24),
      offset: const Offset(0, 18),
      blurRadius: 40,
      spreadRadius: -20,
    ),
  ];
}
