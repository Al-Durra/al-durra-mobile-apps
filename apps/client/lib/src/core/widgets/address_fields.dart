import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../config/language/locale_keys.g.dart';
import '../helpers/field_errors.dart';
import '../shared/models/address_model.dart';
import '../shared/models/user_model.dart';

/// The fields of one address, shared by checkout and the address book.
class AddressFormController extends ChangeNotifier {
  AddressFormController({AddressModel? address, UserModel? user}) {
    if (address != null) {
      fill(address);
    } else if (user != null) {
      recipient.text = user.name;
      phone.text = user.phoneNumber;
      country = user.phoneCountry;
    }
  }

  final label = TextEditingController();
  final recipient = TextEditingController();
  final phone = TextEditingController();
  final city = TextEditingController();
  final street = TextEditingController();
  final building = TextEditingController();
  final notes = TextEditingController();
  String country = Phone.defaultCountry;
  int? governorateId;
  bool isDefault = false;

  void fill(AddressModel a) {
    label.text = a.label ?? '';
    recipient.text = a.recipient;
    phone.text = a.phoneNumber;
    country = a.phoneCountry;
    governorateId = a.governorateId;
    city.text = a.city;
    street.text = a.street;
    building.text = a.building ?? '';
    notes.text = a.notes ?? '';
    isDefault = a.isDefault;
    notifyListeners();
  }

  void setGovernorate(int id) {
    governorateId = id;
    notifyListeners();
  }

  void setDefault(bool value) {
    isDefault = value;
    notifyListeners();
  }

  void setCountry(String value) {
    country = value;
    notifyListeners();
  }

  String? _opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  String get phoneE164 => Phone.toE164(phone.text, country: country) ?? phone.text.trim();

  /// The website's client-side checks (checkout/show.tsx), keyed like the API's errors.
  Map<String, List<String>> validate() => {
    if (recipient.text.trim().length < 2) 'recipient': ['name'],
    if (Phone.toE164(phone.text, country: country) == null) 'phone': ['phone'],
    if (governorateId == null) 'governorate_id': ['governorate'],
    if (city.text.trim().length < 2) 'city': ['city'],
    if (street.text.trim().length < 3) 'street': ['street'],
    if (building.text.trim().length > 120) 'building': ['building'],
    if (notes.text.trim().length > 500) 'notes': ['notes'],
  };

  AddressModel toAddress({int id = 0}) => AddressModel(
    id: id,
    label: _opt(label),
    recipient: recipient.text.trim(),
    phone: phoneE164,
    phoneCountry: country,
    phoneNumber: phone.text.trim(),
    governorateId: governorateId ?? 0,
    city: city.text.trim(),
    street: street.text.trim(),
    building: _opt(building),
    notes: _opt(notes),
    isDefault: isDefault,
  );

  @override
  void dispose() {
    for (final c in [label, recipient, phone, city, street, building, notes]) {
      c.dispose();
    }
    super.dispose();
  }
}

/// Recipient, phone, governorate, city, street, building and notes.
class AddressFields extends StatelessWidget {
  const AddressFields({
    super.key,
    required this.controller,
    required this.governorates,
    this.errors = const {},
    this.onFieldChanged,
    this.onGovernorate,
    this.withLabel = false,
    this.enabled = true,
    this.showFees = false,
    this.freeShipping = false,
  });

  final AddressFormController controller;
  final List<Governorate> governorates;
  final Map<String, List<String>> errors;
  final ValueChanged<String>? onFieldChanged;
  final ValueChanged<int>? onGovernorate;
  final bool withLabel;
  final bool enabled;

  /// Delivery fees beside the governorates: at checkout only. What delivery
  /// costs depends on the order, so an address on its own never names a price.
  final bool showFees;

  /// The order ships free: fees show as "Free".
  final bool freeShipping;

  String? _error(String field) => fieldMessageIn(errors, field, namespace: 'web.checkout.errors');

  Future<void> _pickGovernorate(BuildContext context) async {
    final picked = await SheetScaffold.show<int>(
      context,
      builder: (_) => GovernorateSheet(
        governorates: governorates,
        selected: controller.governorateId,
        showFees: showFees,
        freeShipping: freeShipping,
      ),
    );
    if (picked == null) return;
    controller.setGovernorate(picked);
    onFieldChanged?.call('governorate_id');
    onGovernorate?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final governorate = governorates.where((g) => g.id == controller.governorateId).firstOrNull;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (withLabel) ...[
              DurraField(
                label: LocaleKeys.web_account_addressLabel.tr(),
                hint: LocaleKeys.web_account_addressLabelPlaceholder.tr(),
                controller: controller.label,
                enabled: enabled,
                textInputAction: TextInputAction.next,
              ),
              gap,
            ],
            DurraField(
              label: LocaleKeys.web_checkout_fullName.tr(),
              controller: controller.recipient,
              enabled: enabled,
              errorText: _error('recipient'),
              autofillHints: const [AutofillHints.name],
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              onChanged: (_) => onFieldChanged?.call('recipient'),
            ),
            gap,
            PhoneField(
              label: LocaleKeys.web_checkout_phone.tr(),
              controller: controller.phone,
              country: controller.country,
              enabled: enabled,
              errorText: _error('phone'),
              textInputAction: TextInputAction.next,
              onChanged: (_) => onFieldChanged?.call('phone'),
              onCountryChanged: controller.setCountry,
            ),
            gap,
            _GovernorateField(
              governorate: governorate,
              enabled: enabled,
              errorText: _error('governorate_id'),
              showFees: showFees,
              freeShipping: freeShipping,
              onTap: () => _pickGovernorate(context),
            ),
            gap,
            DurraField(
              label: LocaleKeys.web_checkout_city.tr(),
              controller: controller.city,
              enabled: enabled,
              errorText: _error('city'),
              autofillHints: const [AutofillHints.addressCity],
              textInputAction: TextInputAction.next,
              onChanged: (_) => onFieldChanged?.call('city'),
            ),
            gap,
            DurraField(
              label: LocaleKeys.web_checkout_street.tr(),
              controller: controller.street,
              enabled: enabled,
              errorText: _error('street'),
              autofillHints: const [AutofillHints.streetAddressLine1],
              textInputAction: TextInputAction.next,
              onChanged: (_) => onFieldChanged?.call('street'),
            ),
            gap,
            DurraField(
              label: LocaleKeys.web_checkout_building.tr(),
              controller: controller.building,
              enabled: enabled,
              errorText: _error('building'),
              maxLength: 120,
              textInputAction: TextInputAction.next,
              onChanged: (_) => onFieldChanged?.call('building'),
            ),
            gap,
            DurraField(
              label: LocaleKeys.web_checkout_notes.tr(),
              controller: controller.notes,
              enabled: enabled,
              errorText: _error('notes'),
              maxLines: 3,
              maxLength: 500,
              onChanged: (_) => onFieldChanged?.call('notes'),
            ),
          ],
        );
      },
    );
  }
}

