import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../brand/durra_mark.dart';

/// Blade-shaped confetti (BUILD-PLAN §6.3 F and I): pieces cut from the logo's
/// facets fall with spin and drift. Drive it with [progress] 0…1; it paints
/// nothing at 0 and has faded out by 1.
class FacetConfetti extends StatelessWidget {
  const FacetConfetti({super.key, required this.progress, required this.colors, this.count = 24, this.seed = 7});

  final Animation<double> progress;
  final List<Color> colors;
  final int count;
  final int seed;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: CustomPaint(size: Size.infinite, painter: _ConfettiPainter(progress, _pieces(count, seed, colors))),
    ),
  );

  static List<_Piece> _pieces(int count, int seed, List<Color> colors) {
    final random = math.Random(seed);
    return [
      for (var i = 0; i < count; i++)
        _Piece(
          blade: i % DurraGeometry.paths.length,
          x: random.nextDouble(),
          delay: random.nextDouble() * 0.35,
          fall: 0.75 + random.nextDouble() * 0.45,
          drift: (random.nextDouble() - 0.5) * 0.25,
          spin: (random.nextDouble() - 0.5) * 9,
          size: 10 + random.nextDouble() * 9,
          color: colors[i % colors.length],
        ),
    ];
  }
}

class _Piece {
  const _Piece({
    required this.blade,
    required this.x,
    required this.delay,
    required this.fall,
    required this.drift,
    required this.spin,
    required this.size,
    required this.color,
  });

  final int blade;
  final double x, delay, fall, drift, spin, size;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.progress, this.pieces) : super(repaint: progress);

  final Animation<double> progress;
  final List<_Piece> pieces;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    for (final piece in pieces) {
      final local = ((t - piece.delay) / (1 - piece.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final y = -40 + (size.height + 80) * Curves.easeIn.transform(local) * piece.fall;
      final x = size.width * (piece.x + piece.drift * local) + math.sin(local * math.pi * 3 + piece.x * 9) * 12;
      final fade = local > 0.75 ? (1 - local) / 0.25 : 1.0;
      final centroid = DurraGeometry.centroids[piece.blade];
      final bounds = DurraGeometry.paths[piece.blade].getBounds();
      final scale = piece.size / math.max(bounds.width, bounds.height);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(piece.spin * local);
      // A flat flip: the piece turns as it falls.
      canvas.scale(scale * math.cos(local * math.pi * 4 + piece.x * 6).abs().clamp(0.25, 1), scale);
      canvas.translate(-centroid.dx, -centroid.dy);
      canvas.drawPath(DurraGeometry.paths[piece.blade], Paint()..color = piece.color.withValues(alpha: fade));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.pieces != pieces;
}
