import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../brand/durra_mark.dart';
import '../tokens/app_colors.dart';

/// The colours a vehicle is painted in, taken from the theme so a van reads
/// on the page in light and dark.
@immutable
class VehiclePalette {
  const VehiclePalette({
    required this.body,
    required this.accent,
    required this.onAccent,
    required this.glass,
    required this.tyre,
    required this.hub,
    required this.shadow,
    required this.light,
  });

  factory VehiclePalette.of(AppColors c) => VehiclePalette(
    body: c.isDark ? const Color(0xFFF5F1EC) : const Color(0xFF1C1917),
    accent: c.accent,
    onAccent: c.onAccent,
    glass: c.isDark ? const Color(0xFF3A3027) : const Color(0xFFF6EEE1),
    tyre: c.isDark ? const Color(0xFF6B6560) : const Color(0xFF292524),
    hub: c.isDark ? const Color(0xFF0C0A09) : const Color(0xFFE7E3DF),
    shadow: Colors.black.withValues(alpha: c.isDark ? 0.45 : 0.12),
    light: const Color(0xFFFDE68A),
  );

  final Color body, accent, onAccent, glass, tyre, hub, shadow, light;
}

enum VehicleKind { van, scooter }

/// Draws [kind] facing right in its own grid ([size] 120×64 for the van,
/// 120×84 for the scooter), scaled to the canvas. [wheelTurn] spins the
/// wheels (radians); [bob] lifts the body (grid units) for a road feel.
class VehiclePainter extends CustomPainter {
  VehiclePainter({required this.kind, required this.palette, this.wheelTurn = 0, this.bob = 0, this.headlight = 0});

  final VehicleKind kind;
  final VehiclePalette palette;
  final double wheelTurn;
  final double bob;

  /// 0…1 headlight beam.
  final double headlight;

  static Size gridOf(VehicleKind kind) => kind == VehicleKind.van ? const Size(120, 64) : const Size(120, 84);

  @override
  void paint(Canvas canvas, Size size) {
    final grid = gridOf(kind);
    final scale = math.min(size.width / grid.width, size.height / grid.height);
    canvas.save();
    canvas.translate((size.width - grid.width * scale) / 2, (size.height - grid.height * scale) / 2);
    canvas.scale(scale);
    switch (kind) {
      case VehicleKind.van:
        _van(canvas);
      case VehicleKind.scooter:
        _scooter(canvas);
    }
    canvas.restore();
  }

  Paint _fill(Color c) => Paint()..color = c;

  void _shadow(Canvas canvas, Rect r) => canvas.drawOval(
    r,
    Paint()
      ..color = palette.shadow
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
  );

