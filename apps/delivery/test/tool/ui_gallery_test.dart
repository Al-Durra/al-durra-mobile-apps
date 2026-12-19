// Renders the driver screens to PNG for visual review (technique §16):
//   UI_GALLERY_OUT=build/gallery fvm flutter test test/tool/ui_gallery_test.dart
// Skipped without the variable.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:durra_core/durra_core.dart';
import 'package:durra_delivery/src/config/res/constants_manager.dart';
import 'package:durra_delivery/src/core/di/service_locator.dart';
import 'package:durra_delivery/src/core/shared/cubits/app_config/app_config_cubit.dart';
import 'package:durra_delivery/src/core/shared/cubits/online/online_cubit.dart';
import 'package:durra_delivery/src/core/shared/cubits/session/session_cubit.dart';
import 'package:durra_delivery/src/core/shared/cubits/settings/settings_cubit.dart';
import 'package:durra_delivery/src/features/auth/data/auth_repository.dart';
import 'package:durra_delivery/src/features/auth/presentation/sign_in_screen.dart';
import 'package:durra_delivery/src/features/cash/cash_screen.dart';
import 'package:durra_delivery/src/features/history/history_screen.dart';
import 'package:durra_delivery/src/features/orders/cubit/active_orders_cubit.dart';
import 'package:durra_delivery/src/features/orders/data/driver_order.dart';
import 'package:durra_delivery/src/features/orders/presentation/delivered_screen.dart';
import 'package:durra_delivery/src/features/orders/presentation/failed_flow.dart';
import 'package:durra_delivery/src/features/orders/presentation/order_screen.dart';
import 'package:durra_delivery/src/features/orders/presentation/orders_screen.dart';
import 'package:durra_delivery/src/features/profile/profile_screen.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _out = Platform.environment['UI_GALLERY_OUT'];
final _only = Platform.environment['UI_GALLERY_ONLY'];
final _boundary = GlobalKey();
FakeNetworkStatus _network = FakeNetworkStatus();

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> assets) async {
    final loader = FontLoader(name);
    for (final a in assets) {
      loader.addFont(rootBundle.load(a));
    }
    await loader.load();
  }

  const ui = 'packages/durra_ui/assets/fonts';
  await family('packages/durra_ui/PlexArabic', [
    '$ui/IBMPlexSansArabic-Regular.ttf',
    '$ui/IBMPlexSansArabic-Medium.ttf',
    '$ui/IBMPlexSansArabic-SemiBold.ttf',
    '$ui/IBMPlexSansArabic-Bold.ttf',
  ]);
  await family('packages/durra_ui/PlexLatin', [
    '$ui/IBMPlexSans-Regular.ttf',
    '$ui/IBMPlexSans-Medium.ttf',
    '$ui/IBMPlexSans-SemiBold.ttf',
  ]);
  await family('packages/durra_ui/Alexandria', ['$ui/Alexandria-Variable.ttf']);
  await family('packages/lucide_icons_flutter/Lucide', ['packages/lucide_icons_flutter/assets/lucide.ttf']);
  await family('MaterialIcons', ['fonts/MaterialIcons-Regular.otf']);
}

class _GalleryApp extends StatelessWidget {
  const _GalleryApp({required this.home});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: getIt<SettingsCubit>()),
        BlocProvider.value(value: getIt<AppConfigCubit>()),
        BlocProvider.value(value: getIt<SessionCubit>()),
        BlocProvider.value(value: getIt<ActiveOrdersCubit>()),
        BlocProvider.value(value: getIt<OnlineCubit>()),
      ],
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, settings) => RepaintBoundary(
          key: _boundary,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            navigatorKey: Go.key,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.themeMode,
            localizationsDelegates: [...context.localizationDelegates, ...GlobalMaterialLocalizations.delegates],
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            // ignore: deprecated_member_use
            builder: (context, child) => MaterialUiCompatibilityBridge(child: DurraSkeletonConfig(child: child!)),
            home: home,
          ),
        ),
      ),
    );
  }
}

