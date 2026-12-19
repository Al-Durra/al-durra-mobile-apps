import 'dart:async';

import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/shared/models/address_model.dart';
import '../../orders/data/order_models.dart';
import '../data/checkout_repository.dart';

part 'checkout_state.dart';

/// The checkout screen (checkout/show.tsx): one scrolling page with the
/// address, the payment method and the summary, quoted again whenever the
/// governorate changes.
class CheckoutCubit extends Cubit<CheckoutState> {
  CheckoutCubit({CheckoutRepository? repository})
    : _repo = repository ?? CheckoutRepository(),
      super(const CheckoutState());

  final CheckoutRepository _repo;
  int _quote = 0;

  @override
  void emit(CheckoutState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load() async {
    emit(state.copyWith(status: BaseStatus.loading, needsPhone: false));
    final quoted = _governorateFor(state.addressId);
    final result = await _repo.load(governorateId: quoted);
    result.when(
      (data) {
        final saved = data.addresses;
        final keep = saved.any((a) => a.id == state.addressId) ? state.addressId : null;
        final address = keep ?? (saved.where((a) => a.isDefault).firstOrNull ?? saved.firstOrNull)?.id;
        final payment = data.paymentMethods.contains(state.payment)
            ? state.payment
            : data.paymentMethods.firstOrNull ?? 'cod';
        emit(
          state.copyWith(
            status: BaseStatus.success,
            data: data,
            addressId: () => address,
            payment: payment,
            quotedGovernorateId: () => quoted,
          ),
        );
        // A saved address chosen by default: quote its governorate.
        final governorate = _governorateFor(address);
        if (governorate != null && governorate != quoted) unawaited(_requote(governorate));
      },
      (failure) => emit(
        state.copyWith(
          status: BaseStatus.error,
          errorMessage: failure.message,
          needsPhone: failure.hasCode('phone.unverified'),
        ),
      ),
    );
  }

  int? _governorateFor(int? addressId) =>
      state.data?.addresses.where((a) => a.id == addressId).firstOrNull?.governorateId ??
      (addressId == null ? state.governorateId : null);

  /// Picks a saved address (or null for the new-address form).
  void selectAddress(int? id) {
    emit(state.copyWith(addressId: () => id, failure: () => null, fieldErrors: const {}));
    final governorate = _governorateFor(id);
    if (governorate != null) unawaited(_requote(governorate));
  }

  /// The governorate on the new-address form.
  void selectGovernorate(int id) {
    emit(state.copyWith(governorateId: () => id, fieldErrors: _without('governorate_id')));
    unawaited(_requote(id));
  }

  Future<void> _requote(int governorateId) async {
    final ticket = ++_quote;
    emit(state.copyWith(quoteStatus: BaseStatus.loading, quotedGovernorateId: () => governorateId));
    final result = await _repo.load(governorateId: governorateId);
    if (ticket != _quote) return;
    result.when(
      (data) => emit(state.copyWith(quoteStatus: BaseStatus.success, data: data)),
      (_) => emit(state.copyWith(quoteStatus: BaseStatus.error)),
    );
  }

  void setPayment(String method) => emit(state.copyWith(payment: method));

  void setSaveAddress(bool value) => emit(state.copyWith(saveAddress: value));

  /// The form's own checks failed before anything was sent.
  void showFieldErrors(Map<String, List<String>> errors) => emit(state.copyWith(fieldErrors: errors));

  Map<String, List<String>> _without(String field) => {...state.fieldErrors}..remove(field);

  void clearFieldError(String field) {
    if (state.fieldErrors.containsKey(field)) emit(state.copyWith(fieldErrors: _without(field)));
  }

  /// Places the order. On a rule the shop changed under the customer
  /// (stock, promotion, governorate), the checkout is quoted again and the
  /// failure returned so the screen can say what changed.
  Future<Result<OrderModel, Failure>> place(ShippingDetails shipping) async {
    emit(state.copyWith(placeStatus: BaseStatus.loading, failure: () => null, fieldErrors: const {}));
    final result = await _repo.place(
      shipping: shipping,
      paymentMethod: state.payment,
      saveAddress: state.addressId == null && state.saveAddress && (state.data?.canSaveAddress ?? false),
    );
    result.when((_) => emit(state.copyWith(placeStatus: BaseStatus.success)), (failure) {
      emit(state.copyWith(placeStatus: BaseStatus.error, failure: () => failure, fieldErrors: failure.fieldErrors));
      if (failure.hasCode('phone.unverified')) emit(state.copyWith(needsPhone: true));
      if (CheckoutState.changedCodes.any(failure.hasCode)) {
        final governorate = failure.hasCode('checkout.governorateUnavailable')
            ? null
            : _governorateFor(state.addressId);
        if (failure.hasCode('checkout.governorateUnavailable') && state.addressId == null) {
          emit(state.copyWith(governorateId: () => null));
        }
        unawaited(governorate == null ? load() : _requote(governorate));
      }
    });
    return result;
  }
}
