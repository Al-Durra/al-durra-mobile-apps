// Renders the main screens to PNG so a layout is looked at, not reasoned about
// (technique §16):
//   UI_GALLERY_OUT=build/gallery fvm flutter test test/tool/ui_gallery_test.dart
// Skipped without the variable.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:durra_client/src/config/res/constants_manager.dart';
import 'package:durra_client/src/core/di/service_locator.dart';
import 'package:durra_client/src/core/helpers/identity_proof.dart';
import 'package:durra_client/src/core/shared/cubits/app_config/app_config_cubit.dart';
import 'package:durra_client/src/core/shared/cubits/session/session_cubit.dart';
import 'package:durra_client/src/core/shared/cubits/settings/settings_cubit.dart';
import 'package:durra_client/src/core/shared/models/address_model.dart';
import 'package:durra_client/src/core/shared/models/user_model.dart';
import 'package:durra_client/src/core/widgets/address_fields.dart';
import 'package:durra_client/src/features/account/cubit/two_factor_cubit.dart';
import 'package:durra_client/src/features/account/data/two_factor_repository.dart';
import 'package:durra_client/src/features/account/presentation/account_screen.dart';
import 'package:durra_client/src/features/account/presentation/address_book_screen.dart';
import 'package:durra_client/src/features/account/presentation/identity_field.dart';
import 'package:durra_client/src/features/account/presentation/phone_screen.dart';
import 'package:durra_client/src/features/account/presentation/security_screen.dart';
import 'package:durra_client/src/features/account/presentation/two_factor_settings_screen.dart';
import 'package:durra_client/src/features/auth/cubit/auth_cubit.dart';
import 'package:durra_client/src/features/auth/data/repositories/auth_repository.dart';
import 'package:durra_client/src/features/auth/presentation/sign_in_screen.dart';
import 'package:durra_client/src/features/auth/presentation/two_factor_screen.dart';
import 'package:durra_client/src/features/cart/cubit/cart_cubit.dart';
import 'package:durra_client/src/features/cart/presentation/cart_screen.dart';
import 'package:durra_client/src/features/catalog/presentation/home/home_screen.dart';
import 'package:durra_client/src/features/catalog/presentation/product/product_screen.dart';
import 'package:durra_client/src/features/checkout/data/checkout_repository.dart';
import 'package:durra_client/src/features/checkout/presentation/checkout_screen.dart';
import 'package:durra_client/src/features/checkout/presentation/order_placed_screen.dart';
import 'package:durra_client/src/features/content/presentation/about_screen.dart';
import 'package:durra_client/src/features/content/presentation/contact_screen.dart';
import 'package:durra_client/src/features/content/presentation/faq_screen.dart';
import 'package:durra_client/src/features/orders/data/orders_repository.dart';
import 'package:durra_client/src/features/orders/presentation/order_screen.dart';
import 'package:durra_client/src/features/orders/presentation/orders_screen.dart';
import 'package:durra_client/src/features/wishlist/cubit/wishlist_cubit.dart';
import 'package:durra_core/durra_core.dart';
import 'package:durra_server/durra_server.dart';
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
        BlocProvider.value(value: getIt<CartCubit>()),
        BlocProvider.value(value: getIt<WishlistCubit>()),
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

