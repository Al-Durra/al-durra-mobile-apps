import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:equatable/equatable.dart';

/// The order statuses (OrderStatus), in the order a parcel lives them.
abstract final class OrderStatuses {
  static const placed = 'placed';
  static const confirmed = 'confirmed';
  static const packed = 'packed';
  static const pickedUp = 'picked_up';
  static const inTransit = 'in_transit';
  static const outForDelivery = 'out_for_delivery';
  static const delivered = 'delivered';
  static const failedAttempt = 'failed_attempt';
  static const returned = 'returned';
  static const cancelled = 'cancelled';
}

class OrderItem extends Equatable {
  const OrderItem({
    required this.id,
    this.slug,
    required this.name,
    this.variantLabel,
    this.art = ArtKind.phone,
    this.image,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
    this.reviewable = false,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final image = Json.mapOrNull(json['image']);
    return OrderItem(
      id: Json.integer(json, ['id']) ?? 0,
      slug: Json.text(json, ['slug']),
      name: Json.text(json, ['name']) ?? '',
      variantLabel: Json.text(json, ['variantLabel']),
      art: ArtKind.parse(Json.text(json, ['art'])),
      image: image == null ? null : DurraImageSource.fromJson(image),
      unitPrice: Json.money(json, ['unitPrice']),
      quantity: Json.integer(json, ['quantity']) ?? 1,
      lineTotal: Json.money(json, ['lineTotal']),
      reviewable: Json.boolean(json, ['reviewable']),
    );
  }

  final int id;

  /// Null when the product is no longer on sale.
  final String? slug;
  final String name;
  final String? variantLabel;
  final ArtKind art;
  final DurraImageSource? image;
  final int unitPrice;
  final int quantity;
  final int lineTotal;
  final bool reviewable;

  @override
  List<Object?> get props => [id, slug, name, variantLabel, unitPrice, quantity, lineTotal, reviewable];
}

class ShipmentEvent extends Equatable {
  const ShipmentEvent({required this.status, this.at, this.note, this.location});

  factory ShipmentEvent.fromJson(Map<String, dynamic> json) => ShipmentEvent(
    status: Json.text(json, ['status']) ?? '',
    at: StoreDate.parse(Json.text(json, ['at'])),
    note: Json.text(json, ['note']),
    location: Json.text(json, ['location']),
  );

  final String status;
  final DateTime? at;
  final String? note;
  final String? location;

  @override
  List<Object?> get props => [status, at, note, location];
}

class Shipment extends Equatable {
  const Shipment({required this.code, this.courier, this.eta, this.events = const []});

  factory Shipment.fromJson(Map<String, dynamic> json) => Shipment(
    code: Json.text(json, ['code']) ?? '',
    courier: Json.text(json, ['courier']),
    eta: StoreDate.parse(Json.text(json, ['eta'])),
    events: Json.list(json['events'], ShipmentEvent.fromJson),
  );

  final String code;
  final String? courier;
  final DateTime? eta;

  /// Newest first.
  final List<ShipmentEvent> events;

  @override
  List<Object?> get props => [code, courier, eta, events];
}

/// OrderResource: `GET /orders/{reference}` and the answer to `POST /checkout`.
class OrderModel extends Equatable {
  const OrderModel({
    required this.reference,
    required this.status,
    this.trackingStep,
    this.isProblem = false,
    this.canCancel = false,
    this.placedAt,
    this.recipient = '',
    this.phone = '',
    this.email,
    this.governorate = '',
    this.city = '',
    this.street = '',
    this.building,
    this.notes,
    this.items = const [],
    this.subtotal = 0,
    this.discount = 0,
    this.shipping = 0,
    this.total = 0,
    this.promoCode,
    this.paymentMethod = 'cod',
    this.paymentStatus = 'pending',
    this.shipment,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final address = Json.map(json['address']);
    final shipment = Json.mapOrNull(json['shipment']);
    return OrderModel(
      reference: Json.text(json, ['reference']) ?? '',
      status: Json.text(json, ['status']) ?? OrderStatuses.placed,
      trackingStep: Json.integer(json, ['trackingStep']),
      isProblem: Json.boolean(json, ['isProblem']),
      canCancel: Json.boolean(json, ['canCancel']),
      placedAt: StoreDate.parse(Json.text(json, ['placedAt'])),
      recipient: Json.text(json, ['recipient']) ?? '',
      phone: Json.text(json, ['phone']) ?? '',
      email: Json.text(json, ['email']),
      governorate: Json.text(address, ['governorate']) ?? '',
      city: Json.text(address, ['city']) ?? '',
      street: Json.text(address, ['street']) ?? '',
      building: Json.text(address, ['building']),
      notes: Json.text(address, ['notes']),
      items: Json.list(json['items'], OrderItem.fromJson),
      subtotal: Json.money(json, ['subtotal']),
      discount: Json.money(json, ['discount']),
      shipping: Json.money(json, ['shipping']),
      total: Json.money(json, ['total']),
      promoCode: Json.text(json, ['promoCode']),
      paymentMethod: Json.text(json, ['paymentMethod']) ?? 'cod',
      paymentStatus: Json.text(json, ['paymentStatus']) ?? 'pending',
      shipment: shipment == null ? null : Shipment.fromJson(shipment),
    );
  }

  final String reference;
  final String status;

  /// 0–4 on the five-step timeline; null when cancelled.
  final int? trackingStep;
  final bool isProblem;
  final bool canCancel;
  final DateTime? placedAt;
  final String recipient;
  final String phone;
  final String? email;
  final String governorate;
  final String city;
  final String street;
  final String? building;
  final String? notes;
  final List<OrderItem> items;
  final int subtotal;
  final int discount;
  final int shipping;
  final int total;
  final String? promoCode;
  final String paymentMethod;
  final String paymentStatus;
  final Shipment? shipment;

  int get itemCount => items.fold(0, (sum, i) => sum + i.quantity);
  bool get isCard => paymentMethod == 'card';

  @override
  List<Object?> get props => [
    reference,
    status,
    trackingStep,
    isProblem,
    canCancel,
    items,
    total,
    shipment,
    paymentStatus,
  ];
}

/// AccountOrderResource: a row of `GET /orders`.
class OrderSummary extends Equatable {
  const OrderSummary({
    required this.reference,
    required this.status,
    this.isProblem = false,
    this.placedAt,
    this.itemCount = 0,
    this.total = 0,
    this.shipmentCode,
  });

  factory OrderSummary.fromJson(Map<String, dynamic> json) => OrderSummary(
    reference: Json.text(json, ['reference']) ?? '',
    status: Json.text(json, ['status']) ?? OrderStatuses.placed,
    isProblem: Json.boolean(json, ['isProblem']),
    placedAt: StoreDate.parse(Json.text(json, ['placedAt'])),
    itemCount: Json.integer(json, ['itemCount']) ?? 0,
    total: Json.money(json, ['total']),
    shipmentCode: Json.text(json, ['shipmentCode']),
  );

  final String reference;
  final String status;
  final bool isProblem;
  final DateTime? placedAt;
  final int itemCount;
  final int total;
  final String? shipmentCode;

  static final placeholder = OrderSummary(
    reference: 'AD202600000',
    status: OrderStatuses.placed,
    placedAt: DateTime(2026),
    itemCount: 2,
    total: 64999,
  );

  @override
  List<Object?> get props => [reference, status, isProblem, placedAt, itemCount, total, shipmentCode];
}
