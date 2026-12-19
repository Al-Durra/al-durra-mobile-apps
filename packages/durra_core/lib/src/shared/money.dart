import 'package:intl/intl.dart';

/// Whole Egyptian pounds, formatted like the website (`lib/format.ts`):
/// Western digits in both languages, `89,999 ج.م` in Arabic, `EGP 89,999` in English.
abstract final class Money {
  static final NumberFormat _number = NumberFormat('#,##0', 'en');

  static String number(num value) => _number.format(value.round());

  static String format(num amount, String locale) {
    final value = number(amount);
    return locale == 'ar' ? '$value ج.م' : 'EGP $value';
  }

  /// A signed amount (a settlement difference): the sign stays with the number
  /// in right-to-left text thanks to the left-to-right mark (technique §15.1).
  static String signed(num amount, String locale) {
    final sign = amount < 0 ? '−' : (amount > 0 ? '+' : '');
    return '\u200E$sign${format(amount.abs(), locale)}';
  }

  /// `12` for a compare-at of 100 and a price of 88 (the website's `discountPercent`).
  static int discountPercent(int price, int? compareAt) {
    if (compareAt == null || compareAt <= price || compareAt == 0) return 0;
    return (((compareAt - price) / compareAt) * 100).round();
  }
}
