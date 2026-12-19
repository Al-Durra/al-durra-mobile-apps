import 'package:flutter/foundation.dart';

/// The only reader of `--dart-define-from-file=env/<name>.json` (technique §1.2).
class AppEnv {
  AppEnv._();

  static const String name = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
  static const String baseUrl = String.fromEnvironment('API_BASE_URL');
  static const String websiteUrl = String.fromEnvironment('WEBSITE_URL', defaultValue: 'https://aldurra.eg');
  static const bool firebaseEnabled = bool.fromEnvironment('FIREBASE_ENABLED');
  static const bool mapsEnabled = bool.fromEnvironment('MAPS_ENABLED');

  static bool get isProd => name == 'prod';

  /// `API_BASE_URL=fixtures` runs on the in-memory API (BUILD-PLAN §11).
  /// A debug build with no defines does too, so `flutter run` just works.
  static bool get useFixtures => baseUrl == 'fixtures' || (baseUrl.isEmpty && kDebugMode);

  static bool get isConfigured => baseUrl.isNotEmpty || useFixtures;
}
