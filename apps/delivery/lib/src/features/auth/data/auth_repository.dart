import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';

import '../../../core/network/api_constants.dart';

/// The signed-in driver (`GET /driver/me`).
class DriverModel extends Equatable {
  const DriverModel({required this.id, required this.name, this.phone = '', this.phoneFormatted = ''});

  factory DriverModel.fromJson(Map<String, dynamic> json) {
    final phone = Json.text(json, ['phone']) ?? '';
    return DriverModel(
      id: Json.integer(json, ['id']) ?? 0,
      name: Json.text(json, ['name']) ?? '',
      phone: phone,
      phoneFormatted: Json.text(json, ['phoneFormatted']) ?? phone,
    );
  }

  final int id;
  final String name;
  final String phone;
  final String phoneFormatted;

  /// The first name, for the greeting.
  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  @override
  List<Object?> get props => [id, name, phone, phoneFormatted];
}

class DriverSession extends Equatable {
  const DriverSession({required this.token, required this.driver});

  final String token;
  final DriverModel driver;

  @override
  List<Object?> get props => [token, driver];
}

/// Sign in, sign out and `/driver/me`. Drivers can't sign up.
class AuthRepository extends BaseRepository {
  Future<Result<DriverSession, Failure>> login({required String phone, required String password}) async => guard(
    NetworkRequest(
      method: RequestMethod.post,
      path: ApiConstants.login,
      body: {'phone': phone, 'password': password, 'device_name': await DeviceName.resolve()},
    ),
    mapper: (json) {
      final map = Json.map(json);
      return DriverSession(
        token: Json.text(map, ['token']) ?? '',
        driver: DriverModel.fromJson(Json.map(map['driver'])),
      );
    },
  );

  Future<Result<DriverModel, Failure>> me() => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.me),
    mapper: (json) => DriverModel.fromJson(Json.map(Json.map(json)['data'])),
  );

  /// Ends this device's token; [deviceToken] stops its pushes (BUILD-PLAN §10).
  Future<Result<void, Failure>> logout({String? deviceToken}) => guard(
    NetworkRequest(method: RequestMethod.post, path: ApiConstants.logout, body: {'device_token': ?deviceToken}),
    mapper: (_) {},
  );
}
