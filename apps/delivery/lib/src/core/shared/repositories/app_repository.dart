import 'package:durra_core/durra_core.dart';

import '../../network/api_constants.dart';

/// `GET /driver/config`: no token, no version check.
class AppRepository extends BaseRepository {
  Future<Result<AppConfig, Failure>> config({required String platform}) => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.config),
    mapper: (json) => AppConfig.fromJson(json, platform: platform),
  );
}
