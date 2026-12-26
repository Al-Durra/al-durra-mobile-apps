// The account security screens, tapped through against the fixture API.
import 'package:durra_client/src/config/language/locale_keys.g.dart';
import 'package:durra_client/src/core/di/service_locator.dart';
import 'package:durra_client/src/core/helpers/identity_proof.dart';
import 'package:durra_client/src/core/shared/cubits/app_config/app_config_cubit.dart';
import 'package:durra_client/src/core/shared/cubits/session/session_cubit.dart';
import 'package:durra_client/src/core/shared/models/address_model.dart';
import 'package:durra_client/src/core/shared/models/user_model.dart';
import 'package:durra_client/src/core/widgets/address_fields.dart';
import 'package:durra_client/src/features/account/data/two_factor_repository.dart';
import 'package:durra_client/src/features/account/presentation/identity_field.dart';
import 'package:durra_client/src/features/account/presentation/phone_screen.dart';
import 'package:durra_client/src/features/auth/data/repositories/auth_repository.dart';
import 'package:durra_client/src/features/auth/presentation/sign_in_screen.dart';
import 'package:durra_client/src/features/auth/presentation/two_factor_screen.dart';
import 'package:durra_client/src/features/checkout/data/checkout_repository.dart';
import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _phone = '+201001234567';

// Without EasyLocalization every text is its key, which is what these look for.
Future<void> _open(WidgetTester tester, Widget screen) async {
  tester.view
    ..physicalSize = const Size(360, 1100)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: getIt<SessionCubit>()),
        BlocProvider.value(value: getIt<AppConfigCubit>()),
      ],
      child: MaterialApp(
        navigatorKey: Go.key,
        theme: AppTheme.light,
        // Keys are far longer than the real texts they stand for.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(0.4)),
          child: child!,
        ),
        home: Builder(
          builder: (_) => TextButton(onPressed: () => Go.to(screen), child: const Text('open')),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await _settle(tester);
}

/// Lets the fixture API answer and the transitions end, without waiting on endless timers.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _signIn() async {
  final step = await AuthRepository().login(login: _phone, password: 'password');
  await getIt<SessionCubit>().signedIn(step.tryGetSuccess()! as AuthSession);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> boot(WidgetTester tester, {bool signedIn = true}) => tester.runAsync(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await CacheStorage.init();
    await setUpServiceLocator(fixtureLatency: Duration.zero);
    await getIt<AppConfigCubit>().load();
    await getIt<SessionCubit>().restore();
    if (signedIn) await _signIn();
  });

  testWidgets('signing in asks for the code, then goes back signed in', (tester) async {
    await boot(tester);
    await tester.runAsync(() async {
      final repo = TwoFactorRepository();
      await repo.begin(IdentityProof.password('password'));
      await repo.confirm(SecondFactor.app('123456'));
      await getIt<SessionCubit>().signOut();
    });
    await _open(tester, const SignInScreen());
    await tester.enterText(find.byType(TextField).first, '01001234567');
    await tester.enterText(find.byType(TextField).last, 'password');
    await tester.tap(find.text(LocaleKeys.web_auth_submit));
    await _settle(tester);
    expect(find.byType(TwoFactorScreen), findsOneWidget);
    expect(getIt<SessionCubit>().isSignedIn, isFalse);

    await tester.enterText(find.byType(TextField), '000000');
    await _settle(tester);
    expect(find.byType(TwoFactorScreen), findsOneWidget);
    expect(tester.widget<CodeInput>(find.byType(CodeInput)).errorText, isNotNull);

    await tester.enterText(find.byType(TextField), '123456');
    await _settle(tester);
    expect(getIt<SessionCubit>().isSignedIn, isTrue);
    expect(find.byType(TwoFactorScreen), findsNothing);
    expect(find.byType(SignInScreen), findsNothing);
  });

  testWidgets('a wrong password on a phone change is asked for again, on the same code', (tester) async {
    await boot(tester);
    await _open(tester, const PhoneScreen());
    await tester.enterText(find.byType(TextField).first, '01112223334');
    await tester.enterText(find.byType(TextField).last, 'wrong');
    await tester.tap(find.text(LocaleKeys.web_account_phoneSend));
    await _settle(tester);
    await tester.enterText(find.byType(TextField), '123456');
    await _settle(tester);
    expect(find.byType(PasswordAgainSheet), findsOneWidget);
    expect(getIt<SessionCubit>().state.user!.phoneE164, _phone);

    await tester.enterText(
      find.descendant(of: find.byType(PasswordAgainSheet), matching: find.byType(TextField)),
      'password',
    );
    await tester.tap(
      find.descendant(of: find.byType(PasswordAgainSheet), matching: find.text(LocaleKeys.web_auth_verifySubmit)),
    );
    await _settle(tester);
    expect(getIt<SessionCubit>().state.user!.phoneE164, '+201112223334');
    expect(find.byType(PhoneScreen), findsNothing);
    await tester.pump(const Duration(seconds: 5)); // the toast
  });

  testWidgets('an address in the profile never names a delivery fee', (tester) async {
    await boot(tester);
    late List<Governorate> places;
    await tester.runAsync(() async => places = (await CheckoutRepository().load()).tryGetSuccess()!.governorates);
    final form = AddressFormController()..setGovernorate(places.first.id);
    addTearDown(form.dispose);
    await _open(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: AddressFields(controller: form, governorates: places),
        ),
      ),
    );
    final money = find.textContaining(RegExp('EGP|ج.م'));
    expect(money, findsNothing);
    await tester.tap(find.text(places.first.name));
    await _settle(tester);
    expect(find.byType(GovernorateSheet), findsOneWidget);
    expect(money, findsNothing);
  });

  testWidgets('a label too long for its button shrinks instead of losing letters', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Center(
          child: SizedBox(
            width: 90,
            child: DurraButton(label: 'تسجيل الدخول', onPressed: () {}),
          ),
        ),
      ),
    );
    expect(tester.widget<Text>(find.text('تسجيل الدخول')).overflow, isNot(TextOverflow.ellipsis));
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('تسجيل الدخول')).width, lessThanOrEqualTo(90));
  });
}
