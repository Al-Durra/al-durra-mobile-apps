part of 'listing_cubit.dart';

class ListingState extends Equatable {
  const ListingState({
    required this.query,
    this.status = BaseStatus.initial,
    this.moreStatus = BaseStatus.initial,
    this.items = const [],
    this.page = 1,
    this.hasMore = false,
    this.total = 0,
    this.facets = const ListingFacets(),
    this.appliedSort,
    this.loadId = 0,
    this.errorMessage,
  });

  final ProductQuery query;
  final BaseStatus status;
  final BaseStatus moreStatus;
  final List<ProductCard> items;
  final int page;
  final bool hasMore;
  final int total;
  final ListingFacets facets;

  /// The sort the server used (it picks one when the query leaves it open).
  final ProductSort? appliedSort;
  final int loadId;
  final String? errorMessage;

  ProductSort get sort => query.sort ?? appliedSort ?? (query.isSearch ? ProductSort.relevance : ProductSort.featured);

  ListingState copyWith({
    ProductQuery? query,
    BaseStatus? status,
    BaseStatus? moreStatus,
    List<ProductCard>? items,
    int? page,
    bool? hasMore,
    int? total,
    ListingFacets? facets,
    ProductSort? appliedSort,
    int? loadId,
    String? errorMessage,
  }) => ListingState(
    query: query ?? this.query,
    status: status ?? this.status,
    moreStatus: moreStatus ?? this.moreStatus,
    items: items ?? this.items,
    page: page ?? this.page,
    hasMore: hasMore ?? this.hasMore,
    total: total ?? this.total,
    facets: facets ?? this.facets,
    appliedSort: appliedSort ?? this.appliedSort,
    loadId: loadId ?? this.loadId,
    errorMessage: errorMessage,
  );

  @override
  List<Object?> get props => [
    query,
    status,
    moreStatus,
    items,
    page,
    hasMore,
    total,
    facets,
    appliedSort,
    loadId,
    errorMessage,
  ];
}
