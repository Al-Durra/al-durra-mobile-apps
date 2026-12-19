import 'package:dio/dio.dart';

/// What each app plugs into the shared network layer: the language to ask
/// for, extra headers (the guest token), and the two global answers.
class ApiHooks {
  const ApiHooks({required this.locale, this.extraHeaders, this.onUnauthorized, this.onUpdateRequired});

  /// `ar` or `en`, sent as `Accept-Language`.
  final String Function() locale;

  /// Headers for one request (the client app's `X-Guest-Token`).
  final Map<String, String> Function(RequestOptions options)? extraHeaders;

  /// A 401: the token was rejected (technique §12, forced logout).
  final void Function(RequestOptions request)? onUnauthorized;

  /// A 426: the app is too old (handoff "Version check").
  final void Function(String? storeUrl)? onUpdateRequired;
}
