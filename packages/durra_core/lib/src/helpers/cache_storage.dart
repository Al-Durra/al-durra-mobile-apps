import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences facade with synchronous reads (technique §7.2).
/// Settings only — never tokens, never customer details.
class CacheStorage {
  CacheStorage._();

  static SharedPreferences? _prefs;

  static Future<void> init() async => _prefs ??= await SharedPreferences.getInstance();

  static SharedPreferences get _instance {
    final prefs = _prefs;
    if (prefs == null) throw StateError('CacheStorage.init() must be awaited before use.');
    return prefs;
  }

  static Object? read(String key) => _instance.get(key);

  static String? readString(String key) {
    final value = _instance.get(key);
    return value is String ? value : null;
  }

  static List<String> readStringList(String key) => _instance.getStringList(key) ?? const [];

  static Future<bool> write(String key, Object value) {
    if (value is String) return _instance.setString(key, value);
    if (value is bool) return _instance.setBool(key, value);
    if (value is int) return _instance.setInt(key, value);
    if (value is double) return _instance.setDouble(key, value);
    if (value is List<String>) return _instance.setStringList(key, value);
    return _instance.setString(key, value.toString());
  }

  static Future<bool> delete(String key) => _instance.remove(key);
  static bool contains(String key) => _instance.containsKey(key);
}
