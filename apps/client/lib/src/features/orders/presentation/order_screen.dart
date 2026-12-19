import 'dart:async';

import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../core/helpers/external_links.dart';
import '../../../core/shared/cubits/app_config/app_config_cubit.dart';
import '../../cart/cubit/cart_cubit.dart';
import '../../cart/presentation/cart_screen.dart';
import '../../catalog/presentation/product/product_screen.dart';
import '../../catalog/presentation/product/review_sheet.dart';
import '../cubit/order_cubit.dart';
import '../data/order_models.dart';
import 'order_status.dart';
import 'reorder_sheet.dart';

/// The website's order page (order/show.tsx): the live route strip and the
/// shipment's history, the items (each reviewable once delivered), the
/// address, the payment and totals; cancel while it can, order again.
class OrderScreen extends StatelessWidget {
  const OrderScreen({super.key, required this.reference, this.preview});

  final String reference;
  final OrderModel? preview;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => OrderCubit(reference: reference, preview: preview)..load(silent: preview != null),
    child: const _OrderView(),
  );
}

class _OrderView extends StatelessWidget {
  const _OrderView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(title: Text(LocaleKeys.web_order_title.tr())),
      body: BlocBuilder<OrderCubit, OrderState>(
        builder: (context, state) {
          final cubit = context.read<OrderCubit>();
          final order = state.order;
          if (order == null) {
            return switch (state.status) {
              BaseStatus.error when state.notFound => EmptyState(
                icon: LucideIcons.packageSearch,
                title: LocaleKeys.web_order_notFound.tr(),
                actionLabel: LocaleKeys.web_order_backHome.tr(),
                onAction: Go.popToFirst,
              ),
              BaseStatus.error => LoadFailedState(message: state.errorMessage, onRetry: cubit.load),
              _ => const Center(child: DurraLoader(size: 44)),
            };
          }
          return DurraRefresh(
            onRefresh: () => cubit.load(silent: true),
            child: _OrderBody(order: order, state: state),
          );
        },
      ),
    );
  }
}

class _OrderBody extends StatelessWidget {
  const _OrderBody({required this.order, required this.state});

  final OrderModel order;
  final OrderState state;

