import 'package:material_ui/material_ui.dart';

import 'color_manager.dart';

/// Per-mode colour decisions Material has no name for (technique §14.6).
/// Widgets read `colorScheme` first, then `context.colors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.isDark,
    required this.page,
    required this.surface,
    required this.surfaceRaised,
    required this.muted,
    required this.heading,
    required this.mutedText,
    required this.brand,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.accentLine,
    required this.border,
    required this.input,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final bool isDark;

  /// Page → card → raised (secondary): three steps, in dark too.
  final Color page, surface, surfaceRaised;

  /// The muted fill (skeleton base, stepper, chip rest).
  final Color muted;

  final Color heading, mutedText;

  /// Gold as a FOREGROUND (text, icons, links): the website's accent-ink.
  final Color brand;

  /// Gold as a FILL (gold button, active marks): the website's accent.
  final Color accent, onAccent;
  final Color accentSoft, accentLine;
  final Color border, input;
  final Color success, warning, danger;

  /// Always-dark surfaces (hero, splash) — the same in both modes.
  Color get night => ColorManager.night;
  Color get nightSoft => ColorManager.nightSoft;

  /// The only way to tint a badge background: dark needs ~2× the alpha of light.
  Color tint(Color c) => c.withValues(alpha: isDark ? 0.18 : 0.10);

  static const light = AppColors(
    isDark: false,
    page: ColorManager.lightBackground,
    surface: ColorManager.lightCard,
    surfaceRaised: ColorManager.lightSecondary,
    muted: ColorManager.lightMuted,
    heading: ColorManager.lightForeground,
    mutedText: ColorManager.lightMutedForeground,
    brand: ColorManager.lightAccentInk,
    accent: ColorManager.lightAccent,
    onAccent: ColorManager.lightAccentForeground,
    accentSoft: ColorManager.lightAccentSoft,
    accentLine: ColorManager.lightAccentLine,
    border: ColorManager.lightBorder,
    input: ColorManager.lightInput,
    success: ColorManager.lightSuccess,
    warning: ColorManager.lightWarning,
    danger: ColorManager.lightDestructive,
  );

  static const dark = AppColors(
    isDark: true,
    page: ColorManager.darkBackground,
    surface: ColorManager.darkCard,
    surfaceRaised: ColorManager.darkSecondary,
    muted: ColorManager.darkMuted,
    heading: ColorManager.darkForeground,
    mutedText: ColorManager.darkMutedForeground,
    brand: ColorManager.darkAccentInk,
    accent: ColorManager.darkAccent,
    onAccent: ColorManager.darkAccentForeground,
    accentSoft: ColorManager.darkAccentSoft,
    accentLine: ColorManager.darkAccentLine,
    border: ColorManager.darkBorder,
    input: ColorManager.darkInput,
    success: ColorManager.darkSuccess,
    warning: ColorManager.darkWarning,
    danger: ColorManager.darkDestructive,
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) => t < 0.5 ? this : (other ?? this);
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
