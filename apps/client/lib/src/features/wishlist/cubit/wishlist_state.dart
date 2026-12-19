part of 'wishlist_cubit.dart';

class WishlistState extends Equatable {
  const WishlistState({
    this.status = BaseStatus.initial,
    this.items = const [],
    this.ids = const {},
    this.pending = const {},
    this.errorMessage,
  });

  final BaseStatus status;
  final List<ProductCard> items;
  final Set<int> ids;
  final Set<int> pending;
  final String? errorMessage;

  bool isSaved(int productId) => ids.contains(productId);

  WishlistState copyWith({
    BaseStatus? status,
    List<ProductCard>? items,
    Set<int>? ids,
    Set<int>? pending,
    String? errorMessage,
  }) => WishlistState(
    status: status ?? this.status,
    items: items ?? this.items,
    ids: ids ?? this.ids,
    pending: pending ?? this.pending,
    errorMessage: errorMessage,
  );

  @override
  List<Object?> get props => [status, items, ids, pending, errorMessage];
}
