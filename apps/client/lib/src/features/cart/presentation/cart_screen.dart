import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/shell_tabs.dart';
import '../../../config/language/locale_keys.g.dart';
import '../../../core/shared/cubits/session/session_cubit.dart';
import '../../auth/presentation/sign_in_screen.dart';
import '../../catalog/presentation/product/product_screen.dart';
import '../../checkout/presentation/checkout_screen.dart';
import '../cubit/cart_cubit.dart';
import '../data/models/cart_model.dart';

/// The website's cart (cart/show.tsx).
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(automaticallyImplyLeading: false, title: Text(LocaleKeys.web_cart_title.tr())),
      body: BlocBuilder<CartCubit, CartState>(
        buildWhen: (a, b) => a.status != b.status || a.cart != b.cart || a.pending != b.pending,
        builder: (context, state) {
          final cubit = context.read<CartCubit>();
          return switch (state.status) {
            BaseStatus.error when state.cart.isEmpty => LoadFailedState(
              message: state.errorMessage,
              onRetry: cubit.load,
            ),
            BaseStatus.empty || BaseStatus.success when state.cart.isEmpty => DurraRefresh(
              onRefresh: () => cubit.load(silent: true),
              child: CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: LucideIcons.shoppingBag,
                      message: LocaleKeys.web_cart_empty.tr(),
                      actionLabel: LocaleKeys.web_cart_continue.tr(),
                      onAction: () => ShellTabs.select(ShellTab.shop),
                    ),
                  ),
                ],
              ),
            ),
            BaseStatus.initial || BaseStatus.loading when state.cart.isEmpty => const Skeletonizer(
              child: _CartBody(cart: CartModel.placeholder, pending: {}),
            ),
            _ => DurraRefresh(
              onRefresh: () => cubit.load(silent: true),
              child: _CartBody(cart: state.cart, pending: state.pending),
            ),
          };
        },
      ),
      bottomNavigationBar: BlocBuilder<CartCubit, CartState>(
        buildWhen: (a, b) => a.cart != b.cart,
        builder: (context, state) => state.cart.isEmpty ? const SizedBox.shrink() : _CheckoutBar(cart: state.cart),
      ),
    );
  }
}

class _CartBody extends StatelessWidget {
  const _CartBody({required this.cart, required this.pending});

  final CartModel cart;
  final Set<int> pending;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 24),
      children: [
        _FreeShipping(totals: cart.totals),
        const SizedBox(height: 12),
        for (var i = 0; i < cart.lines.length; i++)
          Reveal.indexed(
            i,
            key: ValueKey(cart.lines[i].id),
            child: _LineTile(line: cart.lines[i], busy: pending.contains(cart.lines[i].id)),
          ),
        const SizedBox(height: 16),
        _PromoCard(promotion: cart.promotion),
        const SizedBox(height: 16),
        _Summary(cart: cart),
      ],
    );
  }
}

/// "Add EGP {amount} more for free delivery", filling in gold.
class _FreeShipping extends StatelessWidget {
  const _FreeShipping({required this.totals});

