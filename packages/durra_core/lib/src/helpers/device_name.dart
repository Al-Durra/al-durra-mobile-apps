import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

/// The `device_name` sent with every sign-in. Stable per phone, so signing in
/// again on the same phone replaces that phone's earlier token (handoff "Tokens").
class DeviceName {
  DeviceName._();

  static String? _cached;

  static Future<String> resolve() async {
    final cached = _cached;
    if (cached != null) return cached;
    var name = 'Phone';
    try {
      final plugin = DeviceInfoPlugin();
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = await plugin.iosInfo;
        name = ios.modelName.isNotEmpty ? ios.modelName : ios.model;
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        final android = await plugin.androidInfo;
        final brand = android.brand.isEmpty ? '' : '${android.brand[0].toUpperCase()}${android.brand.substring(1)} ';
        name = android.model.toLowerCase().startsWith(android.brand.toLowerCase())
            ? android.model
            : '$brand${android.model}';
      }
    } catch (_) {
      // Keep the generic name: the server only needs it to be stable.
    }
    name = name.trim().isEmpty ? 'Phone' : name.trim();
    return _cached = name.length > 100 ? name.substring(0, 100) : name;
  }
}
