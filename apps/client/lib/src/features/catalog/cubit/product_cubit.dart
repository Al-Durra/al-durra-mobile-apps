import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/models/catalog_models.dart';
import '../data/repositories/catalog_repository.dart';

part 'product_state.dart';

/// The product page: the product (with the signed-in customer's review form)
/// and the newest reviews.
class ProductCubit extends Cubit<ProductState> {
  ProductCubit({required this.slug, ProductDetail? preview, CatalogRepository? repository})
    : _repo = repository ?? CatalogRepository(),
      super(ProductState(product: preview));

  final CatalogRepository _repo;
  final String slug;

  @override
  void emit(ProductState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(state.copyWith(status: BaseStatus.loading));
    final results = await Future.wait([_repo.product(slug), _repo.reviews(slug)]);
    final product = results[0] as Result<ProductDetail, Failure>;
    final reviews = results[1] as Result<Paged<Review>, Failure>;
    product.when(
      (detail) {
        final selected = detail.variants.any((v) => v.id == state.variantId)
            ? state.variantId
            : detail.defaultVariant?.id;
        final page = reviews.tryGetSuccess();
        emit(
          state.copyWith(
            status: BaseStatus.success,
            product: detail,
            variantId: selected,
            reviews: page?.items ?? const [],
            reviewTotal: page?.total ?? detail.reviewCount,
            quantity: 1,
          ),
        );
      },
      (failure) => emit(
        state.copyWith(
          status: silent && state.isLoaded ? null : BaseStatus.error,
          errorMessage: failure.message,
          notFound: failure is NotFoundFailure,
        ),
      ),
    );
  }

  void selectVariant(int id) => emit(state.copyWith(variantId: id, quantity: 1));

  void setQuantity(int value) {
    final max = state.maxQuantity;
    emit(state.copyWith(quantity: value.clamp(1, max < 1 ? 1 : max)));
  }

  /// After the review sheet saved: the form now carries the customer's review.
  void reviewSaved(MyReview review) {
    final product = state.product;
    if (product == null) return;
    emit(state.copyWith(product: product.withReviewForm(ReviewForm(canWrite: true, mine: review))));
  }
}
