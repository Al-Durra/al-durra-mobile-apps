import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:equatable/equatable.dart';

/// A product in a grid (ProductCardResource). Used by home, listing, wishlist.
class ProductCard extends Equatable {
  const ProductCard({
    required this.id,
    required this.slug,
    required this.name,
    this.brand,
    this.art = ArtKind.phone,
    this.artTone = ArtTone.sand,
    this.image,
    this.price,
    this.compareAtPrice,
    this.defaultVariantId,
    this.hasManyVariants = false,
    this.inStock = true,
    this.isNew = false,
    this.rating,
    this.reviewCount = 0,
  });

  factory ProductCard.fromJson(Map<String, dynamic> json) {
    final image = Json.mapOrNull(json['image']);
    return ProductCard(
      id: Json.integer(json, ['id']) ?? 0,
      slug: Json.text(json, ['slug']) ?? '',
      name: Json.text(json, ['name']) ?? '',
      brand: Json.text(json, ['brand']),
      art: ArtKind.parse(Json.text(json, ['art'])),
      artTone: ArtTone.parse(Json.text(json, ['artTone'])),
      image: image == null ? null : DurraImageSource.fromJson(image),
      price: Json.moneyOrNull(json, ['price']),
      compareAtPrice: Json.moneyOrNull(json, ['compareAtPrice']),
      defaultVariantId: Json.integer(json, ['defaultVariantId']),
      hasManyVariants: Json.boolean(json, ['hasManyVariants']),
      inStock: Json.boolean(json, ['inStock'], fallback: true),
      isNew: Json.boolean(json, ['isNew']),
      rating: Json.decimal(json, ['rating']),
      reviewCount: Json.integer(json, ['reviewCount']) ?? 0,
    );
  }

  final int id;
  final String slug;
  final String name;
  final String? brand;
  final ArtKind art;
  final ArtTone artTone;
  final DurraImageSource? image;
  final int? price;
  final int? compareAtPrice;
  final int? defaultVariantId;
  final bool hasManyVariants;
  final bool inStock;
  final bool isNew;
  final double? rating;
  final int reviewCount;

  int get discountPercent => price == null ? 0 : Money.discountPercent(price!, compareAtPrice);
  bool get showRating => rating != null && reviewCount > 0;

  /// A card for skeletons: realistic lengths, never shown as data.
  static const placeholder = ProductCard(
    id: 0,
    slug: '',
    name: 'Galaxy S24 Ultra 256GB titanium',
    brand: 'Samsung',
    price: 64999,
    rating: 4.8,
    reviewCount: 120,
  );

  @override
  List<Object?> get props => [id, slug, name, price, compareAtPrice, inStock, rating, reviewCount, defaultVariantId];
}
