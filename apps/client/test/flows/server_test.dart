// The server address of a test build: saved, switched and recovered from.
import 'dart:convert';
import 'dart:io';

import 'package:durra_client/src/config/res/constants_manager.dart';
import 'package:durra_client/src/core/di/service_locator.dart';
import 'package:durra_client/src/core/shared/cubits/session/session_cubit.dart';
import 'package:durra_client/src/core/shared/models/user_model.dart';
import 'package:durra_client/src/features/auth/data/repositories/auth_repository.dart';
import 'package:durra_core/durra_core.dart';
import 'package:durra_server/durra_server.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await CacheStorage.init();
    await CacheStorage.delete(ServerAddress.storageKey);
    await setUpServiceLocator(fixtureLatency: Duration.zero);
  });

  Future<void> signIn() async {
    final session = await AuthRepository().login(login: '+201001234567', password: 'password');
    await getIt<SessionCubit>().signedIn(session.tryGetSuccess()! as AuthSession);
  }

  const first = 'https://first.trycloudflare.com/api/v1';
  const second = 'https://second.trycloudflare.com/api/v1';

  test('a debug build starts on demo data', () {
    expect(isDemo, isTrue);
    expect(getIt<NetworkService>(), isNot(isA<DioService>()));
  });

  test('leaving demo data signs out and points every call at the server', () async {
    await signIn();
    await switchServer(first);
    expect(getIt<NetworkService>(), isA<DioService>());
    expect(getIt<NetworkService>().baseUrl, first);
    expect(getIt<NetworkService>().hasToken, isFalse);
    expect(await SecureStorage.read(ConstantManager.tokenKey), isNull);
    expect(getIt<SessionCubit>().state.status, SessionStatus.unknown);
  });

  test('a new link to the same server keeps the sign-in', () async {
    await switchServer(first);
    await SecureStorage.write(ConstantManager.tokenKey, 'saved');
    await switchServer(second);
    expect(getIt<NetworkService>().baseUrl, second);
    expect(await SecureStorage.read(ConstantManager.tokenKey), 'saved');
  });

  test('the address survives a restart', () async {
    await switchServer(first);
    await getIt.reset();
    await setUpServiceLocator(fixtureLatency: Duration.zero);
    expect(getIt<NetworkService>().baseUrl, first);
  });

  test('back to demo data', () async {
    await switchServer(first);
    await switchServer(ServerAddress.demo);
    expect(isDemo, isTrue);
    await signIn();
    expect(getIt<SessionCubit>().isSignedIn, isTrue);
  });

  test('every text of the server screen exists in both languages', () {
    for (final locale in ['ar', 'en']) {
      final json = jsonDecode(File('assets/translations/$locale.json').readAsStringSync()) as Map;
      for (final key in ServerKeys.all) {
        final value = key.split('.').fold<Object?>(json, (node, part) => (node as Map?)?[part]);
        expect(value, isA<String>(), reason: '$locale: $key');
      }
    }
  });
}
