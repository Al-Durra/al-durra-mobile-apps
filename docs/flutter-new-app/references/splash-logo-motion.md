# Splash, logo animation, motion system, brand loader

The idea: **one vector drawing of the client's logo drives everything.** The same paths feed:

- the launcher icon and the native splash PNGs (rendered by a tool test);
- the animated splash (parts fly in and assemble);
- the app bar logo (Hero from the splash);
- the full-screen loader (light travels across the parts);
- pull-to-refresh (the finger assembles the logo).

At rest it is always the exact logo. Motion only happens *before* it comes to rest.

---

## 1. The logo as code

1. Get the **SVG** from the client. Never trace a PNG. If only raster exists, ask for the vector.
2. Open it and decide the **parts**: the shapes that should move separately (facets, letters, strokes, dots). 3–8 parts read best. Keep the SVG's own `viewBox` and coordinates.
3. Copy each part's `d` attribute. Parse it with `path_drawing` (free) or, for polygons, write the points.

```dart
// lib/core/brand/brand_geometry.dart
import 'dart:ui';

import 'package:path_drawing/path_drawing.dart';

/// The client's logo, part by part, copied from their SVG — never redrawn.
abstract final class BrandGeometry {
  /// The SVG's viewBox, unchanged.
  static const Rect viewBox = Rect.fromLTWH(0, 0, 400, 318);
  static final double aspect = viewBox.width / viewBox.height;

  /// One path per separately-animated part, in SVG coordinates.
  static final List<Path> parts = [
    parseSvgPathData('M125 0H252L213 210H157Z'),
    parseSvgPathData('M85 50L25 113L147 277Z'),
    // …one entry per part, copied from the SVG
  ];

  /// All parts as one shape (sheen clip, hit area).
  static final Path all = () {
    final p = Path();
    for (final part in parts) {
      p.addPath(part, Offset.zero);
    }
    return p;
  }();

  /// The point the parts gather around: the optical centre, adjust by eye.
  static final Offset center = viewBox.center;

  static final List<Offset> centroids = [for (final p in parts) p.getBounds().center];

  /// Unit vector from [center] out through each part.
  static final List<Offset> outward = [
    for (final c in centroids)
      () {
        final d = c - center;
        return d.distance == 0 ? const Offset(0, -1) : d / d.distance;
      }(),
  ];
}
```

A logo with **several colours** keeps a `List<Color> partColors` from the guideline next to `parts`. A **wordmark** is drawn as text in the brand font (a `TextPainter`) unless the guideline ships it as outlines; outlines are better.

### Pose and painter

```dart
// lib/core/brand/brand_mark.dart
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'brand_geometry.dart';

/// Where one part is: offset (view units), rotation, scale, opacity, fill (0 = outline, 1 = solid).
@immutable
class PartPose {
  const PartPose({this.offset = Offset.zero, this.rotation = 0, this.scale = 1, this.opacity = 1, this.fill = 1});
  static const rest = PartPose();
  static const hidden = PartPose(opacity: 0);
  final Offset offset;
  final double rotation, scale, opacity, fill;
}

/// Paints the mark contained and centred in its box. With no poses it is the logo at rest.
class BrandMarkPainter extends CustomPainter {
  BrandMarkPainter({
    required this.color,
    this.outline,
    this.poses,
    this.glow,
    this.glowColor,
    this.sheen,
    super.repaint,
  });

  final Color color;
  final Color? outline;           // stroke while a part is still filling in
  final List<PartPose>? poses;
  final List<double>? glow;       // per-part 0…1 mix towards [glowColor] (loader)
  final Color? glowColor;
  final double? sheen;            // 0…1 position of a light band crossing the mark

  @override
  void paint(Canvas canvas, Size size) {
    final box = BrandGeometry.viewBox;
    final k = math.min(size.width / box.width, size.height / box.height);
    canvas
      ..save()
      ..translate((size.width - box.width * k) / 2, (size.height - box.height * k) / 2)
      ..scale(k)
      ..translate(-box.left, -box.top);

    final fill = Paint()..isAntiAlias = true;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 / k // ~1.5 dp whatever the size
      ..isAntiAlias = true;

    for (var i = 0; i < BrandGeometry.parts.length; i++) {
      final pose = poses?[i] ?? PartPose.rest;
      if (pose.opacity <= 0) continue;
      final c = BrandGeometry.centroids[i];
      canvas
        ..save()
        ..translate(c.dx + pose.offset.dx, c.dy + pose.offset.dy)
        ..rotate(pose.rotation)
        ..scale(pose.scale)
        ..translate(-c.dx, -c.dy);
      final base = glow == null ? color : Color.lerp(color, glowColor ?? color, glow![i])!;
      final path = BrandGeometry.parts[i];
      if (pose.fill < 1 && outline != null) {
        canvas.drawPath(path, stroke..color = outline!.withValues(alpha: outline!.a * pose.opacity));
      }
      if (pose.fill > 0) {
        canvas.drawPath(path, fill..color = base.withValues(alpha: base.a * pose.opacity * pose.fill));
      }
      canvas.restore();
    }

    final s = sheen;
    if (s != null && s > 0 && s < 1) {
      final x = box.left - box.width * 0.3 + box.width * 1.6 * s;
      final band = Rect.fromLTWH(x - box.width * 0.15, box.top, box.width * 0.3, box.height);
      canvas
        ..save()
        ..clipPath(BrandGeometry.all)
        ..drawRect(
          band,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0x00FFFFFF), Color(0x73FFFFFF), Color(0x00FFFFFF)],
            ).createShader(band),
        )
        ..restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(BrandMarkPainter old) =>
      old.color != color || old.outline != outline || old.poses != poses ||
      old.glow != glow || old.glowColor != glowColor || old.sheen != sheen;
}

/// The static mark: app bars, empty states, about screen.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.height = 32, this.color});
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: height * BrandGeometry.aspect,
        child: CustomPaint(painter: BrandMarkPainter(color: color ?? Theme.of(context).colorScheme.primary)),
      );
}
```

