import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';

/// The statuses a driver sees (driver handoff, "GET /driver/orders").
abstract final class DriverStatus {
  static const confirmed = 'confirmed';
  static const packed = 'packed';
  static const pickedUp = 'picked_up';
  static const outForDelivery = 'out_for_delivery';
  static const failedAttempt = 'failed_attempt';
  static const delivered = 'delivered';
}

/// The one next thing the driver can do with an order (BUILD-PLAN §8.2).
enum DriverStep { waitForPacking, pickUp, goOut, deliver }

/// The home screen's sections, in workflow order.
enum OrderSection { toPickUp, withMe, out, retry }

/// Why a delivery failed; the wire value is the enum name in snake case.
enum FailReason {
  noAnswer('no_answer'),
  wrongAddress('wrong_address'),
  refused('refused'),
  reschedule('reschedule'),
  other('other');

  const FailReason(this.wire);

  final String wire;
}

class DriverOrderItem extends Equatable {
  const DriverOrderItem({required this.name, this.variantLabel, this.sku, this.quantity = 1});

  factory DriverOrderItem.fromJson(Map<String, dynamic> json) => DriverOrderItem(
    name: Json.text(json, ['name']) ?? '',
    variantLabel: Json.text(json, ['variantLabel']),
    sku: Json.text(json, ['sku']),
    quantity: Json.integer(json, ['quantity']) ?? 1,
  );

  final String name;
  final String? variantLabel;
  final String? sku;
  final int quantity;

  @override
  List<Object?> get props => [name, variantLabel, sku, quantity];
}

/// One active order with the customer's details. **Memory only**: never
/// written to storage, never logged (BUILD-PLAN §8.1).
class DriverOrder extends Equatable {
  const DriverOrder({
    required this.reference,
    required this.status,
    this.placedAt,
    this.recipient = '',
    this.phone = '',
    this.phoneFormatted = '',
    this.governorate = '',
    this.city = '',
    this.street = '',
    this.building,
    this.notes,
    this.latitude,
    this.longitude,
    this.items = const [],
    this.total = 0,
    this.paymentMethod = 'cod',
    this.amountToCollect = 0,
    this.hasDeliveryPhoto = false,
  });

  factory DriverOrder.fromJson(Map<String, dynamic> json) {
    final address = Json.map(json['address']);
    final phone = Json.text(json, ['phone']) ?? '';
    return DriverOrder(
      reference: Json.text(json, ['reference']) ?? '',
      status: Json.text(json, ['status']) ?? DriverStatus.confirmed,
      placedAt: StoreDate.parse(Json.text(json, ['placedAt'])),
      recipient: Json.text(json, ['recipient']) ?? '',
      phone: phone,
      phoneFormatted: Json.text(json, ['phoneFormatted']) ?? phone,
      governorate: Json.text(address, ['governorate']) ?? '',
      city: Json.text(address, ['city']) ?? '',
      street: Json.text(address, ['street']) ?? '',
      building: Json.text(address, ['building']),
      notes: Json.text(address, ['notes']),
      latitude: Json.decimal(address, ['latitude']),
      longitude: Json.decimal(address, ['longitude']),
      items: Json.list(json['items'], DriverOrderItem.fromJson),
      total: Json.money(json, ['total']),
      paymentMethod: Json.text(json, ['paymentMethod']) ?? 'cod',
      amountToCollect: Json.money(json, ['amountToCollect']),
      hasDeliveryPhoto: Json.boolean(json, ['hasDeliveryPhoto']),
    );
  }

  /// A row for the skeleton while the list loads.
  static final placeholder = DriverOrder(
    reference: 'AD-2026-00000',
    status: DriverStatus.packed,
    placedAt: DateTime(2026),
    recipient: 'Customer name',
    governorate: 'Governorate',
    city: 'City name',
    street: 'Street and building',
    items: const [DriverOrderItem(name: 'Item name', quantity: 2)],
    total: 10050,
    amountToCollect: 10050,
  );

