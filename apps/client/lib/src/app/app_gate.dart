import 'dart:async';

import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../config/language/locale_keys.g.dart';
import '../core/di/service_locator.dart';
import '../core/push/push_coordinator.dart';
import '../core/shared/cubits/app_config/app_config_cubit.dart';
import '../core/shared/cubits/session/session_cubit.dart';
import '../features/cart/cubit/cart_cubit.dart';
import '../features/wishlist/cubit/wishlist_cubit.dart';
import 'main_shell.dart';
import 'update_screen.dart';

/// The splash plays while the app gets ready (BUILD-PLAN §7.1): config, the
/// guest token and the saved session load in parallel and never wait on it.
/// When both are done the mark flies into the home app bar.
class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  bool _ready = false;
  bool _played = false;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // Read every cubit before the first await.
    final config = context.read<AppConfigCubit>();
    final session = context.read<SessionCubit>();
    final cart = context.read<CartCubit>();
    final wishlist = context.read<WishlistCubit>();

    await Future.wait([config.load(), session.restore()]);
    await getIt<PushCoordinator>().start();
    // The tabs show these at once; they finish behind the splash or soon after.
    unawaited(cart.load());
    unawaited(wishlist.load());
    _ready = true;
    _leave();
  }

  void _onPlayed() {
    _played = true;
    _leave();
  }

  void _leave() {
    if (!mounted || !_ready || !_played || _left) return;
    _left = true;
    final config = context.read<AppConfigCubit>().state;
    Go.fadeOffAll(config.updateRequired ? UpdateScreen(storeUrl: config.storeUrl) : const MainShell());
    if (!config.updateRequired) {
      WidgetsBinding.instance.addPostFrameCallback((_) => getIt<PushCoordinator>().openPending());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.night,
      body: FacetAssemblySplash(tagline: LocaleKeys.web_brand_tagline.tr(), onFinished: _onPlayed),
    );
  }
}
