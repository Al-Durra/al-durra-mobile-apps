import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// The installed version, asked of the platform (technique §7.6). Never a constant.
class AppInfo {
  AppInfo._();

  static String? _version;
  static String? _build;

  static Future<void> load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      _version = info.version;
      _build = info.buildNumber;
    } catch (_) {
      // Unknown under tests: the header is then left off (and the server answers 426).
    }
  }

  /// Marketing version, like `1.4.0`.
  static String? get version => _version;
  static String? get build => _build;

  /// What `X-App-Version` carries: digits and dots only (handoff "Every request").
  static String? get wireVersion {
    final v = _version;
    if (v == null) return null;
    final match = RegExp(r'^\d+(\.\d+)*').firstMatch(v);
    return match?.group(0);
  }

  /// `1.4.0 (12)` for the profile screen.
  static String get display => _version == null ? '—' : '$_version (${_build ?? '0'})';

  /// `android` or `ios`, what `X-App-Platform` carries.
  static String get platform => defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  /// Test seam.
  @visibleForTesting
  static void debugSet({String? version, String? build}) {
    _version = version;
    _build = build;
  }
}
