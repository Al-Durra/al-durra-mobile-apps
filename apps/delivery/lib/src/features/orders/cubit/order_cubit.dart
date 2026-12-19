import 'dart:async';
import 'dart:io';

import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../config/res/constants_manager.dart';
import '../data/driver_order.dart';
import '../data/orders_repository.dart';
import 'active_orders_cubit.dart';

/// Why the order left this screen.
enum OrderGone { none, reassigned, notFound }

/// One order and its steps (BUILD-PLAN §8.2, §8.3). Every answer also
/// updates [ActiveOrdersCubit], so the list is right when the driver goes back.
class OrderCubit extends Cubit<OrderState> {
  OrderCubit({required DriverOrder order, required this.list, OrdersRepository? repository})
    : _repo = repository ?? OrdersRepository(),
      super(OrderState(order: order));

  final ActiveOrdersCubit list;
  final OrdersRepository _repo;

  String get reference => state.order.reference;

  @override
  void emit(OrderState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    final result = await _repo.show(reference);
    result.when(
      (order) {
        emit(state.copyWith(order: order, loading: false));
        list.upsert(order);
      },
      (failure) {
        emit(state.copyWith(loading: false));
        _handle(failure);
      },
    );
  }

  Future<Failure?> pickUp() => _move(_repo.pickedUp(reference));

  Future<Failure?> goOut() => _move(_repo.outForDelivery(reference));

  Future<Failure?> _move(Future<Result<DriverOrder, Failure>> call) async {
    emit(state.copyWith(stepping: true));
    final result = await call;
    return result.when(
      (order) {
        emit(state.copyWith(order: order, stepping: false));
        list.upsert(order);
        return null;
      },
      (failure) {
        emit(state.copyWith(stepping: false));
        _handle(failure);
        return failure;
      },
    );
  }

  /// The camera's file, checked against the 8 MB limit, then uploaded.
  Future<Failure?> uploadPhoto(String path) async {
    final size = await File(path).length().catchError((_) => 0);
    if (size > ConstantManager.maxPhotoBytes) {
      const failure = ValidationFailure(LocaleKeys.app_steps_photoTooLarge);
      emit(state.copyWith(photo: PhotoStatus.failed));
      return failure;
    }
    emit(state.copyWith(photo: PhotoStatus.uploading, photoProgress: 0));
    final result = await _repo.uploadPhoto(
      reference,
      path: path,
      onProgress: (sent, total) {
        if (total > 0) emit(state.copyWith(photoProgress: sent / total));
      },
    );
    return result.when(
      (order) {
        emit(state.copyWith(order: order, photo: PhotoStatus.uploaded, photoProgress: 1, photoRequired: false));
        list.upsert(order);
        return null;
      },
      (failure) {
        emit(state.copyWith(photo: PhotoStatus.failed));
        _handle(failure);
        return failure;
      },
    );
  }

  Future<Result<DeliveredResult, Failure>> deliver() async {
    emit(state.copyWith(stepping: true));
    final result = await _repo.delivered(reference);
    result.when(
      (_) {
        emit(state.copyWith(stepping: false, order: state.order.copyWith(status: DriverStatus.delivered)));
        list.remove(reference);
      },
      (failure) {
        emit(state.copyWith(stepping: false, photoRequired: failure.hasCode('delivery.photoRequired') ? true : null));
        _handle(failure);
      },
    );
    return result;
  }

  Future<Failure?> fail(FailReason reason, {String? note}) async {
    emit(state.copyWith(stepping: true));
    final trimmed = note?.trim();
    final result = await _repo.failed(
      reference,
      reason: reason,
      note: trimmed == null || trimmed.isEmpty ? null : trimmed,
    );
    return result.when(
      (_) {
        emit(state.copyWith(stepping: false, order: state.order.copyWith(status: DriverStatus.failedAttempt)));
        list.remove(reference);
        return null;
      },
      (failure) {
        emit(state.copyWith(stepping: false));
        _handle(failure);
        return failure;
      },
    );
  }

  /// The step rules the server enforces (BUILD-PLAN §8.3).
  void _handle(Failure failure) {
    if (failure.hasCode('driver.notAssigned')) {
      list.remove(reference);
      emit(state.copyWith(gone: OrderGone.reassigned));
      unawaited(list.load(silent: true));
    } else if (failure is NotFoundFailure) {
      list.remove(reference);
      emit(state.copyWith(gone: OrderGone.notFound));
      unawaited(list.load(silent: true));
    } else if (failure.hasCode('order.transitionNotAllowed')) {
      unawaited(load());
    }
  }
}

enum PhotoStatus { none, uploading, uploaded, failed }

class OrderState extends Equatable {
  const OrderState({
    required this.order,
    this.loading = false,
    this.stepping = false,
    this.photo = PhotoStatus.none,
    this.photoProgress = 0,
    this.photoRequired = false,
    this.gone = OrderGone.none,
  });

  final DriverOrder order;
  final bool loading;

  /// A step call is running.
  final bool stepping;
  final PhotoStatus photo;
  final double photoProgress;

  /// The server answered `delivery.photoRequired`: the delivered swipe locks until a photo is up.
  final bool photoRequired;
  final OrderGone gone;

  DriverStep? get next => DriverOrders.nextStep(order.status);
  bool get hasPhoto => order.hasDeliveryPhoto || photo == PhotoStatus.uploaded;
  bool get deliverLocked => photoRequired && !hasPhoto;

  OrderState copyWith({
    DriverOrder? order,
    bool? loading,
    bool? stepping,
    PhotoStatus? photo,
    double? photoProgress,
    bool? photoRequired,
    OrderGone? gone,
  }) => OrderState(
    order: order ?? this.order,
    loading: loading ?? this.loading,
    stepping: stepping ?? this.stepping,
    photo: photo ?? this.photo,
    photoProgress: photoProgress ?? this.photoProgress,
    photoRequired: photoRequired ?? this.photoRequired,
    gone: gone ?? this.gone,
  );

  @override
  List<Object?> get props => [order, loading, stepping, photo, photoProgress, photoRequired, gone];
}
