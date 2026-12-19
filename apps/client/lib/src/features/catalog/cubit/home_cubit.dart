import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/models/catalog_models.dart';
import '../data/repositories/catalog_repository.dart';

part 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit({CatalogRepository? repository}) : _repo = repository ?? CatalogRepository(), super(const HomeState());

  final CatalogRepository _repo;

  @override
  void emit(HomeState state) {
    if (!isClosed) super.emit(state);
  }

  /// [silent] keeps the page on screen (pull to refresh).
  Future<void> load({bool silent = false}) async {
    if (!silent) emit(state.copyWith(status: BaseStatus.loading));
    final result = await _repo.home();
    result.when(
      (data) => emit(state.copyWith(status: BaseStatus.success, data: data)),
      (failure) => emit(
        state.copyWith(status: silent && state.data != null ? null : BaseStatus.error, errorMessage: failure.message),
      ),
    );
  }
}
