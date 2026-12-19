import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../core/shared/cubits/session/session_cubit.dart';
import '../data/models/cart_model.dart';
import '../data/repositories/cart_repository.dart';

part 'cart_state.dart';

/// The cart for the whole app: the tab, the badge, checkout (BUILD-PLAN §7.1).
/// Every cart call answers the whole cart, so each success replaces it.
///
/// Actions return their [Failure] (or null) so the screen that asked can
/// react in place: a flight on success, a snackbar with `{max}` on refusal.
class CartCubit extends Cubit<CartState> {
  CartCubit({CartRepository? repository, SessionCubit? session})
    : _repo = repository ?? CartRepository(),
      _sessionOverride = session,
      super(const CartState());

  final CartRepository _repo;
  final SessionCubit? _sessionOverride;
  SessionCubit get _session => _sessionOverride ?? GetIt.I<SessionCubit>();

  @override
  void emit(CartState state) {
    if (!isClosed) super.emit(state);
  }

  /// [silent] keeps the current cart on screen (refresh, language change).
  Future<void> load({bool silent = false}) async {
    if (!silent || state.status.isInitial) emit(state.copyWith(status: BaseStatus.loading));
    final result = await _withGuestRetry(_repo.load);
    result.when(
      (cart) => emit(state.copyWith(status: cart.isEmpty ? BaseStatus.empty : BaseStatus.success, cart: cart)),
      (failure) => emit(
        state.copyWith(
          // A failed silent refresh keeps what's shown.
          status: state.cart.isEmpty || !silent ? BaseStatus.error : null,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  Future<Failure?> add(int variantId, {int quantity = 1}) async {
    if (state.adding.contains(variantId)) return null;
    emit(state.copyWith(adding: {...state.adding, variantId}));
    final result = await _withGuestRetry(() => _repo.add(variantId, quantity: quantity));
    final adding = {...state.adding}..remove(variantId);
    return result.when(
      (cart) {
        _replace(cart, adding: adding);
        return null;
      },
      (failure) {
        emit(state.copyWith(adding: adding));
        return failure;
      },
    );
  }

  /// 0 removes the line.
  Future<Failure?> setQuantity(CartLine line, int quantity) async {
    if (state.pending.contains(line.id)) return null;
    emit(state.copyWith(pending: {...state.pending, line.id}));
    final result = await _withGuestRetry(() => _repo.update(line.id, quantity));
    return _settle(result, line.id);
  }

  Future<Failure?> remove(CartLine line) async {
    if (state.pending.contains(line.id)) return null;
    emit(state.copyWith(pending: {...state.pending, line.id}));
    final result = await _withGuestRetry(() => _repo.remove(line.id));
    return _settle(result, line.id);
  }

  Future<Failure?> applyPromotion(String code) async {
    if (state.promoStatus.isLoading) return null;
    emit(state.copyWith(promoStatus: BaseStatus.loading));
    final result = await _withGuestRetry(() => _repo.applyPromotion(code.trim()));
    return result.when(
      (cart) {
        _replace(cart, promoStatus: BaseStatus.success);
        return null;
      },
      (failure) {
        emit(state.copyWith(promoStatus: BaseStatus.error));
        return failure;
      },
    );
  }

  Future<Failure?> removePromotion() async {
    if (state.promoStatus.isLoading) return null;
    emit(state.copyWith(promoStatus: BaseStatus.loading));
    final result = await _withGuestRetry(_repo.removePromotion);
    return result.when(
      (cart) {
        _replace(cart, promoStatus: BaseStatus.initial);
        return null;
      },
      (failure) {
        emit(state.copyWith(promoStatus: BaseStatus.error));
        return failure;
      },
    );
  }

  /// A cart another call answered with (reorder, checkout).
  void replace(CartModel cart) => _replace(cart);

  /// The session changed (sign-in merges, sign-out starts a guest cart).
  void reset() => emit(const CartState());

  Failure? _settle(Result<CartModel, Failure> result, int lineId) {
    final pending = {...state.pending}..remove(lineId);
    return result.when(
      (cart) {
        _replace(cart, pending: pending);
        return null;
      },
      (failure) {
        emit(state.copyWith(pending: pending));
        return failure;
      },
    );
  }

  void _replace(CartModel cart, {Set<int>? adding, Set<int>? pending, BaseStatus? promoStatus}) => emit(
    state.copyWith(
      status: cart.isEmpty ? BaseStatus.empty : BaseStatus.success,
      cart: cart,
      adding: adding,
      pending: pending,
      promoStatus: promoStatus,
    ),
  );

  /// `guest.tokenRequired`: get a new guest token and try once more (BUILD-PLAN §7.3).
  Future<Result<CartModel, Failure>> _withGuestRetry(Future<Result<CartModel, Failure>> Function() run) async {
    final first = await run();
    final failure = first.tryGetError();
    if (failure != null && failure.hasCode('guest.tokenRequired') && await _session.renewGuestToken()) {
      return run();
    }
    return first;
  }
}
