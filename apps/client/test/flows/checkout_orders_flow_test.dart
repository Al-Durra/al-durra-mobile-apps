// The P3/P4 flows end to end against the fixture API: checkout → order →
// cancel/reorder, and the address book.
import 'package:durra_client/src/core/di/service_locator.dart';
import 'package:durra_client/src/core/shared/cubits/app_config/app_config_cubit.dart';
import 'package:durra_client/src/core/shared/cubits/session/session_cubit.dart';
import 'package:durra_client/src/core/shared/models/address_model.dart';
import 'package:durra_client/src/core/shared/models/user_model.dart';
import 'package:durra_client/src/features/account/cubit/address_book_cubit.dart';
import 'package:durra_client/src/features/auth/data/repositories/auth_repository.dart';
import 'package:durra_client/src/features/cart/cubit/cart_cubit.dart';
import 'package:durra_client/src/features/checkout/cubit/checkout_cubit.dart';
import 'package:durra_client/src/features/checkout/data/checkout_repository.dart';
import 'package:durra_client/src/features/orders/cubit/order_cubit.dart';
import 'package:durra_client/src/features/orders/cubit/orders_cubit.dart';
import 'package:durra_client/src/features/orders/data/order_models.dart';
import 'package:durra_client/src/features/orders/data/orders_repository.dart';
import 'package:durra_core/durra_core.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _boot({bool signedIn = true, bool withCart = true}) async {
  await getIt.reset();
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  await CacheStorage.init();
  await setUpServiceLocator(fixtureLatency: Duration.zero);
  await Future.wait([getIt<AppConfigCubit>().load(), getIt<SessionCubit>().restore()]);
  if (signedIn) {
    final session = await AuthRepository().login(login: '+201001234567', password: 'password');
    await getIt<SessionCubit>().signedIn(session.tryGetSuccess()! as AuthSession);
  }
  if (withCart) {
    await getIt<CartCubit>().add(1001);
    await getIt<CartCubit>().add(1008, quantity: 2);
  }
}

