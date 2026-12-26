// Safer email and phone changes, deleted accounts and two-factor login (the
// 2026-12-26 handoffs) against the fixture API, which answers like the server.
import 'package:durra_client/src/core/di/service_locator.dart';
import 'package:durra_client/src/core/helpers/identity_proof.dart';
import 'package:durra_client/src/core/helpers/two_factor_message.dart';
import 'package:durra_client/src/core/shared/cubits/session/session_cubit.dart';
import 'package:durra_client/src/core/shared/models/user_model.dart';
import 'package:durra_client/src/features/account/cubit/two_factor_cubit.dart';
import 'package:durra_client/src/features/account/data/account_repository.dart';
import 'package:durra_client/src/features/auth/cubit/auth_cubit.dart';
import 'package:durra_client/src/features/auth/data/repositories/auth_repository.dart';
import 'package:durra_client/src/features/cart/cubit/cart_cubit.dart';
import 'package:durra_core/durra_core.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _phone = '+201001234567';
const _password = 'password';
const _code = '123456';

SessionCubit get _session => getIt<SessionCubit>();
UserModel get _user => _session.state.user!;

Future<void> _signIn() async {
  final step = await AuthRepository().login(login: _phone, password: _password);
  await _session.signedIn(step.tryGetSuccess()! as AuthSession);
}

