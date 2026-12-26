import 'package:durra_core/durra_core.dart';

import '../../../core/helpers/identity_proof.dart';
import '../../../core/network/api_constants.dart';

/// The key of a setup that has started but isn't on yet. Shown, never stored or logged.
class TwoFactorSetup {
  const TwoFactorSetup({required this.secret, required this.uri});

  factory TwoFactorSetup.fromJson(dynamic raw) {
    final json = Json.map(raw);
    return TwoFactorSetup(secret: Json.text(json, ['secret']) ?? '', uri: Json.text(json, ['otpauth_uri']) ?? '');
  }

  final String secret;

  /// `otpauth://…`: opens an authenticator app, and is what the QR code holds.
  final String uri;
}

/// `/me/two-factor` (two-factor login handoff, "Settings").
class TwoFactorRepository extends BaseRepository {
  static List<String> _codes(dynamic json) => Json.strings(Json.map(json)['recovery_codes']);

  Future<Result<TwoFactorSetup, Failure>> begin(IdentityProof proof) => guard(
    NetworkRequest(method: RequestMethod.post, path: ApiConstants.meTwoFactor, body: proof.body),
    mapper: TwoFactorSetup.fromJson,
  );

  /// Turns it on. The recovery codes can't be read again.
  Future<Result<List<String>, Failure>> confirm(SecondFactor factor) => guard(
    NetworkRequest(method: RequestMethod.post, path: ApiConstants.meTwoFactorConfirm, body: factor.body),
    mapper: _codes,
  );

  Future<Result<List<String>, Failure>> replaceRecoveryCodes(IdentityProof proof, SecondFactor factor) => guard(
    NetworkRequest(
      method: RequestMethod.post,
      path: ApiConstants.meRecoveryCodes,
      body: {...proof.body, ...factor.body},
    ),
    mapper: _codes,
  );

  Future<Result<void, Failure>> disable(IdentityProof proof, SecondFactor factor) => guard(
    NetworkRequest(method: RequestMethod.delete, path: ApiConstants.meTwoFactor, body: {...proof.body, ...factor.body}),
    mapper: (_) {},
  );
}
