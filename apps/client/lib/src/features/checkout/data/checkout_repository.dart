import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';

import '../../../core/network/api_constants.dart';
import '../../../core/shared/models/address_model.dart';
import '../../cart/data/models/cart_model.dart';
import '../../orders/data/order_models.dart';

/// `GET /checkout`.
class CheckoutData extends Equatable {
  const CheckoutData({
    required this.cart,
    this.governorates = const [],
    this.paymentMethods = const ['cod'],
    this.addresses = const [],
    this.canSaveAddress = false,
  });

  factory CheckoutData.fromJson(dynamic raw) {
    final json = Json.map(raw);
    return CheckoutData(
      cart: CartModel.fromJson(json['cart']),
      governorates: Json.list(json['governorates'], Governorate.fromJson),
      paymentMethods: Json.strings(json['paymentMethods']),
      addresses: Json.list(json['addresses'], AddressModel.fromJson),
      canSaveAddress: Json.boolean(json, ['canSaveAddress']),
    );
  }

  final CartModel cart;
  final List<Governorate> governorates;
  final List<String> paymentMethods;
  final List<AddressModel> addresses;
  final bool canSaveAddress;

  @override
  List<Object?> get props => [cart, governorates, paymentMethods, addresses, canSaveAddress];
}

/// What the customer filled in or picked.
class ShippingDetails extends Equatable {
  const ShippingDetails({
    required this.recipient,
    required this.phone,
    required this.governorateId,
    required this.city,
    required this.street,
    this.building,
    this.notes,
    this.latitude,
    this.longitude,
  });

  factory ShippingDetails.fromAddress(AddressModel a) => ShippingDetails(
    recipient: a.recipient,
    phone: a.phoneE164,
    governorateId: a.governorateId,
    city: a.city,
    street: a.street,
    building: a.building,
    notes: a.notes,
    latitude: a.latitude,
    longitude: a.longitude,
  );

  final String recipient;
  final String phone;
  final int? governorateId;
  final String city;
  final String street;
  final String? building;
  final String? notes;
  final double? latitude;
  final double? longitude;

  Map<String, dynamic> toBody() => {
    'recipient': recipient,
    'phone': phone,
    'governorate_id': governorateId,
    'city': city,
    'street': street,
    'building': building,
    'notes': notes,
    if (latitude != null && longitude != null) ...{'latitude': latitude, 'longitude': longitude},
  };

  @override
  List<Object?> get props => [recipient, phone, governorateId, city, street, building, notes, latitude, longitude];
}

class CheckoutRepository extends BaseRepository {
  Future<Result<CheckoutData, Failure>> load({int? governorateId}) => guard(
    NetworkRequest(
      method: RequestMethod.get,
      path: ApiConstants.checkout,
      queryParameters: {'governorate_id': ?governorateId},
    ),
    mapper: CheckoutData.fromJson,
  );

  Future<Result<OrderModel, Failure>> place({
    required ShippingDetails shipping,
    required String paymentMethod,
    required bool saveAddress,
  }) => guard(
    NetworkRequest(
      method: RequestMethod.post,
      path: ApiConstants.checkout,
      body: {...shipping.toBody(), 'payment_method': paymentMethod, 'save_address': saveAddress},
    ),
    mapper: (json) => OrderModel.fromJson(Json.data(json)),
  );
}