Future<void> _scene(
  WidgetTester tester,
  String name,
  Widget Function() home, {
  String locale = 'ar',
  bool dark = false,
  bool signedIn = false,
  bool withCart = false,
  int frames = 24,
  Future<void> Function()? prepare,
  Future<void> Function(WidgetTester tester)? act,
}) async {
  if (_only != null && !name.contains(_only!)) return;
  await tester.runAsync(() async {
    await getIt.reset();
    await CacheStorage.write(ConstantManager.localeKey, locale);
    await CacheStorage.write(ConstantManager.themeModeKey, dark ? 'dark' : 'light');
    FlutterSecureStorage.setMockInitialValues({});
    await setUpServiceLocator(fixtureLatency: Duration.zero);
    await Future.wait([getIt<AppConfigCubit>().load(), getIt<SessionCubit>().restore()]);
    if (signedIn) {
      final session = await AuthRepository().login(login: '+201001234567', password: 'password');
      await getIt<SessionCubit>().signedIn(session.tryGetSuccess()! as AuthSession);
    }
    if (withCart) {
      await getIt<CartCubit>().add(1001);
      await getIt<CartCubit>().add(1008, quantity: 2);
    }
    await getIt<CartCubit>().load();
    await getIt<WishlistCubit>().load();
    await prepare?.call();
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
  // easy_localization reads the translations off the asset bundle.
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump();
  }
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  if (act != null) {
    await act(tester);
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 100));
    }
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

  testWidgets('client gallery', (tester) async {
    tester.view
      ..physicalSize = const Size(393 * 3, 852 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await _scene(tester, 'home_ar', () => const HomeScreen());
    await _scene(
      tester,
      'product_en_dark',
      () => const ProductScreen(slug: 'galaxy-s25-ultra'),
      locale: 'en',
      dark: true,
    );
    await _scene(tester, 'cart_ar', () => const CartScreen(), withCart: true);
    await _scene(tester, 'checkout_ar', () => const CheckoutScreen(), signedIn: true, withCart: true);
    await _scene(
      tester,
      'checkout_en_dark',
      () => const CheckoutScreen(),
      signedIn: true,
      withCart: true,
      locale: 'en',
      dark: true,
    );
    await _scene(tester, 'order_ar', () => const OrderScreen(reference: 'AD202600006'), signedIn: true, frames: 40);
    await _scene(
      tester,
      'order_delivered_en',
      () => const OrderScreen(reference: 'AD202600004'),
      signedIn: true,
      locale: 'en',
      frames: 40,
    );
    await _scene(
      tester,
      'order_cancelled_ar_dark',
      () => const OrderScreen(reference: 'AD202600002'),
      signedIn: true,
      dark: true,
    );
    await _scene(tester, 'orders_ar', () => const OrdersScreen(), signedIn: true);
    OrderPlacedScreen? placed;
    await _scene(
      tester,
      'placed_ar',
      () => placed!,
      signedIn: true,
      frames: 50,
      prepare: () async =>
          placed = OrderPlacedScreen(order: (await OrdersRepository().show('AD202600006')).tryGetSuccess()!),
    );
    await _scene(tester, 'account_guest_ar', () => const AccountScreen());
    await _scene(tester, 'account_user_ar', () => const AccountScreen(), signedIn: true);
    await _scene(tester, 'account_user_en_dark', () => const AccountScreen(), signedIn: true, locale: 'en', dark: true);
    await _scene(tester, 'addresses_ar', () => const AddressBookScreen(), signedIn: true);
    // The narrow phone of the store's screenshots.
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    await _scene(tester, 'narrow_account_guest_ar', () => const AccountScreen());
    await _scene(tester, 'narrow_sign_in_ar', () => const SignInScreen());
    List<Governorate>? places;
    await _scene(
      tester,
      'narrow_governorates_profile_ar',
      () => Scaffold(body: GovernorateSheet(governorates: places!)),
      signedIn: true,
      withCart: true,
      prepare: () async => places = (await CheckoutRepository().load()).tryGetSuccess()!.governorates,
    );
    await _scene(tester, 'security_ar', () => const SecurityScreen(), signedIn: true);
    await _scene(tester, 'phone_change_ar', () => const PhoneScreen(), signedIn: true);
    Future<void> twoFactorOn() async {
      final repo = TwoFactorRepository();
      await repo.begin(IdentityProof.password('password'));
      await repo.confirm(SecondFactor.app('123456'));
      await getIt<SessionCubit>().refreshUser();
    }

    Future<void> startSetup(WidgetTester tester) async {
      await tester.enterText(find.byType(TextField), 'password');
      await tester.tap(find.byType(DurraButton));
    }

    await _scene(tester, 'two_factor_setup_ar', () => const TwoFactorSettingsScreen(), signedIn: true, act: startSetup);
    await _scene(
      tester,
      'two_factor_codes_en_dark',
      () => const TwoFactorSettingsScreen(),
      signedIn: true,
      locale: 'en',
      dark: true,
      act: (tester) async {
        final cubit = BlocProvider.of<TwoFactorCubit>(tester.element(find.byType(IdentityField)));
        await tester.runAsync(() async {
          await cubit.begin(IdentityProof.password('password'));
          await cubit.confirm('123456');
        });
      },
    );
    await _scene(
      tester,
      'two_factor_manage_ar',
      () => const TwoFactorSettingsScreen(),
      signedIn: true,
      prepare: twoFactorOn,
    );
    await _scene(
      tester,
      'delete_two_factor_ar',
      () => const DeleteAccountScreen(),
      signedIn: true,
      prepare: twoFactorOn,
    );
    await _scene(
      tester,
      'two_factor_sign_in_ar',
      () => BlocProvider(create: (_) => AuthCubit(), child: const TwoFactorScreen()),
    );
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    await _scene(tester, 'about_ar', () => const AboutScreen(), frames: 30);
    await _scene(tester, 'faq_en', () => const FaqScreen(), locale: 'en');
    await _scene(tester, 'contact_ar', () => const ContactScreen());
    const server = 'https://babies-owns-round-helpful.example.com/api/v1';
    ServerScreen serverScreen({String? current, bool lost = false}) => ServerScreen(
      current: current,
      configPath: '/config',
      lost: lost,
      onSkip: lost ? () {} : null,
      onConnect: (_) async {},
    );
    await _scene(tester, 'server_first_ar', serverScreen);
    await _scene(tester, 'server_lost_ar', () => serverScreen(current: server, lost: true));
    await _scene(
      tester,
      'server_lost_en_dark',
      () => serverScreen(current: server, lost: true),
      locale: 'en',
      dark: true,
    );
    await _scene(
      tester,
      'server_qr_ar',
      () => const Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: ServerQrSheet(address: server),
        ),
      ),
    );
    await _scene(tester, 'scan_ar', () => const Scaffold(backgroundColor: Colors.blueGrey, body: ScanOverlay()));
    await _scene(tester, 'scan_denied_ar', () => const Scaffold(body: CameraProblem(denied: true)));
  }, skip: _out == null);
}
