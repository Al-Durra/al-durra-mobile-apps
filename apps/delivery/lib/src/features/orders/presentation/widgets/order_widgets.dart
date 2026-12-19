import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../config/language/locale_keys.g.dart';
import '../../../../core/shared/cubits/online/online_cubit.dart';
import '../../data/driver_order.dart';

/// The status chip: the website's words (`order.status.*`), the driver's tones.
class DriverStatusBadge extends StatelessWidget {
  const DriverStatusBadge(this.status, {super.key});

  final String status;

  static BadgeTone tone(String status) => switch (status) {
    DriverStatus.pickedUp => BadgeTone.ink,
    DriverStatus.outForDelivery => BadgeTone.gold,
    DriverStatus.failedAttempt => BadgeTone.warning,
    DriverStatus.delivered => BadgeTone.success,
    _ => BadgeTone.neutral,
  };

  static String label(String status) {
    final key = 'web.order.status.$status';
    return trExists(key) ? key.tr() : status;
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.standard,
    child: DurraBadge(label(status), key: ValueKey(status), tone: tone(status)),
  );
}

/// A surface card with an optional small heading (the website's `Card`).
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, this.title, this.icon, this.trailing, required this.child, this.padding});

  final String? title;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Row(
              children: [
                if (icon != null) ...[Icon(icon, size: 16, color: colors.accent), const SizedBox(width: 8)],
                Expanded(
                  child: Text(title!, style: text.labelLarge!.copyWith(color: colors.mutedText)),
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

/// "You're offline: steps need a connection" (BUILD-PLAN §8.1).
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final online = context.watch<OnlineCubit>().state;
    return AnimatedSize(
      duration: AppMotion.standard,
      curve: AppMotion.enter,
      child: online
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: AppSize.gutter, vertical: 10),
                color: colors.tint(colors.warning),
                child: Row(
                  children: [
                    Icon(LucideIcons.wifiOff, size: 18, color: colors.warning),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        LocaleKeys.app_common_offline.tr(),
                        style: Theme.of(context).textTheme.bodySmall!
                            .copyWith(color: colors.warning, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

/// Cash on delivery with the amount, or "Card" / "Paid".
class CollectChip extends StatelessWidget {
  const CollectChip({super.key, required this.order});

  final DriverOrder order;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (!order.isCash) {
      return DurraBadge(
        order.paymentMethod == 'card' ? LocaleKeys.app_orders_card.tr() : LocaleKeys.app_orders_paid.tr(),
        tone: BadgeTone.success,
        icon: LucideIcons.creditCard,
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(LucideIcons.banknote, size: 16, color: colors.accent),
        const SizedBox(width: 6),
        PriceText(order.amountToCollect, size: 15, color: colors.heading),
      ],
    );
  }
}

/// One row on the orders list.
class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, required this.onTap});

  final DriverOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final isOut = order.status == DriverStatus.outForDelivery;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(AppSize.radiusLg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSize.radiusLg),
            border: Border.all(color: isOut ? colors.accentLine : colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: LatinText(
                        order.reference,
                        style: AppText.latin(13, weight: FontWeight.w600, color: colors.heading, letterSpacing: 0.4),
                      ),
                    ),
                  ),
                  DriverStatusBadge(order.status),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                order.recipient,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleSmall!.copyWith(color: colors.heading),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(LucideIcons.mapPin, size: 14, color: colors.mutedText),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      order.area,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall!.copyWith(color: colors.mutedText),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(height: 1, color: colors.border),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(LucideIcons.package, size: 15, color: colors.mutedText),
                  const SizedBox(width: 6),
                  Text(
                    LocaleKeys.app_common_items.plural(order.itemCount),
                    style: text.bodySmall!.copyWith(color: colors.mutedText),
                  ),
                  if (order.hasDeliveryPhoto) ...[
                    const SizedBox(width: 10),
                    Tooltip(
                      message: LocaleKeys.app_orders_photo.tr(),
                      child: Icon(LucideIcons.camera, size: 15, color: colors.success),
                    ),
                  ],
                  const Spacer(),
                  CollectChip(order: order),
                  const SizedBox(width: 4),
                  Icon(LucideIcons.chevronRight, size: 18, color: colors.mutedText).mirrored(context),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 6.3 K: a route draws from the warehouse to the pin and the scooter leaves along it (1.2 s).
class OutForDeliveryScene extends StatefulWidget {
  const OutForDeliveryScene({super.key});

  @override
  State<OutForDeliveryScene> createState() => _OutForDeliverySceneState();
}

class _OutForDeliverySceneState extends State<OutForDeliveryScene> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
  late final _route = CurvedAnimation(
    parent: _c,
    curve: const Interval(0, 0.55, curve: Curves.easeOut),
  );
  late final _ride = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.25, 1, curve: Curves.easeInOutCubic),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isAnimating || _c.isCompleted) return;
    if (AppMotion.reduced(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    const scooter = 64.0;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.accentLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 56,
            child: LayoutBuilder(
              builder: (context, box) => AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  const icon = 28.0;
                  final from = icon + 6;
                  final to = box.maxWidth - icon - 6;
                  final travel = from - scooter / 2 + (to - from) * _ride.value;
                  double x(double v, double w) => rtl ? box.maxWidth - v - w : v;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _RoutePainter(
                            progress: _route.value,
                            from: from,
                            to: to,
                            y: 44,
                            color: colors.accent,
                            rtl: rtl,
                          ),
                        ),
                      ),
                      Positioned(
                        left: x(0, icon),
                        top: 30,
                        child: Icon(LucideIcons.warehouse, size: icon, color: colors.heading),
                      ),
                      Positioned(
                        left: x(box.maxWidth - icon, icon),
                        top: 28 - 8 * _route.value,
                        child: Opacity(
                          opacity: _route.value,
                          child: Icon(LucideIcons.mapPin, size: icon, color: colors.accent),
                        ),
                      ),
                      if (_ride.value > 0 && _ride.value < 1)
                        Positioned(
                          left: x(travel, scooter),
                          top: 44 - scooter * 0.7 + 2,
                          child: const DeliveryVehicle(kind: VehicleKind.scooter, width: scooter, speedLines: false),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          FadeTransition(
            opacity: _ride,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(LocaleKeys.app_steps_outTitle.tr(), style: text.titleSmall!.copyWith(color: colors.heading)),
                Text(LocaleKeys.app_steps_outBody.tr(), style: text.bodySmall!.copyWith(color: colors.mutedText)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter({
    required this.progress,
    required this.from,
    required this.to,
    required this.y,
    required this.color,
    required this.rtl,
  });

  final double progress;
  final double from;
  final double to;
  final double y;
  final Color color;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    if (rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final end = from + (to - from) * progress;
    for (var x = from; x < end; x += 10) {
      canvas.drawLine(Offset(x, y), Offset((x + 5).clamp(from, end), y), paint);
    }
  }

  @override
  bool shouldRepaint(_RoutePainter old) => old.progress != progress || old.color != color || old.rtl != rtl;
}

/// "Placed 16 Dec, 10:15" in the reader's language, Latin digits.
String placedLabel(BuildContext context, DateTime? at) {
  if (at == null) return '';
  final locale = context.locale.languageCode;
  return LocaleKeys.app_order_placedAt.tr(namedArgs: {'date': StoreDate.dateTime(at, locale)});
}