class _GovernorateField extends StatelessWidget {
  const _GovernorateField({
    required this.governorate,
    required this.enabled,
    required this.errorText,
    required this.showFees,
    required this.freeShipping,
    required this.onTap,
  });

  final Governorate? governorate;
  final bool enabled;
  final String? errorText;
  final bool showFees;
  final bool freeShipping;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final g = governorate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          LocaleKeys.web_checkout_governorate.tr(),
          style: text.labelMedium!.copyWith(color: colors.heading.withValues(alpha: 0.85)),
        ),
        const SizedBox(height: 6),
        Material(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppSize.radiusMd),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(AppSize.radiusMd),
            child: Container(
              height: AppSize.field,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSize.radiusMd),
                border: Border.all(
                  color: errorText != null ? colors.danger : colors.input,
                  width: errorText != null ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.mapPin, size: 18, color: g == null ? colors.mutedText : colors.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      g?.name ?? LocaleKeys.app_checkout_pickGovernorate.tr(),
                      style: text.bodyMedium!.copyWith(color: g == null ? colors.mutedText : colors.heading),
                    ),
                  ),
                  if (g != null && showFees) _Fee(fee: g.fee, free: freeShipping),
                  const SizedBox(width: 6),
                  Icon(LucideIcons.chevronDown, size: 18, color: colors.mutedText),
                ],
              ),
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 6, start: 2),
            child: Text(errorText!, style: text.labelSmall!.copyWith(color: colors.danger)),
          ),
      ],
    );
  }
}

class _Fee extends StatelessWidget {
  const _Fee({required this.fee, required this.free});

  final int fee;
  final bool free;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (free || fee == 0) {
      return Text(
        LocaleKeys.web_checkout_free.tr(),
        style: Theme.of(context).textTheme.labelMedium!.copyWith(color: colors.success),
      );
    }
    return LatinText(
      Money.format(fee, context.locale.languageCode),
      style: AppText.latin(13, weight: FontWeight.w500, color: colors.mutedText),
    );
  }
}

/// The governorate picker: search, then each governorate with its delivery
/// days, and at checkout its fee (checkout/show.tsx's select, as a sheet).
class GovernorateSheet extends StatefulWidget {
  const GovernorateSheet({
    super.key,
    required this.governorates,
    this.selected,
    this.showFees = false,
    this.freeShipping = false,
  });

  final List<Governorate> governorates;
  final int? selected;
  final bool showFees;
  final bool freeShipping;

  @override
  State<GovernorateSheet> createState() => _GovernorateSheetState();
}

class _GovernorateSheetState extends State<GovernorateSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final q = _query.trim().toLowerCase();
    final list = widget.governorates.where((g) => q.isEmpty || g.name.toLowerCase().contains(q)).toList();
    return SheetScaffold(
      title: LocaleKeys.web_checkout_governorate.tr(),
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 4, AppSize.gutter, AppSize.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: LocaleKeys.app_checkout_searchGovernorate.tr(),
              prefixIcon: const Icon(LucideIcons.search, size: 18),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Text(
                LocaleKeys.app_checkout_noGovernorate.tr(),
                textAlign: TextAlign.center,
                style: text.bodyMedium,
              ),
            ),
          for (final g in list)
            InkWell(
              onTap: () => Navigator.pop(context, g.id),
              borderRadius: BorderRadius.circular(AppSize.radiusMd),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: AppMotion.quick,
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: g.id == widget.selected ? colors.accent : colors.input,
                          width: g.id == widget.selected ? 5 : 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            g.name,
                            style: text.bodyMedium!.copyWith(color: colors.heading, fontWeight: FontWeight.w500),
                          ),
                          Text(
                            LocaleKeys.app_checkout_days.tr(namedArgs: {'min': '${g.minDays}', 'max': '${g.maxDays}'}),
                            style: text.labelSmall!.copyWith(color: colors.mutedText),
                          ),
                        ],
                      ),
                    ),
                    if (widget.showFees) _Fee(fee: g.fee, free: widget.freeShipping),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
