import 'package:durra_core/durra_core.dart';
import 'package:durra_push/durra_push.dart';
import 'package:get_it/get_it.dart';

import '../../config/env/app_env.dart';
import '../../features/cart/cubit/cart_cubit.dart';
import '../../features/wishlist/cubit/wishlist_cubit.dart';
import '../fixtures/client_fixtures.dart';
import '../push/push_coordinator.dart';
import '../shared/cubits/app_config/app_config_cubit.dart';
import '../shared/cubits/session/session_cubit.dart';
import '../shared/cubits/settings/settings_cubit.dart';

final GetIt getIt = GetIt.instance;

/// Network → app-lifetime cubits (technique §10). Tests pass a zero [fixtureLatency].
Future<void> setUpServiceLocator({Duration? fixtureLatency, PushService? push}) async {
  getIt
    ..registerLazySingleton<SettingsCubit>(SettingsCubit.new)
    ..registerLazySingleton<AppConfigCubit>(AppConfigCubit.new)
    ..registerLazySingleton<SessionCubit>(SessionCubit.new)
    ..registerLazySingleton<CartCubit>(CartCubit.new)
    ..registerLazySingleton<WishlistCubit>(WishlistCubit.new)
    // Push only with FIREBASE_ENABLED and the platform config (BUILD-PLAN §10).
    ..registerLazySingleton<PushService>(
      () => push ?? (AppEnv.firebaseEnabled ? FirebasePushService() : const DisabledPushService()),
    )
    ..registerLazySingleton<PushCoordinator>(() => PushCoordinator(push: getIt(), session: getIt()));

  _fixtureLatency = fixtureLatency;
  getIt.registerSingleton<NetworkService>(await _network());
}

Duration? _fixtureLatency;

Future<NetworkService> _network() async {
  final hooks = ApiHooks(
    locale: () => getIt<SettingsCubit>().state.locale.languageCode,
    extraHeaders: _guestHeader,
    onUnauthorized: (_) => getIt<SessionCubit>().handleUnauthorized(),
    onUpdateRequired: (url) => getIt<AppConfigCubit>().requireUpdate(url),
  );

  return isDemo
      ? await ClientFixtures.load(locale: hooks.locale, hooks: hooks, latency: _fixtureLatency)
      : DioService(baseUrl: serverAddress, hooks: hooks);
}

/// The server in use: the address saved on the server screen (test builds
/// only), else the build's own. Empty until a test build is given one.
String get serverAddress {
  final saved = AppEnv.isProd ? null : CacheStorage.readString(ServerAddress.storageKey);
  return saved ?? (AppEnv.useFixtures ? ServerAddress.demo : AppEnv.baseUrl);
}

/// On the built-in demo data, with no server.
bool get isDemo => serverAddress == ServerAddress.demo;

/// Moves the app to [address] and empties what came from the old one. The
/// caller restarts at `AppGate`. A new address is usually the same server behind
/// a new tunnel, so the sign-in is kept (a 401 ends it if it isn't); demo data
/// and a real server share nothing.
Future<void> switchServer(String address) async {
  final forget = isDemo != (address == ServerAddress.demo);
  await CacheStorage.write(ServerAddress.storageKey, address);
  await getIt<SessionCubit>().leaveServer(forget: forget);
  getIt<AppConfigCubit>().reset();
  getIt<CartCubit>().reset();
  getIt<WishlistCubit>().reset();
  final network = await _network();
  await getIt.unregister<NetworkService>();
  getIt.registerSingleton<NetworkService>(network);
}

/// `X-Guest-Token` while signed out, and on the sign-in calls that merge the guest's cart.
Map<String, String> _guestHeader(RequestOptions options) {
  final token = getIt<SessionCubit>().guestToken;
  if (token == null) return const {};
  final path = options.path;
  final signedIn = getIt<NetworkService>().hasToken;
  if (signedIn && !path.startsWith('/auth/')) return const {};
  return {'X-Guest-Token': token};
}
