import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';

/// `GET /me` → `data` (MeResource).
class UserModel extends Equatable {
  const UserModel({
    required this.id,
    required this.name,
    this.email,
    this.pendingEmail,
    this.phone,
    this.phoneE164,
    this.phoneCountry = 'EG',
    this.phoneNumber = '',
    this.phoneVerified = false,
    this.hasPassword = true,
    this.signInMethods = const ['password'],
    this.locale = 'ar',
    this.twoFactorEnabled = false,
    this.recoveryCodesLeft = 0,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final parts = Json.map(json['phoneParts']);
    return UserModel(
      id: Json.integer(json, ['id']) ?? 0,
      name: Json.text(json, ['name']) ?? '',
      email: Json.text(json, ['email']),
      pendingEmail: Json.text(json, ['pendingEmail']),
      phone: Json.text(json, ['phone']),
      phoneE164: Json.text(json, ['phoneE164']),
      phoneCountry: Json.text(parts, ['country']) ?? 'EG',
      phoneNumber: Json.text(parts, ['number']) ?? '',
      phoneVerified: Json.boolean(json, ['phoneVerified']),
      hasPassword: Json.boolean(json, ['hasPassword'], fallback: true),
      signInMethods: Json.strings(json['signInMethods']),
      locale: Json.text(json, ['locale']) ?? 'ar',
      twoFactorEnabled: Json.boolean(json, ['twoFactorEnabled']),
      recoveryCodesLeft: Json.integer(json, ['recoveryCodesLeft']) ?? 0,
    );
  }

  final int id;
  final String name;
  final String? email;
  final String? pendingEmail;

  /// Formatted for display (`+20 100 123 4567`).
  final String? phone;
  final String? phoneE164;
  final String phoneCountry;
  final String phoneNumber;
  final bool phoneVerified;
  final bool hasPassword;
  final List<String> signInMethods;
  final String locale;
  final bool twoFactorEnabled;
  final int recoveryCodesLeft;

  /// At this many recovery codes or fewer, the app asks for new ones.
  static const fewRecoveryCodes = 2;

  bool get recoveryCodesLow => twoFactorEnabled && recoveryCodesLeft <= fewRecoveryCodes;

  /// Sensitive changes ask for the password; without one, for Google or Apple.
  bool get confirmsWithPassword => signInMethods.contains('password') || (signInMethods.isEmpty && hasPassword);

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  @override
  List<Object?> get props => [
    id,
    name,
    email,
    pendingEmail,
    phone,
    phoneE164,
    phoneCountry,
    phoneNumber,
    phoneVerified,
    hasPassword,
    signInMethods,
    locale,
    twoFactorEnabled,
    recoveryCodesLeft,
  ];
}

/// What the first step of signing in answers: the session, or a wait for a code.
sealed class SignInStep extends Equatable {
  const SignInStep();

  factory SignInStep.fromJson(dynamic raw) {
    final waiting = Json.mapOrNull(Json.map(raw)['two_factor']);
    return waiting == null ? AuthSession.fromJson(raw) : TwoFactorChallenge.fromJson(waiting);
  }

  /// Tokens stay out of logs and crash reports.
  @override
  bool get stringify => false;
}

/// Two-factor login is on: the token stands for the password until the code
/// arrives. Memory only, never stored.
class TwoFactorChallenge extends SignInStep {
  const TwoFactorChallenge(this.token);

  factory TwoFactorChallenge.fromJson(Map<String, dynamic> json) =>
      TwoFactorChallenge(Json.text(json, ['challenge_token']) ?? '');

  final String token;

  @override
  List<Object?> get props => [token];
}

/// `{"token", "user"}` from sign-in and register.
class AuthSession extends SignInStep {
  const AuthSession({required this.token, required this.user});

  factory AuthSession.fromJson(dynamic raw) {
    final json = Json.map(raw);
    return AuthSession(token: Json.text(json, ['token']) ?? '', user: UserModel.fromJson(Json.map(json['user'])));
  }

  final String token;
  final UserModel user;

  @override
  List<Object?> get props => [token, user];
}
