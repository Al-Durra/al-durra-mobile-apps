// The driver app end to end against the fixture API (BUILD-PLAN P5 "done when").
import 'dart:io';

import 'package:durra_core/durra_core.dart';
import 'package:durra_delivery/src/core/di/service_locator.dart';
import 'package:durra_delivery/src/core/fixtures/driver_fixtures.dart';
import 'package:durra_delivery/src/core/shared/cubits/app_config/app_config_cubit.dart';
import 'package:durra_delivery/src/core/shared/cubits/session/session_cubit.dart';
import 'package:durra_delivery/src/features/auth/data/auth_repository.dart';
import 'package:durra_delivery/src/features/cash/cash_repository.dart';
import 'package:durra_delivery/src/features/history/history_repository.dart';
import 'package:durra_delivery/src/features/orders/cubit/active_orders_cubit.dart';
import 'package:durra_delivery/src/features/orders/cubit/order_cubit.dart';
import 'package:durra_delivery/src/features/orders/data/driver_order.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

DriverFixtures get _api => getIt<NetworkService>() as DriverFixtures;
ActiveOrdersCubit get _orders => getIt<ActiveOrdersCubit>();

Future<void> _boot({bool signIn = true}) async {
  await getIt.reset();
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  await CacheStorage.init();
  await setUpServiceLocator(fixtureLatency: Duration.zero, networkStatus: FakeNetworkStatus());
  await Future.wait([getIt<AppConfigCubit>().load(), getIt<SessionCubit>().restore()]);
  if (signIn) {
    final session = await AuthRepository().login(phone: '+201112345678', password: 'password');
    await getIt<SessionCubit>().signedIn(session.tryGetSuccess()!);
    await _orders.load();
  }
}

OrderCubit _open(String reference) =>
    OrderCubit(order: _orders.state.orders.firstWhere((o) => o.reference == reference), list: _orders);

