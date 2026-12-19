part of 'settings_cubit.dart';

class SettingsState extends Equatable {
  const SettingsState({required this.themeMode, required this.locale});

  /// Arabic first: the store's customers read Arabic (BUILD-PLAN §2).
  factory SettingsState.fromCache() {
    final theme = CacheStorage.readString(ConstantManager.themeModeKey);
    final code = CacheStorage.readString(ConstantManager.localeKey);
    return SettingsState(
      themeMode: ThemeMode.values.firstWhere((m) => m.name == theme, orElse: () => ThemeMode.system),
      locale: Locale(code == 'en' ? 'en' : 'ar'),
    );
  }

  final ThemeMode themeMode;
  final Locale locale;

  bool get isArabic => locale.languageCode == 'ar';

  SettingsState copyWith({ThemeMode? themeMode, Locale? locale}) =>
      SettingsState(themeMode: themeMode ?? this.themeMode, locale: locale ?? this.locale);

  @override
  List<Object?> get props => [themeMode, locale];
}
