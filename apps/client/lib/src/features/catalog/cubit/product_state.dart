part of 'product_cubit.dart';

class ProductState extends Equatable {
  const ProductState({
    this.status = BaseStatus.initial,
    this.product,
    this.variantId,
    this.quantity = 1,
    this.reviews = const [],
    this.reviewTotal = 0,
    this.notFound = false,
    this.errorMessage,
  });

  final BaseStatus status;

  /// The tapped card's data until the full product arrives.
  final ProductDetail? product;
  final int? variantId;
  final int quantity;
  final List<Review> reviews;
  final int reviewTotal;
  final bool notFound;
  final String? errorMessage;

  bool get isLoaded => status.isSuccess;

  ProductVariant? get variant {
    final p = product;
    if (p == null) return null;
    for (final v in p.variants) {
      if (v.id == variantId) return v;
    }
    return p.defaultVariant;
  }

  /// The website caps a line at `min(stock, 10)`.
  int get maxQuantity {
    final stock = variant?.stock ?? 0;
    return stock < 10 ? stock : 10;
  }

  ProductState copyWith({
    BaseStatus? status,
    ProductDetail? product,
    int? variantId,
    int? quantity,
    List<Review>? reviews,
    int? reviewTotal,
    bool? notFound,
    String? errorMessage,
  }) => ProductState(
    status: status ?? this.status,
    product: product ?? this.product,
    variantId: variantId ?? this.variantId,
    quantity: quantity ?? this.quantity,
    reviews: reviews ?? this.reviews,
    reviewTotal: reviewTotal ?? this.reviewTotal,
    notFound: notFound ?? this.notFound,
    errorMessage: errorMessage,
  );

  @override
  List<Object?> get props => [status, product, variantId, quantity, reviews, reviewTotal, notFound, errorMessage];
}
