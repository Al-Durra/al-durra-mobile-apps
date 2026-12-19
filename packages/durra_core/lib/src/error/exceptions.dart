/// Thrown by the network layer; turned into a `Failure` by `BaseRepository.guard`.
///
/// The API answers every error as `{"code": "area.key", "errors": {...}, "values": {...}}`
/// (handoff 2026-12-16-1856, "Errors"), so each exception carries all three.
/// [message] is a translation key, never user text.
class ServerException implements Exception {
  const ServerException(
    this.message, {
    this.code,
    this.statusCode,
    this.fieldErrors = const {},
    this.values = const {},
  });

  /// Translation key to show (for example `errors.cart.maxReached`).
  final String message;

  /// The API's `code` (`cart.maxReached`, `validation`, `notFound`…), when it sent one.
  final String? code;
  final int? statusCode;

  /// Field → message keys, from a `validation` answer (`{"login": ["failed"]}`).
  final Map<String, List<String>> fieldErrors;

  /// Placeholders for the message (`{"max": 3}`, `{"seconds": 42}`).
  final Map<String, Object?> values;

  @override
  String toString() => '$runtimeType(${statusCode ?? '-'}, ${code ?? message})';
}

/// 422 with code `validation`: show [fieldErrors] under the fields.
class ValidationException extends ServerException {
  const ValidationException(super.message, {super.code, super.statusCode, super.fieldErrors, super.values});
}

/// 422 with a store-rule code (`cart.maxReached`, `phone.taken`…).
class RuleException extends ServerException {
  const RuleException(super.message, {super.code, super.statusCode, super.fieldErrors, super.values});
}

class BadRequestException extends ServerException {
  const BadRequestException(super.message, {super.code, super.statusCode, super.fieldErrors, super.values});
}

class UnauthorizedException extends ServerException {
  const UnauthorizedException(super.message, {super.code, super.statusCode, super.fieldErrors, super.values});
}

class ForbiddenException extends ServerException {
  const ForbiddenException(super.message, {super.code, super.statusCode, super.fieldErrors, super.values});
}

class NotFoundException extends ServerException {
  const NotFoundException(super.message, {super.code, super.statusCode, super.fieldErrors, super.values});
}

class ConflictException extends ServerException {
  const ConflictException(super.message, {super.code, super.statusCode, super.fieldErrors, super.values});
}

/// 426: the app is older than the minimum staff set.
class UpdateRequiredException extends ServerException {
  const UpdateRequiredException(super.message, {this.storeUrl, super.code, super.statusCode});
  final String? storeUrl;
}

/// 429: too many tries.
class ThrottledException extends ServerException {
  const ThrottledException(super.message, {super.code, super.statusCode, super.values});
}

class InternalServerErrorException extends ServerException {
  const InternalServerErrorException(super.message, {super.code, super.statusCode});
}

class NoInternetConnectionException extends ServerException {
  const NoInternetConnectionException(super.message);
}

/// A write timed out after it was sent: it may or may not have landed
/// (technique §14.10). Never shown as "failed" without a check.
class OutcomeUnknownException extends ServerException {
  const OutcomeUnknownException(super.message);
}
