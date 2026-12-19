part of 'cart_cubit.dart';

class CartState extends Equatable {
  const CartState({
    this.status = BaseStatus.initial,
    this.cart = CartModel.empty,
    this.adding = const {},
    this.pending = const {},
    this.promoStatus = BaseStatus.initial,
    this.errorMessage,
  });

  final BaseStatus status;
  final CartModel cart;

  /// Variant ids being added (their buttons spin).
  final Set<int> adding;

  /// Line ids being changed or removed.
  final Set<int> pending;
  final BaseStatus promoStatus;
  final String? errorMessage;

  int get count => cart.count;

  CartState copyWith({
    BaseStatus? status,
    CartModel? cart,
    Set<int>? adding,
    Set<int>? pending,
    BaseStatus? promoStatus,
    String? errorMessage,
  }) => CartState(
    status: status ?? this.status,
    cart: cart ?? this.cart,
    adding: adding ?? this.adding,
    pending: pending ?? this.pending,
    promoStatus: promoStatus ?? this.promoStatus,
    errorMessage: errorMessage,
  );

  @override
  List<Object?> get props => [status, cart, adding, pending, promoStatus, errorMessage];
}
