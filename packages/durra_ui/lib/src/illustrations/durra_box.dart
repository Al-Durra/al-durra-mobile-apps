import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../brand/durra_mark.dart';
import '../motion/app_motion.dart';
import '../motion/haptics.dart';
import '../tokens/app_colors.dart';

/// "Your order is in" (BUILD-PLAN §6.3 F): a kraft box drops in, the logo's
/// five facets fall into it one by one, the flaps fold shut, gold tape runs
/// across, the Al Durra seal stamps the front and a few sparks fly.
/// About 1.7 s on its own; pass [progress] to drive it from a larger scene
/// (then [onDone] is not called). Reduced motion shows the sealed box at once.
class DurraBoxSeal extends StatefulWidget {
  const DurraBoxSeal({super.key, this.size = 200, this.onDone, this.semanticLabel, this.progress});

  final double size;
  final VoidCallback? onDone;
  final String? semanticLabel;

  /// 0…1 through the sealing, when a parent owns the clock.
  final Animation<double>? progress;

  static const duration = Duration(milliseconds: 1700);

  @override
  State<DurraBoxSeal> createState() => _DurraBoxSealState();
}

class _DurraBoxSealState extends State<DurraBoxSeal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: DurraBoxSeal.duration);
  bool _started = false;
  bool _stamped = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.progress != null) return;
    if (AppMotion.reduced(context)) {
      _c.value = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onDone?.call());
      return;
    }
    _c.addListener(() {
      if (!_stamped && _c.value >= _Timeline.stamp.begin + 0.03) {
        _stamped = true;
        Haptics.confirmed();
      }
    });
    _c.forward().whenComplete(() {
      if (mounted) widget.onDone?.call();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: widget.semanticLabel,
      image: true,
      child: SizedBox.square(
        dimension: widget.size,
        child: CustomPaint(
          painter: _BoxPainter(
            animation: widget.progress ?? _c,
            kraft: colors.isDark ? const Color(0xFF8C6A3F) : const Color(0xFFD8B27A),
            kraftDark: colors.isDark ? const Color(0xFF6B4F2C) : const Color(0xFFB98F55),
            inside: colors.isDark ? const Color(0xFF3B2B17) : const Color(0xFF9C7440),
            gold: colors.accent,
            ink: colors.isDark ? const Color(0xFF1C1917) : const Color(0xFF1C1917),
            shadow: Colors.black.withValues(alpha: colors.isDark ? 0.5 : 0.14),
          ),
        ),
      ),
    );
  }
}

/// Phases as fractions of the run.
abstract final class _Timeline {
  static const drop = Interval(0, 0.2, curve: AppMotion.overshoot);
  static const facets = Interval(0.14, 0.5);
  static const leftFlap = Interval(0.5, 0.62, curve: Curves.easeInCubic);
  static const rightFlap = Interval(0.56, 0.68, curve: Curves.easeInCubic);
  static const tape = Interval(0.68, 0.78, curve: Curves.easeOutCubic);
  static const stamp = Interval(0.78, 0.88, curve: Curves.easeInCubic);
  static const sparks = Interval(0.86, 1, curve: Curves.easeOutCubic);
}

class _BoxPainter extends CustomPainter {
  _BoxPainter({
    required this.animation,
    required this.kraft,
    required this.kraftDark,
    required this.inside,
    required this.gold,
    required this.ink,
    required this.shadow,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final Color kraft, kraftDark, inside, gold, ink, shadow;

  // The box in a 200 grid.
  static const _left = 46.0, _right = 154.0, _top = 96.0, _bottom = 168.0;
  static const _mid = (_left + _right) / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    canvas.save();
    canvas.scale(size.width / 200, size.height / 200);

    final drop = _Timeline.drop.transform(t);
    final stamp = _Timeline.stamp.transform(t);
    // A small squash as the seal lands.
    final squash = stamp > 0 && stamp < 1 ? math.sin(stamp * math.pi) * 0.04 : 0.0;
    final lift = (1 - drop) * -120;

    // Ground shadow grows as the box lands.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(_mid, _bottom + 6), width: 128 * (0.5 + 0.5 * drop), height: 10 * drop),
      Paint()
        ..color = shadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    canvas.save();
    canvas.translate(0, lift);
    canvas.translate(_mid, _bottom);
    canvas.scale(1 + squash, 1 - squash);
    canvas.translate(-_mid, -_bottom);

    // The opening (inside of the box), seen while open.
    final closed = _Timeline.rightFlap.transform(t);
    if (closed < 1) {
      final open = Path()
        ..moveTo(_left, _top)
        ..lineTo(_left + 10, _top - 12)
        ..lineTo(_right - 10, _top - 12)
        ..lineTo(_right, _top)
        ..close();
      canvas.drawPath(open, Paint()..color = inside);
    }

    _facets(canvas, t);

    // Front face.
    final front = RRect.fromLTRBR(_left, _top, _right, _bottom, const Radius.circular(3));
    canvas.drawRRect(
      front,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kraft, kraftDark],
        ).createShader(front.outerRect),
    );
    canvas.drawLine(
      const Offset(_left, _top + 1),
      const Offset(_right, _top + 1),
      Paint()
        ..color = kraftDark
        ..strokeWidth = 2,
    );

