import 'package:material_ui/material_ui.dart';

import '../widgets/durra_image.dart';

/// `art` on a product: which drawing stands in for a missing photo.
enum ArtKind {
  phone,
  tv,
  appliance;

  static ArtKind parse(String? value) => ArtKind.values.firstWhere((k) => k.name == value, orElse: () => ArtKind.phone);
}

/// `artTone`: the panel behind the drawing.
enum ArtTone {
  sand(Color(0xFFF8F4EE), Color(0xFFF1EADD), Color(0xFFE7DCCB), Color(0xFF3A322B), Color(0x0D3A322B)),
  gold(Color(0xFFF9F2E5), Color(0xFFF1E3C8), Color(0xFFE3CEA6), Color(0xFF3A2F1D), Color(0x0F8A5306)),
  ink(Color(0xFF242120), Color(0xFF1B1917), Color(0xFF121010), Color(0xFFE9E2D6), Color(0x0AFFFFFF));

  const ArtTone(this.from, this.via, this.to, this.stroke, this.wash);

  final Color from;
  final Color via;
  final Color to;
  final Color stroke;
  final Color wash;

  static ArtTone parse(String? value) => ArtTone.values.firstWhere((t) => t.name == value, orElse: () => ArtTone.sand);
}

/// The website's `DeviceArt` (components/commerce/device-art.tsx): a tinted
/// panel with a line drawing of the device, on a 240 × 240 grid.
class DeviceArt extends StatelessWidget {
  const DeviceArt({super.key, required this.kind, this.tone = ArtTone.sand});

  final ArtKind kind;
  final ArtTone tone;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [tone.from, tone.via, tone.to],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // The soft wash (blur-3xl circle at the top); a radial gradient, never a live blur.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.9),
                radius: 0.9,
                colors: [tone.wash, tone.wash.withValues(alpha: 0)],
              ),
            ),
          ),
          RepaintBoundary(
            child: CustomPaint(
              painter: DeviceArtPainter(kind: kind, color: tone.stroke),
            ),
          ),
        ],
      ),
    );
  }
}

class DeviceArtPainter extends CustomPainter {
  const DeviceArtPainter({required this.kind, required this.color});

  final ArtKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    canvas
      ..save()
      ..translate((size.width - side) / 2, (size.height - side) / 2)
      ..scale(side / 240);

    Paint stroke(double width, double opacity, {bool round = false}) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = round ? StrokeCap.round : StrokeCap.butt
      ..color = color.withValues(alpha: opacity);
    Paint fill(double opacity) => Paint()..color = color.withValues(alpha: opacity);
    RRect r(double x, double y, double w, double h, double radius) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(radius));

    switch (kind) {
      case ArtKind.phone:
        canvas
          ..drawRRect(r(89, 34, 62, 172, 13), stroke(2, 0.85))
          ..drawRRect(r(96, 45, 48, 146, 6), fill(0.05))
          ..drawRRect(r(104, 38, 32, 6, 3), fill(0.25))
          ..drawCircle(const Offset(120, 197), 2.5, fill(0.3))
          ..drawRRect(r(99, 51, 20, 20, 5), stroke(1.5, 0.35));
      case ArtKind.tv:
        canvas
          ..drawRRect(r(28, 66, 184, 106, 6), stroke(2, 0.85))
          ..drawRRect(r(36, 74, 168, 90, 2), fill(0.05))
          ..drawLine(const Offset(120, 172), const Offset(120, 190), stroke(2, 0.5))
          ..drawLine(const Offset(84, 192), const Offset(156, 192), stroke(3, 0.7, round: true))
          ..drawCircle(const Offset(120, 119), 14, stroke(1.5, 0.3));
      case ArtKind.appliance:
        canvas
          ..drawRRect(r(64, 30, 112, 180, 12), stroke(2, 0.85))
          ..drawLine(const Offset(64, 62), const Offset(176, 62), stroke(1.5, 0.35))
          ..drawCircle(const Offset(88, 46), 4, stroke(1.5, 0.5))
          ..drawCircle(const Offset(120, 130), 36, stroke(2, 0.7))
          ..drawCircle(const Offset(120, 130), 24, fill(0.06))
          ..drawCircle(const Offset(120, 130), 24, stroke(1, 0.25))
          ..drawLine(const Offset(120, 106), const Offset(120, 116), stroke(1.5, 0.25, round: true))
          ..drawLine(const Offset(144, 130), const Offset(134, 130), stroke(1.5, 0.25, round: true));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(DeviceArtPainter oldDelegate) => oldDelegate.kind != kind || oldDelegate.color != color;
}

/// The website's `ProductImage`: the photo, or [DeviceArt] when there is none.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.source,
    required this.kind,
    this.tone = ArtTone.sand,
    this.semanticLabel,
    this.fit = BoxFit.cover,
  });

  final DurraImageSource? source;
  final ArtKind kind;
  final ArtTone tone;
  final String? semanticLabel;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final art = DeviceArt(kind: kind, tone: tone);
    final s = source;
    if (s == null || s.src.isEmpty) return Semantics(label: semanticLabel, image: true, child: art);
    return ColoredBox(
      color: Theme.of(context).cardColor,
      child: DurraImage(source: s, fit: fit, placeholder: art, semanticLabel: semanticLabel),
    );
  }
}