AddressModel _newAddress({int governorateId = 0, bool isDefault = false}) => AddressModel(
  id: 0,
  label: 'Work',
  recipient: 'Sara Ali',
  phone: '+201112223334',
  phoneNumber: '01112223334',
  governorateId: governorateId,
  city: 'Giza',
  street: 'Tahrir St',
  building: '9',
  isDefault: isDefault,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('checkout', () {
    setUp(_boot);

    test('loads with the default address chosen and quoted', () async {
      final cubit = CheckoutCubit();
      await cubit.load();
      await pumpEventQueue();

      final state = cubit.state;
      expect(state.status, BaseStatus.success);
      expect(state.data!.cart.lines, isNotEmpty);
      expect(state.data!.governorates, isNotEmpty);
      expect(state.address, isNotNull);
      expect(state.address!.isDefault, isTrue);
      expect(state.quotedGovernorateId, state.address!.governorateId);
      expect(state.payment, isIn(state.data!.paymentMethods));
      await cubit.close();
    });

    test('quotes again when the governorate on a new address changes', () async {
      final cubit = CheckoutCubit();
      await cubit.load();
      await pumpEventQueue();
      cubit.selectAddress(null);
      expect(cubit.state.usingNewAddress, isTrue);

      final governorate = cubit.state.data!.governorates.last;
      cubit.selectGovernorate(governorate.id);
      await pumpEventQueue();

      expect(cubit.state.governorateId, governorate.id);
      expect(cubit.state.quotedGovernorateId, governorate.id);
      expect(cubit.state.quoteStatus, BaseStatus.success);
      await cubit.close();
    });

    test('places an order to a saved address, then the order is listed and can be cancelled', () async {
      final cubit = CheckoutCubit();
      await cubit.load();
      await pumpEventQueue();

      final result = await cubit.place(ShippingDetails.fromAddress(cubit.state.address!));
      final order = result.tryGetSuccess();
      expect(order, isNotNull, reason: '${result.tryGetError()}');
      expect(cubit.state.placeStatus, BaseStatus.success);
      expect(order!.status, OrderStatuses.placed);
      expect(order.items.length, 2);
      expect(order.total, order.subtotal - order.discount + order.shipping);
      await cubit.close();

      final orders = OrdersCubit();
      await orders.load();
      expect(orders.state.orders.first.reference, order.reference);
      await orders.close();

      final detail = OrderCubit(reference: order.reference, pollEvery: const Duration(hours: 1));
      await detail.load();
      expect(detail.state.order!.canCancel, isTrue);
      expect(await detail.cancel(), isNull);
      expect(detail.state.order!.status, OrderStatuses.cancelled);
      expect(detail.state.order!.canCancel, isFalse);
      await detail.close();
    });

    test('a new address that fails validation comes back as field errors', () async {
      final cubit = CheckoutCubit();
      await cubit.load();
      await pumpEventQueue();
      cubit.selectAddress(null);

      final result = await cubit.place(ShippingDetails.fromAddress(_newAddress()));
      expect(result.isError(), isTrue);
      expect(cubit.state.placeStatus, BaseStatus.error);
      expect(cubit.state.fieldErrors, contains('governorate_id'));

      cubit.clearFieldError('governorate_id');
      expect(cubit.state.fieldErrors, isNot(contains('governorate_id')));
      await cubit.close();
    });
  });

  group('orders', () {
    setUp(() => _boot(withCart: false));

    test('reorder puts the lines back in the cart', () async {
      final page = (await OrdersRepository().list()).tryGetSuccess()!;
      final delivered = page.items.firstWhere((o) => o.status == OrderStatuses.delivered);

      final cubit = OrderCubit(reference: delivered.reference, pollEvery: const Duration(hours: 1));
      final result = await cubit.reorder();
      final reorder = result.tryGetSuccess();
      expect(reorder, isNotNull, reason: '${result.tryGetError()}');
      expect(reorder!.added + reorder.skipped.length, greaterThan(0));
      expect(reorder.cart.lines, isNotEmpty);
      await cubit.close();
    });

    test('an unknown reference is not found', () async {
      final cubit = OrderCubit(reference: 'AD000000000');
      await cubit.load();
      expect(cubit.state.status, BaseStatus.error);
      expect(cubit.state.notFound, isTrue);
      await cubit.close();
    });
  });

  group('address book', () {
    setUp(() => _boot(withCart: false));

    test('adds, makes default and deletes an address', () async {
      final cubit = AddressBookCubit();
      await cubit.load();
      expect(cubit.state.governorates, isNotEmpty);
      final before = cubit.state.book.addresses.length;

      final governorate = cubit.state.governorates.first.id;
      expect(await cubit.save(_newAddress(governorateId: governorate)), isNull);
      expect(cubit.state.book.addresses.length, before + 1);
      final added = cubit.state.book.addresses.firstWhere((a) => a.recipient == 'Sara Ali');
      expect(added.isDefault, isFalse);

      expect(await cubit.makeDefault(added.id), isNull);
      expect(cubit.state.book.addresses.first.id, added.id, reason: 'the default comes first');
      expect(cubit.state.book.addresses.where((a) => a.isDefault).length, 1);

      expect(await cubit.delete(added.id), isNull);
      expect(cubit.state.book.addresses.length, before);
      expect(
        cubit.state.book.addresses.where((a) => a.isDefault).length,
        1,
        reason: 'another address becomes the default',
      );
      await cubit.close();
    });

    test('stops at the limit', () async {
      final cubit = AddressBookCubit();
      await cubit.load();
      final governorate = cubit.state.governorates.first.id;
      while (!cubit.state.book.full) {
        expect(await cubit.save(_newAddress(governorateId: governorate)), isNull);
      }
      final failure = await cubit.save(_newAddress(governorateId: governorate));
      expect(failure, isNotNull);
      expect(cubit.state.book.addresses.length, cubit.state.book.limit);
      await cubit.close();
    });
  });

  group('models', () {
    test('an order reads its address and totals from the API shape', () {
      final order = OrderModel.fromJson(const {
        'reference': 'AD202600009',
        'status': 'out_for_delivery',
        'trackingStep': 3,
        'canCancel': false,
        'recipient': 'Ahmed',
        'phone': '+20 100 123 4567',
        'address': {'governorate': 'Cairo', 'city': 'Nasr City', 'street': '14 Makram Ebeid'},
        'items': [
          {'name': 'Ring', 'quantity': 2, 'unitPrice': 1500, 'lineTotal': 3000},
        ],
        'subtotal': 3000,
        'shipping': 60,
        'total': 3060,
        'paymentMethod': 'card',
        'paymentStatus': 'paid',
      });
      expect(order.recipient, 'Ahmed');
      expect(order.city, 'Nasr City');
      expect(order.itemCount, 2);
      expect(order.total, 3060);
      expect(order.trackingStep, 3);
    });

    test('an address builds the body the API takes', () {
      final body = _newAddress(governorateId: 7).toBody();
      expect(body['phone'], '+201112223334');
      expect(body['governorate_id'], 7);
      expect(body.containsKey('latitude'), isFalse);
      expect(_newAddress().oneLine, 'Tahrir St، 9 · Giza');
    });
  });
}
