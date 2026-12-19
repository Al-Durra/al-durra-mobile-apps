import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'push_message.dart';

/// Push, as the apps see it (BUILD-PLAN §10). [DisabledPushService] when
/// `FIREBASE_ENABLED` is off, so nothing else changes.
abstract interface class PushService {
  bool get enabled;

  Future<void> start();

  /// Asks the OS (iOS, Android 13+). Call after the explanation sheet, never at launch.
  Future<bool> requestPermission();

  Future<String?> token();
  Stream<String> get tokenRefresh;

  /// Pushes that arrive while the app is open.
  Stream<PushMessage> get foreground;

  /// Taps on a push while the app was in the background.
  Stream<PushMessage> get opened;

  /// The push that launched the app from terminated, once.
  Future<PushMessage?> initialMessage();

  String get platform;
}

class DisabledPushService implements PushService {
  const DisabledPushService();

  @override
  bool get enabled => false;
  @override
  Future<void> start() async {}
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<String?> token() async => null;
  @override
  Stream<String> get tokenRefresh => const Stream.empty();
  @override
  Stream<PushMessage> get foreground => const Stream.empty();
  @override
  Stream<PushMessage> get opened => const Stream.empty();
  @override
  Future<PushMessage?> initialMessage() async => null;
  @override
  String get platform => Platform.isIOS ? 'ios' : 'android';
}

/// An Android channel (BUILD-PLAN §10: `orders` default, `driver_urgent` high).
class PushChannel {
  const PushChannel(this.id, this.name, {this.urgent = false});

  final String id;
  final String name;
  final bool urgent;

  static const orders = PushChannel('orders', 'Orders');
  static const driverUrgent = PushChannel('driver_urgent', 'Urgent order changes', urgent: true);
}

/// FCM + local notification channels. Needs the platform Firebase config
/// (`google-services.json`, `GoogleService-Info.plist`), never committed.
class FirebasePushService implements PushService {
  FirebasePushService({this.channels = const [PushChannel.orders]});

  final List<PushChannel> channels;
  bool _started = false;

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  static PushMessage _map(RemoteMessage m) =>
      PushMessage.fromData(m.data, title: m.notification?.title, body: m.notification?.body);

  @override
  bool get enabled => true;

  @override
  String get platform => Platform.isIOS ? 'ios' : 'android';

  @override
  Future<void> start() async {
    if (_started) return;
    _started = true;
    await Firebase.initializeApp();
    // The app shows its own in-app card in the foreground (6.3 L, the customer toast).
    await _fcm.setForegroundNotificationPresentationOptions();
    if (!kIsWeb && Platform.isAndroid) {
      final android = FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      for (final c in channels) {
        await android?.createNotificationChannel(
          AndroidNotificationChannel(
            c.id,
            c.name,
            importance: c.urgent ? Importance.high : Importance.defaultImportance,
          ),
        );
      }
    }
  }

  @override
  Future<bool> requestPermission() async {
    final settings = await _fcm.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<String?> token() async {
    try {
      if (Platform.isIOS && await _fcm.getAPNSToken() == null) return null;
      // The API takes FCM registration tokens (push handoff), not installation IDs.
      // ignore: deprecated_member_use
      return await _fcm.getToken();
    } on Object {
      return null;
    }
  }

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenRefresh => _fcm.onTokenRefresh;

  @override
  Stream<PushMessage> get foreground => FirebaseMessaging.onMessage.map(_map);

  @override
  Stream<PushMessage> get opened => FirebaseMessaging.onMessageOpenedApp.map(_map);

  @override
  Future<PushMessage?> initialMessage() async {
    final m = await _fcm.getInitialMessage();
    return m == null ? null : _map(m);
  }
}
