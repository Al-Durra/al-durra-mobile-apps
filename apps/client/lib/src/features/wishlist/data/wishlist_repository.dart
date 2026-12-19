import 'package:durra_core/durra_core.dart';

import '../../../core/network/api_constants.dart';
import '../../../core/shared/models/product_card.dart';

/// `GET /wishlist` → `{data, productIds}`.
class WishlistData {
  const WishlistData({required this.items, required this.ids});

  factory WishlistData.fromJson(dynamic raw) {
    final json = Json.map(raw);
    return WishlistData(items: Json.list(json['data'], ProductCard.fromJson), ids: _ids(json['productIds']));
  }

  final List<ProductCard> items;
  final Set<int> ids;
}

Set<int> _ids(dynamic raw) => {for (final v in raw is List ? raw : const []) ?Json.intOrNull(v)};

class WishlistRepository extends BaseRepository {
  Future<Result<WishlistData, Failure>> load() => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.wishlist),
    mapper: WishlistData.fromJson,
  );

  /// Toggles; answers `(saved, productIds)`.
  Future<Result<(bool, Set<int>), Failure>> toggle(String slug) => guard(
    NetworkRequest(method: RequestMethod.post, path: ApiConstants.wishlistToggle(slug)),
    mapper: (raw) {
      final json = Json.map(raw);
      return (Json.boolean(json, ['saved']), _ids(json['productIds']));
    },
  );
}
