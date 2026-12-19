import 'dart:async';

import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cart/data/models/cart_model.dart';
import '../data/order_models.dart';
import '../data/orders_repository.dart';
import '../presentation/order_status.dart';

/// One order. While it is still on its way the page checks again every
/// [pollEvery], so the van moves without pulling to refresh.
class OrderCubit extends Cubit<OrderState> {
  OrderCubit({
    required this.reference,
    OrderModel? preview,
    OrdersRepository? repository,
    this.pollEvery = const Duration(seconds: 30),
  }) : _repo = repository ?? OrdersRepository(),
       super(OrderState(order: preview));

  final String reference;
  final Duration pollEvery;
  final OrdersRepository _repo;
  Timer? _poll;

  @override
  void emit(OrderState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(state.copyWith(status: BaseStatus.loading));
    final result = await _repo.show(reference);
    result.when(
      (order) {
        emit(state.copyWith(status: BaseStatus.success, order: order));
        _schedule(order);
      },
      (failure) => emit(
        state.copyWith(
          status: silent && state.order != null ? null : BaseStatus.error,
          errorMessage: failure.message,
          notFound: failure is NotFoundFailure,
        ),
      ),
    );
  }

  void _schedule(OrderModel order) {
    _poll?.cancel();
    if (OrderStatusText.isOpen(order.status)) _poll = Timer(pollEvery, () => load(silent: true));
  }

  Future<Failure?> cancel() async {
    emit(state.copyWith(cancelStatus: BaseStatus.loading));
    final result = await _repo.cancel(reference);
    return result.when(
      (order) {
        emit(state.copyWith(cancelStatus: BaseStatus.success, order: order));
        _poll?.cancel();
        return null;
      },
      (failure) {
        emit(state.copyWith(cancelStatus: BaseStatus.error));
        if (failure.hasCode('order.transitionNotAllowed')) unawaited(load(silent: true));
        return failure;
      },
    );
  }

  Future<Result<ReorderResult, Failure>> reorder() async {
    emit(state.copyWith(reorderStatus: BaseStatus.loading));
    final result = await _repo.reorder(reference);
    emit(state.copyWith(reorderStatus: result.isSuccess() ? BaseStatus.success : BaseStatus.error));
    return result;
  }

  @override
  Future<void> close() {
    _poll?.cancel();
    return super.close();
  }
}

class OrderState extends Equatable {
  const OrderState({
    this.status = BaseStatus.initial,
    this.order,
    this.cancelStatus = BaseStatus.initial,
    this.reorderStatus = BaseStatus.initial,
    this.notFound = false,
    this.errorMessage,
  });

  final BaseStatus status;
  final OrderModel? order;
  final BaseStatus cancelStatus;
  final BaseStatus reorderStatus;
  final bool notFound;
  final String? errorMessage;

  OrderState copyWith({
    BaseStatus? status,
    OrderModel? order,
    BaseStatus? cancelStatus,
    BaseStatus? reorderStatus,
    bool? notFound,
    String? errorMessage,
  }) => OrderState(
    status: status ?? this.status,
    order: order ?? this.order,
    cancelStatus: cancelStatus ?? this.cancelStatus,
    reorderStatus: reorderStatus ?? this.reorderStatus,
    notFound: notFound ?? this.notFound,
    errorMessage: errorMessage ?? this.errorMessage,
  );

  @override
  List<Object?> get props => [status, order, cancelStatus, reorderStatus, notFound, errorMessage];
}
