import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// The logo's five facets, copied from the website's `brand/logo.tsx`
/// (`viewBox="-10 -6 400 318"`). Every brand drawing in both apps starts here.
abstract final class DurraGeometry {
  static const Rect viewBox = Rect.fromLTWH(-10, -6, 400, 318);
  static const double aspect = 400 / 318;

  static const List<List<Offset>> blades = [
    [Offset(125, 0), Offset(252, 0), Offset(213, 210), Offset(157, 210)], // 0 crown
    [Offset(85, 50), Offset(25, 113), Offset(147, 277)], // 1 inner start
    [Offset(292, 50), Offset(352, 113), Offset(230, 277)], // 2 inner end
    [Offset(27, 160), Offset(-3, 193), Offset(118, 306)], // 3 outer start
    [Offset(350, 160), Offset(380, 193), Offset(259, 306)], // 4 outer end
  ];

  /// The point of light the facets gather around.
  static const Offset center = Offset(188.5, 150);

  static final List<Path> paths = [for (final points in blades) Path()..addPolygon(points, true)];

  static final List<Offset> centroids = [
    for (final points in blades)
      Offset(
        points.map((p) => p.dx).reduce((a, b) => a + b) / points.length,
        points.map((p) => p.dy).reduce((a, b) => a + b) / points.length,
      ),
  ];

  /// Unit vector from the centre out through each facet.
  static final List<Offset> outward = [
    for (final c in centroids)
      () {
        final d = c - center;
        final len = d.distance == 0 ? 1.0 : d.distance;
        return Offset(d.dx / len, d.dy / len);
      }(),
  ];
}

/// Where one facet is: offset (view units), rotation (radians), scale,
/// opacity, and how far its outline has filled in (0 = outline, 1 = solid).
@immutable
class BladePose {
  const BladePose({this.offset = Offset.zero, this.rotation = 0, this.scale = 1, this.opacity = 1, this.fill = 1});

  static const rest = BladePose();
  static const hidden = BladePose(opacity: 0);

  final Offset offset;
  final double rotation;
  final double scale;
  final double opacity;
  final double fill;
}

/// Paints the mark, contained and centred in its box.
class DurraMarkPainter extends CustomPainter {
  DurraMarkPainter({
    required this.color,
    this.outline,
    this.poses,
    this.glow,
    this.glowColor,
    this.sheen,
    super.repaint,
  });

  final Color color;

  /// Outline colour while a facet is still drawing in (fill < 1).
  final Color? outline;
  final List<BladePose>? poses;

  /// Per-facet 0…1 mix from [color] to [glowColor] (the loader's chase).
  final List<double>? glow;
  final Color? glowColor;

  /// 0…1 position of the diagonal sheen band; null = none.
  final double? sheen;

  static (double scale, Offset origin) fit(Size size) {
    final box = DurraGeometry.viewBox;
    final scale = math.min(size.width / box.width, size.height / box.height);
    final origin = Offset(
      (size.width - box.width * scale) / 2 - box.left * scale,
      (size.height - box.height * scale) / 2 - box.top * scale,
    );
    return (scale, origin);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final (scale, origin) = fit(size);
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);

    final sheenAt = sheen;
    final withSheen = sheenAt != null && sheenAt > 0 && sheenAt < 1;
    if (withSheen) canvas.saveLayer(DurraGeometry.viewBox.inflate(40), Paint());

    final fillPaint = Paint()..isAntiAlias = true;
    final strokePaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.5 / scale;

    for (var i = 0; i < DurraGeometry.paths.length; i++) {
      final pose = poses != null && i < poses!.length ? poses![i] : BladePose.rest;
      if (pose.opacity <= 0.001 || pose.scale <= 0) continue;
      final c = DurraGeometry.centroids[i];
      canvas.save();
      canvas.translate(c.dx + pose.offset.dx, c.dy + pose.offset.dy);
      if (pose.rotation != 0) canvas.rotate(pose.rotation);
      if (pose.scale != 1) canvas.scale(pose.scale);
      canvas.translate(-c.dx, -c.dy);

      var base = color;
      final g = glow;
      if (g != null && i < g.length && glowColor != null) base = Color.lerp(color, glowColor, g[i].clamp(0, 1))!;

      final o = outline;
      if (pose.fill < 1 && o != null) {
        strokePaint.color = o.withValues(alpha: o.a * pose.opacity * (1 - pose.fill * 0.6));
        canvas.drawPath(DurraGeometry.paths[i], strokePaint);
      }
      if (pose.fill > 0) {
        fillPaint.color = base.withValues(alpha: base.a * pose.opacity * pose.fill.clamp(0, 1));
        canvas.drawPath(DurraGeometry.paths[i], fillPaint);
      }
      canvas.restore();
    }

    if (withSheen) {
      // A 30° white band slides across the finished mark, kept inside it (srcATop).
      final box = DurraGeometry.viewBox;
      final x = box.left - 160 + (box.width + 320) * sheenAt;
      const angle = -math.pi / 6;
      final dir = Offset(math.cos(angle), math.sin(angle));
      final a = Offset(x, box.center.dy) - dir * 70;
      final b = Offset(x, box.center.dy) + dir * 70;
      final band = Paint()
        ..blendMode = BlendMode.srcATop
        ..shader = ui.Gradient.linear(
          a,
          b,
          [const Color(0x00FFFFFF), const Color(0x5CFFFFFF), const Color(0x00FFFFFF)],
          const [0, 0.5, 1],
        );
      canvas.drawRect(box.inflate(40), band);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(DurraMarkPainter old) =>
      old.color != color ||
      old.outline != outline ||
      old.poses != poses ||
      old.glow != glow ||
      old.glowColor != glowColor ||
      old.sheen != sheen;
}

/// The static mark. [color] defaults to the theme's gold fill.
class DurraMark extends StatelessWidget {
  const DurraMark({super.key, this.height = 36, this.color, this.semanticLabel});

  final double height;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final paint = CustomPaint(
      size: Size(height * DurraGeometry.aspect, height),
      painter: DurraMarkPainter(color: color ?? Theme.of(context).colorScheme.secondary),
    );
    return semanticLabel == null
        ? ExcludeSemantics(child: paint)
        : Semantics(label: semanticLabel, image: true, child: paint);
  }
}
