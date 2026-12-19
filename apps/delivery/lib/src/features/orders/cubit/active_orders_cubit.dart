import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/driver_order.dart';
import '../data/orders_repository.dart';

/// The driver's active orders: the only place customer details live, in
/// memory, cleared on sign-out and on any 401 (BUILD-PLAN §8.1).
class ActiveOrdersCubit extends Cubit<ActiveOrdersState> {
  ActiveOrdersCubit({OrdersRepository? repository})
    : _repo = repository ?? OrdersRepository(),
      super(const ActiveOrdersState());

  final OrdersRepository _repo;
  int _ticket = 0;

  @override
  void emit(ActiveOrdersState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load({bool silent = false}) async {
    final ticket = ++_ticket;
    if (!silent || state.status != BaseStatus.success) emit(state.copyWith(status: BaseStatus.loading));
    final result = await _repo.list();
    if (ticket != _ticket) return;
    result.when(
      (orders) => emit(state.copyWith(status: orders.isEmpty ? BaseStatus.empty : BaseStatus.success, orders: orders)),
      (failure) => emit(
        state.copyWith(
          status: silent && state.orders.isNotEmpty ? null : BaseStatus.error,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  /// A step answered with the order as it is now.
  void upsert(DriverOrder order) {
    final orders = [...state.orders];
    final i = orders.indexWhere((o) => o.reference == order.reference);
    if (i < 0) {
      orders.add(order);
    } else {
      orders[i] = order;
    }
    emit(state.copyWith(status: BaseStatus.success, orders: orders));
  }

  /// Delivered, failed, or given to another driver: it leaves the list.
  void remove(String reference) {
    final orders = state.orders.where((o) => o.reference != reference).toList();
    if (orders.length == state.orders.length) return;
    emit(state.copyWith(status: orders.isEmpty ? BaseStatus.empty : BaseStatus.success, orders: orders));
  }

  /// The next order to deliver after [reference], in workflow order.
  DriverOrder? nextAfter(String reference) {
    final sections = DriverOrders.sections(state.orders.where((o) => o.reference != reference));
    for (final s in [OrderSection.out, OrderSection.withMe, OrderSection.retry, OrderSection.toPickUp]) {
      final list = sections[s];
      if (list != null && list.isNotEmpty) return list.first;
    }
    return null;
  }

  /// Sign-out and 401: forget every customer.
  void clear() {
    _ticket++;
    emit(const ActiveOrdersState());
  }
}

class ActiveOrdersState extends Equatable {
  const ActiveOrdersState({this.status = BaseStatus.initial, this.orders = const [], this.errorMessage});

  final BaseStatus status;
  final List<DriverOrder> orders;
  final String? errorMessage;

  int get cashToCollect => DriverOrders.cashToCollect(orders);
  int get outNow => DriverOrders.outNow(orders);
  Map<OrderSection, List<DriverOrder>> get sections => DriverOrders.sections(orders);

  ActiveOrdersState copyWith({BaseStatus? status, List<DriverOrder>? orders, String? errorMessage}) =>
      ActiveOrdersState(
        status: status ?? this.status,
        orders: orders ?? this.orders,
        errorMessage: errorMessage ?? this.errorMessage,
      );

  @override
  List<Object?> get props => [status, orders, errorMessage];
}