Future<List<String>> _turnOn() async {
  final cubit = TwoFactorCubit();
  await cubit.begin(IdentityProof.password(_password));
  await cubit.confirm(_code);
  final codes = cubit.state.codes;
  await cubit.close();
  return codes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final account = AccountRepository();

  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await CacheStorage.init();
    await setUpServiceLocator(fixtureLatency: Duration.zero);
    await _session.restore();
  });

  group('email and phone', () {
    setUp(_signIn);

    test('a new email needs the password, and can be cancelled while it waits', () async {
      final wrong = await account.changeEmail('new@example.com', proof: IdentityProof.password('nope'));
      expect(wrong.tryGetError()!.fieldError('current_password'), 'currentPassword');

      final right = await account.changeEmail('new@example.com', proof: IdentityProof.password(_password));
      expect(right.tryGetSuccess()!.pendingEmail, 'new@example.com');

      expect((await account.cancelPendingEmail()).isSuccess(), isTrue);
      await _session.refreshUser();
      expect(_user.pendingEmail, isNull);
    });

    test('a wrong password on a phone change keeps the code\'s token', () async {
      const next = '+201112223334';
      final auth = AuthRepository();
      await auth.sendCode(purpose: CodePurpose.setPhone, phone: next);
      final token = (await auth.verifyCode(purpose: CodePurpose.setPhone, code: _code, phone: next)).tryGetSuccess()!;

      final none = await account.setPhone(phone: next, verificationToken: token);
      expect(none.tryGetError()!.fieldError('current_password'), 'password');
      final wrong = await account.setPhone(
        phone: next,
        verificationToken: token,
        proof: IdentityProof.password('nope'),
      );
      expect(wrong.tryGetError()!.fieldError('current_password'), 'currentPassword');
      final right = await account.setPhone(
        phone: next,
        verificationToken: token,
        proof: IdentityProof.password(_password),
      );
      expect(right.tryGetSuccess()!.phoneE164, next);
    });
  });

  test('signing in to a deleted account says so only with the right password', () async {
    // An account of its own: the demo customer has an open order.
    final auth = AuthRepository();
    const phone = '+201223334445';
    await auth.sendCode(purpose: CodePurpose.register, phone: phone);
    final token = (await auth.verifyCode(purpose: CodePurpose.register, code: _code, phone: phone)).tryGetSuccess()!;
    final session = await auth.register(name: 'Sara Ali', phone: phone, password: _password, verificationToken: token);
    await _session.signedIn(session.tryGetSuccess()!);
    expect((await account.deleteAccount(password: _password)).isSuccess(), isTrue);
    await _session.ended();

    final right = await auth.login(login: phone, password: _password);
    expect(right.tryGetError()!.fieldError('login'), 'accountDeleted');
    final wrong = await auth.login(login: phone, password: 'other');
    expect(wrong.tryGetError()!.fieldError('login'), 'failed');
  });

  group('two-factor login', () {
    setUp(_signIn);

    test('turns on with a code, shows the recovery codes once, then turns off', () async {
      final cubit = TwoFactorCubit();
      expect(cubit.state.step, TwoFactorStep.start);
      await cubit.begin(IdentityProof.password('nope'));
      expect(cubit.state.failure!.fieldError('current_password'), 'currentPassword');

      await cubit.begin(IdentityProof.password(_password));
      expect(cubit.state.step, TwoFactorStep.setup);
      expect(cubit.state.setup!.uri, startsWith('otpauth://'));

      await cubit.confirm('000000');
      expect(cubit.state.step, TwoFactorStep.setup, reason: 'the key stays for another try');
      expect(cubit.state.setup, isNotNull);

      await cubit.confirm(_code);
      expect(cubit.state.step, TwoFactorStep.codes);
      expect(cubit.state.codes, hasLength(8));
      expect(_user.twoFactorEnabled, isTrue);
      expect(_user.recoveryCodesLeft, 8);

      final first = cubit.state.codes;
      cubit.codesSaved();
      expect(cubit.state.codes, isEmpty);

      await cubit.replaceCodes(IdentityProof.password(_password), SecondFactor.parse(first.first));
      expect(cubit.state.codes, hasLength(8));
      expect(cubit.state.codes, isNot(contains(first.last)));
      cubit.codesSaved();

      await cubit.disable(IdentityProof.password(_password), SecondFactor.parse(_code));
      expect(cubit.state.step, TwoFactorStep.start);
      expect(_user.twoFactorEnabled, isFalse);
      await cubit.close();
    });

    test('changed on another device: shows how it is now', () async {
      final cubit = TwoFactorCubit();
      await _turnOn();
      await cubit.begin(IdentityProof.password(_password));
      expect(cubit.state.failure!.code, 'twoFactor.alreadyEnabled');
      expect(cubit.state.step, TwoFactorStep.manage);
      await cubit.close();
    });

    test('signing in waits for the code, and the guest cart merges with it', () async {
      final recovery = await _turnOn();
      await _session.signOut();
      await getIt<CartCubit>().add(1001);

      final cubit = AuthCubit();
      await cubit.login(login: _phone, password: _password);
      expect(cubit.state.needsCode, isTrue);
      expect(_session.isSignedIn, isFalse);

      await cubit.twoFactor(SecondFactor.app('000000'));
      expect(cubit.state.failure!.code, 'twoFactor.invalid');
      expect(_session.isSignedIn, isFalse);

      await cubit.twoFactor(SecondFactor.recovery(recovery.first.toLowerCase()));
      expect(cubit.state.done(AuthAction.twoFactor), isTrue);
      expect(_session.isSignedIn, isTrue);
      expect(_user.recoveryCodesLeft, 7);
      await getIt<CartCubit>().load();
      expect(getIt<CartCubit>().state.cart.lines, isNotEmpty);
      await cubit.close();
    });

    test('five wrong codes end the wait', () async {
      await _turnOn();
      await _session.signOut();
      final cubit = AuthCubit();
      await cubit.login(login: _phone, password: _password);
      for (var i = 0; i < 5; i++) {
        await cubit.twoFactor(SecondFactor.app('000000'));
      }
      expect(cubit.state.failure!.code, 'twoFactor.challengeExpired');
      final before = cubit.state;
      await cubit.twoFactor(SecondFactor.app(_code));
      expect(cubit.state, before, reason: 'nothing left to send');
      await cubit.close();
    });
  });

  test('one field takes both kinds of code, Arabic digits included', () {
    expect(SecondFactor.parse('١٢٣ ٤٥٦').body, {'code': '123456'});
    expect(SecondFactor.parse('K7QMP-2WXRT').body, {'recovery_code': 'K7QMP-2WXRT'});
  });

  test('tokens, keys and codes never print', () {
    expect(const TwoFactorChallenge('secret-token').toString(), isNot(contains('secret-token')));
    expect(
      const TwoFactorState(step: TwoFactorStep.codes, codes: ['K7QMP-2WXRT']).toString(),
      isNot(contains('K7QMP')),
    );
  });

  test('a pause reads as minutes and seconds', () {
    const paused = RuleFailure('errors.twoFactor.throttled', code: 'twoFactor.throttled', values: {'seconds': 872});
    expect(twoFactorWait(paused), 872);
    expect(waitTime(872), contains('14:32'));
  });
}
