import 'package:durra_core/durra_core.dart';

import '../../../../core/network/api_constants.dart';
import '../models/cart_model.dart';

class CartRepository extends BaseRepository {
  Future<Result<CartModel, Failure>> load() => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.cart),
    mapper: CartModel.fromJson,
  );

  Future<Result<CartModel, Failure>> add(int variantId, {int quantity = 1}) => guard(
    NetworkRequest(
      method: RequestMethod.post,
      path: ApiConstants.cartItems,
      body: {'variant_id': variantId, 'quantity': quantity},
    ),
    mapper: CartModel.fromJson,
  );

  Future<Result<CartModel, Failure>> update(int lineId, int quantity) => guard(
    NetworkRequest(method: RequestMethod.patch, path: ApiConstants.cartItem(lineId), body: {'quantity': quantity}),
    mapper: CartModel.fromJson,
  );

  Future<Result<CartModel, Failure>> remove(int lineId) => guard(
    NetworkRequest(method: RequestMethod.delete, path: ApiConstants.cartItem(lineId)),
    mapper: CartModel.fromJson,
  );

  Future<Result<CartModel, Failure>> applyPromotion(String code) => guard(
    NetworkRequest(method: RequestMethod.post, path: ApiConstants.cartPromotion, body: {'code': code}),
    mapper: CartModel.fromJson,
  );

  Future<Result<CartModel, Failure>> removePromotion() => guard(
    NetworkRequest(method: RequestMethod.delete, path: ApiConstants.cartPromotion),
    mapper: CartModel.fromJson,
  );
}
