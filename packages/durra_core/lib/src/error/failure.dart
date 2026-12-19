import 'package:equatable/equatable.dart';

import 'exceptions.dart';

/// Returned to cubits. The type is a UI decision; [message] is a translation key.
abstract class Failure extends Equatable {
  const Failure(this.message, {this.code, this.fieldErrors = const {}, this.values = const {}});

  final String message;
  final String? code;
  final Map<String, List<String>> fieldErrors;
  final Map<String, Object?> values;

  /// The first message key for [field], when the server sent one.
  String? fieldError(String field) {
    final list = fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  bool hasCode(String value) => code == value;

  @override
  List<Object?> get props => [runtimeType, message, code, fieldErrors, values];
}

class ServerFailure extends Failure {
  const ServerFailure(super.message, {super.code, super.fieldErrors, super.values});
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.code, super.fieldErrors, super.values});
}

class RuleFailure extends Failure {
  const RuleFailure(super.message, {super.code, super.fieldErrors, super.values});
}

class BadRequestFailure extends Failure {
  const BadRequestFailure(super.message, {super.code, super.fieldErrors, super.values});
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure(super.message, {super.code});
}

class ForbiddenFailure extends Failure {
  const ForbiddenFailure(super.message, {super.code});
}

class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message, {super.code});
}

class ConflictFailure extends Failure {
  const ConflictFailure(super.message, {super.code});
}

class UpdateRequiredFailure extends Failure {
  const UpdateRequiredFailure(super.message, {this.storeUrl, super.code});
  final String? storeUrl;

  @override
  List<Object?> get props => [...super.props, storeUrl];
}

class ThrottledFailure extends Failure {
  const ThrottledFailure(super.message, {super.code, super.values});
}

class NoInternetFailure extends Failure {
  const NoInternetFailure(super.message);
}

class OutcomeUnknownFailure extends Failure {
  const OutcomeUnknownFailure(super.message);
}

/// The single place an exception becomes a failure.
Failure mapExceptionToFailure(Object error) {
  if (error is NoInternetConnectionException) return NoInternetFailure(error.message);
  if (error is OutcomeUnknownException) return OutcomeUnknownFailure(error.message);
  if (error is UpdateRequiredException) {
    return UpdateRequiredFailure(error.message, storeUrl: error.storeUrl, code: error.code);
  }
  if (error is ValidationException) {
    return ValidationFailure(error.message, code: error.code, fieldErrors: error.fieldErrors, values: error.values);
  }
  if (error is RuleException) {
    return RuleFailure(error.message, code: error.code, fieldErrors: error.fieldErrors, values: error.values);
  }
  if (error is ThrottledException) {
    return ThrottledFailure(error.message, code: error.code, values: error.values);
  }
  if (error is BadRequestException) {
    return BadRequestFailure(error.message, code: error.code, fieldErrors: error.fieldErrors, values: error.values);
  }
  if (error is UnauthorizedException) return UnauthorizedFailure(error.message, code: error.code);
  if (error is ForbiddenException) return ForbiddenFailure(error.message, code: error.code);
  if (error is NotFoundException) return NotFoundFailure(error.message, code: error.code);
  if (error is ConflictException) return ConflictFailure(error.message, code: error.code);
  if (error is ServerException) {
    return ServerFailure(error.message, code: error.code, fieldErrors: error.fieldErrors, values: error.values);
  }
  // A mapper that threw on a malformed payload is a failure like a 500.
  return const ServerFailure(CoreKeys.serverError);
}

/// Translation keys the core layer itself can produce. Every app's
/// `assets/translations/*.json` must define them (checked by a test).
abstract final class CoreKeys {
  static const network = 'errors.network';
  static const serverError = 'errors.generic';
  static const badRequest = 'errors.generic';
  static const cancelled = 'errors.cancelled';
  static const outcomeUnknown = 'errors.outcomeUnknown';
  static const validation = 'errors.validation';

  /// `errors.<code>` (`errors.cart.maxReached`), the key for an API code.
  static String forCode(String code) => 'errors.$code';
}
