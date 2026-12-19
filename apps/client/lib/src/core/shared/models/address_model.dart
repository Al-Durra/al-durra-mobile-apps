import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';

/// AddressResource: a saved address (account address book and checkout).
class AddressModel extends Equatable {
  const AddressModel({
    required this.id,
    this.label,
    required this.recipient,
    required this.phone,
    this.phoneCountry = 'EG',
    this.phoneNumber = '',
    required this.governorateId,
    this.governorate = '',
    required this.city,
    required this.street,
    this.building,
    this.notes,
    this.isDefault = false,
    this.latitude,
    this.longitude,
  });

  factory AddressModel.fromJson(Map<String, dynamic> json) {
    final parts = Json.map(json['phoneParts']);
    return AddressModel(
      id: Json.integer(json, ['id']) ?? 0,
      label: Json.text(json, ['label']),
      recipient: Json.text(json, ['recipient']) ?? '',
      phone: Json.text(json, ['phone']) ?? '',
      phoneCountry: Json.text(parts, ['country']) ?? 'EG',
      phoneNumber: Json.text(parts, ['number']) ?? '',
      governorateId: Json.integer(json, ['governorateId']) ?? 0,
      governorate: Json.text(json, ['governorate']) ?? '',
      city: Json.text(json, ['city']) ?? '',
      street: Json.text(json, ['street']) ?? '',
      building: Json.text(json, ['building']),
      notes: Json.text(json, ['notes']),
      isDefault: Json.boolean(json, ['isDefault']),
      latitude: Json.decimal(json, ['latitude']),
      longitude: Json.decimal(json, ['longitude']),
    );
  }

  final int id;
  final String? label;
  final String recipient;

  /// Formatted for display.
  final String phone;
  final String phoneCountry;
  final String phoneNumber;
  final int governorateId;
  final String governorate;
  final String city;
  final String street;
  final String? building;
  final String? notes;
  final bool isDefault;
  final double? latitude;
  final double? longitude;

  String get phoneE164 => Phone.toE164(phoneNumber, country: phoneCountry) ?? phone.replaceAll(' ', '');

  /// "Street, building · City, Governorate".
  String get oneLine => [
    [street, ?building].where((s) => s.trim().isNotEmpty).join('، '),
    [city, governorate].where((s) => s.trim().isNotEmpty).join('، '),
  ].where((s) => s.isNotEmpty).join(' · ');

  /// The body the address calls and checkout take.
  Map<String, dynamic> toBody() => {
    'label': label,
    'recipient': recipient,
    'phone': phoneE164,
    'governorate_id': governorateId,
    'city': city,
    'street': street,
    'building': building,
    'notes': notes,
    'is_default': isDefault,
    if (latitude != null && longitude != null) ...{'latitude': latitude, 'longitude': longitude},
  };

  @override
  List<Object?> get props => [
    id,
    label,
    recipient,
    phone,
    governorateId,
    city,
    street,
    building,
    notes,
    isDefault,
    latitude,
    longitude,
  ];
}

/// GovernorateResource.
class Governorate extends Equatable {
  const Governorate({
    required this.id,
    required this.name,
    required this.fee,
    required this.minDays,
    required this.maxDays,
  });

  factory Governorate.fromJson(Map<String, dynamic> json) => Governorate(
    id: Json.integer(json, ['id']) ?? 0,
    name: Json.text(json, ['name']) ?? '',
    fee: Json.money(json, ['fee']),
    minDays: Json.integer(json, ['minDays']) ?? 1,
    maxDays: Json.integer(json, ['maxDays']) ?? 3,
  );

  final int id;
  final String name;
  final int fee;
  final int minDays;
  final int maxDays;

  @override
  List<Object?> get props => [id, name, fee, minDays, maxDays];
}
