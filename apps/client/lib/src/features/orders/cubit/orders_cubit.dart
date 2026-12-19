import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/order_models.dart';
import '../data/orders_repository.dart';

/// "My orders": paged, newest first.
class OrdersCubit extends Cubit<OrdersState> {
  OrdersCubit({OrdersRepository? repository}) : _repo = repository ?? OrdersRepository(), super(const OrdersState());

  final OrdersRepository _repo;

  @override
  void emit(OrdersState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(state.copyWith(status: BaseStatus.loading));
    final result = await _repo.list();
    result.when(
      (page) => emit(
        OrdersState(
          status: page.items.isEmpty ? BaseStatus.empty : BaseStatus.success,
          orders: page.items,
          page: page.currentPage,
          hasMore: page.hasMore,
        ),
      ),
      (failure) => emit(
        state.copyWith(
          status: silent && state.orders.isNotEmpty ? null : BaseStatus.error,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.moreStatus.isLoading || !state.status.isSuccess) return;
    emit(state.copyWith(moreStatus: BaseStatus.loading));
    final result = await _repo.list(page: state.page + 1);
    result.when(
      (page) => emit(
        state.copyWith(
          orders: [...state.orders, ...page.items],
          page: page.currentPage,
          hasMore: page.hasMore,
          moreStatus: BaseStatus.success,
        ),
      ),
      (_) => emit(state.copyWith(moreStatus: BaseStatus.error)),
    );
  }
}

class OrdersState extends Equatable {
  const OrdersState({
    this.status = BaseStatus.initial,
    this.orders = const [],
    this.page = 1,
    this.hasMore = false,
    this.moreStatus = BaseStatus.initial,
    this.errorMessage,
  });

  final BaseStatus status;
  final List<OrderSummary> orders;
  final int page;
  final bool hasMore;
  final BaseStatus moreStatus;
  final String? errorMessage;

  OrdersState copyWith({
    BaseStatus? status,
    List<OrderSummary>? orders,
    int? page,
    bool? hasMore,
    BaseStatus? moreStatus,
    String? errorMessage,
  }) => OrdersState(
    status: status ?? this.status,
    orders: orders ?? this.orders,
    page: page ?? this.page,
    hasMore: hasMore ?? this.hasMore,
    moreStatus: moreStatus ?? this.moreStatus,
    errorMessage: errorMessage ?? this.errorMessage,
  );

  @override
  List<Object?> get props => [status, orders, page, hasMore, moreStatus, errorMessage];
}
