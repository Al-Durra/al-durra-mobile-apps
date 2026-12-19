import 'package:flutter/foundation.dart';

/// Debug-only logging (technique §7.1). Every method is a no-op in release.
class MyLogger {
  MyLogger._();

  static void log(Object? message) {
    if (kDebugMode) debugPrint('$message');
  }

  static void info(Object? message) {
    if (kDebugMode) debugPrint('ℹ️  $message');
  }

  static void warning(Object? message) {
    if (kDebugMode) debugPrint('⚠️  $message');
  }

  static void error(Object? message, [StackTrace? stackTrace]) {
    if (kDebugMode) {
      debugPrint('⛔  $message');
      if (stackTrace != null) debugPrint('$stackTrace');
    }
  }

  /// Boxed key/value block for tracing. Pass secrets through [redact] first.
  static void pretty(String title, Map<String, Object?> fields, {String emoji = '🔎'}) {
    if (!kDebugMode) return;
    const width = 50;
    final keyWidth = fields.keys.fold<int>(0, (max, k) => k.length > max ? k.length : max);
    final header = ' $title ';
    final pad = width - header.length;
    final buffer = StringBuffer()..writeln('$emoji ┌─$header${'─' * (pad > 0 ? pad : 0)}');
    fields.forEach((k, v) => buffer.writeln('   │ ${k.padRight(keyWidth)} : ${v ?? '—'}'));
    buffer.write('   └${'─' * (width + 1)}');
    debugPrint(buffer.toString());
  }

  /// Masks the middle of a secret (token, phone) so it is safe to log.
  static String redact(String? value, {int keep = 4}) {
    if (value == null || value.isEmpty) return '—';
    if (value.length <= keep * 2) return '${value[0]}${'•' * (value.length - 1)}';
    return '${value.substring(0, keep)}•••${value.substring(value.length - keep)} (${value.length})';
  }
}
