import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// A list that loads page by page (history, settlements).
class PagedCubit<T> extends Cubit<PagedState<T>> {
  PagedCubit(this._fetch) : super(PagedState<T>());

  final Future<Result<Paged<T>, Failure>> Function(int page) _fetch;
  int _ticket = 0;

  @override
  void emit(PagedState<T> state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load({bool silent = false}) async {
    final ticket = ++_ticket;
    if (!silent || state.items.isEmpty) emit(state.copyWith(status: BaseStatus.loading));
    final result = await _fetch(1);
    if (ticket != _ticket) return;
    result.when(
      (page) => emit(
        PagedState<T>(
          status: page.items.isEmpty ? BaseStatus.empty : BaseStatus.success,
          items: page.items,
          page: page.currentPage,
          hasMore: page.currentPage < page.lastPage,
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

  Future<void> loadMore() async {
    if (!state.hasMore || state.loadingMore || state.status != BaseStatus.success) return;
    final ticket = _ticket;
    emit(state.copyWith(loadingMore: true));
    final result = await _fetch(state.page + 1);
    if (ticket != _ticket) return;
    result.when(
      (page) => emit(
        state.copyWith(
          items: [...state.items, ...page.items],
          page: page.currentPage,
          hasMore: page.currentPage < page.lastPage,
          loadingMore: false,
        ),
      ),
      (_) => emit(state.copyWith(loadingMore: false)),
    );
  }
}

class PagedState<T> extends Equatable {
  const PagedState({
    this.status = BaseStatus.initial,
    this.items = const [],
    this.page = 0,
    this.hasMore = false,
    this.loadingMore = false,
    this.errorMessage,
  });

  final BaseStatus status;
  final List<T> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final String? errorMessage;

  PagedState<T> copyWith({
    BaseStatus? status,
    List<T>? items,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    String? errorMessage,
  }) => PagedState<T>(
    status: status ?? this.status,
    items: items ?? this.items,
    page: page ?? this.page,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    errorMessage: errorMessage ?? this.errorMessage,
  );

  @override
  List<Object?> get props => [status, items, page, hasMore, loadingMore, errorMessage];
}
