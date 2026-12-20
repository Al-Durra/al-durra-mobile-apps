import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../config/res/constants_manager.dart';
import '../core/di/service_locator.dart';
import '../core/shared/cubits/app_config/app_config_cubit.dart';
import '../core/shared/cubits/online/online_cubit.dart';
import '../core/shared/cubits/session/session_cubit.dart';
import '../core/shared/cubits/settings/settings_cubit.dart';
import '../features/auth/presentation/sign_in_screen.dart';
import '../features/orders/cubit/active_orders_cubit.dart';
import 'app_gate.dart';
import 'update_screen.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: getIt<SettingsCubit>()),
        BlocProvider.value(value: getIt<AppConfigCubit>()),
        BlocProvider.value(value: getIt<SessionCubit>()),
        BlocProvider.value(value: getIt<ActiveOrdersCubit>()),
        BlocProvider.value(value: getIt<OnlineCubit>()),
      ],
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, settings) => MaterialApp(
          title: ConstantManager.appName,
          debugShowCheckedModeBanner: false,
          navigatorKey: Go.key,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: settings.themeMode,
          localizationsDelegates: [...context.localizationDelegates, ...GlobalMaterialLocalizations.delegates],
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          // The technique's bridge (§1.4) until easy_localization and skeletonizer move to material_ui.
          // ignore: deprecated_member_use
          builder: (context, child) => MaterialUiCompatibilityBridge(
            child: DurraSkeletonConfig(
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: AppSize.maxTextScale,
                child: AppListeners(child: child!),
              ),
            ),
          ),
          home: const AppGate(),
        ),
      ),
    );
  }
}

/// App-wide reactions: sign-out forgets every customer, the language
/// reloads translated data, and a 426 replaces the app.
class AppListeners extends StatelessWidget {
  const AppListeners({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<SessionCubit, SessionState>(
          // `unknown` is the gate's business: launch, or a change of server.
          listenWhen: (a, b) =>
              a.status != b.status && a.status != SessionStatus.unknown && b.status != SessionStatus.unknown,
          listener: (context, state) {
            final orders = context.read<ActiveOrdersCubit>()..clear();
            if (state.isSignedIn) {
              orders.load();
            } else if (Go.isReady) {
              Go.fadeOffAll(const SignInScreen());
            }
          },
        ),
        BlocListener<SettingsCubit, SettingsState>(
          listenWhen: (a, b) => a.locale != b.locale,
          listener: (context, _) {
            context.read<AppConfigCubit>().load();
            if (context.read<SessionCubit>().isSignedIn) context.read<ActiveOrdersCubit>().load(silent: true);
          },
        ),
        BlocListener<AppConfigCubit, AppConfigState>(
          listenWhen: (a, b) => !a.updateRequired && b.updateRequired,
          listener: (_, state) {
            if (Go.isReady) Go.fadeOffAll(UpdateScreen(storeUrl: state.storeUrl));
          },
        ),
      ],
      child: child,
    );
  }
}
