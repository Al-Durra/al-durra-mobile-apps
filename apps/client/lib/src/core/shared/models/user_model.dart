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
  ];
}

/// `{"token", "user"}` from sign-in and register.
class AuthSession extends Equatable {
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
