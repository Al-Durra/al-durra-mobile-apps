part of 'checkout_cubit.dart';

class CheckoutState extends Equatable {
  const CheckoutState({
    this.status = BaseStatus.initial,
    this.data,
    this.addressId,
    this.governorateId,
    this.quotedGovernorateId,
    this.payment = 'cod',
    this.saveAddress = true,
    this.quoteStatus = BaseStatus.initial,
    this.placeStatus = BaseStatus.initial,
    this.failure,
    this.fieldErrors = const {},
    this.needsPhone = false,
    this.errorMessage,
  });

  /// Rules that mean "the shop changed under you": quote again and stay.
  static const changedCodes = ['checkout.stockChanged', 'checkout.promoUnavailable', 'checkout.governorateUnavailable'];

  final BaseStatus status;
  final CheckoutData? data;

  /// The saved address in use, or null for the new-address form.
  final int? addressId;

  /// The governorate picked on the new-address form.
  final int? governorateId;
  final int? quotedGovernorateId;
  final String payment;
  final bool saveAddress;
  final BaseStatus quoteStatus;
  final BaseStatus placeStatus;

  /// The last failure of placing the order (field errors show on the form).
  final Failure? failure;

  /// Field errors of the last attempt, cleared field by field as the customer types.
  final Map<String, List<String>> fieldErrors;

  /// `phone.unverified`: the account must confirm a mobile number first.
  final bool needsPhone;
  final String? errorMessage;

  bool get usingNewAddress => addressId == null;

  AddressModel? get address => data?.addresses.where((a) => a.id == addressId).firstOrNull;

  /// The governorate the summary is quoted for.
  Governorate? get governorate {
    final id = usingNewAddress ? governorateId : address?.governorateId;
    return data?.governorates.where((g) => g.id == id).firstOrNull;
  }

  bool get placing => placeStatus.isLoading;

  CheckoutState copyWith({
    BaseStatus? status,
    CheckoutData? data,
    int? Function()? addressId,
    int? Function()? governorateId,
    int? Function()? quotedGovernorateId,
    String? payment,
    bool? saveAddress,
    BaseStatus? quoteStatus,
    BaseStatus? placeStatus,
    Failure? Function()? failure,
    Map<String, List<String>>? fieldErrors,
    bool? needsPhone,
    String? errorMessage,
  }) => CheckoutState(
    status: status ?? this.status,
    data: data ?? this.data,
    addressId: addressId != null ? addressId() : this.addressId,
    governorateId: governorateId != null ? governorateId() : this.governorateId,
    quotedGovernorateId: quotedGovernorateId != null ? quotedGovernorateId() : this.quotedGovernorateId,
    payment: payment ?? this.payment,
    saveAddress: saveAddress ?? this.saveAddress,
    quoteStatus: quoteStatus ?? this.quoteStatus,
    placeStatus: placeStatus ?? this.placeStatus,
    failure: failure != null ? failure() : this.failure,
    fieldErrors: fieldErrors ?? this.fieldErrors,
    needsPhone: needsPhone ?? this.needsPhone,
    errorMessage: errorMessage ?? this.errorMessage,
  );

  @override
  List<Object?> get props => [
    status,
    data,
    addressId,
    governorateId,
    quotedGovernorateId,
    payment,
    saveAddress,
    quoteStatus,
    placeStatus,
    failure,
    fieldErrors,
    needsPhone,
    errorMessage,
  ];
}
