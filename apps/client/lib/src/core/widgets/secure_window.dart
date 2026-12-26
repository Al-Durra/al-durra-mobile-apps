import 'dart:async';

import 'package:durra_core/durra_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// While on screen, Android takes no screenshots or recordings of the app and
/// hides it in the recent apps list (`MainActivity.kt`). iOS has no such switch.
class SecureWindow extends StatefulWidget {
  const SecureWindow({super.key, required this.child});

  final Widget child;

  static const channel = MethodChannel('aldurra/secure_window');

  @override
  State<SecureWindow> createState() => _SecureWindowState();
}

class _SecureWindowState extends State<SecureWindow> {
  @override
  void initState() {
    super.initState();
    unawaited(_set('on'));
  }

  @override
  void dispose() {
    unawaited(_set('off'));
    super.dispose();
  }

  static Future<void> _set(String method) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await SecureWindow.channel.invokeMethod<void>(method);
    } on Object catch (e) {
      MyLogger.warning('Secure window "$method" failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
