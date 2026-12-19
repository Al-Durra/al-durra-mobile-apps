import 'package:durra_core/durra_core.dart';

import '../../../../core/network/api_constants.dart';
import '../models/catalog_models.dart';

class CatalogRepository extends BaseRepository {
  Future<Result<HomeData, Failure>> home() => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.home),
    mapper: HomeData.fromJson,
  );

  Future<Result<List<CategoryModel>, Failure>> categories() => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.categories),
    mapper: (json) => Json.list(Json.map(json)['data'], CategoryModel.fromJson),
  );

  Future<Result<List<BrandModel>, Failure>> brands() => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.brands),
    mapper: (json) => Json.list(Json.map(json)['data'], BrandModel.fromJson),
  );

  Future<Result<ListingPage, Failure>> products(ProductQuery query, {int page = 1}) => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.products, queryParameters: query.toQuery(page)),
    mapper: ListingPage.fromJson,
  );

  Future<Result<ProductDetail, Failure>> product(String slug) => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.product(slug)),
    mapper: ProductDetail.fromJson,
  );

  Future<Result<Paged<Review>, Failure>> reviews(String slug, {int page = 1}) => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.productReviews(slug), queryParameters: {'page': page}),
    mapper: (json) => Paged.fromJson(json, Review.fromJson),
  );

  Future<Result<MyReview, Failure>> saveReview(
    String slug, {
    required int rating,
    required String title,
    required String body,
  }) => guard(
    NetworkRequest(
      method: RequestMethod.put,
      path: ApiConstants.productReview(slug),
      body: {'rating': rating, 'title': title, 'body': body},
    ),
    mapper: (json) => MyReview.fromJson(Json.data(json)),
  );
}
