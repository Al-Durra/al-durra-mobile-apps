import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/shared/models/product_card.dart';

/// CategoryResource.
class CategoryModel extends Equatable {
  const CategoryModel({
    required this.slug,
    required this.name,
    this.blurb = '',
    this.art = ArtKind.phone,
    this.productCount,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) => CategoryModel(
    slug: Json.text(json, ['slug']) ?? '',
    name: Json.text(json, ['name']) ?? '',
    blurb: Json.text(json, ['blurb']) ?? '',
    art: ArtKind.parse(Json.text(json, ['art'])),
    productCount: Json.integer(json, ['productCount']),
  );

  final String slug;
  final String name;
  final String blurb;
  final ArtKind art;
  final int? productCount;

  static const placeholder = CategoryModel(
    slug: '',
    name: 'Phones & tablets',
    blurb: 'The latest from Apple, Samsung and Xiaomi.',
    productCount: 12,
  );

  @override
  List<Object?> get props => [slug, name, blurb, art, productCount];
}

/// BrandResource.
class BrandModel extends Equatable {
  const BrandModel({
    required this.slug,
    required this.name,
    this.description,
    this.country,
    this.founded,
    this.productCount,
  });

  factory BrandModel.fromJson(Map<String, dynamic> json) => BrandModel(
    slug: Json.text(json, ['slug']) ?? '',
    name: Json.text(json, ['name']) ?? '',
    description: Json.text(json, ['description']),
    country: Json.text(json, ['country']),
    founded: Json.integer(json, ['founded']),
    productCount: Json.integer(json, ['productCount']),
  );

  final String slug;
  final String name;
  final String? description;
  final String? country;
  final int? founded;
  final int? productCount;

  static const placeholder = BrandModel(slug: '', name: 'Samsung', description: 'Screens and phones', productCount: 8);

  @override
  List<Object?> get props => [slug, name, description, country, founded, productCount];
}

/// `GET /home`.
class HomeData extends Equatable {
  const HomeData({this.spotlight, this.featured = const [], this.categories = const [], this.brands = const []});

  factory HomeData.fromJson(dynamic raw) {
    final json = Json.map(raw);
    final spotlight = Json.mapOrNull(json['spotlight']);
    return HomeData(
      spotlight: spotlight == null ? null : ProductCard.fromJson(spotlight),
      featured: Json.list(json['featured'], ProductCard.fromJson),
      categories: Json.list(json['categories'], CategoryModel.fromJson),
      brands: Json.list(json['brands'], BrandModel.fromJson),
    );
  }

  final ProductCard? spotlight;
  final List<ProductCard> featured;
  final List<CategoryModel> categories;
  final List<BrandModel> brands;

  static final placeholder = HomeData(
    spotlight: ProductCard.placeholder,
    featured: List.filled(4, ProductCard.placeholder),
    categories: List.filled(3, CategoryModel.placeholder),
    brands: List.filled(6, BrandModel.placeholder),
  );

  @override
  List<Object?> get props => [spotlight, featured, categories, brands];
}

/// The website's sort keys (`ProductListingRequest::SORTS`).
enum ProductSort {
  featured,
  newest,
  priceAsc('price_asc'),
  priceDesc('price_desc'),
  relevance;

  const ProductSort([this._wire]);
  final String? _wire;
  String get wire => _wire ?? name;

  static ProductSort? parse(String? value) {
    for (final s in values) {
      if (s.wire == value) return s;
    }
    return null;
  }
}

/// What a listing asks `GET /products` for.
class ProductQuery extends Equatable {
  const ProductQuery({
    this.q = '',
    this.category,
    this.brands = const [],
    this.minPrice,
    this.maxPrice,
    this.inStock = false,
    this.sort,
  });

  final String q;
  final String? category;
  final List<String> brands;
  final int? minPrice;
  final int? maxPrice;
  final bool inStock;

  /// Null lets the server choose (featured, or relevance while searching).
  final ProductSort? sort;

  bool get isSearch => q.trim().isNotEmpty;

  /// Filters a customer can clear (search and category are where they came from).
  int get activeFilters => brands.length + (minPrice != null || maxPrice != null ? 1 : 0) + (inStock ? 1 : 0);

  Map<String, dynamic> toQuery(int page) => {
    if (q.trim().isNotEmpty) 'q': q.trim(),
    'category': ?category,
    if (brands.isNotEmpty) 'brand[]': brands,
    'min_price': ?minPrice,
    'max_price': ?maxPrice,
    if (inStock) 'in_stock': 1,
    if (sort != null) 'sort': sort!.wire,
    'page': page,
  };

  ProductQuery copyWith({
    String? q,
    String? Function()? category,
    List<String>? brands,
    int? Function()? minPrice,
    int? Function()? maxPrice,
    bool? inStock,
    ProductSort? Function()? sort,
  }) => ProductQuery(
    q: q ?? this.q,
    category: category != null ? category() : this.category,
    brands: brands ?? this.brands,
    minPrice: minPrice != null ? minPrice() : this.minPrice,
    maxPrice: maxPrice != null ? maxPrice() : this.maxPrice,
    inStock: inStock ?? this.inStock,
    sort: sort != null ? sort() : this.sort,
  );

