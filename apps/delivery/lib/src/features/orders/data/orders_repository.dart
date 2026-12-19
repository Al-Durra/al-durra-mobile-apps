import 'package:durra_core/durra_core.dart';

import '../../../core/network/api_constants.dart';
import 'driver_order.dart';

/// The active orders and the status steps (driver handoff).
class OrdersRepository extends BaseRepository {
  static List<DriverOrder> _list(dynamic json) => Json.list(Json.map(json)['data'], DriverOrder.fromJson);

  static DriverOrder _one(dynamic json) => DriverOrder.fromJson(Json.map(Json.map(json)['data']));

  Future<Result<List<DriverOrder>, Failure>> list() => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.orders),
    mapper: _list,
  );

  Future<Result<DriverOrder, Failure>> show(String reference) => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.order(reference)),
    mapper: _one,
  );

  Future<Result<DriverOrder, Failure>> pickedUp(String reference) =>
      _step(() async => NetworkRequest(method: RequestMethod.post, path: ApiConstants.pickedUp(reference)), _one);

  Future<Result<DriverOrder, Failure>> outForDelivery(String reference) =>
      _step(() async => NetworkRequest(method: RequestMethod.post, path: ApiConstants.outForDelivery(reference)), _one);

  Future<Result<DriverOrder, Failure>> uploadPhoto(
    String reference, {
    required String path,
    void Function(int sent, int total)? onProgress,
  }) => _step(
    // A multipart file is read once: a repeat needs a new one.
    () async => NetworkRequest(
      method: RequestMethod.post,
      path: ApiConstants.photo(reference),
      body: {'photo': await MultipartFile.fromFile(path, filename: path.split('/').last)},
      isFormData: true,
      onSendProgress: onProgress,
    ),
    _one,
  );

  Future<Result<DeliveredResult, Failure>> delivered(String reference) => _step(
    () async => NetworkRequest(method: RequestMethod.post, path: ApiConstants.delivered(reference)),
    DeliveredResult.fromJson,
  );

  Future<Result<void, Failure>> failed(String reference, {required FailReason reason, String? note}) => _step(
    () async => NetworkRequest(
      method: RequestMethod.post,
      path: ApiConstants.failed(reference),
      body: {'reason': reason.wire, 'note': ?note},
    ),
    (_) {},
  );

  /// Steps are safe to repeat (BUILD-PLAN §8.3): when the answer was lost,
  /// send the same call once more. Only a second failure reaches the driver.
  Future<Result<T, Failure>> _step<T>(
    Future<NetworkRequest> Function() request,
    T Function(dynamic json) mapper,
  ) async {
    final first = await guard(await request(), mapper: mapper);
    if (first.tryGetError() is! OutcomeUnknownFailure) return first;
    MyLogger.warning('No answer on a driver step: sending it again.');
    return guard(await request(), mapper: mapper);
  }
}
