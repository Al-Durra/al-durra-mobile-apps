import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Whether the phone has a network at all (wifi, mobile, ethernet, VPN).
/// A hint for the UI only: a request can still fail while "online".
abstract interface class NetworkStatus {
  Future<bool> get isOnline;
  Stream<bool> get changes;
}

/// The real one, on `connectivity_plus`.
class DeviceNetworkStatus implements NetworkStatus {
  DeviceNetworkStatus({Connectivity? connectivity}) : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  static bool _online(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none && r != ConnectivityResult.bluetooth);

  @override
  Future<bool> get isOnline async {
    try {
      return _online(await _connectivity.checkConnectivity());
    } on Object {
      return true; // no plugin (tests, desktop): never block the driver
    }
  }

  @override
  Stream<bool> get changes => _connectivity.onConnectivityChanged.map(_online).distinct();
}

/// Tests and fixtures: online until told otherwise.
class FakeNetworkStatus implements NetworkStatus {
  FakeNetworkStatus({this._online = true});

  bool _online;
  final _controller = StreamController<bool>.broadcast();

  void set(bool online) {
    _online = online;
    _controller.add(online);
  }

  @override
  Future<bool> get isOnline async => _online;

  @override
  Stream<bool> get changes => _controller.stream;
}
