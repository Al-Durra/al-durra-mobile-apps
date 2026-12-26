// Customer push (BUILD-PLAN §10) against the fixture API.
import 'package:durra_client/src/core/di/service_locator.dart';
import 'package:durra_client/src/core/push/push_coordinator.dart';
import 'package:durra_client/src/core/shared/cubits/session/session_cubit.dart';
import 'package:durra_client/src/core/shared/models/user_model.dart';
import 'package:durra_client/src/features/auth/data/repositories/auth_repository.dart';
import 'package:durra_core/durra_core.dart';
import 'package:durra_push/durra_push.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CountingDevices extends DevicesRepository {
  final List<String> tokens = [];

  @override
  Future<Result<void, Failure>> register({required String token, required String platform}) async {
    tokens.add(token);
    return super.register(token: token, platform: platform);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakePushService push;
  late _CountingDevices devices;
  late PushCoordinator coordinator;

  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await CacheStorage.init();
    push = FakePushService();
    await setUpServiceLocator(fixtureLatency: Duration.zero, push: push);
    await getIt<SessionCubit>().restore();
    devices = _CountingDevices();
    coordinator = PushCoordinator(push: push, session: getIt<SessionCubit>(), devices: devices);
    await coordinator.start();
  });

  tearDown(() => coordinator.dispose());

  test('registers the token after sign-in and on refresh, never while a guest', () async {
    await coordinator.registerCurrent();
    expect(devices.tokens, isEmpty);

    final session = await AuthRepository().login(login: '+201001234567', password: 'password');
    await getIt<SessionCubit>().signedIn(session.tryGetSuccess()! as AuthSession);
    await pumpEventQueue();
    expect(devices.tokens, ['fake-fcm-token']);

    push.rotateToken('next-token');
    await pumpEventQueue();
    expect(devices.tokens.last, 'next-token');
  });

  test('a push while signed out does nothing', () async {
    await coordinator.handleForeground(PushMessage.fromData({'type': 'order', 'id': 'AD202600006'}));
    await coordinator.handleOpened(PushMessage.fromData({'type': 'order', 'id': 'AD202600006'}));
    expect(devices.tokens, isEmpty);
  });
}
