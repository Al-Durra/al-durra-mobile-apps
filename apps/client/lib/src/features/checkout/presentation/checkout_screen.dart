import 'dart:async';

import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../core/shared/cubits/session/session_cubit.dart';
import '../../../core/shared/models/address_model.dart';
import '../../../core/widgets/address_fields.dart';
import '../../account/presentation/phone_screen.dart';
import '../../cart/cubit/cart_cubit.dart';
import '../../cart/data/models/cart_model.dart';
import '../../cart/presentation/cart_screen.dart';
import '../cubit/checkout_cubit.dart';
import '../data/checkout_repository.dart';
import 'order_placed_screen.dart';

/// The website's checkout (checkout/show.tsx): address, payment, summary on
/// one page; "Place order" → the loader → the Durra box → confirmation.
class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => CheckoutCubit()..load(), child: const _CheckoutView());
}

class _CheckoutView extends StatefulWidget {
  const _CheckoutView();

  @override
  State<_CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<_CheckoutView> {
  late final AddressFormController _form = AddressFormController(user: context.read<SessionCubit>().state.user);
  final _scroll = ScrollController();
  final _addressKey = GlobalKey();
  final _skeletonKey = GlobalKey();

  @override
  void dispose() {
    _form.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _showAddress() {
    final target = _addressKey.currentContext;
    if (target != null) {
      unawaited(
        Scrollable.ensureVisible(target, duration: AppMotion.of(context, AppMotion.standard), curve: AppMotion.enter),
      );
    }
  }

  Future<void> _place() async {
    final cubit = context.read<CheckoutCubit>();
    final state = cubit.state;
    final ShippingDetails shipping;
    if (state.usingNewAddress) {
      final errors = _form.validate();
      if (errors.isNotEmpty) {
        cubit.showFieldErrors(errors);
        Haptics.alarm();
        _showAddress();
        return;
      }
      final a = _form.toAddress();
      shipping = ShippingDetails(
        recipient: a.recipient,
        phone: a.phone,
        governorateId: a.governorateId,
        city: a.city,
        street: a.street,
        building: a.building,
        notes: a.notes,
      );
    } else {
      shipping = ShippingDetails.fromAddress(state.address!);
    }
    FocusScope.of(context).unfocus();
    final cart = context.read<CartCubit>();
    final result = await cubit.place(shipping);
    if (!mounted) return;
    result.when((order) {
      cart.reset();
      unawaited(cart.load(silent: true));
      unawaited(Go.off(OrderPlacedScreen(order: order)));
    }, (failure) => unawaited(_explain(failure, cart)));
  }

  Future<void> _explain(Failure failure, CartCubit cart) async {
    Haptics.alarm();
    if (failure.hasCode('checkout.stockChanged')) {
      unawaited(cart.load(silent: true));
      MessageUtils.showSnackBar(
        LocaleKeys.web_checkout_stockChanged.tr(namedArgs: {'name': '${failure.values['name'] ?? ''}'}),
        type: MessageType.warning,
      );
    } else if (failure.hasCode('checkout.promoUnavailable')) {
      unawaited(cart.load(silent: true));
      MessageUtils.showSnackBar(
        LocaleKeys.web_checkout_promoUnavailable.tr(namedArgs: {'code': '${failure.values['code'] ?? ''}'}),
        type: MessageType.warning,
      );
    } else if (failure.hasCode('checkout.governorateUnavailable')) {
      MessageUtils.showSnackBar(LocaleKeys.web_checkout_governorateUnavailable, type: MessageType.warning);
      _showAddress();
    } else if (failure.hasCode('phone.unverified')) {
      await _completePhone();
    } else if (failure is ValidationFailure) {
      MessageUtils.showFailure(failure);
      _showAddress();
    } else {
      MessageUtils.showFailure(failure);
    }
  }

  Future<void> _completePhone() async {
    MessageUtils.showSnackBar(LocaleKeys.web_account_completeToast);
    final saved = await PhoneScreen.open(complete: true);
    if (saved && mounted) {
      final user = context.read<SessionCubit>().state.user;
      if (user != null && _form.phone.text.isEmpty) {
        _form.phone.text = user.phoneNumber;
        _form.setCountry(user.phoneCountry);
      }
      unawaited(context.read<CheckoutCubit>().load());
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return BlocBuilder<CheckoutCubit, CheckoutState>(
      builder: (context, state) {
        final cubit = context.read<CheckoutCubit>();
        final data = state.data;
        final Widget body = switch (state.status) {
          BaseStatus.error when state.needsPhone => _PhoneRequired(onConfirm: _completePhone),
          BaseStatus.error when data == null => LoadFailedState(message: state.errorMessage, onRetry: cubit.load),
          _ when data == null => Skeletonizer(
            child: _CheckoutBody(
              state: const CheckoutState(data: _placeholder, addressId: 1),
              form: _form,
              addressKey: _skeletonKey,
            ),
          ),
          _ when data.cart.isEmpty => EmptyState(
            icon: LucideIcons.shoppingBag,
            title: LocaleKeys.web_checkout_emptyTitle.tr(),
            message: LocaleKeys.web_checkout_empty.tr(),
            actionLabel: LocaleKeys.web_checkout_backToCart.tr(),
            onAction: Go.back,
          ),
          _ => _CheckoutBody(state: state, form: _form, addressKey: _addressKey, scroll: _scroll),
        };
        return PopScope(
          canPop: !state.placing,
          child: Scaffold(
            backgroundColor: colors.page,
            appBar: AppBar(title: Text(LocaleKeys.web_checkout_title.tr())),
            body: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedSwitcher(duration: AppMotion.of(context, AppMotion.standard), child: body),
                ),
                if (state.placing)
                  Positioned.fill(
                    child: DurraLoaderOverlay(
                      message: LocaleKeys.web_checkout_placing.tr(),
                      semanticLabel: LocaleKeys.web_checkout_placing.tr(),
                    ),
                  ),
              ],
            ),
            bottomNavigationBar: data == null || data.cart.isEmpty || state.needsPhone
                ? null
                : _PlaceBar(
                    total: data.cart.totals.total,
                    busy: state.placing,
                    quoting: state.quoteStatus.isLoading,
                    onPlace: _place,
                  ),
          ),
        );
      },
    );
  }