    // Flaps: hinged on the top edge, folding from open to shut.
    _flap(canvas, hinge: const Offset(_left, _top), towards: 1, fold: _Timeline.leftFlap.transform(t));
    _flap(canvas, hinge: const Offset(_right, _top), towards: -1, fold: closed);

    // Gold tape: across the top seam, then down the front.
    final tape = _Timeline.tape.transform(t);
    if (tape > 0) {
      final paint = Paint()..color = gold;
      final across = (tape / 0.5).clamp(0.0, 1.0);
      canvas.drawRect(Rect.fromLTWH(_mid - 9, _top - 6, 18, 6 * across + 0.01), paint);
      final down = ((tape - 0.3) / 0.7).clamp(0.0, 1.0);
      canvas.drawRect(Rect.fromLTWH(_mid - 9, _top, 18, (_bottom - _top) * down), paint);
      canvas.drawRect(
        Rect.fromLTWH(_mid - 9, _top, 3, (_bottom - _top) * down),
        Paint()..color = Colors.white.withValues(alpha: 0.18),
      );
    }

    // The seal: an ink disc with the gold mark, stamped from above.
    if (stamp > 0) {
      final scale = lerpDouble(2.2, 1, stamp)!;
      const centre = Offset(_mid, (_top + _bottom) / 2 + 2);
      canvas.save();
      canvas.translate(centre.dx, centre.dy);
      canvas.scale(scale);
      canvas.drawCircle(Offset.zero, 21, Paint()..color = ink.withValues(alpha: stamp));
      canvas.drawCircle(
        Offset.zero,
        18,
        Paint()
          ..color = gold.withValues(alpha: stamp)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      canvas.translate(-14, -11);
      DurraMarkPainter(color: gold.withValues(alpha: stamp)).paint(canvas, const Size(28, 22));
      canvas.restore();
    }
    canvas.restore();

    _sparks(canvas, _Timeline.sparks.transform(t));
    canvas.restore();
  }

  /// The five facets of the mark fall into the open box, one after another.
  void _facets(Canvas canvas, double t) {
    final phase = _Timeline.facets;
    if (t < phase.begin || t > _Timeline.rightFlap.end) return;
    final local = ((t - phase.begin) / (phase.end - phase.begin)).clamp(0.0, 1.0);
    const order = [0, 1, 2, 3, 4];
    for (var i = 0; i < order.length; i++) {
      final start = i * 0.14;
      final p = ((local - start) / 0.44).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final eased = Curves.easeInQuad.transform(p);
      final blade = DurraGeometry.paths[order[i]];
      final centroid = DurraGeometry.centroids[order[i]];
      final x = _mid + (i - 2) * 16.0;
      final y = lerpDouble(-20, _top + 24, eased)!;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate((1 - eased) * (i.isEven ? 0.6 : -0.6));
      canvas.scale(0.17);
      canvas.translate(-centroid.dx, -centroid.dy);
      canvas.drawPath(blade, Paint()..color = gold);
      canvas.restore();
    }
  }

  void _flap(Canvas canvas, {required Offset hinge, required int towards, required double fold}) {
    // Open: tilted out and up (−125°). Shut: lying across the top (0°).
    final angle = lerpDouble(-2.2, 0, fold)! * towards;
    const length = (_right - _left) / 2;
    canvas.save();
    canvas.translate(hinge.dx, hinge.dy);
    canvas.rotate(angle);
    final rect = towards > 0 ? const Rect.fromLTWH(0, -7, length, 7) : const Rect.fromLTWH(-length, -7, length, 7);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(1.5)),
      Paint()..color = fold < 0.5 ? kraftDark : kraft,
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.bottom - 1.5, rect.width, 1.5),
      Paint()..color = kraftDark.withValues(alpha: 0.8),
    );
    canvas.restore();
  }

  void _sparks(Canvas canvas, double p) {
    if (p <= 0 || p >= 1) return;
    final paint = Paint()
      ..color = gold.withValues(alpha: 1 - p)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;
    const centre = Offset(_mid, (_top + _bottom) / 2);
    for (var i = 0; i < 8; i++) {
      final a = -math.pi / 2 + (i - 3.5) * 0.42;
      final dir = Offset(math.cos(a), math.sin(a));
      final from = centre + dir * (40 + 40 * p);
      final to = centre + dir * (48 + 52 * p);
      canvas.drawLine(from, to, paint);
    }
  }

  @override
  bool shouldRepaint(_BoxPainter old) => old.gold != gold || old.kraft != kraft;
}
