import 'network_request.dart';

/// Features depend on this, never on Dio (technique §5.1).
abstract interface class NetworkService {
  Future<Model> callApi<Model>(NetworkRequest networkRequest, {Model Function(dynamic json)? mapper});

  void setToken(String token);
  void removeToken();
  bool get hasToken;
  void setBaseUrl(String baseUrl);
  String get baseUrl;
}