  final CartTotals totals;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    if (totals.freeShippingThreshold == null) return const SizedBox.shrink();
    final done = totals.freeShipping || (totals.freeShippingGap ?? 1) <= 0;
    final message = done
        ? LocaleKeys.web_cart_freeShippingDone.tr()
        : LocaleKeys.web_cart_freeShippingLeft.tr(namedArgs: {'amount': Money.number(totals.freeShippingGap ?? 0)});
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.accentLine.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(done ? LucideIcons.partyPopper : LucideIcons.truck, size: 18, color: colors.brand),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: text.bodySmall!.copyWith(color: colors.heading, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: totals.freeShippingProgress),
              duration: AppMotion.of(context, AppMotion.deliberate),
              curve: AppMotion.enter,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 6,
                color: colors.accent,
                backgroundColor: colors.accentLine.withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LineTile extends StatelessWidget {
  const _LineTile({required this.line, required this.busy});

  final CartLine line;
  final bool busy;

  Future<void> _remove(BuildContext context) async {
    final cubit = context.read<CartCubit>();
    final failure = await cubit.remove(line);
    if (failure != null) {
      MessageUtils.showFailure(failure);
      return;
    }
    MessageUtils.showSnackBar(
      LocaleKeys.app_cart_removed,
      action: SnackBarAction(
        label: LocaleKeys.app_common_undo.tr(),
        onPressed: () => cubit.add(line.variantId, quantity: line.quantity),
      ),
    );
  }

  Future<void> _setQuantity(BuildContext context, int quantity) async {
    if (quantity == 0) return _remove(context);
    final failure = await context.read<CartCubit>().setQuantity(line, quantity);
    if (failure != null) MessageUtils.showFailure(failure);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Dismissible(
      key: ValueKey('line-${line.id}'),
      direction: busy ? DismissDirection.none : DismissDirection.endToStart,
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 24),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(color: colors.danger, borderRadius: BorderRadius.circular(AppSize.radiusLg)),
        child: const Icon(LucideIcons.trash2, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        await _remove(context);
        return false; // the cart's answer removes the row
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppSize.radiusLg),
          border: Border.all(color: line.available ? colors.border : colors.danger.withValues(alpha: 0.5)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => Go.to(ProductScreen(slug: line.slug)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSize.radiusMd),
                child: SizedBox(
                  width: 84,
                  height: 105,
                  child: ProductImage(source: line.image, kind: line.art, tone: line.artTone, semanticLabel: line.name),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          line.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleSmall!.copyWith(color: colors.heading),
                        ),
                      ),
                      SizedBox.square(
                        dimension: 32,
                        child: IconButton(
                          tooltip: LocaleKeys.web_cart_remove.tr(),
                          padding: EdgeInsets.zero,
                          onPressed: busy ? null : () => _remove(context),
                          icon: Icon(LucideIcons.x, size: 16, color: colors.mutedText),
                        ),
                      ),
                    ],
                  ),
                  if (line.variantLabel != null) Text(line.variantLabel!, style: text.bodySmall),
                  const SizedBox(height: 4),
                  PriceText(line.unitPrice, size: 13, weight: FontWeight.w500, color: colors.mutedText),
                  if (!line.available)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        LocaleKeys.web_cart_lineUnavailable.tr(),
                        style: text.labelSmall!.copyWith(color: colors.danger),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      QuantityStepper(
                        value: line.quantity,
                        min: 0,
                        max: line.maxQuantity,
                        height: 36,
                        busy: busy,
                        enabled: line.available,
                        onChanged: (q) => _setQuantity(context, q),
                      ),
                      const Spacer(),
                      PriceText(line.lineTotal, size: 15),
                    ],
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

/// The website's promo form (checkout/promo-form.tsx).
class _PromoCard extends StatefulWidget {
  const _PromoCard({required this.promotion});

  final CartPromotion? promotion;

  @override
  State<_PromoCard> createState() => _PromoCardState();
}

