import 'package:durra_core/durra_core.dart';

/// Who is asking, for a change that could take the account over (account
/// security handoff): the password, or the ID token of a **new** Google or
/// Apple sign-in for an account without one.
class IdentityProof {
  IdentityProof.password(String password) : body = {'current_password': password};
  IdentityProof.idToken(String token) : body = {'id_token': token};

  final Map<String, Object?> body;
}

/// A code from the authenticator app, or one of the recovery codes.
class SecondFactor {
  SecondFactor.app(String code) : body = {'code': _clean(code)};
  SecondFactor.recovery(String code) : body = {'recovery_code': _clean(code)};

  /// One field takes both: six digits are the app's, anything else a recovery code.
  factory SecondFactor.parse(String input) =>
      RegExp(r'^\d{6}$').hasMatch(_clean(input)) ? SecondFactor.app(input) : SecondFactor.recovery(input);

  final Map<String, Object?> body;

  static String _clean(String code) => normaliseDigits(code).replaceAll(RegExp(r'\s'), '');
}
