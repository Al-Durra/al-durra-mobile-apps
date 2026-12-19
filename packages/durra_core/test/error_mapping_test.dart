import 'package:dio/dio.dart';
import 'package:durra_core/durra_core.dart';
import 'package:flutter_test/flutter_test.dart';

DioException _answer(int status, Object? body, {String method = 'POST'}) {
  final options = RequestOptions(path: '/x', method: method);
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(requestOptions: options, statusCode: status, data: body),
  );
}

void main() {
  group('the API error envelope', () {
    test('422 validation keeps the field keys', () {
      final e = mapDioError(
        _answer(422, {
          'code': 'validation',
          'errors': {
            'login': ['failed'],
          },
        }),
        isWrite: true,
      );
      expect(e, isA<ValidationException>());
      expect(e.fieldErrors['login'], ['failed']);
      final f = mapExceptionToFailure(e);
      expect(f, isA<ValidationFailure>());
      expect(f.fieldError('login'), 'failed');
    });

    test('422 with a store rule carries the code and its values', () {
      final e = mapDioError(
        _answer(422, {
          'code': 'cart.maxReached',
          'errors': {},
          'values': {'max': 3},
        }),
        isWrite: true,
      );
      expect(e, isA<RuleException>());
      expect(e.code, 'cart.maxReached');
      expect(e.message, 'errors.cart.maxReached');
      expect(e.values['max'], 3);
    });

    test('426 is update required, with the store link', () {
      final e = mapDioError(
        _answer(426, {'code': 'app.updateRequired', 'store_url': 'https://play.google.com/x'}),
        isWrite: false,
      );
      expect(e, isA<UpdateRequiredException>());
      expect((e as UpdateRequiredException).storeUrl, 'https://play.google.com/x');
      expect(mapExceptionToFailure(e), isA<UpdateRequiredFailure>());
    });

    test('426 without a store link has a null url', () {
      final e = mapDioError(_answer(426, {'code': 'app.updateRequired', 'store_url': null}), isWrite: false);
      expect((e as UpdateRequiredException).storeUrl, isNull);
    });

    test('401, 403, 404 and 429 use the framework codes', () {
      expect(mapDioError(_answer(401, {'code': 'auth.unauthenticated'}), isWrite: false), isA<UnauthorizedException>());
      final forbidden = mapDioError(_answer(403, {'code': 'auth.forbidden'}), isWrite: false);
      expect(forbidden, isA<ForbiddenException>());
      expect(forbidden.code, 'auth.forbidden');
      final missing = mapDioError(_answer(404, {'code': 'notFound'}), isWrite: false);
      expect(missing, isA<NotFoundException>());
      expect(missing.message, 'errors.notFound');
      final throttled = mapDioError(_answer(429, {'code': 'throttled'}), isWrite: true);
      expect(throttled, isA<ThrottledException>());
    });

    test('a 500 without a body is the generic error', () {
      final e = mapDioError(_answer(500, '<html>'), isWrite: false);
      expect(e, isA<InternalServerErrorException>());
      expect(e.message, CoreKeys.serverError);
    });

    test('a timeout on a write is outcome unknown, on a read is offline', () {
      final options = RequestOptions(path: '/x');
      final timeout = DioException(requestOptions: options, type: DioExceptionType.receiveTimeout);
      expect(mapDioError(timeout, isWrite: true), isA<OutcomeUnknownException>());
      expect(mapDioError(timeout, isWrite: false), isA<NoInternetConnectionException>());
      final offline = DioException(requestOptions: options, type: DioExceptionType.connectionError);
      expect(mapExceptionToFailure(mapDioError(offline, isWrite: true)), isA<NoInternetFailure>());
    });

    test('a mapper that throws is a server failure, not a crash', () {
      expect(mapExceptionToFailure(const FormatException('bad')), isA<ServerFailure>());
    });
  });
}
