import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:equatable/equatable.dart';

class CartLine extends Equatable {
  const CartLine({
    required this.id,
    required this.variantId,
    required this.slug,
    required this.name,
    this.sku = '',
    this.variantLabel,
    this.art = ArtKind.phone,
    this.artTone = ArtTone.sand,
    this.image,
    required this.unitPrice,
    required this.quantity,
    this.maxQuantity = 10,
    required this.lineTotal,
    this.available = true,
  });

  factory CartLine.fromJson(Map<String, dynamic> json) {
    final image = Json.mapOrNull(json['image']);
    return CartLine(
      id: Json.integer(json, ['id']) ?? 0,
      variantId: Json.integer(json, ['variantId']) ?? 0,
      sku: Json.text(json, ['sku']) ?? '',
      slug: Json.text(json, ['slug']) ?? '',
      name: Json.text(json, ['name']) ?? '',
      variantLabel: Json.text(json, ['variantLabel']),
      art: ArtKind.parse(Json.text(json, ['art'])),
      artTone: ArtTone.parse(Json.text(json, ['artTone'])),
      image: image == null ? null : DurraImageSource.fromJson(image),
      unitPrice: Json.money(json, ['unitPrice']),
      quantity: Json.integer(json, ['quantity']) ?? 1,
      maxQuantity: Json.integer(json, ['maxQuantity']) ?? 10,
      lineTotal: Json.money(json, ['lineTotal']),
      available: Json.boolean(json, ['available'], fallback: true),
    );
  }

  final int id;
  final int variantId;
  final String sku;
  final String slug;
  final String name;
  final String? variantLabel;
  final ArtKind art;
  final ArtTone artTone;
  final DurraImageSource? image;
  final int unitPrice;
  final int quantity;
  final int maxQuantity;
  final int lineTotal;
  final bool available;

  static const placeholder = CartLine(
    id: 0,
    variantId: 0,
    slug: '',
    name: 'Galaxy S24 Ultra',
    variantLabel: '256GB',
    unitPrice: 64999,
    quantity: 1,
    lineTotal: 64999,
  );

  @override
  List<Object?> get props => [
    id,
    variantId,
    quantity,
    maxQuantity,
    unitPrice,
    lineTotal,
    available,
    name,
    variantLabel,
  ];
}

class CartTotals extends Equatable {
  const CartTotals({
    this.subtotal = 0,
    this.discount = 0,
    this.shipping,
    this.total = 0,
    this.freeShipping = false,
    this.promotionApplied = false,
    this.freeShippingThreshold,
    this.freeShippingGap,
  });

  factory CartTotals.fromJson(Map<String, dynamic> json) => CartTotals(
    subtotal: Json.money(json, ['subtotal']),
    discount: Json.money(json, ['discount']),
    shipping: Json.moneyOrNull(json, ['shipping']),
    total: Json.money(json, ['total']),
    freeShipping: Json.boolean(json, ['freeShipping']),
    promotionApplied: Json.boolean(json, ['promotionApplied']),
    freeShippingThreshold: Json.moneyOrNull(json, ['freeShippingThreshold']),
    freeShippingGap: Json.moneyOrNull(json, ['freeShippingGap']),
  );

  final int subtotal;
  final int discount;

  /// Null until a governorate is chosen ("Calculated at checkout").
  final int? shipping;
  final int total;
  final bool freeShipping;
  final bool promotionApplied;
  final int? freeShippingThreshold;
  final int? freeShippingGap;

  /// 0 → 1 toward free delivery.
  double get freeShippingProgress {
    final threshold = freeShippingThreshold;
    if (freeShipping || threshold == null || threshold <= 0) return 1;
    return (subtotal / threshold).clamp(0, 1).toDouble();
  }

  @override
  List<Object?> get props => [
    subtotal,
    discount,
    shipping,
    total,
    freeShipping,
    promotionApplied,
    freeShippingThreshold,
    freeShippingGap,
  ];
}

class CartPromotion extends Equatable {
  const CartPromotion({required this.code, this.description = '', this.applied = false, this.minSubtotal = 0});

  factory CartPromotion.fromJson(Map<String, dynamic> json) => CartPromotion(
    code: Json.text(json, ['code']) ?? '',
    description: Json.text(json, ['description']) ?? '',
    applied: Json.boolean(json, ['applied']),
    minSubtotal: Json.money(json, ['minSubtotal']),
  );

  final String code;
  final String description;
  final bool applied;
  final int minSubtotal;

  @override
  List<Object?> get props => [code, description, applied, minSubtotal];
}

/// The whole cart, as every cart call answers it.
class CartModel extends Equatable {
  const CartModel({this.lines = const [], this.count = 0, this.totals = const CartTotals(), this.promotion});

  factory CartModel.fromJson(dynamic raw) {
    final json = Json.map(raw);
    final promotion = Json.mapOrNull(json['promotion']);
    return CartModel(
      lines: Json.list(json['lines'], CartLine.fromJson),
      count: Json.integer(json, ['count']) ?? 0,
      totals: CartTotals.fromJson(Json.map(json['totals'])),
      promotion: promotion == null ? null : CartPromotion.fromJson(promotion),
    );
  }

  static const empty = CartModel();

  final List<CartLine> lines;
  final int count;
  final CartTotals totals;
  final CartPromotion? promotion;

  bool get isEmpty => lines.isEmpty;
  bool get hasUnavailable => lines.any((l) => !l.available);

  static const placeholder = CartModel(
    lines: [CartLine.placeholder, CartLine.placeholder],
    count: 2,
    totals: CartTotals(subtotal: 129998, total: 129998, freeShippingThreshold: 50000),
  );

  @override
  List<Object?> get props => [lines, count, totals, promotion];
}

/// `POST /orders/{reference}/reorder`.
class ReorderResult extends Equatable {
  const ReorderResult({required this.added, required this.skipped, required this.cart});

  factory ReorderResult.fromJson(dynamic raw) {
    final json = Json.map(raw);
    return ReorderResult(
      added: Json.integer(json, ['added']) ?? 0,
      skipped: Json.strings(json['skipped']).where((s) => s.isNotEmpty).toList(),
      cart: CartModel.fromJson(json['cart']),
    );
  }

  final int added;
  final List<String> skipped;
  final CartModel cart;

  @override
  List<Object?> get props => [added, skipped, cart];
}
