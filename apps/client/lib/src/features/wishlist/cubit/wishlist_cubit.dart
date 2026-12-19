import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/shared/models/product_card.dart';
import '../data/wishlist_repository.dart';

part 'wishlist_state.dart';

/// The saved products: [WishlistState.ids] drives every heart in the app.
class WishlistCubit extends Cubit<WishlistState> {
  WishlistCubit({WishlistRepository? repository})
    : _repo = repository ?? WishlistRepository(),
      super(const WishlistState());

  final WishlistRepository _repo;

  @override
  void emit(WishlistState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load({bool silent = false}) async {
    if (!silent || state.status.isInitial) emit(state.copyWith(status: BaseStatus.loading));
    final result = await _repo.load();
    result.when(
      (data) => emit(
        state.copyWith(
          status: data.items.isEmpty ? BaseStatus.empty : BaseStatus.success,
          items: data.items,
          ids: data.ids,
        ),
      ),
      (failure) => emit(state.copyWith(status: BaseStatus.error, errorMessage: failure.message)),
    );
  }

  /// Flips the heart at once, then settles on the server's answer.
  /// Returns whether it is saved now, or the failure (the heart flips back).
  Future<Result<bool, Failure>> toggle(ProductCard product) async {
    if (state.pending.contains(product.id)) return Success(state.ids.contains(product.id));
    final wasSaved = state.ids.contains(product.id);
    final optimistic = {...state.ids};
    wasSaved ? optimistic.remove(product.id) : optimistic.add(product.id);
    emit(state.copyWith(ids: optimistic, pending: {...state.pending, product.id}));

    final result = await _repo.toggle(product.slug);
    final pending = {...state.pending}..remove(product.id);
    return result.when(
      (answer) {
        final (saved, ids) = answer;
        final items = saved
            ? [if (!state.items.any((p) => p.id == product.id)) product, ...state.items]
            : state.items.where((p) => p.id != product.id).toList();
        emit(
          state.copyWith(
            ids: ids,
            pending: pending,
            items: items,
            status: state.status.isInitial || state.status.isLoading
                ? null
                : (items.isEmpty ? BaseStatus.empty : BaseStatus.success),
          ),
        );
        return Success(saved);
      },
      (failure) {
        final reverted = {...state.ids};
        wasSaved ? reverted.add(product.id) : reverted.remove(product.id);
        emit(state.copyWith(ids: reverted, pending: pending));
        return Error(failure);
      },
    );
  }

  void reset() => emit(const WishlistState());
}
