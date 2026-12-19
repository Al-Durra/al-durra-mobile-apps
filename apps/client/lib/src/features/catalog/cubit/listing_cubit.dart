import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/shared/models/product_card.dart';
import '../data/models/catalog_models.dart';
import '../data/repositories/catalog_repository.dart';

part 'listing_state.dart';

/// One listing: the shop, a category, a brand or a search (BUILD-PLAN §7.2).
/// Only the newest query's answer is drawn (technique §14.10).
class ListingCubit extends Cubit<ListingState> {
  ListingCubit({ProductQuery query = const ProductQuery(), CatalogRepository? repository})
    : _repo = repository ?? CatalogRepository(),
      super(ListingState(query: query));

  final CatalogRepository _repo;
  int _generation = 0;

  @override
  void emit(ListingState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load({ProductQuery? query, bool silent = false}) async {
    final generation = ++_generation;
    final q = query ?? state.query;
    emit(state.copyWith(query: q, status: silent ? null : BaseStatus.loading, moreStatus: BaseStatus.initial));
    final result = await _repo.products(q);
    if (generation != _generation) return;
    result.when(
      (page) => emit(
        state.copyWith(
          status: page.page.items.isEmpty ? BaseStatus.empty : BaseStatus.success,
          items: page.page.items,
          page: page.page.currentPage,
          hasMore: page.page.hasMore,
          total: page.page.total,
          facets: page.facets,
          appliedSort: page.sort,
          loadId: generation,
        ),
      ),
      (failure) => emit(
        state.copyWith(
          status: silent && state.items.isNotEmpty ? null : BaseStatus.error,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  /// The next page, at the end of the grid.
  Future<void> loadMore() async {
    if (!state.hasMore || state.moreStatus.isLoading || !state.status.isSuccess) return;
    final generation = _generation;
    emit(state.copyWith(moreStatus: BaseStatus.loading));
    final result = await _repo.products(state.query, page: state.page + 1);
    if (generation != _generation) return;
    result.when(
      (page) => emit(
        state.copyWith(
          moreStatus: BaseStatus.success,
          items: [...state.items, ...page.page.items],
          page: page.page.currentPage,
          hasMore: page.page.hasMore,
        ),
      ),
      (failure) => emit(state.copyWith(moreStatus: BaseStatus.error, errorMessage: failure.message)),
    );
  }

  void apply(ProductQuery query) {
    if (query == state.query) return;
    load(query: query);
  }

  void clearFilters() => apply(state.query.cleared());
}