  static const _placeholder = CheckoutData(
    cart: CartModel.placeholder,
    paymentMethods: ['cod', 'card'],
    addresses: [
      AddressModel(
        id: 1,
        recipient: 'Ahmed Hassan',
        phone: '+20 100 123 4567',
        governorateId: 1,
        governorate: 'Cairo',
        city: 'Nasr City',
        street: '12 Abbas El Akkad',
      ),
    ],
  );
}

class _CheckoutBody extends StatelessWidget {
  const _CheckoutBody({required this.state, required this.form, required this.addressKey, this.scroll});

  final CheckoutState state;
  final AddressFormController form;
  final GlobalKey addressKey;
  final ScrollController? scroll;

  @override
  Widget build(BuildContext context) {
    final data = state.data!;
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 32),
      children: [
        Reveal(
          child: _Section(
            key: addressKey,
            index: 1,
            title: LocaleKeys.web_checkout_address.tr(),
            child: _AddressSection(state: state, form: form),
          ),
        ),
        const SizedBox(height: 14),
        Reveal(
          delay: AppMotion.stagger(1),
          child: _Section(
            index: 2,
            title: LocaleKeys.web_checkout_payment.tr(),
            child: _PaymentSection(state: state),
          ),
        ),
        const SizedBox(height: 14),
        Reveal(
          delay: AppMotion.stagger(2),
          child: _Section(
            index: 3,
            title: LocaleKeys.web_checkout_orderSummary.tr(),
            trailing: Text(
              LocaleKeys.web_checkout_items.tr(namedArgs: {'count': Money.number(data.cart.count)}),
              style: Theme.of(context).textTheme.labelMedium!.copyWith(color: context.colors.mutedText),
            ),
            child: _SummarySection(state: state),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.shieldCheck, size: 16, color: context.colors.mutedText),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                LocaleKeys.web_checkout_terms.tr(),
                style: Theme.of(context).textTheme.labelSmall!.copyWith(color: context.colors.mutedText, height: 1.6),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A numbered card, like the website's checkout steps.
class _Section extends StatelessWidget {
  const _Section({super.key, required this.index, required this.title, required this.child, this.trailing});

  final int index;
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.border),
        boxShadow: AppShadows.card(colors.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.accentLine),
                ),
                child: Text(
                  '$index',
                  style: AppText.latin(13, weight: FontWeight.w600, color: colors.accent),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title, style: AppText.display(16, color: colors.heading)),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// A selectable card with a radio mark (saved addresses, payment methods).
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({required this.selected, required this.onTap, required this.child, this.icon});

  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        button: true,
        child: Material(
          color: selected ? colors.accentSoft.withValues(alpha: colors.isDark ? 0.6 : 0.7) : colors.surface,
          borderRadius: BorderRadius.circular(AppSize.radiusMd),
          child: InkWell(
            onTap: () {
              Haptics.selection();
              onTap();
            },
            borderRadius: BorderRadius.circular(AppSize.radiusMd),
            child: AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.quick),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSize.radiusMd),
                border: Border.all(color: selected ? colors.accent : colors.border, width: selected ? 1.6 : 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: AppMotion.of(context, AppMotion.quick),
                    margin: const EdgeInsets.only(top: 2),
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.surface,
                      border: Border.all(color: selected ? colors.accent : colors.input, width: selected ? 5 : 1.5),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: child),
                  if (icon != null) ...[
                    const SizedBox(width: 8),
                    Icon(icon, size: 20, color: selected ? colors.accent : colors.mutedText),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddressSection extends StatelessWidget {
  const _AddressSection({required this.state, required this.form});

  final CheckoutState state;
  final AddressFormController form;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final cubit = context.read<CheckoutCubit>();
    final data = state.data!;
    final saved = [...data.addresses]..sort((a, b) => (b.isDefault ? 1 : 0) - (a.isDefault ? 1 : 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (saved.isNotEmpty) ...[
          Text(LocaleKeys.web_checkout_savedAddresses.tr(), style: text.labelMedium!.copyWith(color: colors.mutedText)),
          const SizedBox(height: 8),
          for (final a in saved)
            _ChoiceCard(
              selected: state.addressId == a.id,
              onTap: () => cubit.selectAddress(a.id),
              child: AddressSummary(address: a),
            ),
          _ChoiceCard(
            selected: state.usingNewAddress,
            icon: LucideIcons.plus,
            onTap: () => cubit.selectAddress(null),
            child: Text(
              LocaleKeys.web_checkout_newAddress.tr(),
              style: text.titleSmall!.copyWith(color: colors.heading),
            ),
          ),
        ],
        AnimatedSize(
          duration: AppMotion.of(context, AppMotion.standard),
          curve: AppMotion.enter,
          alignment: AlignmentDirectional.topStart,
          child: !state.usingNewAddress
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: EdgeInsets.only(top: saved.isEmpty ? 0 : 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AddressFields(
                        showFees: true,
                        controller: form,
                        governorates: data.governorates,
                        errors: state.fieldErrors,
                        enabled: !state.placing,
                        freeShipping: data.cart.totals.freeShipping,
                        onFieldChanged: cubit.clearFieldError,
                        onGovernorate: cubit.selectGovernorate,
                      ),
                      if (data.canSaveAddress)
                        CheckboxListTile(
                          value: state.saveAddress,
                          onChanged: state.placing ? null : (v) => cubit.setSaveAddress(v ?? false),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          dense: true,
                          title: Text(LocaleKeys.web_checkout_saveAddress.tr(), style: text.bodyMedium),
                        ),
                    ],
                  ),
                ),
        ),
        _DeliveryEstimate(governorate: state.governorate, free: data.cart.totals.freeShipping),
      ],
    );
  }
}

