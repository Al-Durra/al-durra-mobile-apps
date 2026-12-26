import 'package:durra_core/durra_core.dart';

import '../../../../core/helpers/identity_proof.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/shared/models/user_model.dart';

/// Which flow a phone code is for (`purpose` in the handoff).
enum CodePurpose {
  register('register'),
  resetPassword('reset_password'),
  setPhone('set_phone'),
  deleteAccount('delete_account'),

  /// A first password on a Google or Apple account: `reset_password`, signed in.
  firstPassword('reset_password');

  const CodePurpose(this.wire);
  final String wire;

  /// Codes for these go through `/me/code` (signed in).
  bool get signedIn => this == setPhone || this == deleteAccount || this == firstPassword;
}

class AuthRepository extends BaseRepository {
  Future<Result<UserModel, Failure>> me() => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.me),
    mapper: (json) => UserModel.fromJson(Json.data(json)),
  );

  /// An [AuthSession], or a [TwoFactorChallenge] when the account asks for a code.
  Future<Result<SignInStep, Failure>> login({required String login, required String password}) async => guard(
    NetworkRequest(
      method: RequestMethod.post,
      path: ApiConstants.login,
      body: {'login': login, 'password': password, 'device_name': await DeviceName.resolve()},
    ),
    mapper: SignInStep.fromJson,
  );

  /// The second step. The guest's cart merges here (`X-Guest-Token`).
  Future<Result<AuthSession, Failure>> twoFactor({
    required TwoFactorChallenge challenge,
    required SecondFactor factor,
  }) async => guard(
    NetworkRequest(
      method: RequestMethod.post,
      path: ApiConstants.twoFactorSignIn,
      body: {'challenge_token': challenge.token, 'device_name': await DeviceName.resolve(), ...factor.body},
    ),
    mapper: AuthSession.fromJson,
  );

  Future<Result<AuthSession, Failure>> register({
    required String name,
    required String phone,
    required String password,
    required String verificationToken,
    String? email,
  }) async => guard(
    NetworkRequest(
      method: RequestMethod.post,
      path: ApiConstants.register,
      body: {
        'name': name,
        'phone': phone,
        'password': password,
        'password_confirmation': password,
        'email': ?email,
        'verification_token': verificationToken,
        'device_name': await DeviceName.resolve(),
      },
    ),
    mapper: AuthSession.fromJson,
  );

  Future<Result<void, Failure>> sendCode({required CodePurpose purpose, String? phone}) => guard(
    NetworkRequest(
      method: RequestMethod.post,
      path: purpose.signedIn ? ApiConstants.meCode : ApiConstants.authCode,
      body: {'purpose': purpose.wire, 'phone': ?phone},
    ),
    mapper: (_) {},
  );

  Future<Result<String, Failure>> verifyCode({required CodePurpose purpose, required String code, String? phone}) =>
      guard(
        NetworkRequest(
          method: RequestMethod.post,
          path: purpose.signedIn ? ApiConstants.meCodeVerify : ApiConstants.authCodeVerify,
          body: {'purpose': purpose.wire, 'code': code, 'phone': ?phone},
        ),
        mapper: (json) => Json.text(Json.map(json), ['verification_token']) ?? '',
      );

  Future<Result<void, Failure>> sendResetLink(String email) => guard(
    NetworkRequest(method: RequestMethod.post, path: ApiConstants.passwordEmail, body: {'email': email}),
    mapper: (_) {},
  );

  Future<Result<void, Failure>> resetPassword({
    required String phone,
    required String verificationToken,
    required String password,
  }) => guard(
    NetworkRequest(
      method: RequestMethod.post,
      path: ApiConstants.passwordReset,
      body: {
        'phone': phone,
        'verification_token': verificationToken,
        'password': password,
        'password_confirmation': password,
      },
    ),
    mapper: (_) {},
  );

  /// [deviceToken] stops this phone's pushes for the account (push handoff).
  Future<Result<void, Failure>> logout({String? deviceToken}) => guard(
    NetworkRequest(method: RequestMethod.post, path: ApiConstants.logout, body: {'device_token': ?deviceToken}),
    mapper: (_) {},
  );
}