  @override
  Widget build(BuildContext context) {
    var i = 0;
    Widget step(Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Reveal.indexed(i++, child: child),
    );
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 32),
      children: [
        step(_Header(order: order)),
        if (order.shipment != null) step(_ShipmentCard(shipment: order.shipment!)),
        step(_ItemsCard(order: order)),
        step(_AddressCard(order: order)),
        step(_TotalsCard(order: order)),
        step(_Actions(order: order, state: state)),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.title, this.trailing});

  final Widget child;
  final String? title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.border),
        boxShadow: AppShadows.card(colors.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(title!, style: AppText.display(15, color: colors.heading)),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

/// Reference, status, date; then the road (or why there is none).
class _Header extends StatelessWidget {
  const _Header({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final locale = context.locale.languageCode;
    final open = OrderStatusText.isOpen(order.status);
    final cancelled = order.status == OrderStatuses.cancelled;
    final String? note = switch (order.status) {
      OrderStatuses.cancelled => LocaleKeys.app_orders_cancelledNote.tr(),
      OrderStatuses.failedAttempt => LocaleKeys.app_orders_failedNote.tr(),
      OrderStatuses.returned => LocaleKeys.app_orders_returnedNote.tr(),
      _ => null,
    };
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LocaleKeys.web_order_reference.tr(),
                      style: text.labelSmall!.copyWith(color: colors.mutedText),
                    ),
                    const SizedBox(height: 2),
                    LatinText(
                      order.reference,
                      style: AppText.latin(18, weight: FontWeight.w600, color: colors.heading, letterSpacing: 0.5),
                    ),
                    if (order.placedAt != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        LocaleKeys.app_orders_placedOn.tr(
                          namedArgs: {'date': StoreDate.dateTime(order.placedAt!, locale)},
                        ),
                        style: text.labelSmall!.copyWith(color: colors.mutedText),
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AnimatedSwitcher(
                    duration: AppMotion.of(context, AppMotion.standard),
                    child: OrderStatusBadge(
                      key: ValueKey(order.status),
                      status: order.status,
                      isProblem: order.isProblem,
                    ),
                  ),
                  if (open) ...[const SizedBox(height: 8), const _LivePulse()],
                ],
              ),
            ],
          ),
          if (!cancelled) ...[
            const SizedBox(height: 18),
            RouteStrip(
              step: order.trackingStep ?? 0,
              labels: OrderStatusText.steps(),
              problem: order.isProblem,
              semanticLabel: OrderStatusText.label(order.status),
            ),
          ],
          if (note != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppSize.radiusMd),
                border: Border.all(color: colors.danger.withValues(alpha: 0.25)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(cancelled ? LucideIcons.circleX : LucideIcons.triangleAlert, size: 18, color: colors.danger),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(note, style: text.bodySmall!.copyWith(color: colors.heading, height: 1.6)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A breathing dot and "Live" while the order is still moving.
class _LivePulse extends StatefulWidget {
  const _LivePulse();

  @override
  State<_LivePulse> createState() => _LivePulseState();
}

class _LivePulseState extends State<_LivePulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!AppMotion.reduced(context) && !_c.isAnimating) unawaited(_c.repeat());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: 14,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 6 + 8 * _c.value,
                  height: 6 + 8 * _c.value,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.success.withValues(alpha: 0.35 * (1 - _c.value)),
                  ),
                ),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: colors.success),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          LocaleKeys.app_orders_live.tr(),
          style: Theme.of(context).textTheme.labelSmall!.copyWith(color: colors.success),
        ),
      ],
    );
  }
}

class _ShipmentCard extends StatelessWidget {
  const _ShipmentCard({required this.shipment});

