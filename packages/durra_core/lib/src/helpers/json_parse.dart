/// Tolerant JSON readers (technique §7.4). Every model parses through these.
class Json {
  const Json._();

  static num? _num(dynamic value) {
    if (value is num) return value;
    if (value is bool) return value ? 1 : 0;
    if (value is String) {
      final t = value.trim();
      if (t.isEmpty) return null;
      return num.tryParse(t);
    }
    return null;
  }

  static num? _pickNum(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final parsed = _num(json[key]);
      if (parsed != null) return parsed;
    }
    return null;
  }

  static double? doubleOrNull(dynamic value) => _num(value)?.toDouble();
  static int? intOrNull(dynamic value) => _num(value)?.toInt();

  /// Whole pounds under any of [keys], defaulting to 0.
  static int money(Map<String, dynamic> json, List<String> keys) => _pickNum(json, keys)?.round() ?? 0;

  /// Whole pounds, or null when absent (a product with no price yet).
  static int? moneyOrNull(Map<String, dynamic> json, List<String> keys) => _pickNum(json, keys)?.round();

  static int? integer(Map<String, dynamic> json, List<String> keys) => _pickNum(json, keys)?.toInt();

  static double? decimal(Map<String, dynamic> json, List<String> keys) => _pickNum(json, keys)?.toDouble();

  /// `1`, `"1"`, `"true"`, `true` → true; anything else (incl. absent) → false.
  static bool boolean(Map<String, dynamic> json, List<String> keys, {bool fallback = false}) {
    for (final key in keys) {
      final value = json[key];
      if (value == null) continue;
      if (value is bool) return value;
      if (value is num) return value != 0;
      if (value is String) {
        final s = value.trim().toLowerCase();
        if (s.isEmpty) continue;
        return s == '1' || s == 'true' || s == 'yes';
      }
    }
    return fallback;
  }

  /// The first non-empty string under [keys], or null.
  static String? text(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value == null || value is Map || value is List) continue;
      final s = value.toString().trim();
      if (s.isNotEmpty) return s;
    }
    return null;
  }

  /// A nested object as a map, or an empty map.
  static Map<String, dynamic> map(dynamic value) =>
      value is Map ? value.cast<String, dynamic>() : const <String, dynamic>{};

  /// A nested object as a map, or null when absent or not an object.
  static Map<String, dynamic>? mapOrNull(dynamic value) => value is Map ? value.cast<String, dynamic>() : null;

  /// A list of objects, each parsed by [item]; non-objects are skipped.
  static List<T> list<T>(dynamic value, T Function(Map<String, dynamic> json) item) {
    if (value is! List) return const [];
    return value.whereType<Map>().map((e) => item(e.cast<String, dynamic>())).toList();
  }

  /// A list of strings (non-strings stringified, blanks dropped).
  static List<String> strings(dynamic value) {
    if (value is! List) return const [];
    return value.where((e) => e != null).map((e) => e.toString()).where((s) => s.isNotEmpty).toList();
  }

  /// The `data` envelope of a Laravel resource, or the object itself.
  static Map<String, dynamic> data(dynamic json) {
    final root = map(json);
    final inner = root['data'];
    return inner is Map ? inner.cast<String, dynamic>() : root;
  }
}
