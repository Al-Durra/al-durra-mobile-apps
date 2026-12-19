// Push for the driver (BUILD-PLAN §10, 6.3 L) against the fixture API.
import 'package:durra_core/durra_core.dart';
import 'package:durra_delivery/src/core/di/service_locator.dart';
import 'package:durra_delivery/src/core/fixtures/driver_fixtures.dart';
import 'package:durra_delivery/src/core/push/push_coordinator.dart';
import 'package:durra_delivery/src/core/shared/cubits/session/session_cubit.dart';
import 'package:durra_delivery/src/features/auth/data/auth_repository.dart';
import 'package:durra_delivery/src/features/orders/cubit/active_orders_cubit.dart';
import 'package:durra_push/durra_push.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

late FakePushService _push;
DriverFixtures get _api => getIt<NetworkService>() as DriverFixtures;
ActiveOrdersCubit get _orders => getIt<ActiveOrdersCubit>();

PushMessage _driver(String event, String reference) =>
    PushMessage.fromData({'type': 'driver_order', 'id': reference, 'event': event});

Future<void> _signIn() async {
  final session = await AuthRepository().login(phone: '01112345678', password: 'password');
  await getIt<SessionCubit>().signedIn(session.tryGetSuccess()!);
  await _orders.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await CacheStorage.init();
    _push = FakePushService();
    await setUpServiceLocator(fixtureLatency: Duration.zero, networkStatus: FakeNetworkStatus(), push: _push);
    await getIt<SessionCubit>().restore();
    await getIt<PushCoordinator>().start();
  });

  test('the token is registered after sign-in and on every new token', () async {
    expect(_api.devices, isEmpty);
    await _signIn();
    await pumpEventQueue();
    expect(_api.devices, {'fake-fcm-token'});

    _push.rotateToken('rotated-token');
    await pumpEventQueue();
    expect(_api.devices, contains('rotated-token'));
  });

  test('sign-out sends the device token so the phone stops getting pushes', () async {
    await _signIn();
    await pumpEventQueue();
    await getIt<SessionCubit>().signOut(deviceToken: await getIt<PushCoordinator>().deviceToken());
    expect(_api.signedOutDevice, 'fake-fcm-token');
    expect(_api.devices, isEmpty);
  });

  test('assigned: the new order joins the list', () async {
    await _signIn();
    _api.assignNew('AD-2026-00050');
    await getIt<PushCoordinator>().handleForeground(_driver('assigned', 'AD-2026-00050'));
    expect(_orders.state.orders.map((o) => o.reference), contains('AD-2026-00050'));
  });

  test('unassigned: the order leaves the list at once', () async {
    await _signIn();
    _api.reassign('AD-2026-00042');
    await getIt<PushCoordinator>().handleForeground(_driver('unassigned', 'AD-2026-00042'));
    expect(_orders.state.orders.map((o) => o.reference), isNot(contains('AD-2026-00042')));
  });

  test('pushes while signed out are ignored', () async {
    expect(getIt<SessionCubit>().isSignedIn, isFalse);
    await getIt<PushCoordinator>().handleForeground(_driver('assigned', 'AD-2026-00050'));
    expect(_orders.state.orders, isEmpty);
    expect(_api.calls, isEmpty);
  });

  test('with Firebase off nothing starts and sign-out sends no token', () async {
    await getIt.reset();
    await setUpServiceLocator(fixtureLatency: Duration.zero, networkStatus: FakeNetworkStatus());
    final coordinator = getIt<PushCoordinator>();
    await coordinator.start();
    expect(await coordinator.deviceToken(), isNull);
  });
}