DriverOrder _order(String reference) =>
    getIt<ActiveOrdersCubit>().state.orders.firstWhere((o) => o.reference == reference);

Future<void> _scene(
  WidgetTester tester,
  String name,
  Widget Function() home, {
  String locale = 'ar',
  bool dark = false,
  bool signedIn = true,
  bool offline = false,
  int frames = 24,
  Future<void> Function()? after,
}) async {
  if (_only != null && !name.contains(_only!)) return;
  await tester.runAsync(() async {
    await getIt.reset();
    await CacheStorage.write(ConstantManager.localeKey, locale);
    await CacheStorage.write(ConstantManager.themeModeKey, dark ? 'dark' : 'light');
    FlutterSecureStorage.setMockInitialValues({});
    _network = FakeNetworkStatus(online: !offline);
    await setUpServiceLocator(fixtureLatency: Duration.zero, networkStatus: _network);
    await Future.wait([getIt<AppConfigCubit>().load(), getIt<SessionCubit>().restore()]);
    if (signedIn) {
      final session = await AuthRepository().login(phone: '01112345678', password: 'password');
      await getIt<SessionCubit>().signedIn(session.tryGetSuccess()!);
      await getIt<ActiveOrdersCubit>().load();
    }
  });

  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: Locale(locale),
      saveLocale: false,
      useOnlyLangCode: true,
      ignorePluralRules: false,
      child: _GalleryApp(home: home()),
    ),
  );
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump();
  }
  if (after != null) {
    await tester.runAsync(after);
    await tester.pump();
  }
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.runAsync(() async {
    final boundary = _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.5);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() async {
    if (_out == null) return;
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({ConstantManager.installedKey: true});
    FlutterSecureStorage.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    await CacheStorage.init();
    AppInfo.debugSet(version: '1.0.0', build: '1');
    await initializeDateFormatting();
    await _loadFonts();
  });

  testWidgets('driver gallery', (tester) async {
    tester.view
      ..physicalSize = const Size(393 * 3, 852 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await _scene(tester, 'sign_in_ar', () => const SignInScreen(), signedIn: false);
    await _scene(tester, 'sign_in_en_dark', () => const SignInScreen(), signedIn: false, locale: 'en', dark: true);
    await _scene(tester, 'orders_ar', () => const OrdersScreen());
    await _scene(tester, 'orders_en_dark', () => const OrdersScreen(), locale: 'en', dark: true);
    await _scene(tester, 'orders_offline_ar', () => const OrdersScreen(), offline: true);
    await _scene(tester, 'order_packed_ar', () => OrderScreen(order: _order('AD-2026-00042')));
    await _scene(tester, 'order_waiting_en', () => OrderScreen(order: _order('AD-2026-00041')), locale: 'en');
    await _scene(tester, 'order_out_ar_dark', () => OrderScreen(order: _order('AD-2026-00045')), dark: true);
    await _scene(
      tester,
      'order_out_offline_en',
      () => OrderScreen(order: _order('AD-2026-00046')),
      locale: 'en',
      offline: true,
    );
    await _scene(
      tester,
      'delivered_cash_ar',
      () => DeliveredScreen(
        result: const DeliveredResult(reference: 'AD-2026-00045', cashCollected: 18500),
        next: _order('AD-2026-00046'),
      ),
      frames: 40,
    );
    await _scene(
      tester,
      'delivered_card_en',
      () => const DeliveredScreen(result: DeliveredResult(reference: 'AD-2026-00046')),
      locale: 'en',
      frames: 40,
    );
    await _scene(
      tester,
      'failed_ar',
      () => const FailedReportedScreen(reference: 'AD-2026-00045', reason: FailReason.noAnswer),
      frames: 16,
    );
    await _scene(tester, 'history_ar', () => const HistoryScreen());
    await _scene(tester, 'cash_ar', () => const CashScreen(), frames: 16);
    await _scene(tester, 'cash_en_dark', () => const CashScreen(), locale: 'en', dark: true, frames: 16);
    await _scene(tester, 'profile_ar', () => const ProfileScreen());
  }, skip: _out == null);
}
