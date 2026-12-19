import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

import '../motion/page_transitions.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_size.dart';
import '../tokens/app_text.dart';
import '../tokens/color_manager.dart';

/// Light and dark themes from the website's tokens (BUILD-PLAN §5).
abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ColorScheme scheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return ColorScheme(
      brightness: brightness,
      primary: isDark ? ColorManager.darkPrimary : ColorManager.lightPrimary,
      onPrimary: isDark ? ColorManager.darkPrimaryForeground : ColorManager.lightPrimaryForeground,
      primaryContainer: isDark ? ColorManager.darkSecondary : ColorManager.lightSecondary,
      onPrimaryContainer: isDark ? ColorManager.darkForeground : ColorManager.lightPrimary,
      secondary: isDark ? ColorManager.darkAccent : ColorManager.lightAccent,
      onSecondary: isDark ? ColorManager.darkAccentForeground : ColorManager.lightAccentForeground,
      secondaryContainer: isDark ? ColorManager.darkAccentSoft : ColorManager.lightAccentSoft,
      onSecondaryContainer: isDark ? ColorManager.darkAccentInk : ColorManager.lightAccentInk,
      tertiary: isDark ? ColorManager.darkAccentInk : ColorManager.lightAccentInk,
      onTertiary: isDark ? ColorManager.darkAccentForeground : ColorManager.lightAccentForeground,
      error: isDark ? ColorManager.darkDestructive : ColorManager.lightDestructive,
      onError: Colors.white,
      errorContainer: (isDark ? ColorManager.darkDestructive : ColorManager.lightDestructive).withValues(
        alpha: isDark ? 0.18 : 0.08,
      ),
      onErrorContainer: isDark ? ColorManager.darkDestructive : ColorManager.lightDestructive,
      surface: isDark ? ColorManager.darkCard : ColorManager.lightCard,
      onSurface: isDark ? ColorManager.darkForeground : ColorManager.lightForeground,
      onSurfaceVariant: isDark ? ColorManager.darkMutedForeground : ColorManager.lightMutedForeground,
      surfaceContainerLowest: isDark ? ColorManager.darkBackground : ColorManager.lightBackground,
      surfaceContainerLow: isDark ? ColorManager.darkBackground : ColorManager.lightBackground,
      surfaceContainer: isDark ? ColorManager.darkCard : ColorManager.lightCard,
      surfaceContainerHigh: isDark ? ColorManager.darkSecondary : ColorManager.lightSecondary,
      surfaceContainerHighest: isDark ? ColorManager.darkMuted : ColorManager.lightMuted,
      outline: isDark ? ColorManager.darkBorder : ColorManager.lightBorder,
      outlineVariant: isDark ? ColorManager.darkInput : ColorManager.lightInput,
      inverseSurface: isDark ? ColorManager.darkForeground : ColorManager.lightPrimary,
      onInverseSurface: isDark ? ColorManager.darkPrimaryForeground : ColorManager.lightPrimaryForeground,
      inversePrimary: isDark ? ColorManager.lightAccent : ColorManager.darkAccent,
      shadow: ColorManager.shadowInk,
      scrim: Colors.black,
      surfaceTint: Colors.transparent,
    );
  }

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final cs = scheme(brightness);
    final colors = isDark ? AppColors.dark : AppColors.light;
    final text = AppText.textTheme(colors.heading, colors.heading, colors.mutedText);
    final radiusMd = BorderRadius.circular(AppSize.radiusMd);

    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: radiusMd,
      borderSide: BorderSide(color: color, width: width),
    );

    final buttonText = text.labelLarge!.copyWith(fontSize: 14.5);
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20);
    final buttonShape = RoundedRectangleBorder(borderRadius: radiusMd);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: cs,
      fontFamily: AppFonts.body,
      textTheme: text,
      scaffoldBackgroundColor: colors.page,
      canvasColor: colors.page,
      splashFactory: InkSparkle.splashFactory,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      dividerTheme: DividerThemeData(color: colors.border, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: colors.heading, size: 22),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.page,
        foregroundColor: colors.heading,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        toolbarHeight: AppSize.topBar,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSize.radiusLg),
          side: BorderSide(color: colors.border.withValues(alpha: 0.8)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          disabledBackgroundColor: cs.primary.withValues(alpha: 0.45),
          disabledForegroundColor: cs.onPrimary.withValues(alpha: 0.85),
          minimumSize: const Size(64, AppSize.buttonMd),
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
          elevation: 0,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          minimumSize: const Size(64, AppSize.buttonMd),
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.heading,
          side: BorderSide(color: cs.primary.withValues(alpha: 0.15)),
          minimumSize: const Size(64, AppSize.buttonMd),
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.brand,
          minimumSize: const Size(44, AppSize.minTouchTarget),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: colors.heading,
          minimumSize: const Size(AppSize.minTouchTarget, AppSize.minTouchTarget),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        isDense: false,
        contentPadding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 14),
        hintStyle: text.bodyMedium!.copyWith(color: colors.mutedText.withValues(alpha: 0.8)),
        labelStyle: text.bodyMedium!.copyWith(color: colors.mutedText),
        floatingLabelStyle: text.bodyMedium!.copyWith(color: colors.brand),
        helperStyle: text.bodySmall,
        errorStyle: text.bodySmall!.copyWith(color: colors.danger),
        border: border(colors.input),
        enabledBorder: border(colors.input),
        focusedBorder: border(colors.accent, 2),
        errorBorder: border(colors.danger),
        focusedErrorBorder: border(colors.danger, 2),
        disabledBorder: border(colors.border),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surface,
        selectedColor: cs.primary,
        secondarySelectedColor: cs.primary,
        labelStyle: text.labelMedium,
        secondaryLabelStyle: text.labelMedium!.copyWith(color: cs.onPrimary),
        side: BorderSide(color: colors.border),
        shape: RoundedRectangleBorder(borderRadius: radiusMd),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        showCheckmark: false,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: colors.surface,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppSize.radius2xl)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSize.radiusXl)),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium!.copyWith(color: colors.mutedText),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: cs.inverseSurface,
        contentTextStyle: text.bodyMedium!.copyWith(color: cs.onInverseSurface),
        actionTextColor: isDark ? ColorManager.lightAccent : ColorManager.darkAccent,
        shape: RoundedRectangleBorder(borderRadius: radiusMd),
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: colors.accentSoft,
        indicatorShape: RoundedRectangleBorder(borderRadius: radiusMd),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelSmall!.copyWith(
            color: states.contains(WidgetState.selected) ? colors.heading : colors.mutedText,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) =>
              IconThemeData(size: 22, color: states.contains(WidgetState.selected) ? colors.brand : colors.mutedText),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colors.heading,
        unselectedLabelColor: colors.mutedText,
        indicatorColor: colors.accent,
        dividerColor: colors.border,
        labelStyle: text.labelLarge,
        unselectedLabelStyle: text.labelLarge,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.accent,
        linearTrackColor: colors.muted,
        circularTrackColor: Colors.transparent,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? cs.primary : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(cs.onPrimary),
        side: BorderSide(color: colors.input, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSize.radiusSm)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? colors.accent : colors.input,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? cs.onPrimary : colors.mutedText,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? cs.primary : colors.muted,
        ),
        trackOutlineColor: WidgetStatePropertyAll(colors.border),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: cs.primary,
        inactiveTrackColor: colors.muted,
        thumbColor: cs.primary,
        overlayColor: colors.accent.withValues(alpha: 0.12),
        rangeThumbShape: const RoundRangeSliderThumbShape(enabledThumbRadius: 10),
        trackHeight: 3,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colors.mutedText,
        textColor: colors.heading,
        titleTextStyle: text.bodyMedium!.copyWith(fontWeight: FontWeight.w500),
        subtitleTextStyle: text.bodySmall,
        contentPadding: const EdgeInsetsDirectional.symmetric(horizontal: AppSize.gutter),
        minVerticalPadding: 10,
      ),
      expansionTileTheme: ExpansionTileThemeData(
        iconColor: colors.brand,
        collapsedIconColor: colors.mutedText,
        shape: const Border(),
        collapsedShape: const Border(),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: DurraPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      extensions: [colors],
    );
  }
}
