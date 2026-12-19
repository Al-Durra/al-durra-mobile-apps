import 'package:durra_core/durra_core.dart';

import '../../../core/network/api_constants.dart';
import '../../cart/data/models/cart_model.dart';
import 'order_models.dart';

class OrdersRepository extends BaseRepository {
  Future<Result<Paged<OrderSummary>, Failure>> list({int page = 1}) => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.orders, queryParameters: {'page': page}),
    mapper: (json) => Paged.fromJson(json, OrderSummary.fromJson),
  );

  Future<Result<OrderModel, Failure>> show(String reference) => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.order(reference)),
    mapper: (json) => OrderModel.fromJson(Json.data(json)),
  );

  Future<Result<OrderModel, Failure>> cancel(String reference) => guard(
    NetworkRequest(method: RequestMethod.post, path: ApiConstants.orderCancel(reference)),
    mapper: (json) => OrderModel.fromJson(Json.data(json)),
  );

  Future<Result<ReorderResult, Failure>> reorder(String reference) => guard(
    NetworkRequest(method: RequestMethod.post, path: ApiConstants.orderReorder(reference)),
    mapper: ReorderResult.fromJson,
  );
}