/// A saved address: label and default badge, recipient and phone, the address line.
class AddressSummary extends StatelessWidget {
  const AddressSummary({super.key, required this.address});

  final AddressModel address;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final a = address;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                a.label?.isNotEmpty ?? false ? a.label! : a.recipient,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleSmall!.copyWith(color: colors.heading),
              ),
            ),
            if (a.isDefault) ...[
              const SizedBox(width: 8),
              DurraBadge(LocaleKeys.web_account_addressDefault.tr(), tone: BadgeTone.gold),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (a.label?.isNotEmpty ?? false) Text(a.recipient, style: text.bodySmall),
            LatinText(a.phone, style: AppText.latin(12, color: colors.mutedText)),
          ],
        ),
        const SizedBox(height: 2),
        Text(a.oneLine, style: text.bodySmall!.copyWith(color: colors.mutedText, height: 1.5)),
      ],
    );
  }
}

class _DeliveryEstimate extends StatelessWidget {
  const _DeliveryEstimate({required this.governorate, required this.free});

  final Governorate? governorate;
  final bool free;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final g = governorate;
    return AnimatedSwitcher(
      duration: AppMotion.of(context, AppMotion.quick),
      child: g == null
          ? const SizedBox.shrink()
          : Container(
              key: ValueKey(g.id),
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: colors.muted, borderRadius: BorderRadius.circular(AppSize.radiusMd)),
              child: Row(
                children: [
                  Icon(LucideIcons.truck, size: 18, color: colors.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocaleKeys.web_checkout_deliveryEstimate.tr(
                            namedArgs: {'min': '${g.minDays}', 'max': '${g.maxDays}'},
                          ),
                          style: text.bodySmall!.copyWith(color: colors.heading, fontWeight: FontWeight.w500),
                        ),
                        Text(
                          free || g.fee == 0
                              ? LocaleKeys.web_checkout_deliveryFree.tr()
                              : LocaleKeys.web_checkout_deliveryFee.tr(namedArgs: {'amount': Money.number(g.fee)}),
                          style: text.labelSmall!.copyWith(color: free ? colors.success : colors.mutedText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _PaymentSection extends StatelessWidget {
  const _PaymentSection({required this.state});

  final CheckoutState state;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final cubit = context.read<CheckoutCubit>();
    return Column(
      children: [
        for (final method in state.data!.paymentMethods)
          _ChoiceCard(
            selected: state.payment == method,
            icon: method == 'card' ? LucideIcons.creditCard : LucideIcons.banknote,
            onTap: () => cubit.setPayment(method),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  method == 'card' ? LocaleKeys.web_checkout_card.tr() : LocaleKeys.web_checkout_cod.tr(),
                  style: text.titleSmall!.copyWith(color: colors.heading),
                ),
                const SizedBox(height: 2),
                Text(
                  method == 'card' ? LocaleKeys.web_checkout_cardHint.tr() : LocaleKeys.web_checkout_codHint.tr(),
                  style: text.bodySmall!.copyWith(color: colors.mutedText),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SummarySection extends StatelessWidget {
  const _SummarySection({required this.state});

  final CheckoutState state;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final locale = context.locale.languageCode;
    final cart = state.data!.cart;
    final totals = cart.totals;
    final quoting = state.quoteStatus.isLoading;
    final String shipping;
    if (totals.freeShipping) {
      shipping = LocaleKeys.web_checkout_free.tr();
    } else if (totals.shipping == null) {
      shipping = LocaleKeys.app_checkout_shippingPending.tr();
    } else {
      shipping = Money.format(totals.shipping!, locale);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in cart.lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSize.radiusSm + 2),
                  child: SizedBox(
                    width: 48,
                    height: 60,
                    child: ProductImage(
                      source: line.image,
                      kind: line.art,
                      tone: line.artTone,
                      semanticLabel: line.name,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        line.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium!.copyWith(color: colors.heading),
                      ),
                      Row(
                        children: [
                          if (line.variantLabel != null) ...[
                            Flexible(
                              child: Text(
                                line.variantLabel!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.labelSmall,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          LatinText('× ${line.quantity}', style: AppText.latin(12, color: colors.mutedText)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                PriceText(line.lineTotal, size: 14),
              ],
            ),
          ),
        Divider(color: colors.border, height: 12),
        SummaryRow(label: LocaleKeys.web_checkout_subtotal.tr(), value: Money.format(totals.subtotal, locale)),
        if (totals.discount > 0)
          SummaryRow(
            label: cart.promotion == null
                ? LocaleKeys.web_checkout_discount.tr()
                : '${LocaleKeys.web_checkout_discount.tr()} (${cart.promotion!.code})',
            value: Money.signed(-totals.discount, locale),
            valueColor: colors.success,
          ),
        AnimatedOpacity(
          opacity: quoting ? 0.45 : 1,
          duration: AppMotion.of(context, AppMotion.quick),
          child: SummaryRow(
            label: LocaleKeys.web_checkout_shipping.tr(),
            value: shipping,
            valueColor: totals.freeShipping ? colors.success : (totals.shipping == null ? colors.mutedText : null),
            latin: totals.shipping != null && !totals.freeShipping,
          ),
        ),
        Divider(color: colors.border, height: 20),
        AnimatedSwitcher(
          duration: AppMotion.of(context, AppMotion.standard),
          child: SummaryRow(
            key: ValueKey(totals.total),
            label: LocaleKeys.web_checkout_total.tr(),
            value: Money.format(totals.total, locale),
            strong: true,
          ),
        ),
      ],
    );
  }
}

class _PlaceBar extends StatelessWidget {
  const _PlaceBar({required this.total, required this.busy, required this.quoting, required this.onPlace});

  final int total;
  final bool busy;
  final bool quoting;
  final VoidCallback onPlace;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSize.gutter, 10, AppSize.gutter, 10),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(LocaleKeys.web_checkout_total.tr(), style: text.labelSmall),
                  AnimatedSwitcher(
                    duration: AppMotion.of(context, AppMotion.standard),
                    child: LatinText(
                      Money.format(total, context.locale.languageCode),
                      key: ValueKey(total),
                      style: AppText.latin(18, weight: FontWeight.w600, color: colors.heading),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: DurraButton(
                  label: busy ? LocaleKeys.web_checkout_placing.tr() : LocaleKeys.web_checkout_placeOrder.tr(),
                  size: DurraButtonSize.lg,
                  variant: DurraButtonVariant.gold,
                  expand: true,
                  busy: busy,
                  icon: LucideIcons.lock,
                  onPressed: busy || quoting ? null : onPlace,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `phone.unverified`: Google and Apple accounts confirm a number first.
class _PhoneRequired extends StatelessWidget {
  const _PhoneRequired({required this.onConfirm});

  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: LucideIcons.smartphone,
    title: LocaleKeys.web_account_phoneCompleteTitle.tr(),
    message: LocaleKeys.web_account_phoneCompleteBody.tr(),
    actionLabel: LocaleKeys.web_account_phoneAdd.tr(),
    onAction: onConfirm,
  );
}
