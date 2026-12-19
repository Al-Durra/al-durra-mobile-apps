import 'package:material_ui/material_ui.dart';

import '../motion/app_motion.dart';
import '../tokens/app_colors.dart';
import 'durra_mark.dart';

/// Full-screen waits only (placing an order, signing in, uploading): the five
/// facets in place, a gold light running facet to facet. One ticker, colour only;
/// reduced motion shows the still gold mark. Content uses skeletons, buttons
/// use `ButtonSpinner` (technique §14.2).
class DurraLoader extends StatefulWidget {
  const DurraLoader({super.key, this.size = 40, this.semanticLabel = 'Loading', this.onNight = false});

  /// The mark's height: 24, 40 or 72.
  final double size;
  final String semanticLabel;

  /// Drawn over the always-dark night surface.
  final bool onNight;

  /// The order the light travels: outer start → inner start → crown → inner end → outer end.
  static const order = [3, 1, 0, 2, 4];

  /// 0…1 glow of each facet at phase [t] (0…1 of one cycle). Pure, so it is tested.
  static List<double> glowAt(double t) {
    final phase = t * order.length;
    final glow = List<double>.filled(5, 0);
    for (var k = 0; k < order.length; k++) {
      var d = (phase - (k + 0.5)).abs();
      d = d > order.length / 2 ? order.length - d : d;
      glow[order[k]] = (1 - d / 1.25).clamp(0.0, 1.0);
    }
    return glow;
  }

  @override
  State<DurraLoader> createState() => _DurraLoaderState();
}

class _DurraLoaderState extends State<DurraLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduced = AppMotion.reduced(context);
    final base = widget.onNight ? const Color(0xFF4A3A1E) : colors.accentLine;
    final gold = widget.onNight ? const Color(0xFFD9A441) : colors.accent;
    return Semantics(
      label: widget.semanticLabel,
      liveRegion: true,
      child: RepaintBoundary(
        child: SizedBox(
          width: widget.size * DurraGeometry.aspect,
          height: widget.size,
          child: reduced
              ? CustomPaint(painter: DurraMarkPainter(color: gold))
              : CustomPaint(
                  painter: _LoaderPainter(_controller, base: base, gold: gold),
                ),
        ),
      ),
    );
  }
}

class _LoaderPainter extends CustomPainter {
  _LoaderPainter(this.animation, {required this.base, required this.gold}) : super(repaint: animation);

  final Animation<double> animation;
  final Color base;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    DurraMarkPainter(color: base, glowColor: gold, glow: DurraLoader.glowAt(animation.value)).paint(canvas, size);
  }

  @override
  bool shouldRepaint(_LoaderPainter old) => old.base != base || old.gold != gold;
}

/// A centred loader over a dimmed page, for blocking waits.
class DurraLoaderOverlay extends StatelessWidget {
  const DurraLoaderOverlay({super.key, this.message, this.semanticLabel = 'Loading'});

  final String? message;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ColoredBox(
      color: colors.page.withValues(alpha: 0.86),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DurraLoader(size: 56, semanticLabel: semanticLabel),
            if (message != null) ...[
              const SizedBox(height: 20),
              Text(message!, style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }
}
