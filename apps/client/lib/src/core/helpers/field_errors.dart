import 'package:durra_core/durra_core.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;

/// The text under a field for a `validation` answer: the server sends the
/// website's message keys (`{"login": ["failed"]}`), read from the website's
/// namespace for that form (`web.auth.errors`, `web.checkout.errors`, …).
String? fieldMessage(Failure? failure, String field, {required String namespace}) =>
    failure == null ? null : fieldMessageIn(failure.fieldErrors, field, namespace: namespace);

/// [fieldMessage] for errors a cubit keeps (and clears field by field) itself.
String? fieldMessageIn(Map<String, List<String>> errors, String field, {required String namespace}) {
  final key = errors[field]?.firstOrNull;
  if (key == null) return null;
  for (final candidate in ['$namespace.$key', 'web.auth.errors.$key', 'errors.$key']) {
    if (trExists(candidate)) return candidate.tr();
  }
  return 'errors.generic'.tr();
}
