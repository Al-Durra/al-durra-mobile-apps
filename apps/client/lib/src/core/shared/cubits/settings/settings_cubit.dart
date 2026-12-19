import 'package:durra_core/durra_core.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../config/res/constants_manager.dart';

part 'settings_state.dart';

/// Theme and language, read from cache so the first frame is already right (technique §13).
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit() : super(SettingsState.fromCache());

  void setThemeMode(ThemeMode mode) {
    CacheStorage.write(ConstantManager.themeModeKey, mode.name);
    emit(state.copyWith(themeMode: mode));
  }

  Future<void> setLocale(BuildContext context, Locale locale) async {
    if (locale == state.locale) return;
    await CacheStorage.write(ConstantManager.localeKey, locale.languageCode);
    if (context.mounted) await context.setLocale(locale);
    emit(state.copyWith(locale: locale));
  }
}