  void _wheel(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(c, r, _fill(palette.tyre));
    canvas.drawCircle(c, r * 0.48, _fill(palette.hub));
    final spoke = Paint()
      ..color = palette.tyre
      ..strokeWidth = r * 0.14
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final a = wheelTurn + i * math.pi * 2 / 3;
      canvas.drawLine(c, c + Offset(math.cos(a), math.sin(a)) * r * 0.42, spoke);
    }
    canvas.drawCircle(c, r * 0.12, _fill(palette.accent));
  }

  void _beam(Canvas canvas, Offset from) {
    if (headlight <= 0) return;
    final beam = Path()
      ..moveTo(from.dx, from.dy - 1.5)
      ..lineTo(from.dx + 26, from.dy - 7)
      ..lineTo(from.dx + 26, from.dy + 8)
      ..lineTo(from.dx, from.dy + 1.5)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          colors: [
            palette.light.withValues(alpha: 0.55 * headlight),
            palette.light.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(from.dx, from.dy - 8, 26, 16)),
    );
  }

  void _van(Canvas canvas) {
    _shadow(canvas, const Rect.fromLTWH(8, 57, 106, 6));
    canvas.save();
    canvas.translate(0, -bob);
    // Cargo box and cab.
    final cargo = RRect.fromLTRBAndCorners(
      4,
      8,
      80,
      50,
      topLeft: const Radius.circular(7),
      topRight: const Radius.circular(3),
      bottomLeft: const Radius.circular(4),
    );
    canvas.drawRRect(cargo, _fill(palette.body));
    final cab = Path()
      ..moveTo(78, 18)
      ..lineTo(98, 18)
      ..quadraticBezierTo(104, 18, 108, 25)
      ..lineTo(114, 36)
      ..quadraticBezierTo(116, 39, 116, 43)
      ..lineTo(116, 47)
      ..quadraticBezierTo(116, 50, 113, 50)
      ..lineTo(78, 50)
      ..close();
    canvas.drawPath(cab, _fill(palette.body));
    final glass = Path()
      ..moveTo(84, 23)
      ..lineTo(98, 23)
      ..quadraticBezierTo(101, 23, 103, 26)
      ..lineTo(108, 35)
      ..lineTo(84, 35)
      ..close();
    canvas.drawPath(glass, _fill(palette.glass));
    // Gold band and the mark on the cargo box.
    canvas.drawRect(const Rect.fromLTRB(4, 38, 116, 42), _fill(palette.accent));
    canvas.save();
    canvas.translate(28, 13);
    DurraMarkPainter(color: palette.accent).paint(canvas, const Size(28, 22));
    canvas.restore();
    // Door seam, handle, lights.
    canvas.drawLine(
      const Offset(80, 20),
      const Offset(80, 49),
      Paint()
        ..color = palette.hub.withValues(alpha: 0.35)
        ..strokeWidth = 0.8,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(84, 37.5, 90, 39, const Radius.circular(1)),
      _fill(palette.hub.withValues(alpha: 0.6)),
    );
    canvas.drawRRect(RRect.fromLTRBR(112, 40, 116, 44, const Radius.circular(1.5)), _fill(palette.light));
    canvas.drawRRect(RRect.fromLTRBR(4, 42, 7, 47, const Radius.circular(1)), _fill(const Color(0xFFDC2626)));
    _beam(canvas, const Offset(116, 42));
    canvas.restore();
    // Arches, then wheels (they don't bob).
    final arch = _fill(palette.body);
    canvas.drawCircle(const Offset(28, 50), 11, arch);
    canvas.drawCircle(const Offset(96, 50), 11, arch);
    _wheel(canvas, const Offset(28, 52), 9);
    _wheel(canvas, const Offset(96, 52), 9);
  }

  void _scooter(Canvas canvas) {
    _shadow(canvas, const Rect.fromLTWH(8, 77, 104, 6));
    final body = _fill(palette.body);
    canvas.save();
    canvas.translate(0, -bob);
    // Delivery box with the mark.
    final box = RRect.fromLTRBR(6, 18, 42, 48, const Radius.circular(4));
    canvas.drawRRect(box, _fill(palette.accent));
    canvas.drawRect(const Rect.fromLTRB(6, 26, 42, 28), _fill(palette.onAccent.withValues(alpha: 0.25)));
    canvas.save();
    canvas.translate(14, 30);
    DurraMarkPainter(color: palette.onAccent).paint(canvas, const Size(20, 15));
    canvas.restore();
    // Rider: leg, torso, arm, helmet.
    final limb = Paint()
      ..color = palette.body
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(52, 46)
        ..lineTo(68, 50)
        ..lineTo(72, 64),
      limb..strokeWidth = 7,
    );
    canvas.drawPath(
      Path()
        ..moveTo(50, 46)
        ..quadraticBezierTo(54, 30, 64, 20),
      limb..strokeWidth = 11,
    );
    canvas.drawPath(
      Path()
        ..moveTo(64, 24)
        ..lineTo(76, 30)
        ..lineTo(90, 26),
      limb..strokeWidth = 5,
    );
    canvas.drawCircle(const Offset(70, 11), 8, _fill(palette.accent));
    canvas.drawPath(
      Path()
        ..moveTo(70, 8)
        ..lineTo(79, 9)
        ..lineTo(78, 14)
        ..lineTo(72, 14)
        ..close(),
      _fill(palette.glass),
    );
    // Seat, deck and the front shield.
    canvas.drawRRect(RRect.fromLTRBR(36, 46, 64, 52, const Radius.circular(3)), body);
    final frame = Path()
      ..moveTo(14, 60)
      ..quadraticBezierTo(16, 52, 30, 52)
      ..lineTo(66, 52)
      ..lineTo(70, 66)
      ..lineTo(84, 66)
      ..lineTo(90, 30)
      ..lineTo(96, 30)
      ..quadraticBezierTo(102, 50, 104, 62)
      ..lineTo(98, 64)
      ..quadraticBezierTo(92, 70, 84, 72)
      ..lineTo(40, 72)
      ..quadraticBezierTo(22, 72, 14, 60)
      ..close();
    canvas.drawPath(frame, body);
    canvas.drawRect(const Rect.fromLTRB(30, 58, 66, 61), _fill(palette.accent));
    // Handlebar and the lamp.
    canvas.drawLine(const Offset(86, 26), const Offset(98, 22), limb..strokeWidth = 3.5);
    canvas.drawCircle(const Offset(99, 34), 3, _fill(palette.light));
    _beam(canvas, const Offset(101, 34));
    canvas.restore();
    _wheel(canvas, const Offset(26, 72), 10);
    _wheel(canvas, const Offset(98, 72), 10);
  }

  @override
  bool shouldRepaint(VehiclePainter old) =>
      old.wheelTurn != wheelTurn ||
      old.bob != bob ||
      old.kind != kind ||
      old.palette != palette ||
      old.headlight != headlight;
}