`BrandLogo` is the lock-up: the mark plus the wordmark, **per language** as the guideline shows it. It takes `heroTag` so the splash mark can fly into it.

---

## 2. Two-stage splash

**Stage 1, native.** `flutter_native_splash`: the brand background colour plus the **static mark at rest**, rendered from the same painter (§5). It shows while the engine starts.

```yaml
# flutter_native_splash.yaml
flutter_native_splash:
  color: "#12100F"                 # the splash background from BRAND.md
  image: assets/brand/splash.png   # mark at rest, centred
  android_12:
    color: "#12100F"
    image: assets/brand/splash.png # Android 12+: shown inside a circle; keep the mark within the inner 2/3
  fullscreen: false
  web: false
```

Run `fvm dart run flutter_native_splash:create` and `fvm dart run flutter_launcher_icons`.

**Stage 2, Flutter.** The first Flutter frame has the **same background colour** (no flash). The parts then fly in from outside, land, fill, a sheen crosses, and the wordmark and tagline write in. Bootstrap (storage, config, session) runs **in parallel**. The gate routes when **both** the animation and bootstrap are done: max(anim, boot), not the sum.

### Choreography: a pure timeline

Every pose is a function of time, so key frames are unit-tested and the splash never uses timers.

```dart
// lib/core/brand/assembly_timeline.dart
import 'dart:math' as math;

import 'package:flutter/animation.dart';

import 'brand_geometry.dart';
import 'brand_mark.dart';

/// The splash choreography in ms on ONE controller. Outer parts launch first,
/// the innermost lands last; the whole thing stays under ~2.3 s for any part count.
abstract final class AssemblyTimeline {
  static const int flight = 520;      // one part's journey
  static const int fillIn = 160;      // outline → solid after landing
  static const int firstLaunch = 300; // after the background fades in
  static const double _distance = 560; // view units (~2.5 logo heights)

  static int get _n => BrandGeometry.parts.length;

  /// Launch time per part, by index: farthest from the centre first, 90 ms apart (≤ 400 ms spread).
  static final List<int> partStart = () {
    final order = List<int>.generate(_n, (i) => i)
      ..sort((a, b) => (BrandGeometry.centroids[b] - BrandGeometry.center).distance
          .compareTo((BrandGeometry.centroids[a] - BrandGeometry.center).distance));
    final step = _n > 1 ? math.min(90, 400 ~/ (_n - 1)) : 0;
    final start = List<int>.filled(_n, 0);
    for (var k = 0; k < _n; k++) {
      start[order[k]] = firstLaunch + step * k;
    }
    return start;
  }();

  /// The last part is solid: the haptic tick, and the anchor for what follows.
  static int get landed => partStart.reduce(math.max) + flight + fillIn;

  static (int, int) get background => (0, 250);
  static (int, int) get sheen => (landed - 100, landed + 300);
  static (int, int) get wordmark => (landed, landed + 600);
  static (int, int) get tagline => (landed + 550, landed + 900);
  static int get total => landed + 900;
  static Duration get duration => Duration(milliseconds: total);

  static double progress((int, int) span, double ms, {Curve curve = Curves.linear}) {
    final (start, end) = span;
    if (ms <= start) return 0;
    if (ms >= end) return 1;
    return curve.transform((ms - start) / (end - start));
  }

  static PartPose part(int i, double ms) {
    final start = partStart[i];
    if (ms <= start) return PartPose.hidden;
    final t = ((ms - start) / flight).clamp(0.0, 1.0);
    final fill = ((ms - start - flight) / fillIn).clamp(0.0, 1.0);
    return flightPose(i, t, fill: fill);
  }

  static List<PartPose> parts(double ms) => [for (var i = 0; i < _n; i++) part(i, ms)];

  /// Part [i] at flight progress [t] (0 = far out, 1 = home). Shared with pull-to-refresh.
  static PartPose flightPose(int i, double t, {double fill = 1, double distance = _distance}) {
    if (t <= 0) return PartPose.hidden;
    final travel = Curves.easeOutBack.transform(t.clamp(0.0, 1.0)); // a small overshoot, then settle
    final remaining = 1 - travel;
    final out = BrandGeometry.outward[i];
    final side = Offset(-out.dy, out.dx);
    final sign = i.isEven ? 1.0 : -1.0;
    final arc = math.sin(math.pi * t) * (1 - t) * 100 * sign * (distance / _distance);
    return PartPose(
      offset: out * (distance * remaining) + side * arc,
      rotation: 0.85 * sign * remaining,
      scale: 1 + 0.25 * remaining,
      opacity: (t * 4).clamp(0.0, 1.0),
      fill: fill,
    );
  }

  static double? sheenAt(double ms) {
    final t = progress(sheen, ms);
    return t <= 0 || t >= 1 ? null : t;
  }
}
```