  final Shipment shipment;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final locale = context.locale.languageCode;
    return _Card(
      title: LocaleKeys.web_order_tracking.tr(),
      trailing: shipment.courier == null
          ? null
          : DurraBadge(OrderStatusText.courier(shipment.courier), tone: BadgeTone.outline),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 4, 6),
            decoration: BoxDecoration(color: colors.muted, borderRadius: BorderRadius.circular(AppSize.radiusMd)),
            child: Row(
              children: [
                Text(LocaleKeys.web_order_trackingCode.tr(), style: text.bodySmall),
                const Spacer(),
                LatinText(
                  shipment.code,
                  style: AppText.latin(14, weight: FontWeight.w600, color: colors.heading, letterSpacing: 0.4),
                ),
                IconButton(
                  tooltip: LocaleKeys.web_order_copy.tr(),
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: shipment.code));
                    Haptics.selection();
                    MessageUtils.showSnackBar(LocaleKeys.web_order_copied, type: MessageType.success);
                  },
                  icon: Icon(LucideIcons.copy, size: 16, color: colors.mutedText),
                ),
              ],
            ),
          ),
          if (shipment.eta != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(LucideIcons.calendarClock, size: 17, color: colors.accent),
                const SizedBox(width: 8),
                Text(
                  LocaleKeys.app_orders_eta.tr(namedArgs: {'date': StoreDate.date(shipment.eta!, locale)}),
                  style: text.bodySmall!.copyWith(color: colors.heading),
                ),
              ],
            ),
          ],
          if (shipment.events.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(LocaleKeys.web_tracking_timeline.tr(), style: text.labelMedium!.copyWith(color: colors.mutedText)),
            const SizedBox(height: 10),
            for (var i = 0; i < shipment.events.length; i++)
              _EventRow(event: shipment.events[i], first: i == 0, last: i == shipment.events.length - 1),
          ],
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, required this.first, required this.last});

  final ShipmentEvent event;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final locale = context.locale.languageCode;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  width: first ? 12 : 8,
                  height: first ? 12 : 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: first ? colors.accent : colors.input,
                    border: first ? Border.all(color: colors.accentSoft, width: 2) : null,
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Container(width: 1.5, margin: const EdgeInsets.symmetric(vertical: 4), color: colors.border),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    OrderStatusText.label(event.status),
                    style: text.bodyMedium!.copyWith(
                      color: first ? colors.heading : colors.mutedText,
                      fontWeight: first ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  if (event.location != null || event.at != null)
                    Text(
                      [?event.location, if (event.at != null) StoreDate.dateTime(event.at!, locale)].join(' · '),
                      style: text.labelSmall!.copyWith(color: colors.mutedText),
                    ),
                  if (event.note != null) Text(event.note!, style: text.bodySmall),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  const _ItemsCard({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return _Card(
      title: LocaleKeys.web_order_items.tr(),
      trailing: Text(
        LocaleKeys.app_orders_items.plural(order.itemCount),
        style: text.labelMedium!.copyWith(color: colors.mutedText),
      ),
      child: Column(
        children: [
          for (var i = 0; i < order.items.length; i++) ...[
            if (i > 0) Divider(color: colors.border, height: 20),
            _ItemRow(item: order.items[i]),
          ],
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item});

  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final slug = item.slug;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: slug == null ? null : () => Go.to(ProductScreen(slug: slug)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSize.radiusMd),
            child: SizedBox(
              width: 60,
              height: 75,
              child: ProductImage(source: item.image, kind: item.art, semanticLabel: item.name),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.titleSmall!.copyWith(color: colors.heading),
              ),
              if (item.variantLabel != null) Text(item.variantLabel!, style: text.bodySmall),
              const SizedBox(height: 4),
              Row(
                children: [
                  LatinText(
                    '${item.quantity} × ${Money.format(item.unitPrice, context.locale.languageCode)}',
                    style: AppText.latin(12, color: colors.mutedText),
                  ),
                  const Spacer(),
                  PriceText(item.lineTotal, size: 14),
                ],
              ),
              if (slug == null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    LocaleKeys.app_orders_unavailableItem.tr(),
                    style: text.labelSmall!.copyWith(color: colors.mutedText),
                  ),
                )
              else if (item.reviewable)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                    onPressed: () => ReviewSheet.openFor(context, slug: slug, name: item.name),
                    icon: Icon(LucideIcons.star, size: 15, color: colors.accent),
                    label: Text(LocaleKeys.web_order_reviewItem.tr()),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final lines = [
      [order.street, ?order.building].where((s) => s.trim().isNotEmpty).join('، '),
      [order.city, order.governorate].where((s) => s.trim().isNotEmpty).join('، '),
    ];
    return _Card(
      title: LocaleKeys.web_order_address.tr(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.mapPin, size: 18, color: colors.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.recipient, style: text.titleSmall!.copyWith(color: colors.heading)),
                LatinText(order.phone, style: AppText.latin(13, color: colors.mutedText)),
                const SizedBox(height: 4),
                for (final l in lines)
                  if (l.isNotEmpty) Text(l, style: text.bodySmall!.copyWith(height: 1.6)),
                if (order.notes != null && order.notes!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '“${order.notes}”',
                      style: text.bodySmall!.copyWith(fontStyle: FontStyle.italic, color: colors.mutedText),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final locale = context.locale.languageCode;
    final paid = order.paymentStatus == 'paid';
    return _Card(
      title: LocaleKeys.web_order_payment.tr(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(order.isCard ? LucideIcons.creditCard : LucideIcons.banknote, size: 18, color: colors.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  order.isCard ? LocaleKeys.web_order_card.tr() : LocaleKeys.web_order_cod.tr(),
                  style: text.bodyMedium!.copyWith(color: colors.heading, fontWeight: FontWeight.w500),
                ),
              ),
              if (paid || !order.isCard)
                DurraBadge(
                  paid && order.isCard ? LocaleKeys.web_order_paid.tr() : LocaleKeys.web_order_payOnDelivery.tr(),
                  tone: paid ? BadgeTone.success : BadgeTone.neutral,
                ),
            ],
          ),
          Divider(color: colors.border, height: 24),
          SummaryRow(label: LocaleKeys.web_order_subtotal.tr(), value: Money.format(order.subtotal, locale)),
          if (order.discount > 0)
            SummaryRow(
              label: order.promoCode == null
                  ? LocaleKeys.web_order_discount.tr()
                  : '${LocaleKeys.web_order_discount.tr()} (${order.promoCode})',
              value: Money.signed(-order.discount, locale),
              valueColor: colors.success,
            ),
          SummaryRow(
            label: LocaleKeys.web_order_shipping.tr(),
            value: order.shipping == 0 ? LocaleKeys.web_order_free.tr() : Money.format(order.shipping, locale),
            valueColor: order.shipping == 0 ? colors.success : null,
            latin: order.shipping != 0,
          ),
          Divider(color: colors.border, height: 20),
          SummaryRow(label: LocaleKeys.web_order_total.tr(), value: Money.format(order.total, locale), strong: true),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.order, required this.state});

  final OrderModel order;
  final OrderState state;

  Future<void> _cancel(BuildContext context) async {
    final cubit = context.read<OrderCubit>();
    final sure = await confirmAction(
      context,
      title: LocaleKeys.web_order_cancelConfirm.tr(),
      message: LocaleKeys.app_orders_cancelledNote.tr(),
      confirmLabel: LocaleKeys.web_order_cancel.tr(),
      destructive: true,
    );
    if (!sure) return;
    final failure = await cubit.cancel();
    if (failure == null) {
      Haptics.confirmed();
      MessageUtils.showSnackBar(LocaleKeys.web_order_cancelled, type: MessageType.success);
    } else if (failure.hasCode('order.transitionNotAllowed')) {
      MessageUtils.showSnackBar(LocaleKeys.web_order_cancelNotAllowed, type: MessageType.warning);
    } else {
      MessageUtils.showFailure(failure);
    }
  }

  Future<void> _reorder(BuildContext context) async {
    final cart = context.read<CartCubit>();
    final result = await context.read<OrderCubit>().reorder();
    if (!context.mounted) return;
    result.when((r) {
      cart.replace(r.cart);
      Haptics.added();
      unawaited(ReorderSheet.show(context, result: r));
    }, MessageUtils.showFailure);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final whatsapp = context.select<AppConfigCubit, String?>((c) => c.state.store.whatsapp);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DurraButton(
          label: LocaleKeys.web_order_reorder.tr(),
          icon: LucideIcons.rotateCcw,
          size: DurraButtonSize.lg,
          variant: DurraButtonVariant.outline,
          expand: true,
          busy: state.reorderStatus.isLoading,
          onPressed: () => _reorder(context),
        ),
        if (whatsapp != null) ...[
          const SizedBox(height: 10),
          DurraButton(
            label: LocaleKeys.web_order_whatsapp.tr(),
            icon: LucideIcons.messageCircle,
            size: DurraButtonSize.lg,
            variant: DurraButtonVariant.ghost,
            expand: true,
            onPressed: () => ExternalLinks.whatsapp(
              whatsapp,
              message: LocaleKeys.web_order_whatsappMessage.tr(namedArgs: {'reference': order.reference}),
            ),
          ),
        ],
        if (order.canCancel) ...[
          const SizedBox(height: 6),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: colors.danger),
            onPressed: state.cancelStatus.isLoading ? null : () => _cancel(context),
            child: state.cancelStatus.isLoading
                ? const ButtonSpinner(size: 16)
                : Text(LocaleKeys.web_order_cancel.tr()),
          ),
        ],
      ],
    );
  }
}
