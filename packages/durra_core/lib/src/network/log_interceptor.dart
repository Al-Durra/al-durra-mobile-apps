import 'dart:convert';

import 'package:dio/dio.dart';

import '../helpers/my_logger.dart';

class _Ansi {
  static const reset = '\x1B[0m';
  static const red = '\x1B[31m';
  static const green = '\x1B[32m';
  static const yellow = '\x1B[33m';
  static const cyan = '\x1B[36m';
}

/// Debug-only request log (technique §5.5). Tokens are redacted.
class LoggerInterceptor extends Interceptor {
  static const _secretHeaders = {'authorization', 'x-guest-token'};

  /// Body fields never printed, even in debug.
  static const _secretFields = {
    'password',
    'password_confirmation',
    'current_password',
    'code',
    'token',
    'verification_token',
    'id_token',
    'device_token',
    'challenge_token',
    'recovery_code',
  };

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final o = options;
    MyLogger.log('${_Ansi.cyan}→ ${o.method} ${_fullPath(o)}${_Ansi.reset}');
    final headers = {
      for (final e in o.headers.entries)
        if (e.key.toLowerCase().startsWith('x-') || e.key.toLowerCase() == 'authorization')
          e.key: _secretHeaders.contains(e.key.toLowerCase()) ? MyLogger.redact('${e.value}') : e.value,
    };
    if (headers.isNotEmpty) MyLogger.log('${_Ansi.cyan}  headers: $headers${_Ansi.reset}');
    if (o.data != null && o.data is! FormData) {
      MyLogger.log('${_Ansi.cyan}  body: ${_pretty(_redacted(o.data))}${_Ansi.reset}');
    }
    handler.next(o);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    final r = response;
    MyLogger.log('${_Ansi.green}← ${r.statusCode} ${_fullPath(r.requestOptions)}${_Ansi.reset}');
    handler.next(r);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final o = err.requestOptions;
    MyLogger.log('${_Ansi.red}✕ ${err.response?.statusCode} ${o.method} ${_fullPath(o)}${_Ansi.reset}');
    MyLogger.log('${_Ansi.yellow}  ${err.type.name} | ${_pretty(err.response?.data)}${_Ansi.reset}');
    handler.next(err);
  }

  String _fullPath(RequestOptions o) {
    final q = o.queryParameters.isEmpty
        ? ''
        : '?${o.queryParameters.entries.map((e) => '${e.key}=${e.value}').join('&')}';
    return '${o.baseUrl}${o.path}$q';
  }

  static dynamic _redacted(dynamic data) => data is Map
      ? {for (final e in data.entries) e.key: _secretFields.contains(e.key) ? MyLogger.redact('${e.value}') : e.value}
      : data;

  String _pretty(dynamic data) {
    try {
      return const JsonEncoder.withIndent('  ').convert(data);
    } catch (_) {
      return '$data';
    }
  }
}