class _PromoCardState extends State<_PromoCard> {
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final code = _code.text.trim();
    if (code.isEmpty) return;
    FocusScope.of(context).unfocus();
    final failure = await context.read<CartCubit>().applyPromotion(code);
    if (!mounted) return;
    setState(() => _error = failure == null ? null : _promoMessage(failure));
    if (failure == null) {
      _code.clear();
      Haptics.added();
    }
  }

  /// The website's texts for the two promo codes, with `{amount}` as money.
  String _promoMessage(Failure failure) {
    if (failure.hasCode('cart.promoMin')) {
      final amount = failure.values['amount'];
      return LocaleKeys.web_cart_promoMin.tr(
        namedArgs: {'amount': amount is num ? Money.number(amount) : '${amount ?? ''}'},
      );
    }
    if (failure.hasCode('cart.promoInvalid')) return LocaleKeys.web_cart_promoInvalid.tr();
    return MessageUtils.resolve(failure);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final busy = context.select<CartCubit, bool>((c) => c.state.promoStatus.isLoading);
    final promotion = widget.promotion;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.border),
      ),
      child: AnimatedSize(
        duration: AppMotion.of(context, AppMotion.quick),
        alignment: AlignmentDirectional.topStart,
        child: promotion != null
            ? Row(
                children: [
                  Icon(LucideIcons.ticketPercent, size: 20, color: promotion.applied ? colors.success : colors.warning),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocaleKeys.web_cart_promoApplied.tr(namedArgs: {'code': promotion.code}),
                          style: text.titleSmall!.copyWith(color: colors.heading),
                        ),
                        if (promotion.description.isNotEmpty) Text(promotion.description, style: text.bodySmall),
                        if (!promotion.applied)
                          Text(
                            LocaleKeys.web_cart_promoMin.tr(namedArgs: {'amount': Money.number(promotion.minSubtotal)}),
                            style: text.labelSmall!.copyWith(color: colors.warning),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () async {
                            final failure = await context.read<CartCubit>().removePromotion();
                            if (failure != null) MessageUtils.showFailure(failure);
                          },
                    child: busy ? const ButtonSpinner(size: 14) : Text(LocaleKeys.web_cart_promoRemove.tr()),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(LocaleKeys.web_cart_promoTitle.tr(), style: text.titleSmall!.copyWith(color: colors.heading)),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _code,
                          enabled: !busy,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _apply(),
                          onChanged: (_) {
                            if (_error != null) setState(() => _error = null);
                          },
                          decoration: InputDecoration(
                            hintText: LocaleKeys.web_cart_promoPlaceholder.tr(),
                            errorText: _error,
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      DurraButton(
                        label: LocaleKeys.web_cart_promoApply.tr(),
                        variant: DurraButtonVariant.outline,
                        busy: busy,
                        onPressed: _apply,
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.cart});

  final CartModel cart;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final totals = cart.totals;
    final locale = context.locale.languageCode;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(LocaleKeys.web_cart_summary.tr(), style: AppText.display(16, color: colors.heading)),
          const SizedBox(height: 12),
          SummaryRow(label: LocaleKeys.web_cart_subtotal.tr(), value: Money.format(totals.subtotal, locale)),
          if (totals.discount > 0)
            SummaryRow(
              label: LocaleKeys.web_cart_discount.tr(),
              value: Money.signed(-totals.discount, locale),
              valueColor: colors.success,
            ),
          SummaryRow(
            label: LocaleKeys.web_cart_shipping.tr(),
            value: totals.freeShipping
                ? LocaleKeys.web_cart_free.tr()
                : totals.shipping == null
                ? LocaleKeys.web_cart_shippingAtCheckout.tr()
                : Money.format(totals.shipping!, locale),
            valueColor: totals.freeShipping ? colors.success : null,
            latin: totals.shipping != null && !totals.freeShipping,
          ),
          Divider(color: colors.border, height: 24),
          SummaryRow(
            label: totals.shipping == null && !totals.freeShipping
                ? LocaleKeys.web_cart_totalBeforeShipping.tr()
                : LocaleKeys.web_cart_total.tr(),
            value: Money.format(totals.total, locale),
            strong: true,
          ),
          if (totals.shipping == null && !totals.freeShipping) ...[
            const SizedBox(height: 6),
            Text(LocaleKeys.web_cart_shippingNote.tr(), style: text.labelSmall!.copyWith(color: colors.mutedText)),
          ],
        ],
      ),
    );
  }
}

/// A label and an amount on one line (cart, checkout and order totals).
class SummaryRow extends StatelessWidget {
  const SummaryRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.strong = false,
    this.latin = true,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool strong;
  final bool latin;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final labelStyle = strong
        ? text.titleSmall!.copyWith(color: colors.heading)
        : text.bodyMedium!.copyWith(color: colors.mutedText);
    final valueStyle =
        (strong ? AppText.latin(17, weight: FontWeight.w600) : AppText.latin(14, weight: FontWeight.w500)).copyWith(
          color: valueColor ?? colors.heading,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: labelStyle)),
          if (latin)
            LatinText(value, style: valueStyle)
          else
            Text(
              value,
              style: text.bodyMedium!.copyWith(color: valueColor ?? colors.heading, fontWeight: FontWeight.w500),
            ),
        ],
      ),
    );
  }
}

class _CheckoutBar extends StatelessWidget {
  const _CheckoutBar({required this.cart});

  final CartModel cart;

  void _checkout(BuildContext context) {
    final signedIn = context.read<SessionCubit>().isSignedIn;
    if (signedIn) {
      Go.to(const CheckoutScreen());
    } else {
      Go.to(const SignInScreen(then: CheckoutScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final locale = context.locale.languageCode;
    final signedIn = context.select<SessionCubit, bool>((c) => c.state.isSignedIn);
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
                  Text(
                    LocaleKeys.web_cart_items.tr(namedArgs: {'count': Money.number(cart.count)}),
                    style: text.labelSmall,
                  ),
                  AnimatedSwitcher(
                    duration: AppMotion.of(context, AppMotion.standard),
                    child: LatinText(
                      Money.format(cart.totals.total, locale),
                      key: ValueKey(cart.totals.total),
                      style: AppText.latin(18, weight: FontWeight.w600, color: colors.heading),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: DurraButton(
                  label: signedIn ? LocaleKeys.web_cart_checkout.tr() : LocaleKeys.app_cart_signInToCheckout.tr(),
                  size: DurraButtonSize.lg,
                  expand: true,
                  trailingIcon: LucideIcons.arrowRight,
                  onPressed: cart.hasUnavailable ? null : () => _checkout(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
