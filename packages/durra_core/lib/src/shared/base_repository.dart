import 'package:get_it/get_it.dart';
import 'package:multiple_result/multiple_result.dart';

import '../error/failure.dart';
import '../helpers/my_logger.dart';
import '../network/network_request.dart';
import '../network/network_service.dart';

/// Where exceptions become results: the only try/catch in the data path (technique §6).
abstract class BaseRepository {
  NetworkService get network => GetIt.I<NetworkService>();

  Future<Result<T, Failure>> guard<T>(NetworkRequest request, {required T Function(dynamic json) mapper}) async {
    try {
      final data = await network.callApi<dynamic>(request);
      return Success(mapper(data));
    } catch (e, s) {
      MyLogger.error('Repository error on ${request.method.name.toUpperCase()} ${request.path}: $e', s);
      return Error(mapExceptionToFailure(e));
    }
  }
}
