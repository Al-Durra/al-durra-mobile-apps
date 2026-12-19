import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/models/catalog_models.dart';
import '../data/repositories/catalog_repository.dart';

/// `GET /brands` and `GET /categories`, for the brands page and the shop's department chips.
class BrandsState extends Equatable {
  const BrandsState({
    this.status = BaseStatus.initial,
    this.brands = const [],
    this.categories = const [],
    this.errorMessage,
  });

  final BaseStatus status;
  final List<BrandModel> brands;
  final List<CategoryModel> categories;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, brands, categories, errorMessage];
}

class BrandsCubit extends Cubit<BrandsState> {
  BrandsCubit({CatalogRepository? repository}) : _repo = repository ?? CatalogRepository(), super(const BrandsState());

  final CatalogRepository _repo;

  @override
  void emit(BrandsState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(BrandsState(status: BaseStatus.loading, brands: state.brands, categories: state.categories));
    final results = await Future.wait([_repo.brands(), _repo.categories()]);
    final brands = results[0] as Result<List<BrandModel>, Failure>;
    final categories = results[1] as Result<List<CategoryModel>, Failure>;
    final failure = brands.tryGetError() ?? categories.tryGetError();
    if (failure != null) {
      emit(
        BrandsState(
          status: BaseStatus.error,
          brands: state.brands,
          categories: state.categories,
          errorMessage: failure.message,
        ),
      );
      return;
    }
    final list = brands.tryGetSuccess()!;
    emit(
      BrandsState(
        status: list.isEmpty ? BaseStatus.empty : BaseStatus.success,
        brands: list,
        categories: categories.tryGetSuccess()!,
      ),
    );
  }
}
