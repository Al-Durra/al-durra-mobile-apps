import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../error/exceptions.dart';
import '../error/failure.dart';
import 'api_hooks.dart';
import 'configuration_interceptor.dart';
import 'log_interceptor.dart';
import 'network_extensions.dart';
import 'network_request.dart';
import 'network_service.dart';

/// The only file that imports Dio's request API (technique §5.4).
class DioService implements NetworkService {
  DioService({required String baseUrl, required ApiHooks hooks}) {
    _dio = Dio()
      ..options.contentType = Headers.jsonContentType
      ..options.baseUrl = baseUrl
      ..options.connectTimeout = const Duration(seconds: 20)
      ..options.receiveTimeout = const Duration(seconds: 30)
      ..options.sendTimeout = const Duration(seconds: 60)
      ..options.responseType = ResponseType.json
      ..interceptors.add(ConfigurationInterceptor(hooks));
    if (kDebugMode) _dio.interceptors.add(LoggerInterceptor());
  }

  late final Dio _dio;

  @override
  String get baseUrl => _dio.options.baseUrl;

  @override
  void setBaseUrl(String baseUrl) => _dio.options.baseUrl = baseUrl;

  @override
  void setToken(String token) => _dio.options.headers[HttpHeaders.authorizationHeader] = 'Bearer $token';

  @override
  void removeToken() => _dio.options.headers.remove(HttpHeaders.authorizationHeader);

  @override
  bool get hasToken => _dio.options.headers.containsKey(HttpHeaders.authorizationHeader);

  @override
  Future<Model> callApi<Model>(NetworkRequest networkRequest, {Model Function(dynamic json)? mapper}) async {
    try {
      await networkRequest.prepareRequestData();
      final response = await _dio.request<dynamic>(
        networkRequest.path,
        data: networkRequest.hasBody()
            ? (networkRequest.isFormData ? FormData.fromMap(networkRequest.body!) : networkRequest.body)
            : null,
        queryParameters: networkRequest.queryParameters,
        onSendProgress: networkRequest.hasBody() ? networkRequest.onSendProgress : null,
        onReceiveProgress: networkRequest.onReceiveProgress,
        options: Options(method: networkRequest.asString(), headers: networkRequest.headers),
      );
      return mapper != null ? mapper(response.data) : response.data as Model;
    } on DioException catch (e) {
      throw mapDioError(e, isWrite: networkRequest.isWrite);
    }
  }
}

/// Turns a Dio error into the API's exception (handoff "Errors").
/// Public so tests can feed it the backend's real answers.
ServerException mapDioError(DioException error, {required bool isWrite}) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.connectionError:
      return const NoInternetConnectionException(CoreKeys.network);
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      // Sent, maybe landed: a write is "outcome unknown", a read is just offline.
      return isWrite
          ? const OutcomeUnknownException(CoreKeys.outcomeUnknown)
          : const NoInternetConnectionException(CoreKeys.network);
    case DioExceptionType.badResponse:
      return _fromResponse(error.response);
    case DioExceptionType.cancel:
      return const ServerException(CoreKeys.cancelled);
    case DioExceptionType.badCertificate:
    case DioExceptionType.unknown:
      final inner = error.error;
      if (inner is SocketException || inner is HttpException) {
        return const NoInternetConnectionException(CoreKeys.network);
      }
      return const ServerException(CoreKeys.serverError);
  }
}

ServerException _fromResponse(Response<dynamic>? response) => mapErrorBody(response?.statusCode ?? 0, response?.data);

/// An error answer (status and JSON body) as the exception features see.
/// Shared with the fixtures, so both paths fail the same way.
ServerException mapErrorBody(int status, dynamic data) {
  final body = data is Map ? data.cast<String, dynamic>() : const <String, dynamic>{};
  final code = body['code'] is String ? body['code'] as String : null;
  final fieldErrors = _fieldErrors(body['errors']);
  final values = body['values'] is Map
      ? (body['values'] as Map).map((k, v) => MapEntry(k.toString(), v as Object?))
      : const <String, Object?>{};
  final key = code == null ? CoreKeys.serverError : CoreKeys.forCode(code);

  switch (status) {
    case 400:
      return BadRequestException(key, code: code, statusCode: status, fieldErrors: fieldErrors, values: values);
    case 401:
      return UnauthorizedException(
        code == null ? CoreKeys.forCode('auth.unauthenticated') : key,
        code: code ?? 'auth.unauthenticated',
        statusCode: status,
      );
    case 403:
      return ForbiddenException(
        code == null ? CoreKeys.forCode('auth.forbidden') : key,
        code: code ?? 'auth.forbidden',
        statusCode: status,
      );
    case 404:
      return NotFoundException(CoreKeys.forCode(code ?? 'notFound'), code: code ?? 'notFound', statusCode: status);
    case 409:
      return ConflictException(key, code: code, statusCode: status);
    case 422:
      if (code == null || code == 'validation') {
        return ValidationException(
          CoreKeys.validation,
          code: 'validation',
          statusCode: status,
          fieldErrors: fieldErrors,
          values: values,
        );
      }
      return RuleException(key, code: code, statusCode: status, fieldErrors: fieldErrors, values: values);
    case 426:
      final url = body['store_url'];
      return UpdateRequiredException(
        CoreKeys.forCode('app.updateRequired'),
        code: 'app.updateRequired',
        statusCode: status,
        storeUrl: url is String && url.isNotEmpty ? url : null,
      );
    case 429:
      return ThrottledException(
        CoreKeys.forCode(code ?? 'throttled'),
        code: code ?? 'throttled',
        statusCode: status,
        values: values,
      );
    default:
      if (status >= 500) {
        return InternalServerErrorException(CoreKeys.serverError, code: code, statusCode: status);
      }
      return ServerException(key, code: code, statusCode: status, fieldErrors: fieldErrors, values: values);
  }
}

Map<String, List<String>> _fieldErrors(dynamic raw) {
  if (raw is! Map) return const {};
  final out = <String, List<String>>{};
  raw.forEach((field, messages) {
    if (messages is List) {
      out[field.toString()] = messages.map((m) => m.toString()).toList();
    } else if (messages != null) {
      out[field.toString()] = [messages.toString()];
    }
  });
  return out;
}
