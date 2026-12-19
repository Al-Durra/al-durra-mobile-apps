import 'package:durra_core/durra_core.dart';
import 'package:durra_push/durra_push.dart';
import 'package:get_it/get_it.dart';

import '../../config/env/app_env.dart';
import '../../features/orders/cubit/active_orders_cubit.dart';
import '../fixtures/driver_fixtures.dart';
import '../push/push_coordinator.dart';
import '../shared/cubits/app_config/app_config_cubit.dart';
import '../shared/cubits/online/online_cubit.dart';
import '../shared/cubits/session/session_cubit.dart';
import '../shared/cubits/settings/settings_cubit.dart';

final GetIt getIt = GetIt.instance;

/// Network → app-lifetime cubits (technique §10). Tests pass a zero
/// [fixtureLatency], and a [networkStatus] and [push] they control.
Future<void> setUpServiceLocator({Duration? fixtureLatency, NetworkStatus? networkStatus, PushService? push}) async {
  getIt
    ..registerLazySingleton<SettingsCubit>(SettingsCubit.new)
    ..registerLazySingleton<AppConfigCubit>(AppConfigCubit.new)
    ..registerLazySingleton<SessionCubit>(SessionCubit.new)
    ..registerLazySingleton<ActiveOrdersCubit>(ActiveOrdersCubit.new)
    ..registerLazySingleton<OnlineCubit>(() => OnlineCubit(networkStatus ?? DeviceNetworkStatus()))
    // Push only with FIREBASE_ENABLED and the platform config (BUILD-PLAN §10).
    ..registerLazySingleton<PushService>(
      () =>
          push ??
          (AppEnv.firebaseEnabled
              ? FirebasePushService(channels: const [PushChannel.orders, PushChannel.driverUrgent])
              : const DisabledPushService()),
    )
    ..registerLazySingleton<PushCoordinator>(() => PushCoordinator(push: getIt(), session: getIt(), orders: getIt()));

  final hooks = ApiHooks(
    locale: () => getIt<SettingsCubit>().state.locale.languageCode,
    onUnauthorized: (_) => getIt<SessionCubit>().handleUnauthorized(),
    onUpdateRequired: (url) => getIt<AppConfigCubit>().requireUpdate(url),
  );

  final NetworkService network = AppEnv.useFixtures
      ? DriverFixtures(locale: hooks.locale, hooks: hooks, latency: fixtureLatency ?? const Duration(milliseconds: 380))
      : DioService(baseUrl: AppEnv.baseUrl, hooks: hooks);
  getIt.registerSingleton<NetworkService>(network);
}