  final String reference;
  final String status;
  final DateTime? placedAt;
  final String recipient;
  final String phone;
  final String phoneFormatted;
  final String governorate;
  final String city;
  final String street;
  final String? building;
  final String? notes;
  final double? latitude;
  final double? longitude;
  final List<DriverOrderItem> items;
  final int total;
  final String paymentMethod;

  /// Cash to take at the door: 0 for card orders and ones already paid.
  final int amountToCollect;
  final bool hasDeliveryPhoto;

  bool get isCash => amountToCollect > 0;
  bool get hasPin => latitude != null && longitude != null;
  int get itemCount => items.fold(0, (sum, i) => sum + i.quantity);

  /// "City, Governorate".
  String get area => [city, governorate].where((s) => s.trim().isNotEmpty).join('، ');

  /// "Street, building".
  String get streetLine => [street, ?building].where((s) => s.trim().isNotEmpty).join('، ');

  /// The full address, for directions without a pin.
  String get addressText => [streetLine, city, governorate].where((s) => s.trim().isNotEmpty).join(', ');

  DriverOrder copyWith({String? status, bool? hasDeliveryPhoto}) => DriverOrder(
    reference: reference,
    status: status ?? this.status,
    placedAt: placedAt,
    recipient: recipient,
    phone: phone,
    phoneFormatted: phoneFormatted,
    governorate: governorate,
    city: city,
    street: street,
    building: building,
    notes: notes,
    latitude: latitude,
    longitude: longitude,
    items: items,
    total: total,
    paymentMethod: paymentMethod,
    amountToCollect: amountToCollect,
    hasDeliveryPhoto: hasDeliveryPhoto ?? this.hasDeliveryPhoto,
  );

  @override
  List<Object?> get props => [
    reference,
    status,
    placedAt,
    recipient,
    phone,
    governorate,
    city,
    street,
    building,
    notes,
    latitude,
    longitude,
    items,
    total,
    paymentMethod,
    amountToCollect,
    hasDeliveryPhoto,
  ];
}

/// `POST …/delivered`: `cashCollected` is null for a card order.
class DeliveredResult extends Equatable {
  const DeliveredResult({required this.reference, this.cashCollected});

  factory DeliveredResult.fromJson(dynamic raw) {
    final json = Json.map(Json.map(raw)['data']);
    return DeliveredResult(
      reference: Json.text(json, ['reference']) ?? '',
      cashCollected: Json.integer(json, ['cashCollected']),
    );
  }

  final String reference;
  final int? cashCollected;

  @override
  List<Object?> get props => [reference, cashCollected];
}

/// The pure rules behind the home screen (unit-tested, BUILD-PLAN §8.2).
abstract final class DriverOrders {
  /// The sum of `amountToCollect`.
  static int cashToCollect(Iterable<DriverOrder> orders) => orders.fold(0, (sum, o) => sum + o.amountToCollect);

  static int outNow(Iterable<DriverOrder> orders) =>
      orders.where((o) => o.status == DriverStatus.outForDelivery).length;

  static OrderSection? sectionOf(String status) => switch (status) {
    DriverStatus.confirmed || DriverStatus.packed => OrderSection.toPickUp,
    DriverStatus.pickedUp => OrderSection.withMe,
    DriverStatus.outForDelivery => OrderSection.out,
    DriverStatus.failedAttempt => OrderSection.retry,
    _ => null,
  };

  /// Non-empty sections in workflow order; each keeps the API's order (oldest first).
  static Map<OrderSection, List<DriverOrder>> sections(Iterable<DriverOrder> orders) {
    final grouped = <OrderSection, List<DriverOrder>>{};
    for (final order in orders) {
      final section = sectionOf(order.status);
      if (section != null) (grouped[section] ??= []).add(order);
    }
    return {
      for (final s in OrderSection.values)
        if (grouped[s] != null) s: grouped[s]!,
    };
  }

  static DriverStep? nextStep(String status) => switch (status) {
    DriverStatus.confirmed => DriverStep.waitForPacking,
    DriverStatus.packed => DriverStep.pickUp,
    DriverStatus.pickedUp || DriverStatus.failedAttempt => DriverStep.goOut,
    DriverStatus.outForDelivery => DriverStep.deliver,
    _ => null,
  };
}
