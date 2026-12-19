import 'dart:math';

import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter/foundation.dart';

import '../error/exceptions.dart';
import '../helpers/my_logger.dart';
import 'api_hooks.dart';
import 'dio_service.dart';
import 'network_request.dart';
import 'network_service.dart';

/// A non-2xx answer from a fixture handler: `throw FixtureResponse(422, {'code': 'cart.maxReached'})`.
/// It goes through [mapErrorBody], the same mapping a real answer takes.
class FixtureResponse implements Exception {
  const FixtureResponse(this.status, [this.body = const {}]);

  final int status;
  final Map<String, dynamic> body;

  /// 422 with a store-rule code.
  factory FixtureResponse.rule(String code, [Map<String, Object?> values = const {}]) =>
      FixtureResponse(422, {'code': code, 'errors': <String, dynamic>{}, 'values': values});

  /// 422 `validation` with field → message keys.
  factory FixtureResponse.invalid(Map<String, List<String>> errors) =>
      FixtureResponse(422, {'code': 'validation', 'errors': errors});

  static const unauthenticated = FixtureResponse(401, {'code': 'auth.unauthenticated'});
  static const notFound = FixtureResponse(404, {'code': 'notFound'});
}

/// One request as a handler sees it.
class FixtureCall {
  FixtureCall(this.request, this.params, this.token);

  final NetworkRequest request;

  /// Path parameters (`{slug}` → `params['slug']`).
  final Map<String, String> params;

  /// The bearer token, when one is set.
  final String? token;

  Map<String, dynamic> get body => request.body ?? const {};
  Map<String, dynamic> get query => request.queryParameters ?? const {};
  Map<String, dynamic> get headers => request.headers ?? const {};

  String? text(String key) {
    final value = body[key] ?? query[key];
    if (value == null) return null;
    final s = value.toString().trim();
    return s.isEmpty ? null : s;
  }

  int? integer(String key) {
    final value = body[key] ?? query[key];
    if (value is int) return value;
    return int.tryParse('${value ?? ''}');
  }

  bool flag(String key) {
    final value = body[key] ?? query[key];
    return value == true || value == 1 || value == '1' || value == 'true';
  }

  /// The signed-in user's token, or a 401.
  String requireToken() => token ?? (throw FixtureResponse.unauthenticated);
}

typedef FixtureHandler = Object? Function(FixtureCall call);

class _Route {
  _Route(this.method, String pattern, this.handler)
    : names = [for (final m in RegExp(r'\{(\w+)\}').allMatches(pattern)) m.group(1)!],
      regex = RegExp('^${pattern.replaceAllMapped(RegExp(r'\{(\w+)\}'), (_) => '([^/]+)')}\$');

  final RequestMethod method;
  final RegExp regex;
  final List<String> names;
  final FixtureHandler handler;
}

/// An in-memory API for running the apps without a backend
/// (`API_BASE_URL=fixtures`, BUILD-PLAN §11). Answers in the real shapes and
/// fails through the real error mapping; a short random delay keeps skeletons honest.
abstract class FixtureService implements NetworkService {
  FixtureService({this.latency = const Duration(milliseconds: 380), this.hooks, Random? random})
    : _random = random ?? Random();

  final Duration latency;

  /// The same global answers the interceptor gives a real 401 or 426.
  final ApiHooks? hooks;
  final Random _random;
  final List<_Route> _routes = [];
  String? _token;
  String _baseUrl = 'fixtures';

  @protected
  void on(RequestMethod method, String pattern, FixtureHandler handler) =>
      _routes.add(_Route(method, pattern, handler));

  @override
  Future<Model> callApi<Model>(NetworkRequest networkRequest, {Model Function(dynamic json)? mapper}) async {
    if (latency > Duration.zero) {
      final jitter = latency.inMilliseconds ~/ 2;
      await Future<void>.delayed(latency + Duration(milliseconds: _random.nextInt(jitter + 1)));
    }
    final path = networkRequest.path.split('?').first;
    for (final route in _routes) {
      if (route.method != networkRequest.method) continue;
      final match = route.regex.firstMatch(path);
      if (match == null) continue;
      final params = {
        for (var i = 0; i < route.names.length; i++) route.names[i]: Uri.decodeComponent(match.group(i + 1)!),
      };
      try {
        final result = route.handler(FixtureCall(networkRequest, params, _token));
        MyLogger.log('[fixtures] ${networkRequest.method.name.toUpperCase()} $path');
        return mapper != null ? mapper(result) : result as Model;
      } on FixtureResponse catch (e) {
        MyLogger.log('[fixtures] ${networkRequest.method.name.toUpperCase()} $path → ${e.status} ${e.body['code']}');
        final error = mapErrorBody(e.status, e.body);
        if (error is UnauthorizedException) hooks?.onUnauthorized?.call(RequestOptions(path: path));
        if (error is UpdateRequiredException) hooks?.onUpdateRequired?.call(error.storeUrl);
        throw error;
      }
    }
    throw mapErrorBody(404, const {'code': 'notFound'});
  }

  @override
  void setToken(String token) => _token = token;

  @override
  void removeToken() => _token = null;

  @override
  bool get hasToken => _token != null;

  @override
  String get baseUrl => _baseUrl;

  @override
  void setBaseUrl(String baseUrl) => _baseUrl = baseUrl;
}
