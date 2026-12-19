import 'dart:math' as math;

import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../data/driver_order.dart';
import 'order_screen.dart';

/// 6.3 I, about 3.5 s and skippable: the scooter brings the Durra box to the
/// door, a check strokes itself, and the cash collected counts up.
class DeliveredScreen extends StatefulWidget {
  const DeliveredScreen({super.key, required this.result, this.next});

  final DeliveredResult result;

  /// The next active order, if any ("Next order").
  final DriverOrder? next;

  @override
  State<DeliveredScreen> createState() => _DeliveredScreenState();
}

class _DeliveredScreenState extends State<DeliveredScreen> with SingleTickerProviderStateMixin {
  static const _total = Duration(milliseconds: 3500);
  late final AnimationController _c = AnimationController(vsync: this, duration: _total);
  bool _buzzed = false;

  Animation<double> _span(int fromMs, int toMs, [Curve curve = Curves.linear]) => CurvedAnimation(
    parent: _c,
    curve: Interval(fromMs / _total.inMilliseconds, toMs / _total.inMilliseconds, curve: curve),
  );

  late final _road = _span(0, 400, Curves.easeOut);
  late final _ride = _span(300, 1400, Curves.easeOutCubic);
  late final _hop = _span(1400, 1900, Curves.easeInOut);
  late final _check = _span(1900, 2400, Curves.easeOutCubic);
  late final _cash = _span(2300, 3200, Curves.easeOutCubic);
  late final _confetti = _span(2600, 3500);
  late final _actions = _span(2600, 3100, AppMotion.enter);

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (!_buzzed && _c.value >= 1900 / 3500) {
        _buzzed = true;
        Haptics.confirmed();
      }
    });
  }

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

  void _skip() {
    if (!_c.isCompleted) _c.value = 1;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final cash = widget.result.cashCollected;
    final locale = context.locale.languageCode;
    const night = ColorManager.night;
    const onNight = Color(0xFFFAFAF9);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: night,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _skip,
          child: Stack(
            children: [
              SafeArea(
                child: Column(
                  children: [
                    Align(
                      alignment: AlignmentDirectional.topEnd,
                      child: AnimatedBuilder(
                        animation: _c,
                        builder: (context, _) => Opacity(
                          opacity: _c.isCompleted ? 0 : 0.6,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              LocaleKeys.app_common_tapToSkip.tr(),
                              style: const TextStyle(color: onNight, fontSize: 12),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 200,
                      child: _DoorstepStage(road: _road, ride: _ride, hop: _hop),
                    ),
                    const SizedBox(height: 8),
                    _CheckRing(progress: _check, color: colors.accent),
                    const SizedBox(height: 16),
                    FadeTransition(
                      opacity: _check,
                      child: Text(LocaleKeys.app_delivered_title.tr(), style: AppText.display(26, color: onNight)),
                    ),
                    const SizedBox(height: 4),
                    LatinText(
                      widget.result.reference,
                      style: AppText.latin(13, color: onNight.withValues(alpha: 0.6), letterSpacing: 0.6),
                    ),
                    const SizedBox(height: 24),
                    FadeTransition(
                      opacity: _cash,
                      child: cash == null
                          ? Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 32),
                              child: Text(
                                LocaleKeys.app_delivered_cardPaid.tr(),
                                textAlign: TextAlign.center,
                                style: TextStyle(color: onNight.withValues(alpha: 0.8), fontSize: 15, height: 1.6),
                              ),
                            )
                          : Column(
                              children: [
                                Text(
                                  LocaleKeys.app_delivered_collected.tr(),
                                  style: TextStyle(color: onNight.withValues(alpha: 0.7), fontSize: 14),
                                ),
                                const SizedBox(height: 4),
                                AnimatedBuilder(
                                  animation: _cash,
                                  builder: (context, _) => LatinText(
                                    Money.format((cash * _cash.value).round(), locale),
                                    style: AppText.latin(
                                      34,
                                      weight: FontWeight.w600,
                                      color: colors.accent,
                                    ).copyWith(fontFeatures: AppFonts.tabular),
                                  ),
                                ),
                              ],
                            ),
                    ),
                    const Spacer(),
                    FadeTransition(
                      opacity: _actions,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(_actions),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(AppSize.gutter, 0, AppSize.gutter, AppSize.gutter),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (widget.next != null) ...[
                                DurraButton(
                                  label: LocaleKeys.app_delivered_next.tr(),
                                  variant: DurraButtonVariant.gold,
                                  size: DurraButtonSize.lg,
                                  trailingIcon: LucideIcons.arrowRight,
                                  expand: true,
                                  onPressed: () => Go.off(OrderScreen(order: widget.next!)),
                                ),
                                const SizedBox(height: 10),
                              ],
                              DurraButton(
                                label: LocaleKeys.app_delivered_back.tr(),
                                variant: widget.next == null ? DurraButtonVariant.gold : DurraButtonVariant.light,
                                size: DurraButtonSize.lg,
                                expand: true,
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned.fill(
                child: FacetConfetti(
                  progress: _confetti,
                  colors: [colors.accent, ColorManager.darkAccentInk, onNight, ColorManager.lightAccentLine],
                  count: 28,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The road, the door and the scooter (the same drawing language as the client's route strip).
class _DoorstepStage extends StatelessWidget {
  const _DoorstepStage({required this.road, required this.ride, required this.hop});

  final Animation<double> road;
  final Animation<double> ride;
  final Animation<double> hop;

  static const _scooter = 120.0;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final accent = context.colors.accent;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        const roadY = 170.0;
        final doorX = w - 78; // the door's start edge, measured from the reading start
        final stopX = doorX - _scooter - 6;
        return AnimatedBuilder(
          animation: Listenable.merge([road, ride, hop]),
          builder: (context, _) {
            double x(double fromStart, double width) => rtl ? w - fromStart - width : fromStart;
            final riding = ride.value > 0 && ride.value < 1;
            final scooterStart = -_scooter + (stopX + _scooter) * ride.value;
            // The box: from the scooter's carrier onto the step, in an arc.
            final boxFrom = Offset(scooterStart + 18, roadY - 58);
            final boxTo = Offset(doorX - 16, roadY - 16);
            final t = hop.value;
            final boxPos = Offset.lerp(boxFrom, boxTo, t)! + Offset(0, -math.sin(t * math.pi) * 44);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _DoorPainter(
                      road: road.value,
                      glow: hop.value,
                      rtl: rtl,
                      roadY: roadY,
                      doorX: doorX,
                      gold: accent,
                    ),
                  ),
                ),
                if (ride.value > 0)
                  Positioned(
                    left: x(scooterStart, _scooter),
                    top: roadY - 84 + 2,
                    child: DeliveryVehicle(
                      kind: VehicleKind.scooter,
                      width: _scooter,
                      moving: riding,
                      speedLines: riding && ride.value < 0.85,
                    ),
                  ),
                if (t > 0)
                  Positioned(
                    left: x(boxPos.dx, 22),
                    top: boxPos.dy,
                    child: _Parcel(gold: accent),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _Parcel extends StatelessWidget {
  const _Parcel({required this.gold});

  final Color gold;

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 16,
    decoration: BoxDecoration(
      color: const Color(0xFFC9A26B),
      borderRadius: BorderRadius.circular(2),
      border: Border.all(color: const Color(0xFF8A6A3E), width: 0.8),
    ),
    alignment: Alignment.center,
    child: Container(width: 22, height: 3, color: gold),
  );
}

class _DoorPainter extends CustomPainter {
  _DoorPainter({
    required this.road,
    required this.glow,
    required this.rtl,
    required this.roadY,
    required this.doorX,
    required this.gold,
  });

  final double road;
  final double glow;
  final bool rtl;
  final double roadY;
  final double doorX;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    if (rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    // The road draws from the start edge.
    final line = Paint()
      ..color = const Color(0x33FAFAF9)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(16, roadY), Offset(16 + (size.width - 32) * road, roadY), line);
    final dash = Paint()
      ..color = const Color(0x1FFAFAF9)
      ..strokeWidth = 1.5;
    for (var x = 24.0; x < (size.width - 32) * road; x += 18) {
      canvas.drawLine(Offset(x, roadY + 10), Offset(x + 8, roadY + 10), dash);
    }
    if (road < 0.6) return;
    final doorIn = ((road - 0.6) / 0.4).clamp(0.0, 1.0);

    // The door: charcoal, gold frame, a step and a small lamp.
    final frame = Rect.fromLTWH(doorX, roadY - 92 * doorIn, 50, 92 * doorIn);
    if (glow > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(frame.inflate(10), const Radius.circular(8)),
        Paint()
          ..color = gold.withValues(alpha: 0.28 * math.sin(glow * math.pi / 2))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }
    canvas
      ..drawRect(frame, Paint()..color = const Color(0xFF292524))
      ..drawRect(
        frame.deflate(1.5),
        Paint()
          ..color = gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      )
      ..drawRect(
        Rect.fromLTWH(frame.left + 8, frame.top + 10, frame.width - 16, frame.height * 0.36),
        Paint()..color = const Color(0xFF1C1917),
      )
      ..drawCircle(Offset(frame.right - 12, frame.top + frame.height * 0.6), 2.6, Paint()..color = gold)
      ..drawRect(Rect.fromLTWH(doorX - 20, roadY - 4, 86, 4), Paint()..color = const Color(0xFF44403C));
  }

  @override
  bool shouldRepaint(_DoorPainter old) => old.road != road || old.glow != glow || old.rtl != rtl;
}

/// A large check that strokes itself inside a gold ring.
class _CheckRing extends StatelessWidget {
  const _CheckRing({required this.progress, required this.color});

  final Animation<double> progress;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 84,
    child: AnimatedBuilder(
      animation: progress,
      builder: (context, _) => CustomPaint(painter: _CheckPainter(progress.value, color)),
    ),
  );
}

class _CheckPainter extends CustomPainter {
  _CheckPainter(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final center = size.center(Offset.zero);
    final ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final ringT = (t / 0.55).clamp(0.0, 1.0);
    canvas
      ..drawCircle(center, size.width / 2 - 2, Paint()..color = color.withValues(alpha: 0.12 * ringT))
      ..drawArc(
        Rect.fromCircle(center: center, radius: size.width / 2 - 2),
        -math.pi / 2,
        math.pi * 2 * ringT,
        false,
        ring,
      );
    final checkT = ((t - 0.4) / 0.6).clamp(0.0, 1.0);
    if (checkT <= 0) return;
    final path = Path()
      ..moveTo(size.width * 0.3, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.66)
      ..lineTo(size.width * 0.72, size.height * 0.38);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * checkT),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t || old.color != color;
}
