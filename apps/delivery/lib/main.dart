import 'package:durra_core/durra_core.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'src/app/app.dart';
import 'src/config/res/constants_manager.dart';
import 'src/core/di/service_locator.dart';
import 'src/core/shared/cubits/settings/settings_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await CacheStorage.init(); // before anything reads settings
  await _wipeAfterReinstall();
  await AppInfo.load();
  await initializeDateFormatting();
  await setUpServiceLocator();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: getIt<SettingsCubit>().state.locale,
      saveLocale: false, // SettingsCubit owns the choice
      useOnlyLangCode: true,
      ignorePluralRules: false, // Arabic needs its few/many forms
      child: const App(),
    ),
  );
}

/// iOS keeps the keychain across uninstalls: a fresh install starts signed out (technique §21).
Future<void> _wipeAfterReinstall() async {
  if (CacheStorage.contains(ConstantManager.installedKey)) return;
  await SecureStorage.deleteAll();
  await CacheStorage.write(ConstantManager.installedKey, true);
}