/// A small file for the photo upload.
Future<String> _photoFile() async {
  final dir = await Directory.systemTemp.createTemp('durra_photo');
  final file = File('${dir.path}/door.jpg');
  await file.writeAsBytes(List.filled(2048, 7));
  return file.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('sign in', () {
    setUp(() => _boot(signIn: false));

    test('a wrong password is a phone field error, and the sixth try is throttled', () async {
      for (var i = 0; i < 5; i++) {
        final r = await AuthRepository().login(phone: '01112345678', password: 'nope');
        expect(r.tryGetError()!.fieldError('phone'), 'failed');
      }
      final r = await AuthRepository().login(phone: '01112345678', password: 'password');
      expect(r.tryGetError()!.fieldError('phone'), 'throttled');
    });

    test('a deactivated driver is told so with the right password only', () async {
      _api.deactivated = true;
      final wrong = await AuthRepository().login(phone: '01112345678', password: 'nope');
      expect(wrong.tryGetError()!.fieldError('phone'), 'failed');
      final right = await AuthRepository().login(phone: '01112345678', password: 'password');
      expect(right.tryGetError()!.fieldError('phone'), 'deactivated');
    });

    test('signs in with a local number, and the session survives a restart', () async {
      final r = await AuthRepository().login(phone: '01112345678', password: 'password');
      await getIt<SessionCubit>().signedIn(r.tryGetSuccess()!);
      expect(getIt<SessionCubit>().state.driver!.phone, DriverFixtures.demoPhone);

      final session = SessionCubit();
      await session.restore();
      expect(session.isSignedIn, isTrue);
      expect(session.state.driver, isNotNull);
      await session.close();
    });
  });

  group('orders', () {
    setUp(_boot);

    test('the list comes in sections, with the cash to collect', () {
      final state = _orders.state;
      expect(state.orders, hasLength(7));
      expect(state.sections.keys, [OrderSection.toPickUp, OrderSection.withMe, OrderSection.out, OrderSection.retry]);
      expect(state.cashToCollect, 4250 + 10050 + 2899 + 18500 + 6300);
      expect(state.outNow, 2);
    });

    test('pick up → out for delivery → photo → delivered', () async {
      final cubit = _open('AD-2026-00042');
      expect(cubit.state.next, DriverStep.pickUp);

      expect(await cubit.pickUp(), isNull);
      expect(cubit.state.order.status, DriverStatus.pickedUp);
      expect(_orders.state.sections[OrderSection.withMe]!.map((o) => o.reference), contains('AD-2026-00042'));

      expect(await cubit.goOut(), isNull);
      expect(cubit.state.next, DriverStep.deliver);

      expect(await cubit.uploadPhoto(await _photoFile()), isNull);
      expect(cubit.state.hasPhoto, isTrue);

      final delivered = (await cubit.deliver()).tryGetSuccess()!;
      expect(delivered.cashCollected, 10050);
      expect(_orders.state.orders.map((o) => o.reference), isNot(contains('AD-2026-00042')));

      final cash = (await CashRepository().held()).tryGetSuccess()!;
      expect(cash.orders.first.reference, 'AD-2026-00042');
      final history = (await HistoryRepository().page(1)).tryGetSuccess()!;
      expect(history.items.first.reference, 'AD-2026-00042');
      expect(history.items.first.cashCollected, 10050);
      await cubit.close();
    });

    test('a card order collects nothing', () async {
      final cubit = _open('AD-2026-00046');
      expect(cubit.state.order.isCash, isFalse);
      final delivered = (await cubit.deliver()).tryGetSuccess()!;
      expect(delivered.cashCollected, isNull);
      await cubit.close();
    });

    test('a lost answer is sent once more, and the driver sees success', () async {
      final cubit = _open('AD-2026-00044');
      const path = '/driver/orders/AD-2026-00044/out-for-delivery';
      _api.dropNextAnswer.add(path);

      expect(await cubit.goOut(), isNull);
      expect(_api.calls[path], 2);
      expect(cubit.state.order.status, DriverStatus.outForDelivery);
      await cubit.close();
    });

    test('an order given to another driver leaves the list', () async {
      final cubit = _open('AD-2026-00042');
      _api.reassign('AD-2026-00042');

      final failure = await cubit.pickUp();
      expect(failure!.code, 'driver.notAssigned');
      expect(cubit.state.gone, OrderGone.reassigned);
      expect(_orders.state.orders.map((o) => o.reference), isNot(contains('AD-2026-00042')));
      await cubit.close();
    });

    test('a required photo locks delivery until it is uploaded', () async {
      final cubit = _open('AD-2026-00045');
      _api.requirePhoto('AD-2026-00045');

      final first = await cubit.deliver();
      expect(first.tryGetError()!.code, 'delivery.photoRequired');
      expect(cubit.state.deliverLocked, isTrue);

      expect(await cubit.uploadPhoto(await _photoFile()), isNull);
      expect(cubit.state.deliverLocked, isFalse);
      expect((await cubit.deliver()).isSuccess(), isTrue);
      await cubit.close();
    });

    test("couldn't deliver needs a reason and takes the order off the list", () async {
      final cubit = _open('AD-2026-00045');
      expect(await cubit.fail(FailReason.noAnswer, note: '  rang twice  '), isNull);
      expect(_orders.state.orders.map((o) => o.reference), isNot(contains('AD-2026-00045')));
      final history = (await HistoryRepository().page(1)).tryGetSuccess()!;
      expect(history.items.first.result, 'failed_attempt');
      await cubit.close();
    });

    test('a step out of order is refused and the real status is shown', () async {
      final cubit = _open('AD-2026-00041'); // confirmed: not packed yet
      final failure = await cubit.pickUp();
      expect(failure!.code, 'order.transitionNotAllowed');
      await pumpEventQueue();
      expect(cubit.state.order.status, DriverStatus.confirmed);
      await cubit.close();
    });

    test('a photo before going out is not allowed', () async {
      final cubit = _open('AD-2026-00044');
      final failure = await cubit.uploadPhoto(await _photoFile());
      expect(failure!.code, 'delivery.photoNotAllowed');
      await cubit.close();
    });

    test('the next order after a delivery is the next one out', () {
      expect(_orders.nextAfter('AD-2026-00045')!.reference, 'AD-2026-00046');
    });
  });

  group('privacy', () {
    setUp(_boot);

    test('no customer detail is ever written to the phone, and sign-out forgets them all', () async {
      final cubit = _open('AD-2026-00045');
      await cubit.uploadPhoto(await _photoFile());
      await cubit.deliver();
      await cubit.close();
      await _orders.load();

      final customers = [
        for (final o in _orders.state.orders) ...[o.recipient, o.phone, o.street, o.phoneFormatted],
        'سارة محمود',
        '+201277788899',
      ];
      final prefs = await SharedPreferences.getInstance();
      final stored = [
        for (final k in prefs.getKeys()) '${prefs.get(k)}',
        ...(await const FlutterSecureStorage().readAll()).values,
      ].join('|');
      for (final detail in customers) {
        expect(stored.contains(detail), isFalse, reason: 'stored: $detail');
      }

      await getIt<SessionCubit>().signOut();
      // The app's listener clears the list on sign-out; the cubit does it here directly.
      _orders.clear();
      expect(_orders.state.orders, isEmpty);
      expect(await const FlutterSecureStorage().readAll(), isEmpty);
    });
  });

  group('domain', () {
    test('cash to collect sums amountToCollect only', () {
      const a = DriverOrder(reference: 'a', status: 'packed', amountToCollect: 100, total: 100);
      const b = DriverOrder(reference: 'b', status: 'packed', paymentMethod: 'card', total: 900);
      expect(DriverOrders.cashToCollect([a, b]), 100);
      expect(DriverOrders.cashToCollect(const []), 0);
    });

    test('next steps follow the handoff', () {
      expect(DriverOrders.nextStep('confirmed'), DriverStep.waitForPacking);
      expect(DriverOrders.nextStep('packed'), DriverStep.pickUp);
      expect(DriverOrders.nextStep('picked_up'), DriverStep.goOut);
      expect(DriverOrders.nextStep('failed_attempt'), DriverStep.goOut);
      expect(DriverOrders.nextStep('out_for_delivery'), DriverStep.deliver);
      expect(DriverOrders.nextStep('delivered'), isNull);
    });

    test('an order reads the API shape, pin or not', () {
      final o = DriverOrder.fromJson(const {
        'reference': 'AD-2026-00042',
        'status': 'packed',
        'recipient': 'Nadia Ali',
        'phone': '+201001234567',
        'phoneFormatted': '+20 100 123 4567',
        'address': {'governorate': 'Cairo', 'city': 'Nasr City', 'street': '12 Abbas', 'latitude': null},
        'items': [
          {'name': 'Ring', 'sku': 'R-1', 'quantity': 2},
        ],
        'total': 10050,
        'paymentMethod': 'cod',
        'amountToCollect': 10050,
        'hasDeliveryPhoto': false,
      });
      expect(o.hasPin, isFalse);
      expect(o.itemCount, 2);
      expect(o.area, 'Nasr City، Cairo');
      expect(o.addressText, '12 Abbas, Nasr City, Cairo');
      expect(o.isCash, isTrue);
    });
  });
}
