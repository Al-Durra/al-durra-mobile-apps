import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';

import '../../../core/helpers/identity_proof.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/shared/models/address_model.dart';
import '../../../core/shared/models/user_model.dart';

/// `/me/*` and `/addresses` (handoff "Account").
class AccountRepository extends BaseRepository {
  UserModel _user(dynamic json) => UserModel.fromJson(Json.data(json));

  static void _none(dynamic _) {}

  Future<Result<UserModel, Failure>> updateProfile({String? name, String? locale}) => guard(
    NetworkRequest(method: RequestMethod.patch, path: ApiConstants.me, body: {'name': ?name, 'locale': ?locale}),
    mapper: _user,
  );

  /// [proof] only when the account's phone is already verified.
  Future<Result<UserModel, Failure>> setPhone({
    required String phone,
    required String verificationToken,
    IdentityProof? proof,
  }) => guard(
    NetworkRequest(
      method: RequestMethod.put,
      path: ApiConstants.mePhone,
      body: {'phone': phone, 'verification_token': verificationToken, ...?proof?.body},
    ),
    mapper: _user,
  );

  Future<Result<UserModel, Failure>> changeEmail(String email, {required IdentityProof proof}) => guard(
    NetworkRequest(method: RequestMethod.put, path: ApiConstants.meEmail, body: {'email': email, ...proof.body}),
    mapper: _user,
  );

  /// Drops the address waiting in `pendingEmail`.
  Future<Result<void, Failure>> cancelPendingEmail() => guard(
    NetworkRequest(method: RequestMethod.delete, path: ApiConstants.mePendingEmail),
    mapper: _none,
  );

  Future<Result<void, Failure>> resendEmailVerification() => guard(
    NetworkRequest(method: RequestMethod.post, path: ApiConstants.meEmailVerification),
    mapper: _none,
  );

  Future<Result<void, Failure>> changePassword({required String current, required String password}) => guard(
    NetworkRequest(
      method: RequestMethod.put,
      path: ApiConstants.mePassword,
      body: {'current_password': current, 'password': password, 'password_confirmation': password},
    ),
    mapper: _none,
  );

  Future<Result<void, Failure>> setFirstPassword({required String password, required String verificationToken}) =>
      guard(
        NetworkRequest(
          method: RequestMethod.put,
          path: ApiConstants.meFirstPassword,
          body: {'password': password, 'password_confirmation': password, 'verification_token': verificationToken},
        ),
        mapper: _none,
      );

  Future<Result<void, Failure>> deleteAccount({String? password, String? verificationToken, SecondFactor? factor}) =>
      guard(
        NetworkRequest(
          method: RequestMethod.delete,
          path: ApiConstants.me,
          body: {'password': ?password, 'verification_token': ?verificationToken, ...?factor?.body},
        ),
        mapper: _none,
      );
}

/// `{"data": [...], "limit": 10}`: the whole list, default first.
class AddressBook extends Equatable {
  const AddressBook({this.addresses = const [], this.limit = 10});

  factory AddressBook.fromJson(dynamic raw) {
    final json = Json.map(raw);
    final list = Json.list(json['data'], AddressModel.fromJson)
      ..sort((a, b) => (b.isDefault ? 1 : 0) - (a.isDefault ? 1 : 0));
    return AddressBook(addresses: list, limit: Json.integer(json, ['limit']) ?? 10);
  }

  final List<AddressModel> addresses;
  final int limit;

  bool get full => addresses.length >= limit;

  @override
  List<Object?> get props => [addresses, limit];
}

class AddressRepository extends BaseRepository {
  Future<Result<AddressBook, Failure>> list() => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.addresses),
    mapper: AddressBook.fromJson,
  );

  Future<Result<AddressBook, Failure>> save(AddressModel address) => guard(
    NetworkRequest(
      method: address.id == 0 ? RequestMethod.post : RequestMethod.put,
      path: address.id == 0 ? ApiConstants.addresses : ApiConstants.address(address.id),
      body: address.toBody(),
    ),
    mapper: AddressBook.fromJson,
  );

  Future<Result<AddressBook, Failure>> makeDefault(int id) => guard(
    NetworkRequest(method: RequestMethod.post, path: ApiConstants.addressDefault(id)),
    mapper: AddressBook.fromJson,
  );

  Future<Result<AddressBook, Failure>> delete(int id) => guard(
    NetworkRequest(method: RequestMethod.delete, path: ApiConstants.address(id)),
    mapper: AddressBook.fromJson,
  );
}
