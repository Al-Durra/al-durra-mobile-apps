import 'package:material_ui/material_ui.dart';

import '../motion/page_transitions.dart';

/// Context-free navigation (technique §7.5): lets a cubit or an interceptor
/// navigate and show a snackbar, e.g. the forced logout on 401.
class Go {
  Go._();

  static final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();

  static NavigatorState get _nav => key.currentState!;
  static BuildContext? get context => key.currentContext;
  static bool get isReady => key.currentState != null;

  static Future<T?> to<T>(Widget page) => _nav.push<T>(MaterialPageRoute(builder: (_) => page));

  static Future<T?> off<T>(Widget page) => _nav.pushReplacement(MaterialPageRoute<T>(builder: (_) => page));

  static Future<T?> offAll<T>(Widget page) =>
      _nav.pushAndRemoveUntil<T>(MaterialPageRoute(builder: (_) => page), (route) => false);

  /// Replaces everything with a cross-fade, so `Hero`s fly (the splash mark into the app bar).
  static Future<T?> fadeOffAll<T>(Widget page) =>
      _nav.pushAndRemoveUntil<T>(FadeRoute(builder: (_) => page), (route) => false);

  static void back<T>([T? result]) {
    if (_nav.canPop()) _nav.pop(result);
  }

  static void popToFirst() => _nav.popUntil((route) => route.isFirst);
}