/// A vehicle that idles, drives (wheels turn, body bobs, speed lines) or parks.
/// It faces the reading direction: right in English, left in Arabic.
class DeliveryVehicle extends StatefulWidget {
  const DeliveryVehicle({
    super.key,
    this.kind = VehicleKind.van,
    this.width = 120,
    this.moving = true,
    this.speedLines = true,
    this.headlight = false,
  });

  final VehicleKind kind;
  final double width;
  final bool moving;
  final bool speedLines;
  final bool headlight;

  @override
  State<DeliveryVehicle> createState() => _DeliveryVehicleState();
}

class _DeliveryVehicleState extends State<DeliveryVehicle> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(DeliveryVehicle oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.moving && !reduced) {
      if (!_spin.isAnimating) _spin.repeat();
    } else {
      _spin.stop();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = VehiclePalette.of(context.colors);
    final grid = VehiclePainter.gridOf(widget.kind);
    final height = widget.width * grid.height / grid.width;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ExcludeSemantics(
      child: Transform.flip(
        flipX: rtl,
        child: SizedBox(
          width: widget.width,
          height: height,
          child: AnimatedBuilder(
            animation: _spin,
            builder: (context, _) {
              final t = _spin.value;
              final moving = widget.moving && _spin.isAnimating;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  if (moving && widget.speedLines)
                    Positioned.fill(child: CustomPaint(painter: _SpeedLines(t, palette.accent))),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: VehiclePainter(
                        kind: widget.kind,
                        palette: palette,
                        wheelTurn: t * math.pi * 2,
                        bob: moving ? (math.sin(t * math.pi * 4) * 0.8).abs() : 0,
                        headlight: widget.headlight ? 1 : 0,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SpeedLines extends CustomPainter {
  _SpeedLines(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.height * 0.035;
    for (var i = 0; i < 3; i++) {
      final phase = (t + i / 3) % 1;
      final y = size.height * (0.3 + i * 0.18);
      final x = -size.width * 0.08 - phase * size.width * 0.3;
      final length = size.width * (0.16 - i * 0.03);
      paint.color = color.withValues(alpha: (1 - phase) * 0.6);
      canvas.drawLine(Offset(x, y), Offset(x + length, y), paint);
    }
  }

  @override
  bool shouldRepaint(_SpeedLines old) => old.t != t;
}
