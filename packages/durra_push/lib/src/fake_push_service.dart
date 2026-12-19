import 'dart:async';

import 'push_message.dart';
import 'push_service.dart';

/// Tests and demos: pushes are sent by hand.
class FakePushService implements PushService {
  FakePushService({this._token = 'fake-fcm-token', this.grant = true});

  String? _token;
  final bool grant;
  final _refresh = StreamController<String>.broadcast();
  final _foreground = StreamController<PushMessage>.broadcast();
  final _opened = StreamController<PushMessage>.broadcast();
  PushMessage? launchedWith;
  int permissionRequests = 0;

  void receive(PushMessage message) => _foreground.add(message);
  void tap(PushMessage message) => _opened.add(message);

  void rotateToken(String token) {
    _token = token;
    _refresh.add(token);
  }

  @override
  bool get enabled => true;
  @override
  String get platform => 'android';
  @override
  Future<void> start() async {}
  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return grant;
  }

  @override
  Future<String?> token() async => _token;
  @override
  Stream<String> get tokenRefresh => _refresh.stream;
  @override
  Stream<PushMessage> get foreground => _foreground.stream;
  @override
  Stream<PushMessage> get opened => _opened.stream;
  @override
  Future<PushMessage?> initialMessage() async {
    final m = launchedWith;
    launchedWith = null;
    return m;
  }
}