  ProductQuery cleared() => ProductQuery(q: q, category: category, sort: sort);

  @override
  List<Object?> get props => [q, category, brands, minPrice, maxPrice, inStock, sort];
}

class BrandFacet extends Equatable {
  const BrandFacet({required this.slug, required this.name, required this.count});

  factory BrandFacet.fromJson(Map<String, dynamic> json) => BrandFacet(
    slug: Json.text(json, ['slug']) ?? '',
    name: Json.text(json, ['name']) ?? '',
    count: Json.integer(json, ['count']) ?? 0,
  );

  final String slug;
  final String name;
  final int count;

  @override
  List<Object?> get props => [slug, name, count];
}

/// `facets` beside a listing page: what the filter sheet can offer.
class ListingFacets extends Equatable {
  const ListingFacets({this.brands = const [], this.minPrice, this.maxPrice});

  factory ListingFacets.fromJson(dynamic raw) {
    final json = Json.map(raw);
    return ListingFacets(
      brands: Json.list(json['brands'], BrandFacet.fromJson),
      minPrice: Json.moneyOrNull(json, ['minPrice']),
      maxPrice: Json.moneyOrNull(json, ['maxPrice']),
    );
  }

  final List<BrandFacet> brands;
  final int? minPrice;
  final int? maxPrice;

  @override
  List<Object?> get props => [brands, minPrice, maxPrice];
}

/// One page of `GET /products`, with its facets and the sort the server used.
class ListingPage extends Equatable {
  const ListingPage({required this.page, required this.facets, this.sort});

  factory ListingPage.fromJson(dynamic json) {
    final page = Paged.fromJson(json, ProductCard.fromJson);
    return ListingPage(
      page: page,
      facets: ListingFacets.fromJson(page.extra['facets']),
      sort: ProductSort.parse(Json.text(Json.map(page.extra['filters']), ['sort'])),
    );
  }

  final Paged<ProductCard> page;
  final ListingFacets facets;
  final ProductSort? sort;

  @override
  List<Object?> get props => [page, facets, sort];
}

class ProductVariant extends Equatable {
  const ProductVariant({
    required this.id,
    required this.sku,
    required this.label,
    required this.price,
    this.compareAtPrice,
    this.stock = 0,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json) => ProductVariant(
    id: Json.integer(json, ['id']) ?? 0,
    sku: Json.text(json, ['sku']) ?? '',
    label: Json.text(json, ['label']) ?? '',
    price: Json.money(json, ['price']),
    compareAtPrice: Json.moneyOrNull(json, ['compareAtPrice']),
    stock: Json.integer(json, ['stock']) ?? 0,
  );

  final int id;
  final String sku;
  final String label;
  final int price;
  final int? compareAtPrice;
  final int stock;

  bool get inStock => stock > 0;

  @override
  List<Object?> get props => [id, sku, label, price, compareAtPrice, stock];
}

class ProductSpec extends Equatable {
  const ProductSpec({required this.key, required this.value});

  factory ProductSpec.fromJson(Map<String, dynamic> json) =>
      ProductSpec(key: Json.text(json, ['key']) ?? '', value: Json.text(json, ['value']) ?? '');

  final String key;
  final String value;

  @override
  List<Object?> get props => [key, value];
}

/// The signed-in customer's own review of a product (`reviewForm.mine`).
class MyReview extends Equatable {
  const MyReview({required this.status, required this.rating, required this.title, required this.body});

  factory MyReview.fromJson(Map<String, dynamic> json) => MyReview(
    status: Json.text(json, ['status']) ?? 'pending',
    rating: Json.integer(json, ['rating']) ?? 5,
    title: Json.text(json, ['title']) ?? '',
    body: Json.text(json, ['body']) ?? '',
  );

  final String status;
  final int rating;
  final String title;
  final String body;

  bool get isApproved => status == 'approved';

  @override
  List<Object?> get props => [status, rating, title, body];
}

/// `reviewForm`: null for guests.
class ReviewForm extends Equatable {
  const ReviewForm({required this.canWrite, this.mine});

  factory ReviewForm.fromJson(Map<String, dynamic> json) {
    final mine = Json.mapOrNull(json['mine']);
    return ReviewForm(canWrite: Json.boolean(json, ['canWrite']), mine: mine == null ? null : MyReview.fromJson(mine));
  }

  final bool canWrite;
  final MyReview? mine;

  @override
  List<Object?> get props => [canWrite, mine];
}

/// `GET /products/{slug}`.
class ProductDetail extends Equatable {
  const ProductDetail({
    required this.id,
    required this.slug,
    required this.sku,
    required this.name,
    this.tagline = '',
    this.description = '',
    this.brandName,
    this.brandSlug,
    this.categoryName,
    this.categorySlug,
    this.art = ArtKind.phone,
    this.artTone = ArtTone.sand,
    this.warrantyMonths,
    this.badges = const [],
    this.images = const [],
    this.variants = const [],
    this.specs = const [],
    this.inStock = true,
    this.rating,
    this.reviewCount = 0,
    this.reviewForm,
  });