**Other choreographies**, chosen by the logo's shape, behind the `LogoChoreography` interface (architecture-solid.md):

| Logo | Choreography |
|---|---|
| Separate shapes or facets | **Assembly** (above) |
| Line or monoline mark | **Stroke draw-on**: `PathMetric.extractPath(0, len * t)` per part, then fill |
| Single solid shape | **Mask reveal**: a circle or diagonal clip grows from the optical centre, then the sheen |
| Wordmark only | **Letter rise**: each glyph's opacity and translateY staggered 40 ms, in reading direction (RTL-aware) |

### The splash widget

```dart
// lib/core/brand/brand_splash.dart
class BrandSplash extends StatefulWidget {
  const BrandSplash({super.key, required this.tagline, this.onFinished, this.markHeight = 104});
  final String tagline;
  final VoidCallback? onFinished;
  final double markHeight;

  @override
  State<BrandSplash> createState() => _BrandSplashState();
}

class _BrandSplashState extends State<BrandSplash> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: AssemblyTimeline.duration);
  bool _started = false, _ticked = false, _done = false;

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onFinished?.call();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduced(context)) {
      _c.value = 1; // end state, no motion
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
    } else {
      _c
        ..addListener(_haptic)
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _finish();
        })
        ..forward();
    }
  }

  void _haptic() {
    if (!_ticked && _c.value * AssemblyTimeline.total >= AssemblyTimeline.landed) {
      _ticked = true;
      Haptics.tick();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Landscape phones are ~360 dp tall: the mark scales with the short side.
    final h = math.min(widget.markHeight, MediaQuery.sizeOf(context).shortestSide * 0.26);
    return Semantics(
      label: context.tr(LocaleKeys.app_name),
      child: ColoredBox(
        color: ColorManager.splashBackground, // == native splash colour
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final ms = _c.value * AssemblyTimeline.total;
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: h,
                      width: h * BrandGeometry.aspect,
                      child: Hero(
                        tag: BrandLogo.heroTag,
                        child: CustomPaint(
                          painter: BrandMarkPainter(
                            color: ColorManager.brandOnSplash,
                            outline: ColorManager.brandOnSplash.withValues(alpha: 0.5),
                            poses: AssemblyTimeline.parts(ms),
                            sheen: AssemblyTimeline.sheenAt(ms),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: h * 0.3),
                    _FadeUp(t: AssemblyTimeline.progress(AssemblyTimeline.wordmark, ms, curve: AppMotion.enter),
                        child: const BrandWordmark()),
                    const SizedBox(height: 16),
                    _FadeUp(t: AssemblyTimeline.progress(AssemblyTimeline.tagline, ms, curve: AppMotion.enter),
                        child: Text(widget.tagline, style: AppText.tagline)),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FadeUp extends StatelessWidget {
  const _FadeUp({required this.t, required this.child});
  final double t;
  final Widget child;
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child),
      );
}
```

