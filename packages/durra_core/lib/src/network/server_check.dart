import '../error/exceptions.dart';
import 'api_hooks.dart';
import 'dio_service.dart';
import 'network_request.dart';

enum ServerCheck {
  ok,

  /// Nothing answered, or the tunnel is up with no server behind it.
  unreachable,

  /// Something answered, but not the Al Durra API.
  notDurra,
}

/// Asks [address] for its public config before the app switches to it.
/// No token is sent: the address may have come from any QR code.
Future<ServerCheck> checkServer(String address, {required String configPath}) async {
  final network = DioService(
    baseUrl: address,
    hooks: ApiHooks(locale: () => 'en'),
  );
  try {
    final body = await network.callApi<dynamic>(NetworkRequest(method: RequestMethod.get, path: configPath));
    return body is Map && body['store'] is Map && body['minVersion'] is Map ? ServerCheck.ok : ServerCheck.notDurra;
  } on NoInternetConnectionException {
    return ServerCheck.unreachable;
  } on InternalServerErrorException {
    return ServerCheck.unreachable; // Cloudflare answers 530 for a closed tunnel
  } on Object {
    return ServerCheck.notDurra;
  }
}