  factory ProductDetail.fromJson(dynamic raw) {
    final root = Json.map(raw);
    final json = Json.map(root['data']);
    final brand = Json.map(json['brand']);
    final category = Json.map(json['category']);
    final form = Json.mapOrNull(root['reviewForm']);
    return ProductDetail(
      id: Json.integer(json, ['id']) ?? 0,
      slug: Json.text(json, ['slug']) ?? '',
      sku: Json.text(json, ['sku']) ?? '',
      name: Json.text(json, ['name']) ?? '',
      tagline: Json.text(json, ['tagline']) ?? '',
      description: Json.text(json, ['description']) ?? '',
      brandName: Json.text(brand, ['name']),
      brandSlug: Json.text(brand, ['slug']),
      categoryName: Json.text(category, ['name']),
      categorySlug: Json.text(category, ['slug']),
      art: ArtKind.parse(Json.text(json, ['art'])),
      artTone: ArtTone.parse(Json.text(json, ['artTone'])),
      warrantyMonths: Json.integer(json, ['warrantyMonths']),
      badges: Json.strings(json['badges']),
      images: Json.list(json['images'], DurraImageSource.fromJson).where((i) => !i.isEmpty).toList(),
      variants: Json.list(json['variants'], ProductVariant.fromJson),
      specs: Json.list(json['specs'], ProductSpec.fromJson),
      inStock: Json.boolean(json, ['inStock'], fallback: true),
      rating: Json.decimal(json, ['rating']),
      reviewCount: Json.integer(json, ['reviewCount']) ?? 0,
      reviewForm: form == null ? null : ReviewForm.fromJson(form),
    );
  }

  /// What the page can draw at once from the card the customer tapped.
  factory ProductDetail.fromCard(ProductCard card) => ProductDetail(
    id: card.id,
    slug: card.slug,
    sku: '',
    name: card.name,
    brandName: card.brand,
    art: card.art,
    artTone: card.artTone,
    images: [?card.image],
    inStock: card.inStock,
    rating: card.rating,
    reviewCount: card.reviewCount,
  );

  final int id;
  final String slug;
  final String sku;
  final String name;
  final String tagline;
  final String description;
  final String? brandName;
  final String? brandSlug;
  final String? categoryName;
  final String? categorySlug;
  final ArtKind art;
  final ArtTone artTone;
  final int? warrantyMonths;
  final List<String> badges;
  final List<DurraImageSource> images;
  final List<ProductVariant> variants;
  final List<ProductSpec> specs;
  final bool inStock;
  final double? rating;
  final int reviewCount;
  final ReviewForm? reviewForm;

  /// The variant the page opens on: the cheapest in stock (the card's `defaultVariantId`).
  ProductVariant? get defaultVariant {
    final inStock = variants.where((v) => v.inStock).toList();
    final pool = inStock.isEmpty ? variants : inStock;
    if (pool.isEmpty) return null;
    return pool.reduce((a, b) => a.price <= b.price ? a : b);
  }

  ProductDetail withReviewForm(ReviewForm form) => ProductDetail(
    id: id,
    slug: slug,
    sku: sku,
    name: name,
    tagline: tagline,
    description: description,
    brandName: brandName,
    brandSlug: brandSlug,
    categoryName: categoryName,
    categorySlug: categorySlug,
    art: art,
    artTone: artTone,
    warrantyMonths: warrantyMonths,
    badges: badges,
    images: images,
    variants: variants,
    specs: specs,
    inStock: inStock,
    rating: rating,
    reviewCount: reviewCount,
    reviewForm: form,
  );

  @override
  List<Object?> get props => [id, slug, name, variants, specs, inStock, rating, reviewCount, reviewForm, images];
}

/// ProductReviewResource.
class Review extends Equatable {
  const Review({
    required this.id,
    this.author,
    required this.rating,
    this.title = '',
    this.body = '',
    this.verified = false,
    this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
    id: Json.integer(json, ['id']) ?? 0,
    author: Json.text(json, ['author']),
    rating: Json.integer(json, ['rating']) ?? 5,
    title: Json.text(json, ['title']) ?? '',
    body: Json.text(json, ['body']) ?? '',
    verified: Json.boolean(json, ['verified']),
    createdAt: StoreDate.parse(Json.text(json, ['createdAt'])),
  );

  final int id;

  /// Null for a deleted account: show "Customer".
  final String? author;
  final int rating;
  final String title;
  final String body;
  final bool verified;
  final DateTime? createdAt;

  static const placeholder = Review(
    id: 0,
    author: 'Mohamed A.',
    rating: 5,
    title: 'Excellent device',
    body: 'Arrived in two days and packed well. The warranty is registered in my name.',
  );

  @override
  List<Object?> get props => [id, author, rating, title, body, verified, createdAt];
}