`Opacity` with a changing value is fine here, because the subtree is tiny text. For large subtrees use `FadeTransition`.

### The gate

```dart
class AppGate extends StatefulWidget { const AppGate({super.key}); @override State<AppGate> createState() => _AppGateState(); }

class _AppGateState extends State<AppGate> {
  bool _splashDone = false;
  late final Future<Result<void, Failure>> _boot = getIt<AppBootstrap>().run(); // starts now, in parallel

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _boot,
        builder: (context, snap) {
          final ready = snap.connectionState == ConnectionState.done;
          final Widget child = !_splashDone || !ready
              ? BrandSplash(
                  tagline: context.tr(LocaleKeys.splash_tagline),
                  onFinished: () => setState(() => _splashDone = true),
                )
              : snap.data!.when((_) => const HomeShell(), (f) => BootFailedScreen(failure: f));
          return AnimatedSwitcher(duration: AppMotion.standard, child: child);
        },
      );
}
```

- Show the splash on **cold start only**. Never replay it on resume, on a language change, or on sign-out.
- Total ≤ 2.3 s. If bootstrap is slower, the resting logo stays and the brand loader appears under it after the animation ends. The user never sees a blank screen.
- `Hero(tag:)` on the splash mark plus the same tag on the `BrandLogo` in the home app bar makes the mark fly into place. This only works when home is **pushed** with a route (`Go.fadeOffAll`). Inside an `AnimatedSwitcher` there is no Hero, so pick one and keep it consistent.

---

## 3. Motion system

`AppMotion` (technique §14.7) is the only place a duration or curve is chosen. Timelines are the one exception, as named constants.

```dart
abstract final class Haptics {
  static Future<void> tick() => HapticFeedback.selectionClick();   // landing, toggles, armed refresh
  static Future<void> success() => HapticFeedback.lightImpact();   // order placed, saved
  static Future<void> warning() => HapticFeedback.mediumImpact();  // destructive confirm
}
```

`Reveal`: a one-shot entrance (fade plus 12 dp rise) for sections and list items. It uses the widget's own controller and dead time at the head of an `Interval` (no `Future.delayed`). Under reduced motion it is the end state.

```dart
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index; // stagger slot, capped by AppMotion.stagger
  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final Duration _delay = AppMotion.stagger(widget.index);
  late final AnimationController _c =
      AnimationController(vsync: this, duration: _delay + AppMotion.standard);
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Interval(_delay.inMicroseconds / _c.duration!.inMicroseconds, 1, curve: AppMotion.enter),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _c.value = 1;
    } else if (_c.isDismissed) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _t,
        child: SlideTransition(
          position: _t.drive(Tween(begin: const Offset(0, 0.04), end: Offset.zero)),
          child: widget.child,
        ),
      );
}
```

**Signature moments.** At most three per app, each built from the logo, never decoration everywhere:

1. The splash (assembly).
2. Pull-to-refresh (assembly by finger).
3. One success moment from the journey (order placed, delivery done): the mark fills, plus `Haptics.success`.

Everything else uses plain `AppMotion` transitions.

**Rules** (technique §14.7):

- Transform and opacity only.
- Nothing loops on a screen nobody is waiting on.
- Never animate a target the user is aiming at.
- Every animated painter sits inside a `RepaintBoundary`.
- Reduced motion shows the end state.
- RTL flips horizontal slides (`Directionality.of(context) == TextDirection.rtl ? -x : x`).

---

## 4. Brand loader and pull-to-refresh

### Loader: full-screen waits only

Use it for sign-in, placing an order and uploads. The parts sit in place while a light travels from part to part. It runs on one ticker and changes colour only.

