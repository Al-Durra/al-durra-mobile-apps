import 'package:durra_core/durra_core.dart';

import '../network/api_constants.dart';

/// `POST /driver/me/devices` (push handoff): after sign-in and on every new token.
class DevicesRepository extends BaseRepository {
  Future<Result<void, Failure>> register({required String token, required String platform}) => guard(
    NetworkRequest(
      method: RequestMethod.post,
      path: ApiConstants.devices,
      body: {'token': token, 'platform': platform},
    ),
    mapper: (_) {},
  );
}
