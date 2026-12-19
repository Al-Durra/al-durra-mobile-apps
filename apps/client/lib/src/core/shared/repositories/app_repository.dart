import 'package:durra_core/durra_core.dart';

import '../../network/api_constants.dart';

/// `GET /config` and `POST /guest-token`.
class AppRepository extends BaseRepository {
  Future<Result<AppConfig, Failure>> config({required String platform}) => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.config),
    mapper: (json) => AppConfig.fromJson(json, platform: platform),
  );

  Future<Result<String, Failure>> guestToken() => guard(
    NetworkRequest(method: RequestMethod.post, path: ApiConstants.guestToken),
    mapper: (json) => Json.text(Json.map(json), ['token']) ?? '',
  );
}
