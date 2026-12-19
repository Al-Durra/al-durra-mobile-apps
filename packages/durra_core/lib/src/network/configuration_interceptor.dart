import 'dart:io';

import 'package:dio/dio.dart';

import 'api_hooks.dart';
import 'client_identity.dart';

/// Headers on the way out; the global 401 and 426 on the way back.
class ConfigurationInterceptor extends Interceptor {
  ConfigurationInterceptor(this.hooks);

  final ApiHooks hooks;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['Accept'] = 'application/json';
    options.headers['Accept-Language'] = hooks.locale();
    options.headers.addAll(ClientIdentity.headers);
    final extra = hooks.extraHeaders?.call(options);
    if (extra != null) options.headers.addAll(extra);
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final status = err.response?.statusCode;
    if (status == HttpStatus.unauthorized) {
      hooks.onUnauthorized?.call(err.requestOptions);
    } else if (status == 426) {
      final data = err.response?.data;
      final url = data is Map ? data['store_url'] : null;
      hooks.onUpdateRequired?.call(url is String && url.isNotEmpty ? url : null);
    }
    handler.next(err);
  }
}
