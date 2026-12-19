import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/shell_tabs.dart';
import '../../../config/language/locale_keys.g.dart';
import '../cubit/orders_cubit.dart';
import '../data/order_models.dart';
import 'order_screen.dart';
import 'order_status.dart';

/// "My orders" (account/show.tsx's order history), paged.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => OrdersCubit()..load(), child: const _OrdersView());
}

class _OrdersView extends StatelessWidget {
  const _OrdersView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(title: Text(LocaleKeys.web_account_ordersTitle.tr())),
      body: BlocBuilder<OrdersCubit, OrdersState>(
        builder: (context, state) {
          final cubit = context.read<OrdersCubit>();
          return switch (state.status) {
            BaseStatus.error => LoadFailedState(message: state.errorMessage, onRetry: cubit.load),
            BaseStatus.empty => EmptyState(
              icon: LucideIcons.package,
              message: LocaleKeys.web_account_ordersEmpty.tr(),
              actionLabel: LocaleKeys.web_cart_continue.tr(),
              onAction: () {
                ShellTabs.select(ShellTab.shop);
                Go.popToFirst();
              },
            ),
            BaseStatus.success => DurraRefresh(
              onRefresh: () => cubit.load(silent: true),
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.metrics.extentAfter < 400) cubit.loadMore();
                  return false;
                },
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 32),
                  itemCount: state.orders.length + (state.hasMore ? 1 : 0),
                  itemBuilder: (context, i) => i == state.orders.length
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: DurraLoader(size: 28)),
                        )
                      : Reveal.indexed(
                          i,
                          child: OrderCard(
                            order: state.orders[i],
                            onTap: () async {
                              await Go.to(OrderScreen(reference: state.orders[i].reference));
                              await cubit.load(silent: true);
                            },
                          ),
                        ),
                ),
              ),
            ),
            _ => Skeletonizer(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 32),
                children: [for (var i = 0; i < 5; i++) OrderCard(order: OrderSummary.placeholder)],
              ),
            ),
          };
        },
      ),
    );
  }
}

/// One order in a list: reference, status, date, items and total.
class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, this.onTap});

  final OrderSummary order;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final locale = context.locale.languageCode;
    final open = OrderStatusText.isOpen(order.status) && order.status != OrderStatuses.placed;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSize.radiusLg),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSize.radiusLg),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: order.isProblem ? colors.danger.withValues(alpha: 0.1) : colors.accentSoft,
                    borderRadius: BorderRadius.circular(AppSize.radiusMd),
                  ),
                  child: Icon(
                    switch (order.status) {
                      OrderStatuses.delivered => LucideIcons.packageCheck,
                      OrderStatuses.cancelled => LucideIcons.packageX,
                      _ when open => LucideIcons.truck,
                      _ => LucideIcons.package,
                    },
                    size: 20,
                    color: order.isProblem || order.status == OrderStatuses.cancelled ? colors.danger : colors.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LatinText(
                        order.reference,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.latin(15, weight: FontWeight.w600, color: colors.heading),
                      ),
                      const SizedBox(height: 6),
                      OrderStatusBadge(status: order.status, isProblem: order.isProblem),
                      const SizedBox(height: 6),
                      Text(
                        [
                          if (order.placedAt != null) StoreDate.date(order.placedAt!, locale),
                          LocaleKeys.app_orders_items.plural(order.itemCount),
                        ].join(' · '),
                        style: text.labelSmall!.copyWith(color: colors.mutedText),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                PriceText(order.total, size: 14),
                const SizedBox(width: 4),
                Icon(LucideIcons.chevronRight, size: 18, color: colors.mutedText).mirrored(context),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
