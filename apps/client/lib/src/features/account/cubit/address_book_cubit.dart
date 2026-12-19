import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/shared/models/address_model.dart';
import '../../checkout/data/checkout_repository.dart';
import '../data/account_repository.dart';

/// Saved addresses (account/addresses.tsx). The governorates come with
/// `GET /checkout`: the API has no list of its own.
class AddressBookCubit extends Cubit<AddressBookState> {
  AddressBookCubit({AddressRepository? addresses, CheckoutRepository? checkout})
    : _repo = addresses ?? AddressRepository(),
      _checkout = checkout ?? CheckoutRepository(),
      super(const AddressBookState());

  final AddressRepository _repo;
  final CheckoutRepository _checkout;

  @override
  void emit(AddressBookState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(state.copyWith(status: BaseStatus.loading));
    final results = await Future.wait([_repo.list(), if (state.governorates.isEmpty) _checkout.load()]);
    final book = results[0] as Result<AddressBook, Failure>;
    final quote = results.length > 1 ? results[1] as Result<CheckoutData, Failure> : null;
    book.when(
      (b) => emit(
        state.copyWith(
          status: b.addresses.isEmpty ? BaseStatus.empty : BaseStatus.success,
          book: b,
          governorates: quote?.tryGetSuccess()?.governorates,
        ),
      ),
      (failure) => emit(state.copyWith(status: silent ? null : BaseStatus.error, errorMessage: failure.message)),
    );
  }

  Future<Failure?> _apply(Future<Result<AddressBook, Failure>> call, {int? busy}) async {
    emit(state.copyWith(busyId: () => busy));
    final result = await call;
    return result.when(
      (b) {
        emit(
          state.copyWith(
            book: b,
            busyId: () => null,
            status: b.addresses.isEmpty ? BaseStatus.empty : BaseStatus.success,
          ),
        );
        return null;
      },
      (failure) {
        emit(state.copyWith(busyId: () => null));
        return failure;
      },
    );
  }

  Future<Failure?> save(AddressModel address) => _apply(_repo.save(address), busy: address.id);

  Future<Failure?> makeDefault(int id) => _apply(_repo.makeDefault(id), busy: id);

  Future<Failure?> delete(int id) => _apply(_repo.delete(id), busy: id);
}

class AddressBookState extends Equatable {
  const AddressBookState({
    this.status = BaseStatus.initial,
    this.book = const AddressBook(),
    this.governorates = const [],
    this.busyId,
    this.errorMessage,
  });

  final BaseStatus status;
  final AddressBook book;
  final List<Governorate> governorates;

  /// The address being saved, made default or deleted (0 for a new one).
  final int? busyId;
  final String? errorMessage;

  AddressBookState copyWith({
    BaseStatus? status,
    AddressBook? book,
    List<Governorate>? governorates,
    int? Function()? busyId,
    String? errorMessage,
  }) => AddressBookState(
    status: status ?? this.status,
    book: book ?? this.book,
    governorates: governorates ?? this.governorates,
    busyId: busyId != null ? busyId() : this.busyId,
    errorMessage: errorMessage ?? this.errorMessage,
  );

  @override
  List<Object?> get props => [status, book, governorates, busyId, errorMessage];
}
