import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../motion/app_motion.dart';
import '../motion/signature/facet_assembly_timeline.dart';
import '../tokens/app_text.dart';
import '../tokens/color_manager.dart';
import 'durra_logo.dart';
import 'durra_mark.dart';

/// The splash (BUILD-PLAN §6.3 A): the logo builds itself from its five facets
/// around a point of light, a sheen crosses it, and the name writes in.
///
/// Always on night (`#12100F`), the colour of the native splash, so the first
/// frame matches it. [onFinished] fires once the timeline has played (or at
/// once under reduced motion); the gate then routes when bootstrap is also done.
class FacetAssemblySplash extends StatefulWidget {
  const FacetAssemblySplash({super.key, required this.tagline, this.badge, this.onFinished, this.markHeight = 104});

  /// `تقنية تليق بك` / `Technology worth your name`.
  final String tagline;

  /// The driver app's `السائق` / `DRIVER` badge (replaces the tagline line's mood).
  final String? badge;
  final VoidCallback? onFinished;
  final double markHeight;

  @override
  State<FacetAssemblySplash> createState() => _FacetAssemblySplashState();
}

class _FacetAssemblySplashState extends State<FacetAssemblySplash> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: FacetAssemblyTimeline.duration,
  );
  bool _ticked = false;
  bool _started = false;

  static const _gold = Color(0xFFD9A441);
  static const _line = ColorManager.lightAccentLine;

  @override
  void initState() {
    super.initState();
    _controller
      ..addListener(_haptic)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onFinished?.call();
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onFinished?.call());
    } else {
      _controller.forward();
    }
  }

  void _haptic() {
    if (!_ticked && _controller.value * FacetAssemblyTimeline.total >= FacetAssemblyTimeline.crownLanding) {
      _ticked = true;
      HapticFeedback.selectionClick();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final h = widget.markHeight;
    return Semantics(
      label: isArabic ? 'الدرة للإلكترونيات' : 'Al-Durra Electronics',
      child: ColoredBox(
        color: ColorManager.night,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final ms = _controller.value * FacetAssemblyTimeline.total;
            return Stack(
              fit: StackFit.expand,
              children: [
                Opacity(
                  opacity: FacetAssemblyTimeline.progress(FacetAssemblyTimeline.background, ms),
                  child: const HeroNightBackground(),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: h * DurraGeometry.aspect,
                        height: h,
                        child: Stack(
                          clipBehavior: Clip.none,
                          fit: StackFit.expand,
                          children: [
                            _Pearl(ms: ms, size: h),
                            Hero(
                              tag: DurraLogo.heroMark,
                              child: CustomPaint(
                                painter: DurraMarkPainter(
                                  color: _gold,
                                  outline: _line,
                                  poses: FacetAssemblyTimeline.blades(ms),
                                  sheen: FacetAssemblyTimeline.sheenAt(ms),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: h * 0.3),
                      _Wordmark(
                        t: FacetAssemblyTimeline.progress(FacetAssemblyTimeline.wordmark, ms),
                        isArabic: isArabic,
                      ),
                      const SizedBox(height: 22),
                      _Tagline(
                        t: FacetAssemblyTimeline.progress(FacetAssemblyTimeline.tagline, ms, curve: AppMotion.enter),
                        text: widget.tagline,
                        badge: widget.badge,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The home hero's night: a radial glow at the top end (website `home.tsx`).
class HeroNightBackground extends StatelessWidget {
  const HeroNightBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(rtl ? -0.56 : 0.56, -0.84),
          radius: 1.25,
          colors: const [ColorManager.heroGlow, ColorManager.heroMid, ColorManager.night],
          stops: const [0, 0.46, 1],
        ),
      ),
    );
  }
}

class _Pearl extends StatelessWidget {
  const _Pearl({required this.ms, required this.size});
  final double ms;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scale = FacetAssemblyTimeline.pearlScale(ms);
    final opacity = FacetAssemblyTimeline.pearlOpacity(ms);
    if (opacity <= 0 || scale <= 0) return const SizedBox.shrink();
    // The pearl sits at the mark's centre (view units → this box).
    final (k, origin) = DurraMarkPainter.fit(Size(size * DurraGeometry.aspect, size));
    final c = origin + DurraGeometry.center * k;
    final d = size * 0.42;
    return Positioned(
      left: c.dx - d / 2,
      top: c.dy - d / 2,
      width: d,
      height: d,
      child: Opacity(
        opacity: opacity,
        child: Transform.scale(
          scale: scale,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0xFFFFF4DC), Color(0xCCD9A441), Color(0x00D9A441)],
                stops: [0, 0.32, 1],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.t, required this.isArabic});
  final double t;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    if (t <= 0) return const SizedBox(height: 74);
    final reveal = AppMotion.enter.transform(t.clamp(0.0, 1.0));
    final sub = AppMotion.enter.transform(((t - 0.45) / 0.55).clamp(0.0, 1.0));
    if (isArabic) {
      return SizedBox(
        height: 74,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Written in from the start edge (the right, in Arabic).
            ClipRect(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: reveal,
                child: Text('الدرة', style: AppText.display(38, color: Colors.white, height: 1.15)),
              ),
            ),
            const SizedBox(height: 8),
            Opacity(
              opacity: sub,
              child: Transform.translate(
                offset: Offset(0, 8 * (1 - sub)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 24 * reveal, height: 1, color: const Color(0xFFD9A441)),
                    const SizedBox(width: 8),
                    Text(
                      'إلكترونيات',
                      style: TextStyle(
                        fontFamily: AppFonts.body,
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    // English: each letter of AL-DURRA slides in from wide spacing to 0.2em.
    const word = 'AL-DURRA';
    const size = 27.0;
    final style = AppText.latin(size, weight: FontWeight.w600, color: Colors.white).copyWith(height: 1.15);
    final spread = (1 - reveal) * 18;
    return SizedBox(
      height: 74,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < word.length; i++)
                  Transform.translate(
                    offset: Offset((i - (word.length - 1) / 2) * spread, 0),
                    child: Opacity(
                      opacity: reveal,
                      child: Padding(
                        padding: EdgeInsets.only(right: i == word.length - 1 ? 0 : size * 0.2),
                        child: Text(word[i], style: style),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Opacity(
              opacity: sub,
              child: Text(
                'GROUP',
                style: AppText.latin(11.5, color: Colors.white.withValues(alpha: 0.5), letterSpacing: 4.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tagline extends StatelessWidget {
  const _Tagline({required this.t, required this.text, this.badge});
  final double t;
  final String text;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 6 * (1 - t)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (badge != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFD9A441).withValues(alpha: 0.7)),
                    borderRadius: BorderRadius.circular(4),
                    color: const Color(0xFFD9A441).withValues(alpha: 0.08),
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      fontFamily: AppFonts.body,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      color: Color(0xFFE0B25C),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // The road the driver will take, drawing itself under the name.
                SizedBox(width: 160, height: 2, child: CustomPaint(painter: _RoadPainter(t))),
              ] else
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppFonts.body,
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoadPainter extends CustomPainter {
  _RoadPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE7D3AE).withValues(alpha: 0.5)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final width = size.width * t;
    final start = (size.width - width) / 2;
    for (var x = start; x < start + width; x += 12) {
      canvas.drawLine(Offset(x, size.height / 2), Offset((x + 6).clamp(0, start + width), size.height / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) => old.t != t;
}
