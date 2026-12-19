import 'dart:async';
import 'dart:math' as math;

import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/shell_tabs.dart';
import '../../../config/language/locale_keys.g.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/push/push_coordinator.dart';
import '../../orders/data/order_models.dart';
import '../../orders/presentation/order_screen.dart';
import '../../orders/presentation/order_status.dart';

/// The confirmation (BUILD-PLAN §6.3 F): the order is boxed and sealed, the
/// van takes it, the road it leaves becomes the order's progress, confetti
/// falls and the details rise. Tap the scene to skip.
class OrderPlacedScreen extends StatefulWidget {
  const OrderPlacedScreen({super.key, required this.order});

  final OrderModel order;

  @override
  State<OrderPlacedScreen> createState() => _OrderPlacedScreenState();
}

class _OrderPlacedScreenState extends State<OrderPlacedScreen> with TickerProviderStateMixin {
  late final AnimationController _scene = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3400),
  );
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  bool _started = false;
  bool _sealed = false;
  bool _revealed = false;

  // Scene phases.
  static const _box = Interval(0, 0.5);
  static const _vanIn = Interval(0.44, 0.6, curve: Curves.easeOutCubic);
  static const _hop = Interval(0.6, 0.7, curve: Curves.easeInOutCubic);
  static const _vanOut = Interval(0.7, 0.86, curve: Curves.easeInCubic);
  static const _route = Interval(0.7, 0.9);
  static const _strip = Interval(0.84, 1, curve: Curves.easeOutCubic);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduced(context)) {
      _scene.value = 1;
      _revealed = true;
      _asked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) getIt<PushCoordinator>().askAfterFirstOrder(context);
      });
      return;
    }
    _scene.addListener(_cues);
    unawaited(_scene.forward());
  }

  void _cues() {
    final t = _scene.value;
    if (!_sealed && t >= 0.41) {
      _sealed = true;
      Haptics.confirmed();
    }
    if (!_revealed && t >= 0.84) {
      setState(() => _revealed = true);
      unawaited(_confetti.forward());
    }
    if (!_asked && t >= 1) {
      _asked = true;
      // The first order is the moment notifications make sense (BUILD-PLAN §10).
      unawaited(getIt<PushCoordinator>().askAfterFirstOrder(context));
    }
  }

  bool _asked = false;

  void _skip() {
    if (_scene.isCompleted) return;
    _scene.value = 1;
    if (!_revealed) setState(() => _revealed = true);
  }

  @override
  void dispose() {
    _scene.dispose();
    _confetti.dispose();
    super.dispose();
  }

  void _continue() {
    ShellTabs.select(ShellTab.home);
    Go.popToFirst();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final order = widget.order;
    final locale = context.locale.languageCode;
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [IconButton(tooltip: UiKeys.close.tr(), onPressed: _continue, icon: const Icon(LucideIcons.x))],
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(AppSize.gutter, 0, AppSize.gutter, 32),
            children: [
              Semantics(
                label: LocaleKeys.web_order_success.tr(),
                hint: LocaleKeys.app_checkout_tapToSkip.tr(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _skip,
                  child: AnimatedBuilder(
                    animation: _scene,
                    // Once the van has gone, the empty road folds away under the strip.
                    builder: (context, child) =>
                        SizedBox(height: 220 - 150 * _strip.transform(_scene.value), child: child),
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        maxHeight: 220,
                        child: _Scene(scene: _scene),
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: _scene,
                builder: (context, child) {
                  final v = _strip.transform(_scene.value);
                  return Opacity(
                    opacity: v,
                    child: Transform.translate(offset: Offset(0, 12 * (1 - v)), child: child),
                  );
                },
                child: RouteStrip(step: 0, labels: OrderStatusText.steps()),
              ),
              const SizedBox(height: 8),
              if (_revealed) ...[
                Reveal(
                  child: Column(
                    children: [
                      Text(
                        LocaleKeys.web_order_success.tr(),
                        textAlign: TextAlign.center,
                        style: AppText.display(26, color: colors.heading),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        LocaleKeys.web_order_successBody.tr(),
                        textAlign: TextAlign.center,
                        style: text.bodyMedium!.copyWith(color: colors.mutedText, height: 1.7),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Reveal(
                  delay: AppMotion.stagger(2),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(AppSize.radiusLg),
                      border: Border.all(color: colors.border),
                      boxShadow: AppShadows.card(colors.isDark),
                    ),
                    child: Column(
                      children: [
                        Row(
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
                                    style: AppText.latin(
                                      18,
                                      weight: FontWeight.w600,
                                      color: colors.heading,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton.outlined(
                              tooltip: LocaleKeys.web_order_copy.tr(),
                              onPressed: () async {
                                await Clipboard.setData(ClipboardData(text: order.reference));
                                Haptics.selection();
                                MessageUtils.showSnackBar(LocaleKeys.app_checkout_copied, type: MessageType.success);
                              },
                              icon: const Icon(LucideIcons.copy, size: 18),
                            ),
                          ],
                        ),
                        Divider(color: colors.border, height: 28),
                        _Fact(
                          icon: LucideIcons.receipt,
                          label: LocaleKeys.web_order_total.tr(),
                          value: Money.format(order.total, locale),
                          latin: true,
                        ),
                        _Fact(
                          icon: order.isCard ? LucideIcons.creditCard : LucideIcons.banknote,
                          label: LocaleKeys.web_order_payment.tr(),
                          value: order.isCard ? LocaleKeys.web_order_card.tr() : LocaleKeys.web_order_cod.tr(),
                        ),
                        _Fact(
                          icon: LucideIcons.mapPin,
                          label: LocaleKeys.app_checkout_deliverTo.tr(),
                          value: [order.city, order.governorate].where((s) => s.isNotEmpty).join('، '),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Reveal(
                  delay: AppMotion.stagger(4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DurraButton(
                        label: LocaleKeys.app_checkout_trackOrder.tr(),
                        size: DurraButtonSize.lg,
                        expand: true,
                        icon: LucideIcons.truck,
                        onPressed: () => Go.off(OrderScreen(reference: order.reference, preview: order)),
                      ),
                      const SizedBox(height: 10),
                      DurraButton(
                        label: LocaleKeys.web_order_continue.tr(),
                        size: DurraButtonSize.lg,
                        variant: DurraButtonVariant.outline,
                        expand: true,
                        onPressed: _continue,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        LocaleKeys.web_order_trackNote.tr(),
                        textAlign: TextAlign.center,
                        style: text.labelSmall!.copyWith(color: colors.mutedText),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          Positioned.fill(
            child: FacetConfetti(progress: _confetti, colors: [colors.accent, colors.accentLine, colors.heading]),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value, this.latin = false});

  final IconData icon;
  final String label;
  final String value;
  final bool latin;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 17, color: colors.accent),
          const SizedBox(width: 10),
          Text(label, style: text.bodySmall!.copyWith(color: colors.mutedText)),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: latin
                  ? LatinText(
                      value,
                      style: AppText.latin(14, weight: FontWeight.w600, color: colors.heading),
                    )
                  : Text(
                      value,
                      textAlign: TextAlign.end,
                      style: text.bodyMedium!.copyWith(color: colors.heading, fontWeight: FontWeight.w500),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The box, the van and the road, on one clock.
class _Scene extends StatelessWidget {
  const _Scene({required this.scene});

  final AnimationController scene;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dir = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final mid = w / 2;
        const ground = 196.0;
        const boxSize = 168.0;
        const vanWidth = 150.0;
        const vanHeight = vanWidth * 64 / 120;
        // The van stops a little ahead of the box; its cargo door is where the box lands.
        final vanStop = mid + dir * 34;
        final vanStart = mid - dir * (w / 2 + vanWidth);
        final vanEnd = mid + dir * (w / 2 + vanWidth);
        final door = Offset(vanStop - dir * vanWidth * 0.18, ground - vanHeight * 0.55);
        final boxProgress = CurvedAnimation(parent: scene, curve: _OrderPlacedScreenState._box);
        return AnimatedBuilder(
          animation: scene,
          builder: (context, _) {
            final t = scene.value;
            final vanIn = _OrderPlacedScreenState._vanIn.transform(t);
            final vanOut = _OrderPlacedScreenState._vanOut.transform(t);
            final hop = _OrderPlacedScreenState._hop.transform(t);
            final route = _OrderPlacedScreenState._route.transform(t);
            final strip = _OrderPlacedScreenState._strip.transform(t);
            final vanX = t < _OrderPlacedScreenState._vanOut.begin
                ? vanStart + (vanStop - vanStart) * vanIn
                : vanStop + (vanEnd - vanStop) * vanOut;
            final driving = (t > _OrderPlacedScreenState._vanIn.begin && vanIn < 1) || (vanOut > 0 && vanOut < 1);
            // The box: sealed in place, then an arc into the van.
            final boxCentre = Offset(mid, ground - boxSize * 0.28);
            final boxAt = Offset.lerp(boxCentre, door, hop)! + Offset(0, -math.sin(hop * math.pi) * 70);
            final boxScale = 1 - 0.78 * hop;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                // The route the van leaves: a dotted gold line from the box to the edge.
                if (route > 0)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _RoutePainter(
                        from: mid,
                        to: vanX - dir * vanWidth * 0.5,
                        y: ground + 4,
                        color: colors.accent.withValues(alpha: 1 - strip),
                      ),
                    ),
                  ),
                if (hop < 1)
                  Positioned(
                    left: boxAt.dx - boxSize / 2,
                    top: boxAt.dy - boxSize / 2 - 10,
                    child: Opacity(
                      opacity: (1 - (hop - 0.75).clamp(0.0, 0.25) * 4),
                      child: Transform.scale(
                        scale: boxScale,
                        child: DurraBoxSeal(size: boxSize, progress: boxProgress),
                      ),
                    ),
                  ),
                if (t >= _OrderPlacedScreenState._vanIn.begin && vanOut < 1)
                  Positioned(
                    left: vanX - vanWidth / 2,
                    top: ground - vanHeight,
                    child: DeliveryVehicle(width: vanWidth, moving: driving, speedLines: driving, headlight: true),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter({required this.from, required this.to, required this.y, required this.color});

  final double from, to, y;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final a = math.min(from, to), b = math.max(from, to);
    for (var x = a; x < b; x += 11) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 4, b), y), paint);
    }
  }

  @override
  bool shouldRepaint(_RoutePainter old) => old.from != from || old.to != to || old.color != color;
}
