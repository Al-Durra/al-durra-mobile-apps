import 'package:phone_numbers_parser/phone_numbers_parser.dart';

import 'amount_input.dart';

/// A country the phone field offers: ISO code, dial code and its name in both languages.
class PhoneCountry {
  const PhoneCountry(this.iso, this.dial, this.nameEn, this.nameAr);
  final String iso;
  final String dial;
  final String nameEn;
  final String nameAr;

  String name(String locale) => locale == 'ar' ? nameAr : nameEn;

  /// Matches the name (either language), ISO code or dial code: "egy", "eg", "20", "+20".
  bool matches(String query) {
    final q = latinDigits(query).trim().toLowerCase().replaceFirst('+', '');
    if (q.isEmpty) return true;
    return iso.toLowerCase().startsWith(q) ||
        dial.startsWith(q) ||
        nameEn.toLowerCase().contains(q) ||
        nameAr.contains(query.trim());
  }
}

/// E.164 phone numbers (the API's only phone format), built on the device with
/// libphonenumber's metadata, like the website builds them on the server.
class Phone {
  Phone._();

  static const defaultCountry = 'EG';

  /// The store's customers: Egypt first, then the region, then common abroad.
  static const countries = <PhoneCountry>[
    PhoneCountry('EG', '20', 'Egypt', 'مصر'),
    PhoneCountry('SA', '966', 'Saudi Arabia', 'السعودية'),
    PhoneCountry('AE', '971', 'United Arab Emirates', 'الإمارات'),
    PhoneCountry('KW', '965', 'Kuwait', 'الكويت'),
    PhoneCountry('QA', '974', 'Qatar', 'قطر'),
    PhoneCountry('BH', '973', 'Bahrain', 'البحرين'),
    PhoneCountry('OM', '968', 'Oman', 'عُمان'),
    PhoneCountry('JO', '962', 'Jordan', 'الأردن'),
    PhoneCountry('LB', '961', 'Lebanon', 'لبنان'),
    PhoneCountry('IQ', '964', 'Iraq', 'العراق'),
    PhoneCountry('SY', '963', 'Syria', 'سوريا'),
    PhoneCountry('PS', '970', 'Palestine', 'فلسطين'),
    PhoneCountry('LY', '218', 'Libya', 'ليبيا'),
    PhoneCountry('SD', '249', 'Sudan', 'السودان'),
    PhoneCountry('TN', '216', 'Tunisia', 'تونس'),
    PhoneCountry('DZ', '213', 'Algeria', 'الجزائر'),
    PhoneCountry('MA', '212', 'Morocco', 'المغرب'),
    PhoneCountry('YE', '967', 'Yemen', 'اليمن'),
    PhoneCountry('TR', '90', 'Türkiye', 'تركيا'),
    PhoneCountry('GB', '44', 'United Kingdom', 'المملكة المتحدة'),
    PhoneCountry('DE', '49', 'Germany', 'ألمانيا'),
    PhoneCountry('FR', '33', 'France', 'فرنسا'),
    PhoneCountry('IT', '39', 'Italy', 'إيطاليا'),
    PhoneCountry('US', '1', 'United States', 'الولايات المتحدة'),
    PhoneCountry('CA', '1', 'Canada', 'كندا'),
  ];

  static PhoneCountry country(String iso) => countries.firstWhere((c) => c.iso == iso, orElse: () => countries.first);

  static IsoCode? _iso(String iso) {
    for (final code in IsoCode.values) {
      if (code.name == iso) return code;
    }
    return null;
  }

  /// `+201001234567` for a valid mobile number, or null.
  ///
  /// [number] is what was typed, in any digits, with or without the trunk `0`
  /// or a leading `+…`.
  static String? toE164(String number, {String country = defaultCountry}) {
    final raw = latinDigits(number).replaceAll(RegExp(r'[^0-9+]'), '');
    if (raw.isEmpty) return null;
    try {
      final parsed = raw.startsWith('+')
          ? PhoneNumber.parse(raw)
          : PhoneNumber.parse(raw, destinationCountry: _iso(country) ?? IsoCode.EG);
      if (!parsed.isValid(type: PhoneNumberType.mobile) && !parsed.isValid()) return null;
      return parsed.international;
    } catch (_) {
      return null;
    }
  }

  static bool isValid(String number, {String country = defaultCountry}) => toE164(number, country: country) != null;

  /// `+20 100 123 4567`, for display.
  static String format(String e164) {
    try {
      final parsed = PhoneNumber.parse(e164);
      final nsn = parsed.nsn;
      // Egypt as the store writes it: +20 100 123 4567.
      if (parsed.countryCode == '20' && nsn.length == 10) {
        return '+20 ${nsn.substring(0, 3)} ${nsn.substring(3, 6)} ${nsn.substring(6)}';
      }
      return '+${parsed.countryCode} ${parsed.format(format: PhoneNumberFormat.nsn)}';
    } catch (_) {
      return e164;
    }
  }

  /// Splits an E.164 number into its country and national part, for editing.
  static ({String country, String number}) split(String? e164) {
    if (e164 == null || e164.isEmpty) return (country: defaultCountry, number: '');
    try {
      final parsed = PhoneNumber.parse(e164);
      return (country: parsed.isoCode.name, number: parsed.nsn);
    } catch (_) {
      return (country: defaultCountry, number: e164);
    }
  }
}
