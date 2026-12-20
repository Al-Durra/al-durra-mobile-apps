import 'dart:async';

import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../config/env/app_env.dart';
import '../config/language/locale_keys.g.dart';
import '../core/di/service_locator.dart';
import '../core/push/push_coordinator.dart';
import '../core/shared/cubits/app_config/app_config_cubit.dart';
import '../core/shared/cubits/session/session_cubit.dart';
import '../features/auth/presentation/sign_in_screen.dart';
import '../features/orders/cubit/active_orders_cubit.dart';
import 'main_shell.dart';
import 'server_setup_screen.dart';
import 'update_screen.dart';

/// Splash (6.3 A, driver variant) while the config and the saved session
/// load (BUILD-PLAN §8.1), then orders, sign in or the update screen.
class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  bool _ready = false;
  bool _played = false;
  bool _left = false;

  /// Test builds: no address yet, or nothing answers at the saved one.
  bool _noServer = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    if (serverAddress.isEmpty) {
      _noServer = !AppEnv.isProd;
    } else {
      final config = getIt<AppConfigCubit>();
      await Future.wait([config.load(), getIt<SessionCubit>().restore()]);
      _noServer = !AppEnv.isProd && !isDemo && config.state.status.isError;
      if (!_noServer) await _prepare();
    }
    _ready = true;
    _leave();
  }

  static Future<void> _prepare() async {
    await getIt<PushCoordinator>().start();
    // The list loads behind the splash, so the home opens full.
    if (getIt<SessionCubit>().isSignedIn) await getIt<ActiveOrdersCubit>().load();
  }

  void _onPlayed() {
    _played = true;
    _leave();
  }

  void _leave() {
    if (!mounted || !_ready || !_played || _left) return;
    _left = true;
    if (_noServer) {
      final lost = serverAddress.isNotEmpty;
      Go.fadeOffAll(ServerSetupScreen(lost: lost, onSkip: lost ? _openWithoutServer : null));
      return;
    }
    _open();
  }

  static void _openWithoutServer() {
    unawaited(_prepare());
    _open();
  }

  static void _open() {
    final config = getIt<AppConfigCubit>().state;
    final signedIn = getIt<SessionCubit>().isSignedIn;
    Go.fadeOffAll(
      config.updateRequired
          ? UpdateScreen(storeUrl: config.storeUrl)
          : signedIn
          ? const MainShell()
          : const SignInScreen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.night,
      body: FacetAssemblySplash(
        tagline: LocaleKeys.web_brand_tagline.tr(),
        badge: LocaleKeys.app_badge.tr(),
        onFinished: _onPlayed,
      ),
    );
  }
}
