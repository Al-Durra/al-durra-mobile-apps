import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../core/shared/cubits/session/session_cubit.dart';
import '../cubit/active_orders_cubit.dart';
import '../data/driver_order.dart';
import 'order_screen.dart';
import 'widgets/animated_rows.dart';
import 'widgets/order_widgets.dart';

/// The driver's home (BUILD-PLAN §8.2): a greeting, three numbers, and the
/// active orders in workflow order. Refreshes on opening and on resume.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final orders = context.read<ActiveOrdersCubit>();
    if (orders.state.status == BaseStatus.initial) orders.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && context.read<SessionCubit>().isSignedIn) {
      context.read<ActiveOrdersCubit>().load(silent: true);
    }
  }

  static String sectionTitle(OrderSection s) => switch (s) {
    OrderSection.toPickUp => LocaleKeys.app_orders_sections_toPickUp.tr(),
    OrderSection.withMe => LocaleKeys.app_orders_sections_withMe.tr(),
    OrderSection.out => LocaleKeys.app_orders_sections_out.tr(),
    OrderSection.retry => LocaleKeys.app_orders_sections_retry.tr(),
  };

  static IconData sectionIcon(OrderSection s) => switch (s) {
    OrderSection.toPickUp => LucideIcons.warehouse,
    OrderSection.withMe => LucideIcons.packageCheck,
    OrderSection.out => LucideIcons.bike,
    OrderSection.retry => LucideIcons.rotateCcw,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final cubit = context.read<ActiveOrdersCubit>();
    return Scaffold(
      backgroundColor: colors.page,
      body: BlocBuilder<ActiveOrdersCubit, ActiveOrdersState>(
        builder: (context, state) {
          final loading = state.status == BaseStatus.loading && state.orders.isEmpty;
          final shown = loading
              ? ActiveOrdersState(orders: [for (var i = 0; i < 3; i++) DriverOrder.placeholder])
              : state;
          final sections = shown.sections;
          return DurraRefresh(
            onRefresh: () => cubit.load(silent: true),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _Header(state: shown, loading: loading),
                ),
                const SliverToBoxAdapter(child: OfflineBanner()),
                if (state.status == BaseStatus.error && state.orders.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: LoadFailedState(message: state.errorMessage, onRetry: cubit.load),
                  )
                else if (state.status == BaseStatus.empty)
                  const SliverFillRemaining(hasScrollBody: false, child: _Empty())
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 24),
                    sliver: SliverList.list(
                      children: [
                        for (final (i, entry) in sections.entries.indexed) ...[
                          Reveal.indexed(
                            i,
                            key: ValueKey(entry.key),
                            child: Skeletonizer(
                              enabled: loading,
                              child: _Section(
                                title: sectionTitle(entry.key),
                                icon: sectionIcon(entry.key),
                                count: entry.value.length,
                                children: [
                                  AnimatedRows<DriverOrder>(
                                    items: entry.value,
                                    keyOf: (o) => o.reference,
                                    builder: (order) => Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: OrderCard(
                                        order: order,
                                        onTap: loading ? () {} : () => Go.to(OrderScreen(order: order)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Night header: greeting, name and the three numbers.
class _Header extends StatelessWidget {
  const _Header({required this.state, required this.loading});

  final ActiveOrdersState state;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const onNight = Color(0xFFFAFAF9);
    final driver = context.select((SessionCubit s) => s.state.driver);
    final name = driver?.firstName;
    return Container(
      decoration: const BoxDecoration(
        color: ColorManager.night,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppSize.radiusXl)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSize.gutter, 12, AppSize.gutter, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  DurraMark(height: 26, color: colors.accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name == null || name.isEmpty
                              ? LocaleKeys.app_orders_helloNoName.tr()
                              : LocaleKeys.app_orders_hello.tr(namedArgs: {'name': name}),
                          style: AppText.display(20, color: onNight),
                        ),
                        Text(
                          LocaleKeys.app_orders_today.tr(),
                          style: TextStyle(color: onNight.withValues(alpha: 0.6), fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  DurraBadge(LocaleKeys.app_badge.tr(), tone: BadgeTone.gold),
                ],
              ),
              const SizedBox(height: 18),
              Skeletonizer(
                enabled: loading,
                child: Row(
                  children: [
                    Expanded(
                      child: _Stat(
                        label: LocaleKeys.app_orders_active.tr(),
                        value: Text('${state.orders.length}', style: _value(onNight)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: _Stat(
                        label: LocaleKeys.app_orders_toCollect.tr(),
                        highlight: true,
                        value: PriceText(state.cashToCollect, size: 19, color: colors.accent),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Stat(
                        label: LocaleKeys.app_orders_outNow.tr(),
                        value: Text('${state.outNow}', style: _value(onNight)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static TextStyle _value(Color c) =>
      AppText.latin(19, weight: FontWeight.w600, color: c).copyWith(fontFeatures: AppFonts.tabular);
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.highlight = false});

  final String label;
  final Widget value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: ColorManager.nightSoft,
        borderRadius: BorderRadius.circular(AppSize.radiusMd),
        border: Border.all(color: highlight ? colors.accent.withValues(alpha: 0.4) : const Color(0x1FFAFAF9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0x99FAFAF9), fontSize: 11),
          ),
          const SizedBox(height: 2),
          FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: value),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.icon, required this.count, required this.children});

  final String title;
  final IconData icon;
  final int count;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 14, 2, 10),
          child: Row(
            children: [
              Icon(icon, size: 18, color: colors.accent),
              const SizedBox(width: 8),
              Text(title, style: Theme.of(context).textTheme.titleSmall!.copyWith(color: colors.heading)),
              const SizedBox(width: 8),
              DurraBadge('$count', latin: true),
            ],
          ),
        ),
        ...children,
      ],
    );
  }
}

/// The scooter resting beside the mark.
class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return EmptyState(
      icon: LucideIcons.bike,
      title: LocaleKeys.app_orders_emptyTitle.tr(),
      message: LocaleKeys.app_orders_emptyBody.tr(),
      illustration: SizedBox(
        height: 96,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            DurraMark(height: 64, color: colors.accent),
            const SizedBox(width: 12),
            const DeliveryVehicle(kind: VehicleKind.scooter, width: 110, moving: false, speedLines: false),
          ],
        ),
      ),
    );
  }
}