```dart
class BrandLoader extends StatefulWidget {
  const BrandLoader({super.key, this.size = 40, this.semanticLabel = 'Loading'});
  final double size; // 24, 40 or 72
  final String semanticLabel;

  /// The order the light travels: by centroid x, in reading direction.
  static final List<int> order = List<int>.generate(BrandGeometry.parts.length, (i) => i)
    ..sort((a, b) => BrandGeometry.centroids[a].dx.compareTo(BrandGeometry.centroids[b].dx));

  /// 0…1 glow per part at phase [t] of one cycle. Pure → unit-tested.
  static List<double> glowAt(double t) {
    final n = order.length;
    final phase = t * n;
    final glow = List<double>.filled(n, 0);
    for (var k = 0; k < n; k++) {
      var d = (phase - (k + 0.5)).abs();
      if (d > n / 2) d = n - d; // wrap around: no seam
      glow[order[k]] = (1 - d / 1.25).clamp(0.0, 1.0);
    }
    return glow;
  }

  @override
  State<BrandLoader> createState() => _BrandLoaderState();
}

class _BrandLoaderState extends State<BrandLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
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
    return Semantics(
      label: widget.semanticLabel,
      liveRegion: true,
      child: RepaintBoundary(
        child: SizedBox(
          height: widget.size,
          width: widget.size * BrandGeometry.aspect,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) => CustomPaint(
              painter: BrandMarkPainter(
                color: colors.brand.withValues(alpha: 0.35),
                glowColor: colors.brand,
                glow: AppMotion.reduced(context) ? null : BrandLoader.glowAt(_c.value),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

Use it as `BrandLoader.overlay(context, future)`: a barrier plus centred loader. Back is held with `PopScope` while it runs.

### Pull-to-refresh

Use `custom_refresh_indicator` (free). The pull distance drives `AssemblyTimeline.flightPose(i, t)` with the parts landing in sequence. Crossing the armed threshold calls `Haptics.tick`. While loading, `BrandLoader` takes the mark's place. On completion it fades with the pull. Wrap every refreshable list in `BrandRefresh(onRefresh:, child:)`. Desktop and web also get a refresh button.

```dart
// the part poses for pull progress p (0…1): parts land one after another
static List<PartPose> poses(double p) {
  final n = BrandGeometry.parts.length;
  return [
    for (var i = 0; i < n; i++)
      AssemblyTimeline.flightPose(i, ((p * n) - BrandLoader.order.indexOf(i)).clamp(0.0, 1.0), distance: 120)
  ];
}
```

---

## 5. Icons and splash images from the vector

If the client gives final icon files, use them as-is. Otherwise render from the painter, so there is one source of truth. Add a tool test, skipped unless `BRAND_ASSETS=1`:

```dart
// test/tool/brand_assets_test.dart
@Tags(['tool'])
void main() {
  testWidgets('render brand assets', (tester) async {
    await tester.runAsync(() async {
      await _png('assets/brand/icon.png', 1024, background: ColorManager.splashBackground, inset: 0.18);
      await _png('assets/brand/icon_foreground.png', 1024, inset: 0.30); // adaptive: ~16 % safe inset + margin
      await _png('assets/brand/splash.png', 768, inset: 0.22);           // Android 12 circle-safe
    });
  }, skip: Platform.environment['BRAND_ASSETS'] != '1');
}

Future<void> _png(String path, int px, {Color? background, required double inset}) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  final size = Size.square(px.toDouble());
  if (background != null) canvas.drawRect(Offset.zero & size, Paint()..color = background);
  final pad = px * inset;
  canvas.translate(pad, pad);
  BrandMarkPainter(color: ColorManager.brandOnSplash).paint(canvas, Size.square(px - pad * 2));
  final img = await rec.endRecording().toImage(px, px);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}
```

```yaml
# flutter_launcher_icons.yaml
flutter_launcher_icons:
  image_path: assets/brand/icon.png
  android: true
  ios: true
  remove_alpha_ios: true
  adaptive_icon_background: "#12100F"
  adaptive_icon_foreground: assets/brand/icon_foreground.png
  min_sdk_android: 24
```

## 6. Tests for this layer

- Timeline: at `ms = 0` every part is hidden. At `landed` every part is `rest` (offset ≈ 0, fill 1). `total` ≤ 2300.
- `glowAt(t)`: values stay within [0, 1], and the maximum moves through `order` as `t` increases.
- Splash under reduced motion: `onFinished` is called exactly once after one frame, and there is no pending timer.
- Gate: routes only after both the splash and bootstrap are done, in either order.
- Golden or gallery shots: the resting splash, the loader at t = 0.5, and the refresh at p = 0.5, in light and dark.
