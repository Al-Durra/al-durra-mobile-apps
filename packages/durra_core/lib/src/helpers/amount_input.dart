import 'package:flutter/services.dart';

/// Western digits and one `.` for whatever was typed: ٠-٩ and ۰-۹, `٫` or `,` as the point.
String normaliseDigits(String raw) => String.fromCharCodes(
  raw.trim().runes.map(
    (r) => r >= 0x0660 && r <= 0x0669
        ? r - 0x0660 + 0x30
        : r >= 0x06F0 && r <= 0x06F9
        ? r - 0x06F0 + 0x30
        : r == 0x066B || r == 0x002C
        ? 0x2E
        : r,
  ),
);

/// Western digits only, keeping every other character (dates, phones, codes).
String latinDigits(String raw) => String.fromCharCodes(
  raw.runes.map(
    (r) => r >= 0x0660 && r <= 0x0669
        ? r - 0x0660 + 0x30
        : r >= 0x06F0 && r <= 0x06F9
        ? r - 0x06F0 + 0x30
        : r,
  ),
);

/// 0 for anything unusable — it runs on every keystroke, empty field included.
double parseAmount(String raw) {
  final v = double.tryParse(normaliseDigits(raw)) ?? 0;
  return v.isFinite && v > 0 ? v : 0;
}

/// Digits from either keyboard and ONE separator (refuses `1.2.3`).
class AmountInputFormatter extends TextInputFormatter {
  const AmountInputFormatter();
  static final _ok = RegExp(r'^[0-9٠-٩۰-۹]*([.,٫][0-9٠-٩۰-۹]*)?$');
  static const List<TextInputFormatter> list = [AmountInputFormatter()];

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      _ok.hasMatch(newValue.text) ? newValue : oldValue;
}

/// Digits only, Arabic digits turned Latin as they are typed (codes, phone numbers).
class LatinDigitsFormatter extends TextInputFormatter {
  const LatinDigitsFormatter({this.allowPlus = false});
  final bool allowPlus;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final latin = latinDigits(newValue.text);
    final cleaned = latin.replaceAll(RegExp(allowPlus ? r'[^0-9+ ]' : r'[^0-9]'), '');
    if (cleaned == newValue.text) return newValue;
    return TextEditingValue(
      text: cleaned,
      selection: TextSelection.collapsed(offset: cleaned.length),
    );
  }
}
