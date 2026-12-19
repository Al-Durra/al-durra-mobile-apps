import 'package:intl/intl.dart';

import '../helpers/amount_input.dart';

/// Store dates in Cairo time with Western digits (the website's `formatDate`).
///
/// The API sends Cairo wall-clock times with their offset
/// (`2026-12-16T10:15:00+02:00`), so the wall-clock part is shown as sent:
/// the same reading as the website, whatever the phone's own time zone.
abstract final class StoreDate {
  static final _wallClock = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::(\d{2}))?)?');

  /// The Cairo wall-clock time of [iso], or null.
  static DateTime? parse(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final m = _wallClock.firstMatch(iso);
    if (m == null) return null;
    int g(int i) => int.tryParse(m.group(i) ?? '') ?? 0;
    return DateTime(g(1), g(2), g(3), g(4), g(5), g(6));
  }

  static String _locale(String locale) => locale == 'ar' ? 'ar_EG' : 'en';

  /// `16 December 2026` / `١٦ ديسمبر ٢٠٢٦` with Western digits.
  static String date(DateTime value, String locale) =>
      latinDigits(DateFormat('d MMMM y', _locale(locale)).format(value));

  /// `16 December 2026, 10:15`.
  static String dateTime(DateTime value, String locale) =>
      latinDigits(DateFormat(locale == 'ar' ? 'd MMMM y، HH:mm' : 'd MMMM y, HH:mm', _locale(locale)).format(value));

  /// `10:15`.
  static String time(DateTime value, String locale) => latinDigits(DateFormat('HH:mm', _locale(locale)).format(value));

  /// `16 Dec`.
  static String short(DateTime value, String locale) => latinDigits(DateFormat('d MMM', _locale(locale)).format(value));
}
