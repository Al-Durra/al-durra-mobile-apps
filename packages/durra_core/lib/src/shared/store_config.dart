import 'package:equatable/equatable.dart';

import '../helpers/json_parse.dart';

/// The store's public details, from `GET /config` → `store`.
class StoreInfo extends Equatable {
  const StoreInfo({
    required this.name,
    required this.hotline,
    required this.whatsapp,
    required this.email,
    required this.paymentMethods,
    required this.freeShippingThreshold,
  });

  factory StoreInfo.fromJson(Map<String, dynamic> json) => StoreInfo(
    name: Json.text(json, ['name']) ?? '',
    hotline: Json.text(json, ['hotline']),
    whatsapp: Json.text(json, ['whatsapp']),
    email: Json.text(json, ['email']),
    paymentMethods: Json.strings(json['paymentMethods']),
    freeShippingThreshold: Json.moneyOrNull(json, ['freeShippingThreshold']),
  );

  static const empty = StoreInfo(
    name: '',
    hotline: null,
    whatsapp: null,
    email: null,
    paymentMethods: [],
    freeShippingThreshold: null,
  );

  final String name;
  final String? hotline;
  final String? whatsapp;
  final String? email;
  final List<String> paymentMethods;
  final int? freeShippingThreshold;

  @override
  List<Object?> get props => [name, hotline, whatsapp, email, paymentMethods, freeShippingThreshold];
}

/// `GET /config` and `GET /driver/config` (handoffs "App").
class AppConfig extends Equatable {
  const AppConfig({
    required this.updateRequired,
    required this.storeUrl,
    required this.store,
    required this.signInMethods,
  });

  factory AppConfig.fromJson(dynamic raw, {required String platform}) {
    final json = Json.map(raw);
    final urls = Json.map(json['storeUrl']);
    return AppConfig(
      updateRequired: Json.boolean(json, ['updateRequired']),
      storeUrl: Json.text(urls, [platform]),
      store: StoreInfo.fromJson(Json.map(json['store'])),
      signInMethods: Json.strings(json['signInMethods']),
    );
  }

  static const empty = AppConfig(
    updateRequired: false,
    storeUrl: null,
    store: StoreInfo.empty,
    signInMethods: ['password'],
  );

  final bool updateRequired;
  final String? storeUrl;
  final StoreInfo store;
  final List<String> signInMethods;

  bool get hasGoogle => signInMethods.contains('google');
  bool get hasApple => signInMethods.contains('apple');

  @override
  List<Object?> get props => [updateRequired, storeUrl, store, signInMethods];
}
