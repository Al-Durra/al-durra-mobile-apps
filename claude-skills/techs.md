# Flutter New App — techniques

Everything the `flutter-new-app` skill applies, in one file. Find a part with `grep -n "^# Part" techs.md`.
Parts 1–11 are the new-app playbook; Part 12 is the core technique (the stack every part builds on).
Rule of precedence: the client's brand files > the project's own CLAUDE.md > this file.

1. Project brief template
2. Brand and theme
3. Architecture: OOP and SOLID
4. Splash, logo animation, motion, brand loader
5. Loading UI
6. Responsive: phones and tablets, portrait and landscape
7. Platform configuration: Android and iOS
8. Security
9. Performance
10. CI/CD
11. Done checklist
12. Core technique (stack, architecture, UI, l10n, tests, release)

---

# Part 1 — Project brief template

Copy into the new repo as `docs/PROJECT-BRIEF.md` at kickoff and keep it current.

````markdown
# Project brief — <App name>

> Filled at kickoff from the client's files and answers. Update this file whenever an input arrives.
> Secrets are **never** written here. This file records only *where* each secret lives.

## Identity

| Item | Value |
|---|---|
| Store name (EN / AR / …) | |
| Home-screen name (≤ 12 chars) | |
| iOS bundle ID | |
| Android applicationId | |
| Flavors | none / dev · staging · prod (suffixes: `.dev`, `.stg`) |
| Org / company (reverse domain) | |
| Version scheme | `1.0.0+<CI run number>` |

## Brand sources (the law)

| Source | Location | Notes |
|---|---|---|
| Requirements / SRS | | |
| Brand guideline | | |
| Logo (vector) | | SVG / AI / PDF. A PNG is not enough: ask for the vector. |
| Fonts + licence | | |
| Figma / XD | | Pages and frames used as reference |
| User journey / flows | | |
| Reference app / website | | |

Missing brand sources: <list>. If none exist, record "neutral theme approved on <date>".

## Platforms and devices

- Phone + tablet, portrait + landscape: yes / exceptions:
- Min OS: Android API __ · iOS __
- Extra targets (web / macOS / Windows):
- Languages (default first):

## Backend and environments

| Env | API base URL | Notes |
|---|---|---|
| dev | | fixtures if empty |
| staging | | |
| prod | | |

Auth method: ______ · API docs: ______

## Integrations

| Integration | Needed? | Status | Where the key lives |
|---|---|---|---|
| Maps (provider) | | | `local.properties` / `Secrets.xcconfig` / CI secret |
| Firebase (push, crash) | | | `google-services.json`, `GoogleService-Info.plist` → CI secrets |
| APNs key | | | Apple account → Firebase |
| Social login | | | |
| Payments (server-side) | | | backend only |
| Deep links domain | | | `assetlinks.json` / `apple-app-site-association` |
| Analytics | | | |
| Support contacts / legal URLs | | | `env` / remote config |

## CI/CD

- Repo: `<owner>/<repo>` · visibility: public / private
- Publish: dev APK on push to main · release on tag `v*` · TestFlight · Play internal
- Android signing: new keys in `../<app>-signing/` + GitHub secrets / provided by client
- iOS signing: automatic, Team ID ______

## Waiting for

- [ ] <item> — asked on <date>

## Decisions log

| Date | Decision | Why |
|---|---|---|
````

---

# Part 2 — Brand and theme

The client's files are the specification. The job is a faithful translation, not a redesign.

### 1. Intake

1. Collect every source: brand guideline PDF, logo vector, palette, fonts, Figma, journey, website CSS, store screenshots of an existing app.
2. **The order of authority**, when sources disagree:
   1. A written brand guideline.
   2. Figma or design files.
   3. A live website or app.
   4. The requirements text.

   Record every conflict in `docs/BRAND.md` → *Conflicts*, and ask the user once for the whole list, not one question at a time.
3. **Figma.** Read the variables and styles (colour, type, radius, spacing, effects), not eyeballed pixels. Note the frame size the design was drawn at (usually 375 or 390 wide). Spacing scales 1:1 in dp; it is not multiplied by a screen ratio.
4. **A website exists.** Read its CSS variables or Tailwind config for exact hex values, font stacks, radii, shadows and motion timings. Mobile matches the site unless the guideline says otherwise.
5. **Nothing exists.** Say so plainly and propose a neutral theme: one brand seed colour, a free Arabic+Latin font, 12/16/24 radii. Get approval. Then record it in `PROJECT-BRIEF.md`.

### 2. `docs/BRAND.md`: the token table

Every visual value used in code appears here once, with its source:

| Token | Light | Dark | Source |
|---|---|---|---|
| `primary` (fill) | `#0B3D91` | `#0B3D91` | Guideline p.4 "Royal Blue" |
| `brand` (foreground) | `#0B3D91` | `#8FB0FF` | **derived**: the brand blue is 3.1:1 on the dark page, so it is lifted for text (brand value unchanged) |
| `page` / `surface` / `raised` | | | Figma `bg/*` |
| `heading` / `muted` | | | |
| `success` / `warning` / `danger` | | | |
| font family | | | Guideline p.7 (licence: …) |
| radius sm/md/lg/xl | | | Figma `radius/*` |
| spacing scale | | | Figma 4-pt grid |
| elevation / shadow | | | |
| motion timings | | | website `--ease-*` / guideline |

Rules:

- **Exact hex.** Never round, never "close enough". Never shift the hue to fix contrast: derive a separate token and mark it **derived**.
- **Dark mode.** If the guideline has no dark palette, derive one (Part 12 §14.6): three surfaces, off-white text, lifted semantics. Mark each as derived and show it to the user once.
- **Fonts.**
  - Use the brand font files with their licence, if the client owns or gives them.
  - A paid font they can't provide gets the closest free OFL font covering every language in the app. Write the substitution down.
  - One family must cover Latin and Arabic (Part 12 §1). If the brand font has no Arabic, pair it with a matching Arabic family through `fontFamilyFallback`, set in the theme.
- **Icons.** Match the guideline's icon set (outline/filled, stroke width). The default is `lucide_icons` (free) when the brand names none.
- **Imagery and illustration.** Use the client's assets as provided (WebP/SVG). Never draw substitutes that imitate their style.
- **Copy and tone.** Use button labels, empty-state wording and error tone from the journey or requirements files. All of it goes through translations.

### 3. Code layout (Part 12 §14.5–14.6, filled from the table)

```
lib/config/theme/
  color_manager.dart   // raw brand constants — only file with hex literals
  app_colors.dart      // ThemeExtension: per-mode decisions (page, surface, raised, heading, muted, brand, semantic, tint())
  app_text.dart        // text styles from the type scale (sizes, weights, line heights, letter spacing)
  app_size.dart        // spacing, radii, button height (≥ 48), minTouchTarget 44, maxTextScale 1.3
  app_theme.dart       // ThemeData light/dark: every component theme set once
lib/core/brand/
  brand_geometry.dart  // the logo as vector paths (Part 4)
  brand_mark.dart      // painter + widget
  brand_logo.dart      // lock-up (mark + wordmark per language), Hero tag
```

The type scale maps the guideline's names to `TextTheme` slots. Write the mapping in `BRAND.md`:

| Guideline | `TextTheme` | size / weight / height |
|---|---|---|
| H1 | `headlineMedium` | 28 / 700 / 1.25 |
| Body | `bodyMedium` | 15 / 400 / 1.5 |
| Caption | `labelSmall` | 12 / 500 / 1.3 |

Arabic needs ~10 % more line height than Latin. Set `height` per locale in `AppText` when the guideline is Latin-only.

### 4. Fidelity checks (automated)

- **Contrast test.** A unit test walks every text/background pair in `AppColors.light` and `.dark` and requires ≥ 4.5:1 (3:1 for ≥ 24 px or bold ≥ 18.5 px).
- **Token test.** A unit test asserts that `ColorManager` values equal the hexes in `docs/BRAND.md`. This catches "someone tweaked the blue".
- **Gallery screenshots.** A widget test, guarded by an env variable (`UI_GALLERY_OUT=/tmp/gallery fvm flutter test test/gallery_test.dart`), renders each screen at the reference frame size in each language and theme. Compare them side by side with the Figma frames before handover. Differences are bugs unless they are written in *Conflicts*.
- **No hex outside `color_manager.dart`.** Enforce it in review: `grep -rn "Color(0x" lib | grep -v color_manager`.

### 5. Theme wiring rules (from the technique, repeated because they break brand fidelity)

- Theme every button family once. `styleFrom(textStyle:)` drops `fontFamily`, so style the `Text` instead.
- A gradient never fades to `Colors.transparent`; fade to the same colour at alpha 0.
- `colorScheme.primary` is the fill under white labels; `colors.brand` is the foreground on pages.
- Brand-fixed surfaces (splash background, hero) use `ColorManager` directly and do not follow dark mode, unless the guideline says otherwise.

---

# Part 3 — Architecture: OOP and SOLID

The layering comes from the technique (§0):

```
Widget → Cubit → Repository → NetworkService → Dio
```

This file shows how each SOLID principle maps onto it, so reviews have concrete rules to check.

### S — Single responsibility

| Class | Its one reason to change |
|---|---|
| `XScreen` (widget) | Layout of that screen |
| `XCubit` | That screen's state transitions |
| `XRepository` | How one resource is fetched or stored |
| `XModel.fromJson` | The wire shape of one resource |
| `DioService` | The HTTP mechanics |
| `AppTheme` | The visual system |

- A cubit never formats dates or money. That belongs to `Formatters` and value objects.
- A widget file over ~250 lines splits into private sub-widgets (`_Header`, `_Totals`), each a `StatelessWidget` (not a method returning a widget) so it can be `const` and rebuild alone.

### O — Open/closed

- Extend by adding a type, not by editing a switch spread across files:
  - `sealed class Failure`: a new failure kind is a new subclass, and the compiler lists every `switch` to update.
  - Payment methods, delivery slots and splash choreographies are **strategies** behind an interface.

```dart
abstract interface class LogoChoreography {
  Duration get duration;
  List<PartPose> posesAt(double ms);   // pure → unit-testable
}
final class FacetAssembly implements LogoChoreography { /* parts fly in */ }
final class StrokeDrawOn implements LogoChoreography { /* outline draws, then fills */ }
```

### L — Liskov substitution

- Every implementation of an interface behaves the same from the caller's side:
  - `FixtureNetworkService` (demo/offline/tests) and `DioService` return the same `Result` shapes.
  - Both throw the same exception types, so a cubit cannot tell them apart.
- Fakes in tests implement the interface (`class FakeAuthRepository implements AuthRepository`). Never subclass the real one and override half of it.

### I — Interface segregation

Small interfaces named after what the caller needs:

```dart
abstract interface class TokenReader { Future<String?> read(); }
abstract interface class TokenStore implements TokenReader {
  Future<void> write(String token);
  Future<void> clear();
}
abstract interface class Clock { DateTime now(); }   // makes expiry logic testable
```

The auth interceptor gets a `TokenReader`. Only the session gets the `TokenStore`.

### D — Dependency inversion

- Cubits depend on **abstract** repositories. Repositories depend on `NetworkService`, not Dio.
- `GetIt` is the **composition root**. Only `service_locator.dart`, `main.dart` and `BlocProvider(create:)` read it. Widgets use `context.read`.

```dart
abstract interface class OrdersRepository {
  Future<Result<List<Order>, Failure>> list({int page = 1});
}
final class ApiOrdersRepository extends BaseRepository implements OrdersRepository {
  ApiOrdersRepository(this._net);
  final NetworkService _net;
  @override
  Future<Result<List<Order>, Failure>> list({int page = 1}) =>
      guard(() async => Order.listFrom(await _net.get(ApiConstants.orders, query: {'page': page})));
}
// service_locator.dart
getIt.registerLazySingleton<OrdersRepository>(() => ApiOrdersRepository(getIt()));
```

### OOP practice

- **Encapsulation.** State fields are `final`. Collections leave a class as `List.unmodifiable`. Setters don't exist; `copyWith` does.
- **Value objects** for anything with rules: `Money(minor, currency)`, `PhoneNumber.parse`, `Email`, `LatLng`. They validate once, at the edge, and are `Equatable`.
- **Composition over inheritance** for widgets: wrap (`Reveal(child:)`, `ResponsiveCenter(child:)`) rather than subclass. Inheritance only for true "is-a" (`BaseRepository`, sealed families).
- **Class modifiers** (Dart 3): `final class` for implementations, `interface class` / `abstract interface class` for contracts, `sealed` for closed families, `abstract final class` for static-only holders (`AppMotion`, `ApiConstants`).
- **No god objects.** `AppCubit` holding the user, cart, settings and the theme is four cubits.

### Shared packages (two or more apps)

Use a pub workspace:

```
packages/<p>_core   network, Result/Failure, storage, models shared by every app
packages/<p>_ui     tokens, theme, brand painters, splash, loader, widgets, gallery goldens
packages/<p>_push   (optional) push coordinator
apps/client, apps/driver, …
```

- Apps depend on packages; packages never import an app.
- Each package has its own tests, and `tool/check.sh` runs them all.

### Review checklist

- [ ] No `dio` import outside `core/network`.
- [ ] No `getIt` in a widget's `build`.
- [ ] No `try/catch` in a cubit or a widget.
- [ ] Every repository has an interface, and fakes implement it.
- [ ] No hex outside `color_manager.dart`, and no `Duration(` outside `AppMotion`/timelines.
- [ ] New behaviour came in as a new type or strategy, not as a flag on an old class.

---

# Part 4 — Splash, logo animation, motion, brand loader

The idea: **one vector drawing of the client's logo drives everything.** The same paths feed:

- the launcher icon and the native splash PNGs (rendered by a tool test);
- the animated splash (parts fly in and assemble);
- the app bar logo (Hero from the splash);
- the full-screen loader (light travels across the parts);
- pull-to-refresh (the finger assembles the logo).

At rest it is always the exact logo. Motion only happens *before* it comes to rest.

---

### 1. The logo as code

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

#### Pose and painter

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

### 2. Two-stage splash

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

#### Choreography: a pure timeline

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

**Other choreographies**, chosen by the logo's shape, behind the `LogoChoreography` interface (Part 3):

| Logo | Choreography |
|---|---|
| Separate shapes or facets | **Assembly** (above) |
| Line or monoline mark | **Stroke draw-on**: `PathMetric.extractPath(0, len * t)` per part, then fill |
| Single solid shape | **Mask reveal**: a circle or diagonal clip grows from the optical centre, then the sheen |
| Wordmark only | **Letter rise**: each glyph's opacity and translateY staggered 40 ms, in reading direction (RTL-aware) |

#### The splash widget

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

#### The gate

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

### 3. Motion system

`AppMotion` (Part 12 §14.7) is the only place a duration or curve is chosen. Timelines are the one exception, as named constants.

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

**Rules** (Part 12 §14.7):

- Transform and opacity only.
- Nothing loops on a screen nobody is waiting on.
- Never animate a target the user is aiming at.
- Every animated painter sits inside a `RepaintBoundary`.
- Reduced motion shows the end state.
- RTL flips horizontal slides (`Directionality.of(context) == TextDirection.rtl ? -x : x`).

---

### 4. Brand loader and pull-to-refresh

#### Loader: full-screen waits only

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

#### Pull-to-refresh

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

### 5. Icons and splash images from the vector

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

### 6. Tests for this layer

- Timeline: at `ms = 0` every part is hidden. At `landed` every part is `rest` (offset ≈ 0, fill 1). `total` ≤ 2300.
- `glowAt(t)`: values stay within [0, 1], and the maximum moves through `order` as `t` increases.
- Splash under reduced motion: `onFinished` is called exactly once after one frame, and there is no pending timer.
- Gate: routes only after both the splash and bootstrap are done, in either order.
- Golden or gallery shots: the resting splash, the loader at t = 0.5, and the refresh at p = 0.5, in light and dark.

---

# Part 5 — Loading UI

| Situation | UI | Never |
|---|---|---|
| A screen's content is loading | **Skeletonizer** over the real widgets built from fake data of the same shape (Part 12 §14.2) | A centred `CircularProgressIndicator`, or a blank screen |
| A button's request is running | **`ButtonSpinner.onButton()`** inside that button. The other actions are disabled and back is held (Part 12 §14.10) | Disabling the whole screen, or a dialog spinner |
| A blocking full-screen wait (sign-in, checkout, upload) | **`BrandLoader`** overlay (size 72) with a one-line status under it | A generic spinner, or a loader with no text past 2 s |
| Refreshing a list | **`BrandRefresh`** (pull assembles the logo) | The stock `RefreshIndicator` in a branded app |
| Next page of a list | A skeleton row at the end, triggered ~3 rows before the bottom | A full-screen skeleton again |
| An image | A `surface`-coloured box of the final size, then a 150 ms fade-in (`frameBuilder`). Decode at `cacheWidth` | Layout jumping when the image arrives |
| Cold start | Native splash, then the animated splash; bootstrap runs in parallel | Spinner screens between splash and home |
| Background sync | Nothing, or a thin `LinearProgressIndicator` under the app bar for a long user-started job | Blocking UI |

### Skeleton rules

- The skeleton **is the screen**: the same widgets fed `Model.fake()` data, so loaded and loading never shift by a pixel. Head matter (titles, filters) is included, or the screen jumps.
- Count: as many rows as fit the viewport (`(height / rowExtent).ceil()`), not 20.
- `Skeletonizer.zone` + `Bone` only for parts with no real widget yet.
- The effect comes from the theme (`SkeletonizerConfig`) and follows light/dark and the brand surface tones.
- Under reduced motion the shimmer is off; the static bones stay.

### States a loaded screen can be in (one `BaseStatus`)

```
initial → loading → success (data) | empty (EmptyState) | failure (LoadFailedState + Retry)
                  ↘ refreshing (data stays, BrandRefresh shows)
```

- A refresh failure keeps the old data and shows a snackbar. It never wipes the list.
- An offline start shows cached data with an "offline" banner when a cache exists, and `LoadFailedState` with the offline message when it does not.

### Optimistic updates

For quick toggles (wishlist, read/unread, quantity ±):

1. Change the state at once.
2. Send the request.
3. On failure, roll back and show a snackbar.

Never do this for money, orders or anything with side effects the user must trust. Those use the button lock.

---

# Part 6 — Responsive: phones and tablets, portrait and landscape

The default is that **every orientation is supported on every device.** Locking needs a written reason from the brief. iPad multitasking requires all four orientations unless `UIRequiresFullScreen` is set.

### 1. Window classes (Part 12 §14.12 breakpoints)

```dart
// lib/core/widgets/responsive.dart
abstract final class Breakpoints {
  static const double tablet = 600;      // medium starts
  static const double wide = 900;        // expanded: two panes
  static const double column = 560;      // widest text/form column
  static const double columnWide = 640;  // lists, details, sheets
  static const double shortHeight = 480; // landscape phone
}

enum WindowClass { compact, medium, expanded }

extension ResponsiveContext on BuildContext {
  Size get screen => MediaQuery.sizeOf(this);
  WindowClass get windowClass {
    final w = screen.width;
    return w < Breakpoints.tablet ? WindowClass.compact : w < Breakpoints.wide ? WindowClass.medium : WindowClass.expanded;
  }
  bool get isTablet => screen.shortestSide >= Breakpoints.tablet; // the device, not the window
  bool get isLandscape => screen.width > screen.height;
  bool get isShort => screen.height < Breakpoints.shortHeight;    // landscape phone: ~360–430 dp tall

  /// Horizontal padding that centres a column of [max] width inside a full-width scroll view
  /// (the scrollbar stays at the screen edge).
  double sidePadding([double max = Breakpoints.columnWide, double min = 16]) =>
      math.max(min, (screen.width - max) / 2);
}
```

- **Window, not device.** Split-screen on a tablet is compact. Branch on `windowClass` (the width), except for device facts (`isTablet` decides orientation locks and phone-only features).
- **`MediaQuery.sizeOf` / `paddingOf` / `viewInsetsOf`**, never `MediaQuery.of(context).size`.

### 2. Adaptive shell

| Class | Navigation | Body |
|---|---|---|
| compact | `NavigationBar` (bottom), 3–5 destinations | One column, full width with 16 dp sides |
| medium | `NavigationRail` (icons + labels) | One capped column (`columnWide`), centred |
| expanded | `NavigationRail(extended: true)` or a drawer | **List + detail** two panes where it helps (orders, messages, catalogue); otherwise a capped column |

```dart
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.index, required this.onSelect, required this.destinations, required this.body});
  final int index;
  final ValueChanged<int> onSelect;
  final List<AppDestination> destinations; // icon, selectedIcon, label
  final Widget body;

  @override
  Widget build(BuildContext context) {
    if (context.windowClass == WindowClass.compact) {
      return Scaffold(
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: onSelect,
          destinations: [for (final d in destinations) NavigationDestination(icon: d.icon, selectedIcon: d.selectedIcon, label: d.label)],
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Row(children: [
          NavigationRail(
            selectedIndex: index,
            onDestinationSelected: onSelect,
            extended: context.windowClass == WindowClass.expanded,
            labelType: context.windowClass == WindowClass.expanded ? null : NavigationRailLabelType.all,
            destinations: [for (final d in destinations) NavigationRailDestination(icon: d.icon, selectedIcon: d.selectedIcon, label: Text(d.label))],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: body),
        ]),
      ),
    );
  }
}
```

Keep each tab's state when switching (an `IndexedStack`, or `StatefulShellRoute` if the router has one). Rotating the device must not lose scroll position, form input or the selected tab.

### 3. Layout rules

- **Capped columns.** Forms and text use `Breakpoints.column`; lists, details and sheets use `columnWide`. Centre them by widening the scroll view's own padding (`EdgeInsets.symmetric(horizontal: context.sidePadding())`), not by wrapping it in `Center`, so the scroll and the scrollbar stay full width.
- **Grids adapt by item size, not by device.** Use `SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 220, childAspectRatio: …)`. Columns appear as width grows.
- **Components measure themselves.** Use `LayoutBuilder` inside a card to pick a horizontal or vertical arrangement. Never pass the screen width down.
- **Landscape phone (`isShort`):**
  - Everything scrolls, including sign-in, OTP and empty states.
  - Heroes and illustrations shrink or move beside the content (`Row` when `isShort`).
  - Bottom sheets are ≤ 92 % tall and scroll.
  - The splash mark scales with `shortestSide`.
  - Dialogs fit in 360 dp of height.
- **Tablet portrait.** Don't stretch phone layouts edge to edge. Cap them, or use two columns for dashboards (`Wrap` of cards with `maxWidth` each).
- **Safe areas and cutouts.** Apply `SafeArea` per region (app bar and bottom actions), not around the whole app. Landscape notches are on the sides, so `paddingOf(context).left/right` matters there.
- **Keyboard.** `Scaffold(resizeToAvoidBottomInset: true)`. A pinned footer is lifted by `viewInsetsOf(context).bottom`, and the focused field scrolls into view.
- **Text scale.** Clamp at 1.3 (Part 12 §20). Fixed-height rows use `minHeight`, not `height`.
- **Foldables and desktop windows.** Handled by width classes. A hinge (`MediaQuery.displayFeaturesOf`) splits two panes along it when present.
- **Images.** `cacheWidth = (logicalWidth * devicePixelRatio).round()`. Tablet hero images get a larger asset variant (`2.0x`, `3.0x`).

### 4. Orientation policy

- Default: all orientations, phone and tablet.
- If the brief demands **phone portrait only**:
  - In `main()`, after the first frame's size is known: `if (shortestSide < 600) SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);`
  - iOS: `UISupportedInterfaceOrientations` = portrait, while `UISupportedInterfaceOrientations~ipad` keeps all four.
  - Android: no manifest lock, because tablets keep rotating.
- Camera/scan screens can lock temporarily and restore on `dispose`.

### 5. Test matrix (gallery and goldens)

Render every screen at these logical sizes, in every language (RTL included) and in light and dark:

| Name | Size (dp) |
|---|---|
| small phone | 360 × 640 |
| phone | 390 × 844 |
| large phone | 430 × 932 |
| phone landscape | 844 × 390 |
| tablet portrait | 820 × 1180 |
| tablet landscape | 1180 × 820 |
| large tablet / desktop | 1366 × 1024 |

```dart
Future<void> pumpAt(WidgetTester t, Size size, Widget app) async {
  t.view.physicalSize = size * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(app);
  await t.pumpAndSettle();
}
```

Then assert: no overflow exceptions, tap targets ≥ 44 dp (`meetsGuideline(androidTapTargetGuideline)`) and text contrast. Look at the PNGs before handover.

---

# Part 7 — Platform configuration: Android and iOS

Set these once at project creation. Re-check them before every store upload.

### 0. Create

```bash
fvm use <stable> --force                      # writes .fvmrc (Part 12 §1.1)
fvm flutter create --org com.<company> --project-name <snake_name> --platforms=android,ios .
```

Then set the final IDs. They can't change after the first upload:

- **Android:** `android/app/build.gradle.kts` → `namespace` and `applicationId`. Move `MainActivity.kt` to the matching package folder.
- **iOS:** Xcode → Runner → Signing & Capabilities → Bundle Identifier. Do it for **Debug, Release and Profile**, plus `RunnerTests` (`<id>.RunnerTests`).
- **Flavors** (when asked): `productFlavors { dev { applicationIdSuffix ".dev" } prod {} }` plus iOS schemes and xcconfigs per flavor. Display names get a `DEV` suffix so testers can tell the builds apart.

---

### 1. Android

#### `android/app/build.gradle.kts`

```kotlin
import java.util.Properties

val keystoreProperties = Properties().apply {
    val f = rootProject.file("key.properties")            // git-ignored
    if (f.exists()) f.inputStream().use { load(it) }
}
val localProperties = Properties().apply {
    val f = rootProject.file("local.properties")          // git-ignored by Flutter
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "com.company.app"
    compileSdk = 37                       // latest stable SDK (2026-12); plugins like notifications 23 need it
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true   // only if a plugin needs java.time on old APIs (e.g. local notifications)
    }

    defaultConfig {
        applicationId = "com.company.app"
        minSdk = 24                       // Firebase / secure storage baseline
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Maps key from local.properties or CI env, never committed
        manifestPlaceholders["mapsApiKey"] =
            localProperties.getProperty("MAPS_API_KEY") ?: System.getenv("MAPS_API_KEY") ?: ""
    }

    signingConfigs {
        if (keystoreProperties.isNotEmpty()) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // No key.properties → unsigned release: it can't be uploaded by mistake. Never debug-signed.
            signingConfig = signingConfigs.findByName("release")
            // R8 shrink/obfuscate is on by default for Flutter release builds
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5") // with the flag above
}
```

If AGP's `lintVital` crashes on CI (a bug in lint itself), set `lint { checkReleaseBuilds = false }` and run `./gradlew lint` by hand.

#### `AndroidManifest.xml` (main)

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET"/>
    <!-- Only what features use; each with a reason in the brief. Examples: -->
    <!-- <uses-permission android:name="android.permission.CAMERA"/> -->
    <!-- <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/> -->
    <!-- <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/> -->
    <!-- Photos: use the system Photo Picker (image_picker) → no READ_MEDIA_* permission needed -->

    <application
        android:label="@string/app_name"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher"
        android:allowBackup="false"
        android:fullBackupContent="false"
        android:dataExtractionRules="@xml/data_extraction_rules"
        android:localeConfig="@xml/locales_config"
        android:enableOnBackInvokedCallback="true">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:taskAffinity=""
            android:theme="@style/LaunchTheme"
            android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
            android:hardwareAccelerated="true"
            android:windowSoftInputMode="adjustResize">
            <meta-data android:name="io.flutter.embedding.android.NormalTheme" android:resource="@style/NormalTheme"/>
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
            <!-- App Links (when a domain is given): autoVerify + assetlinks.json on the domain -->
        </activity>
        <!-- Google Maps (only when used) -->
        <meta-data android:name="com.google.android.geo.API_KEY" android:value="${mapsApiKey}"/>
        <meta-data android:name="flutterEmbedding" android:value="2"/>
    </application>
    <queries>
        <intent><action android:name="android.intent.action.PROCESS_TEXT"/><data android:mimeType="text/plain"/></intent>
        <!-- url_launcher targets the app opens -->
        <intent><action android:name="android.intent.action.DIAL"/><data android:scheme="tel"/></intent>
        <intent><action android:name="android.intent.action.SENDTO"/><data android:scheme="mailto"/></intent>
        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>
    </queries>
</manifest>
```

#### Supporting files

- `res/xml/data_extraction_rules.xml`. On Android 12+, `allowBackup=false` does **not** stop device-to-device transfer, so exclude everything:

```xml
<data-extraction-rules>
  <cloud-backup>
    <exclude domain="root"/><exclude domain="file"/><exclude domain="database"/>
    <exclude domain="sharedpref"/><exclude domain="external"/>
  </cloud-backup>
  <device-transfer>
    <exclude domain="root"/><exclude domain="file"/><exclude domain="database"/>
    <exclude domain="sharedpref"/><exclude domain="external"/>
  </device-transfer>
</data-extraction-rules>
```

- `res/xml/locales_config.xml`: per-app language in system settings (Android 13+).

```xml
<locale-config xmlns:android="http://schemas.android.com/apk/res/android">
  <locale android:name="en"/><locale android:name="ar"/>
</locale-config>
```

- `res/values/strings.xml` → `<string name="app_name">App</string>`, and `res/values-ar/strings.xml` → the Arabic name. Every language gets its own launcher label.
- **Cleartext, debug only.** In `src/debug/AndroidManifest.xml` put `<application android:usesCleartextTraffic="true" tools:ignore="UnusedAttribute"/>` with the `tools` namespace. Release stays HTTPS-only.
- **Edge-to-edge** (enforced from Android 15): `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)` in `main()`, transparent system bars through `AppBarTheme.systemOverlayStyle`, and `SafeArea` where content meets the bars.
- **Predictive back:** `enableOnBackInvokedCallback="true"`. Use `PopScope` (never `WillPopScope`).
- **Adaptive icon:** background colour plus a foreground with ~16 % inset; add a monochrome layer for themed icons (Android 13+) when the brand allows.

---

### 2. iOS

#### `Info.plist`: the keys to set

| Key | Value |
|---|---|
| `CFBundleDisplayName` | Home-screen name. Localise it in `InfoPlist.strings` per language (`ar.lproj/InfoPlist.strings`: `"CFBundleDisplayName" = "…";`) |
| `CFBundleLocalizations` | `en`, `ar`, … (otherwise system dialogs stay English) |
| `UIApplicationSceneManifest` | Keep the scene manifest Flutter 3.50 generates (`FlutterSceneDelegate` / `SceneDelegate`, `UISceneStoryboardFile = Main`). iOS 27 traps on launch without it |
| `UILaunchStoryboardName` | `LaunchScreen` (generated by `flutter_native_splash`) |
| `UISupportedInterfaceOrientations` / `~ipad` | All, or per the orientation policy (Part 6 §4) |
| `NS…UsageDescription` | One per permission, describing the *user's* benefit, and localised: Camera, PhotoLibrary (not needed with PHPicker), LocationWhenInUse, Microphone, FaceID |
| `ITSAppUsesNonExemptEncryption` | `false` when the app uses only HTTPS/OS crypto (skips the export question on every upload) |
| `UIBackgroundModes` | `remote-notification` only with push. Add `location` only for real background tracking, and justify it to review |
| `MapsApiKey` | `$(MAPS_API_KEY)` from a git-ignored xcconfig (§4) |
| `LSApplicationQueriesSchemes` | Only the schemes the app checks with `canLaunchUrl` (`tel`, `mailto`, `comgooglemaps`, `waze`, `whatsapp`) |

`ATS` stays default (HTTPS only). A dev host over http gets an `NSExceptionDomains` entry **only in a Debug-only plist or xcconfig**, never `NSAllowsArbitraryLoads`.

#### AppDelegate (Flutter 3.50 UIScene template)

```swift
import Flutter
import UIKit
// import GoogleMaps   // only with google_maps_flutter

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // if let key = Bundle.main.object(forInfoDictionaryKey: "MapsApiKey") as? String, !key.isEmpty {
    //   GMSServices.provideAPIKey(key)
    // }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
```

#### Other iOS settings

- **Deployment target:** iOS 15 by default (or what the plugins need). Set it in `Podfile` (`platform :ios, '15.0'`) **and** in Xcode.
- **Capabilities:** Push Notifications plus Background Modes → Remote notifications (with push). Associated Domains `applinks:<domain>` (with deep links). Sign in with Apple, if social login offers Google, because the store requires it.
- **Privacy manifest** `ios/Runner/PrivacyInfo.xcprivacy`: list the required-reason APIs the app uses (UserDefaults → `CA92.1`, file timestamps, system boot time, disk space) and the data it collects. Plugins ship their own; the app's own list must match the App Store privacy labels.
- **Keychain:** `flutter_secure_storage` with `IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device)`, so tokens never sync to iCloud or migrate to another phone.
- **Signing:** automatic signing with the client's Team ID. CI compiles with `--no-codesign` until TestFlight is wanted (Part 10 §4).
- Launch every change under `ios/Runner/` on a simulator before it ships.

---

### 3. Firebase (push, crash reporting)

- Run `flutterfire configure` for the project with the final bundle IDs. It writes `firebase_options.dart`. That file holds API keys that are *identifiers, not secrets*, but a public repo still keeps it out (generate it in CI from a secret) and restricts the keys (§4).
- `google-services.json` and `GoogleService-Info.plist` are **git-ignored**. CI writes them from base64 secrets before the build.
- iOS push needs the APNs **.p8 key** uploaded to Firebase → Cloud Messaging. Ask the client for it, or for access to the Apple account.
- Android 13+ needs `POST_NOTIFICATIONS`, requested at a meaningful moment (after the first order), never on the first launch.
- App Check (free; Play Integrity / App Attest) protects Firebase backends from scripted abuse.

### 4. Maps keys

**Google Maps:**

1. Ask for or create **two keys**: Android and iOS.
2. Restrict each one:
   - Android key: *Android apps*, with the package name plus the SHA-1 of the **upload** key and the **Play App Signing** key. Add the debug SHA-1 only to a separate dev key.
   - iOS key: *iOS apps*, with the bundle ID.
   - API restriction: *Maps SDK for Android/iOS* only.
3. Keep the keys out of git:
   - Android: `MAPS_API_KEY=` in `android/local.properties` locally, or an env var in CI, read through `manifestPlaceholders` (§1).
   - iOS: `ios/Flutter/Secrets.xcconfig` (git-ignored) with `MAPS_API_KEY = …`. Add `#include? "Secrets.xcconfig"` at the top of `Debug.xcconfig` and `Release.xcconfig`. `Info.plist` has `MapsApiKey = $(MAPS_API_KEY)`. CI writes the file from a secret.
4. Places, Directions and Geocoding are **paid web services**. Call them from the backend (which holds the key) and never from the app.

**Free route:** `flutter_map` + OpenStreetMap tiles. Follow the tile usage policy: show attribution, set a real `userAgentPackageName`, no heavy prefetching. For production volume, use a free-tier tile host or the backend's own tiles.

**Location permission:** ask *when in use* only, at the moment it's needed, with a rationale screen before the system dialog. Ask for background location only for live driver tracking, with a foreground service notification on Android (`FOREGROUND_SERVICE_LOCATION`).

### 5. Store-facing configuration

- **Version:** `pubspec.yaml` `version: x.y.z+n`. CI overrides `n` with the run number (it always grows).
- **App name, icon and splash** match the brand.
- **Screenshots** come from the gallery tests at store sizes.
- **Play Data safety** and **App Store privacy labels** are filled from the same list as the privacy manifest.
- **Account deletion:** both stores require an in-app path when the app has accounts. It needs a backend endpoint; ask for one at kickoff if the API lacks it.

---

# Part 8 — Security

This extends Part 12 §21–§22. Assume a hostile device, network and reader of the binary. The server is the only trusted party: **the app never holds a secret the server could be harmed by.**

### 1. Secrets and the repository

| Item | Where it lives | Never |
|---|---|---|
| `env/<env>.json` (base URL, public IDs) | git-ignored. CI writes it from `<APP>_ENV_JSON` | Committed. `env/example.json` holds placeholders only |
| Android keystore + `key.properties` | `../<app>-signing/` outside the repo, plus CI secrets (base64) | In the repo, or in the cloud without a password manager copy |
| Maps / Firebase / social client IDs | `local.properties`, `Secrets.xcconfig`, CI secrets, then **restricted** by package/bundle/SHA | Unrestricted keys |
| Payment, admin, SMS, third-party server keys | **Backend only** | In the app, even as a `--dart-define` (the binary is readable) |
| Webhooks (Slack, etc.) | Backend `.env` | In any client or public repo |

- `.gitignore` covers these from commit #1: `**/env/*.json`, `!**/env/example.json`, `key.properties`, `*.jks`, `*.keystore`, `*.p8`, `*.p12`, `.env`, `google-services.json`, `GoogleService-Info.plist`, `Secrets.xcconfig`.
- A public repo also has secret scanning plus push protection turned on.
- A leaked key gets **rotated**, not deleted from history. History is forever.

### 2. Session and tokens

- Tokens live in `SecureStorage` only:
  - Android: Keystore-backed.
  - iOS: Keychain with `first_unlock_this_device`.
- Tokens never go in prefs, logs, URLs, analytics or crash reports.
- **On a fresh install, wipe the secure storage** (an install marker in prefs), because the iOS Keychain survives deletion.
- **401 → sign out everywhere:** clear the token, in-memory PII, caches with user data and the push token registration, then route to sign-in. **One** refresh attempt at most, and concurrent 401s share it (a lock).
- Sign-out also tells the server (revokes the token), and it is the same code path as a 401.
- Sensitive screens (payment, profile edit, delete account) re-confirm with `local_auth` (biometric or device PIN, free) when the brief asks for it.

### 3. Network

- **HTTPS in release.** Cleartext only in the debug manifest or a Debug ATS exception, for the dev host only.
- Dio: `connectTimeout` / `receiveTimeout` set, and `followRedirects` only within the same host.
  - **Never log bodies or headers in release** (`MyLogger` is a no-op; `redact()` covers `Authorization`, `password`, `otp`, `token`).
- **Certificate pinning** is optional. It's worth it for banking, payments or high-risk apps:
  - Pin the **SPKI hash of the intermediate or the backup key**, never the leaf. Ship two pins, and include a kill switch (remote config).
  - Without a rotation plan, pinning bricks the app on the next certificate renewal. Note this trade-off in the brief.
- Send a client identity header (`X-Client: android|ios`, app version). The server enforces `minVersion` → forced update screen (technique).
- The server does rate limiting, OTP attempts and lockouts. The app only shows them.

### 4. Data at rest and in memory

- Classify data in the brief: public, user, sensitive (payment, IDs, location history, other people's data).
- **Other people's PII** (for example a driver seeing a customer's phone and address) lives **in memory only**:
  - It is never cached, logged or put in notifications' persistent payloads.
  - It is cleared on sign-out, on 401 and when the order closes.
- Caches hold only what offline use needs, and they are cleared on sign-out.
- Android: backups and device transfer are off (`dataExtractionRules`, Part 7).
- **Screenshots and app-switcher previews** of sensitive screens: use `FLAG_SECURE` on Android and a blur/cover view on iOS, through a small platform channel or `screen_protector` (free). Turn it on per screen and off on dispose, not app-wide, unless the brief asks.
- The clipboard never receives tokens or OTPs. If a code must be copied, clear it after 60 s.

### 5. Input and output

- Validate everything at the edge with value objects (`PhoneNumber.parse`, `Email`, `Money`), and validate again on the server.
- **Deep links and push payloads are untrusted input:**
  - Parse them into a typed route, using an allowlist of paths.
  - Load objects by ID through the API, which checks ownership.
  - Never navigate to a raw URL from a payload. Never auto-act (pay, delete) from a link.
- **Scanned QR codes and pasted URLs:**
  - Normalise them.
  - Show the destination host before acting.
  - Accept only expected schemes and hosts.
  - Never send the session token to a host the user just typed.
- **WebView** only for the app's own domain:
  - JavaScript only if needed.
  - Block navigation outside an allowlist (`NavigationDelegate`), open external links in the browser, and provide no JS bridge that can reach tokens.
- `url_launcher`: the app builds `tel:`, `mailto:` and `https:` URIs itself, and never passes user strings unchecked.
- Render server text as text. HTML is rendered only through a sanitising widget with an allowlist.

### 6. Binary and platform hardening

- Release builds use `--obfuscate --split-debug-info=build/symbols/<version>`. Keep the symbols privately (they're a CI artifact, not in a public release).
- Release builds are never debuggable. `android:exported="false"` is set on every component except the launcher activity and intentional deep-link entries.
- For money buttons, set `filterTouchesWhenObscured` (Android tapjacking) on the activity through a theme or platform channel, when the brief is high-risk.
- Root/jailbreak and emulator detection are advisory only (they are bypassable). Use them for high-risk apps to warn or limit, never as the only control. Play Integrity / App Attest through Firebase App Check is the stronger free signal.
- Permissions: the minimal set, asked in context, with a rationale. Denial is handled ("permanently denied" leads to an Open Settings button), and features degrade gracefully.

### 7. Supply chain

- Pin dependency majors. Commit `pubspec.lock` for apps. Prefer verified publishers and packages that are maintained (an update within 12 months, real issue activity).
- Run `fvm dart pub outdated` monthly. Run `osv-scanner --lockfile=pubspec.lock` (free) in CI, or scan by hand before release.
- GitHub Actions:
  - Pin actions to major tags from verified creators.
  - `permissions: contents: read` by default. Only the publish job gets `contents: write`.
  - No secrets in `pull_request` jobs from forks (GitHub withholds them, so don't work around it).
- Never `curl | bash` in CI.

### 8. Privacy and compliance

- Privacy manifest, App Store labels and Play Data safety all match what the code actually collects.
- Account deletion is in-app (store requirement) and is carried out on the server.
- Analytics and crash reports carry no PII: a user ID hash at most, and opt-out where the law requires it.
- Location, camera and contacts are collected only while the feature is in use, and are never uploaded silently.

### 9. Release security checklist

- [ ] `git log -p | grep -iE "api[_-]?key|secret|password|BEGIN (RSA|EC|PRIVATE)"` → nothing real.
- [ ] Release APK/IPA: `strings` on it shows no backend secrets, and only the restricted public IDs.
- [ ] Release refuses http (try an http base URL and see the clear error).
- [ ] Sign out, then kill and relaunch the app → no user data visible, and secure storage is empty.
- [ ] A 401 mid-session lands on sign-in, and in-memory PII is gone.
- [ ] A deep link to another user's object → not-found or forbidden screen, no data.
- [ ] Logs from a release build (`adb logcat`, Console.app) contain no tokens, PII or request bodies.
- [ ] Permissions list in the built manifest/plist = the brief's list.

---

# Part 9 — Performance

**Budgets.** Measure them in **profile mode on a mid-range Android** (not the emulator, not an iPhone Pro):

| Metric | Budget |
|---|---|
| Cold start to the first Flutter frame | ≤ 1.2 s |
| Cold start to interactive home (splash included) | ≤ 2.5 s |
| Frame build + raster | < 16 ms (60 Hz), < 8 ms on 120 Hz devices; no jank on scroll |
| Memory on a long list scroll | Flat (no growth after the first screenful of images) |
| Android APK per ABI (release) | ≤ 25 MB for a typical app |

Tools: DevTools (Performance, CPU profiler, Memory, App Size), `fvm flutter run --profile`, `--trace-startup`, `fvm flutter build apk --analyze-size`.

### Startup

- `main()` does the minimum before `runApp`: `WidgetsFlutterBinding.ensureInitialized()`, `easy_localization` init, prefs and the DI registrations (lazy singletons).
- Everything else (remote config, push registration, analytics, cache warm-up) runs **after the first frame** or inside the gate's bootstrap, **in parallel** with the splash (`Future.wait`).
- Don't await the network before showing the splash. Await it before routing, with a timeout, and fall back to the cache.
- Precache the splash/hero images (`precacheImage`) during bootstrap, not on the screen that shows them.

### Build and rebuild

- `const` constructors everywhere they're possible (the lint enforces it).
- Narrow rebuilds: `BlocSelector` / `buildWhen`, and `context.select` for one field. Large screens are split into small `StatelessWidget`s, never helper methods returning widgets.
- No work in `build`: formatting, sorting and filtering happen in the cubit or in memoised getters on the state.
- `MediaQuery.sizeOf` / `paddingOf` / `viewInsetsOf` instead of `.of`, so unrelated inset changes don't rebuild.
- Keys: `ValueKey(item.id)` on list items that can reorder, insert or delete.

### Lists and scrolling

- `ListView.builder` / `SliverList.builder` / `SliverGrid` always for dynamic data. `itemExtent` or `prototypeItem` when rows are fixed-height (that skips layout).
- No `shrinkWrap: true` lists inside scroll views. Compose with `CustomScrollView` and slivers.
- No `IntrinsicHeight` / `IntrinsicWidth` in rows. Avoid `Opacity` around big subtrees (use `FadeTransition` or a colour alpha).
- Pagination is triggered before the end, and requests are de-duplicated (one in flight per page).

### Painting and animation

- Every continuously animating widget (loader, splash, refresh) is wrapped in `RepaintBoundary` and repaints through `CustomPainter(repaint: animation)`, not `setState`.
- Animate transform and opacity only. No `BackdropFilter`, animated `BoxShadow`, animated blur or `ClipPath` on large areas per frame (each forces `saveLayer`).
- Shadows are static and small. Prefer a border or surface step (dark mode uses three surfaces).
- Painters cache their `Path`s (static finals, as in `BrandGeometry`). Don't parse SVG per frame.
- Stop tickers when hidden: `TickerMode` handles off-stage routes, and loaders stop under reduced motion.

### Images and assets

- Network images use `cached_network_image` (free), with `memCacheWidth` / `cacheWidth` = logical width × DPR. A 4000 px photo in a 120 dp tile is a memory leak in disguise.
- Ship assets as WebP (photos) or vector/painter (brand). Provide `2.0x` / `3.0x` variants for raster.
- Icons come from an icon font (`lucide_icons`). Tree-shaking of icon fonts is on in release (the default). Don't break it with non-const `IconData`.
- Fonts: bundle only the weights used. Subset huge CJK/Arabic families if size matters.

### Work off the UI thread

- Large JSON (> ~50 KB) is parsed with `compute()` / `Isolate.run`, and so are image processing, crypto and big sorts.
- Debounce search (300 ms) and drop stale responses (Part 12 §14.10).

### Network

- Use the HTTP cache headers the API sends. ETags save bandwidth on lists.
- Ask for the image sizes the API offers (`?w=`), not originals.
- Batch startup requests and avoid waterfalls (`Future.wait`).

### App size

- `fvm flutter build apk --split-per-abi` for direct APKs. `appbundle` for Play, which splits automatically.
- `--obfuscate --split-debug-info` also shrinks the binary.
- Review `--analyze-size` before release. A package that adds > 2 MB needs a reason.

### Check before release

- [ ] Profile run on a mid-range Android: home scroll, the heaviest list and the splash show no red frames in the DevTools timeline.
- [ ] Startup measured (`--trace-startup`) within budget.
- [ ] Memory flat after scrolling the longest image list twice.
- [ ] `--analyze-size` reviewed, with no unexpected large dependencies.

---

# Part 10 — CI/CD

Free route: **GitHub Actions** (free minutes on public repos; private repos have a monthly quota, and macOS minutes count 10×) plus **GitHub Releases** for APK distribution. Firebase App Distribution, TestFlight and the Play internal track are also free.

### 1. Repository

Ask at kickoff: owner (user or org), name, public or private.

```bash
gh repo create <owner>/<repo> --private --source . --remote origin   # or --public
git push -u origin main
```

- Public repo: turn on secret scanning and push protection. Re-read Part 8 §1 before the first push.
- Branch protection on `main`: require the `check` job.

### 2. The pipeline (the `ci.yml` template (Part 10))

```
PR / push        → check  (tool/check.sh: format, l10n parity, analyze, all tests)
                 → android (release APK, obfuscated, signed if secrets exist, versionCode = run number)
                 → ios     (release compile, --no-codesign)
push to main
 or manual run   → publish: rolling "dev-build" pre-release with the APK(s)
tag vX.Y.Z       → GitHub Release vX.Y.Z: APK + AAB (+ symbols as a private artifact)
```

- **`check` runs on macOS** if goldens were rendered on Apple silicon (Linux rasterises paths differently). Otherwise `ubuntu-latest` is cheaper.
- **Flutter version:** `subosito/flutter-action` with `flutter-version-file: .fvmrc`, the same version as FVM locally.
- **Build number:** `--build-number=${{ github.run_number }}` makes each build install over the previous one.
- Without secrets, builds still run, using `env/example.json` (fixtures) and producing unsigned artifacts. Nothing is published.
- `concurrency` cancels superseded PR runs.

### 3. Secrets

Set them in Settings → Secrets and variables → Actions, or with `gh secret set`:

| Secret | Content |
|---|---|
| `APP_ENV_JSON` | Contents of `env/<env>.json` for the build |
| `ANDROID_KEYSTORE_BASE64` | `base64 -i upload.jks` |
| `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | |
| `GOOGLE_SERVICES_JSON_BASE64` / `GOOGLE_SERVICE_INFO_PLIST_BASE64` | With Firebase |
| `MAPS_API_KEY_ANDROID` / `MAPS_API_KEY_IOS` | With Google Maps |

Monorepo with several apps: prefix every name per app (`CLIENT_…`, `DRIVER_…`) and use a matrix with `secrets[format('{0}_ENV_JSON', matrix.prefix)]`.

#### Creating Android signing keys (when asked to)

```bash
mkdir -p ../<app>-signing && cd ../<app>-signing        # outside the repo
keytool -genkeypair -v -keystore upload.jks -keyalg RSA -keysize 4096 -validity 10000 \
  -alias upload -dname "CN=<App>, O=<Company>, C=<CC>"
# passwords: generate (openssl rand -base64 24), store in the team password manager + README in that folder
gh secret set ANDROID_KEYSTORE_BASE64 < <(base64 -i upload.jks)
gh secret set ANDROID_KEYSTORE_PASSWORD --body "<pw>"
gh secret set ANDROID_KEY_ALIAS --body upload
gh secret set ANDROID_KEY_PASSWORD --body "<pw>"
keytool -list -v -keystore upload.jks -alias upload | grep SHA1   # → Maps/Firebase key restrictions
```

Tell the user where the keystore is and that losing it means losing updates, unless Play App Signing is enabled (enable it at the first Play upload).

### 4. Optional: store tracks (free)

- **Play internal track:** a service-account JSON from Play Console (API access) goes into the secret `PLAY_SERVICE_ACCOUNT_JSON`. A tag job uploads the AAB with `r0adkll/upload-google-play` (track `internal`). The first upload must be made by hand in the console.
- **TestFlight:** an App Store Connect API key (.p8, key ID, issuer ID) goes into secrets. Then, on `macos-latest`: `flutter build ipa --export-options-plist=ios/ExportOptions.plist`, and upload with `xcrun altool --upload-app` or fastlane `pilot` (free). Signing uses automatic provisioning through the API key (`-allowProvisioningUpdates`). This needs an Apple Developer account, which is paid by the client, not a tool cost.
- **Firebase App Distribution** for testers without stores uses `wzieba/Firebase-Distribution-Github-Action` with a service account.

### 5. Test builds without a fixed server: the in-app server screen

When the backend has no stable domain yet (local machine, free tunnels whose URL changes):

- Build test APKs with `API_BASE_URL: ""` in `APP_ENV_JSON`. A release build with no URL opens a **Server** screen on first launch.
- **The screen:** paste a link or **scan a QR** (`mobile_scanner`, free), then *Connect*.
  - `ServerAddress.normalize`:
    - Extracts the URL from any text.
    - Uses `https` for public hosts and `http` for local ones (localhost, `.local`, private IPs).
    - Keeps a sub-folder and appends `/api/v1`.
  - `checkServer` calls the public config endpoint **without a token**. It accepts the server only if the response has the app's expected shape, and maps 5xx or no connection to "unreachable".
- **Demo data** button (fixtures). It shows the current server and offers "Show as QR" (`qr` package) so another tester can scan it.
- Switching servers keeps the sign-in between real servers and drops it to or from demo. It resets config, cart and other per-server state, then re-registers `NetworkService` in DI.
- The screen is **hidden when `APP_ENV=prod`**, and production builds always use the compiled URL.
- Android needs a camera permission (`NSCameraUsageDescription` on iOS). The scan screen pauses the camera with the app lifecycle.
- Security: tell testers to scan only codes from the team. The token never goes to a host the user just entered until they sign in there.

Put this in a shared `*_server` package when there are several apps. To update the URL for everyone, change the `APP_ENV_JSON` secret, then run the workflow by hand (`workflow_dispatch`).

### 6. Local gate = CI gate

`tool/check.sh` (the `check.sh` template (Part 10)) is the same script CI runs. It uses `fvm` when present and plain `flutter` on CI. Nothing is "done" until it passes locally.

## Template: `.github/workflows/ci.yml`

```yaml
# .github/workflows/ci.yml — single-app template (rename APP_SLUG; for several apps use a matrix with per-app secret prefixes).
#
#   every PR and push       → check (tool/check.sh) → Android release APK + iOS no-codesign compile
#   push to main / manual   → publish the APK to the rolling "dev-build" pre-release (only when signing secrets exist)
#   tag vX.Y.Z              → GitHub Release vX.Y.Z with APK + AAB
#
# Secrets (all optional; without them the builds still run on env/example.json and nothing is published):
#   APP_ENV_JSON                       contents of env/<env>.json
#   ANDROID_KEYSTORE_BASE64            base64 of upload.jks
#   ANDROID_KEYSTORE_PASSWORD / ANDROID_KEY_ALIAS / ANDROID_KEY_PASSWORD
#   GOOGLE_SERVICES_JSON_BASE64        (Firebase)   GOOGLE_SERVICE_INFO_PLIST_BASE64
#   MAPS_API_KEY_ANDROID / MAPS_API_KEY_IOS          (Google Maps)

name: CI/CD

on:
  push:
    branches: [main]
    tags: ["v*"]
  pull_request:
  workflow_dispatch:

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: ${{ github.event_name == 'pull_request' }}

permissions:
  contents: read

env:
  APP_SLUG: my-app

jobs:
  check:
    name: Check
    runs-on: macos-latest   # ubuntu-latest if there are no goldens rendered on a Mac
    timeout-minutes: 30
    steps:
      - uses: actions/checkout@v7
      - uses: subosito/flutter-action@v2
        with:
          flutter-version-file: .fvmrc
          cache: true
          pub-cache: true
      - run: bash tool/check.sh
      - name: Keep golden diffs
        if: failure()
        uses: actions/upload-artifact@v7
        with:
          name: golden-failures
          path: test/**/failures/
          if-no-files-found: ignore

  android:
    name: Android
    needs: check
    runs-on: ubuntu-latest
    timeout-minutes: 45
    env:
      ENV_JSON: ${{ secrets.APP_ENV_JSON }}
      KEYSTORE_BASE64: ${{ secrets.ANDROID_KEYSTORE_BASE64 }}
      KEYSTORE_PASSWORD: ${{ secrets.ANDROID_KEYSTORE_PASSWORD }}
      KEY_ALIAS: ${{ secrets.ANDROID_KEY_ALIAS }}
      KEY_PASSWORD: ${{ secrets.ANDROID_KEY_PASSWORD }}
      GOOGLE_SERVICES: ${{ secrets.GOOGLE_SERVICES_JSON_BASE64 }}
      MAPS_API_KEY: ${{ secrets.MAPS_API_KEY_ANDROID }}
      IS_TAG: ${{ startsWith(github.ref, 'refs/tags/v') }}
    steps:
      - uses: actions/checkout@v7
      - uses: actions/setup-java@v6
        with:
          distribution: temurin
          java-version: "17"
          cache: gradle
      - uses: subosito/flutter-action@v2
        with:
          flutter-version-file: .fvmrc
          cache: true
          pub-cache: true

      - name: Environment and config files
        run: |
          if [ -n "$ENV_JSON" ]; then printf '%s' "$ENV_JSON" > env/ci.json; else cp env/example.json env/ci.json; fi
          if [ -n "$GOOGLE_SERVICES" ]; then printf '%s' "$GOOGLE_SERVICES" | base64 -d > android/app/google-services.json; fi

      - name: Signing
        if: env.KEYSTORE_BASE64 != ''
        run: |
          printf '%s' "$KEYSTORE_BASE64" | base64 -d > "$RUNNER_TEMP/upload.jks"
          {
            echo "storeFile=$RUNNER_TEMP/upload.jks"
            echo "storePassword=$KEYSTORE_PASSWORD"
            echo "keyAlias=$KEY_ALIAS"
            echo "keyPassword=$KEY_PASSWORD"
          } > android/key.properties

      - name: Version
        id: version
        run: |
          echo "number=${{ github.run_number }}" >> "$GITHUB_OUTPUT"
          if [ "$IS_TAG" = "true" ]; then echo "name=${GITHUB_REF_NAME#v}" >> "$GITHUB_OUTPUT"; fi

      - name: Build APK
        run: |
          flutter build apk --release --dart-define-from-file=env/ci.json \
            --obfuscate --split-debug-info=build/symbols \
            --build-number=${{ steps.version.outputs.number }} \
            ${{ steps.version.outputs.name && format('--build-name={0}', steps.version.outputs.name) || '' }}

      - name: Build App Bundle (releases only)
        if: env.IS_TAG == 'true'
        run: |
          flutter build appbundle --release --dart-define-from-file=env/ci.json \
            --obfuscate --split-debug-info=build/symbols \
            --build-number=${{ steps.version.outputs.number }} \
            --build-name=${{ steps.version.outputs.name }}

      - name: Collect
        run: |
          mkdir -p dist
          cp build/app/outputs/flutter-apk/app-release.apk "dist/$APP_SLUG.apk"
          if [ -f build/app/outputs/bundle/release/app-release.aab ]; then
            cp build/app/outputs/bundle/release/app-release.aab "dist/$APP_SLUG.aab"
          fi
          tar -czf "symbols-$APP_SLUG.tar.gz" -C build symbols
          rm -f android/key.properties "$RUNNER_TEMP/upload.jks" env/ci.json android/app/google-services.json

      - uses: actions/upload-artifact@v7
        with:
          name: android
          path: dist/
          retention-days: 30

      # Symbols stay private (needed to read obfuscated crash traces).
      - uses: actions/upload-artifact@v7
        with:
          name: symbols
          path: symbols-*.tar.gz
          retention-days: 90

  ios:
    name: iOS compile
    needs: check
    runs-on: macos-latest
    timeout-minutes: 60
    env:
      GOOGLE_SERVICE_INFO: ${{ secrets.GOOGLE_SERVICE_INFO_PLIST_BASE64 }}
      MAPS_API_KEY: ${{ secrets.MAPS_API_KEY_IOS }}
    steps:
      - uses: actions/checkout@v7
      - uses: subosito/flutter-action@v2
        with:
          flutter-version-file: .fvmrc
          cache: true
          pub-cache: true
      - name: Config files
        run: |
          cp env/example.json env/ci.json
          if [ -n "$GOOGLE_SERVICE_INFO" ]; then printf '%s' "$GOOGLE_SERVICE_INFO" | base64 -d > ios/Runner/GoogleService-Info.plist; fi
          echo "MAPS_API_KEY = ${MAPS_API_KEY}" > ios/Flutter/Secrets.xcconfig
      - name: Build (no code signing)
        run: flutter build ios --release --no-codesign --dart-define-from-file=env/ci.json

  publish:
    name: Publish
    needs: [android, ios]
    if: github.event_name != 'pull_request'
    runs-on: ubuntu-latest
    permissions:
      contents: write
    env:
      GH_TOKEN: ${{ github.token }}
      SIGNED: ${{ secrets.ANDROID_KEYSTORE_BASE64 != '' }}
    steps:
      - name: Skip unsigned builds
        if: env.SIGNED != 'true'
        run: echo "::notice::No signing secrets, so nothing is published. Unsigned APKs are in this run's artifacts."

      - uses: actions/download-artifact@v8
        if: env.SIGNED == 'true'
        with:
          name: android
          path: dist

      - name: Dev build (main)
        if: env.SIGNED == 'true' && github.ref == 'refs/heads/main'
        run: |
          gh release delete dev-build --repo "$GITHUB_REPOSITORY" --cleanup-tag --yes || true
          gh release create dev-build dist/*.apk \
            --repo "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" --prerelease \
            --title "Dev build #${{ github.run_number }}" \
            --notes "Latest main build (${GITHUB_SHA::7}). Installs over the previous dev build."

      - name: Release (tag)
        if: env.SIGNED == 'true' && startsWith(github.ref, 'refs/tags/v')
        run: |
          gh release create "$GITHUB_REF_NAME" dist/*.apk dist/*.aab \
            --repo "$GITHUB_REPOSITORY" --verify-tag --generate-notes --title "$GITHUB_REF_NAME"
```

## Template: `tool/check.sh`

```bash
#!/usr/bin/env bash
# The one gate, locally and in CI. Locally Flutter comes from FVM (.fvmrc);
# CI installs the same version and has no fvm.
set -euo pipefail
cd "$(dirname "$0")/.."

if command -v fvm > /dev/null 2>&1; then
  flutter() { fvm flutter "$@"; }
  dart() { fvm dart "$@"; }
fi

flutter pub get
# Translation key parity across languages (technique §15). Remove if the project has no such tool yet.
if [ -f tool/l10n_check.dart ]; then dart run tool/l10n_check.dart; fi
dirs=(lib test); [ -d tool ] && dirs+=(tool)
dart format --output=none --set-exit-if-changed "${dirs[@]}"
flutter analyze
flutter test

# Monorepo (pub workspace): replace the last three lines with
#   dart format --output=none --set-exit-if-changed packages apps tool
#   flutter analyze packages apps
#   for m in packages/* apps/*; do (cd "$m" && flutter test); done
```

---

# Part 11 — Done checklist

Run it top to bottom. Report any item that is skipped, and say why.

### Gate

- [ ] `bash tool/check.sh` is green: format, l10n key parity, `flutter analyze` with 0 issues, all tests.
- [ ] Gallery rendered (`UI_GALLERY_OUT=… flutter test test/gallery_test.dart`) at the Part 6 §5 sizes, in every language and both themes. PNGs reviewed, no overflow.
- [ ] Release build launched on a real device or emulator (Android) and a simulator (iOS). Cold start, sign-in and the main journey all work.

### Brand

- [ ] Every token matches `docs/BRAND.md`, and the token test passes. Derived tokens are marked.
- [ ] Logo, icon and native splash come from the client vector. The splash's last frame = the native splash = the app bar mark.
- [ ] Fonts as specified (or the documented substitute), Arabic included.
- [ ] Screens compared with the Figma/journey frames. Differences are listed in *Conflicts*.

### Motion and loading

- [ ] Splash ≤ 2.3 s. Cold start only. Bootstrap runs in parallel. Reduced motion shows the end state at once.
- [ ] Skeletons on every loading screen; button spinners on every request button; brand loader only for full-screen waits; brand pull-to-refresh on lists.
- [ ] Empty versus failed are distinct, and Retry works.
- [ ] No `Future.delayed`, no idle loops, and `pumpAndSettle` doesn't hang.

### Responsive and accessibility

- [ ] Phone and tablet, portrait and landscape: no overflow, nothing unreachable, state survives rotation.
- [ ] Text scale 1.3, RTL, dark mode, 44 dp targets, contrast ≥ 4.5:1, semantics labels on icon buttons.

### Platform

- [ ] IDs, display names per language, icons and splash are correct on both platforms.
- [ ] Permissions = the brief's list, each with a localised rationale, requested in context.
- [ ] Android: `allowBackup=false` plus data extraction rules, cleartext in debug only, signing from `key.properties`, `localeConfig`.
- [ ] iOS: scene manifest, `CFBundleLocalizations`, privacy manifest, `ITSAppUsesNonExemptEncryption`, capabilities.
- [ ] Maps and Firebase keys come from git-ignored files or CI secrets, and are restricted.

### Security and performance

- [ ] Part 8 §9 checklist done.
- [ ] Part 9 checklist done (profile mode on a mid-range Android).

### Delivery

- [ ] CI green on `main`. Dev build published (or the reason it isn't, e.g. no signing secrets).
- [ ] `docs/PROJECT-BRIEF.md` updated: *Waiting for* reflects reality, and decisions are logged.
- [ ] README: how to run (FVM, env file), how to build, where the secrets live (not their values), and how testers install.

---

# Part 12 — Core technique (stack, architecture, UI, l10n, tests, release)

**Version 2.0 · 2026-11-30** · baseline toolchain: Flutter **3.50.1** stable (Dart **3.14.0**),
pinned per project with FVM (§1.1). Changes since 1.0 are in the **Changelog** at the end.

My standard architecture for any new Flutter app: **Cubit + Dio + GetIt + Result/Failure**,
feature-first folders, tolerant JSON parsing, debug-only logger, skeleton loading, and
`easy_localization` with a light/dark Material 3 theme.

Two constants of every project:

- **Bilingual from the first screen:** English is the default locale, Arabic is the second
  and is laid out right-to-left. No screen ships without both (§15).
- **Free services only:** no paid packages, SDKs, APIs, CI or signing services. When
  something would cost money, use the free route and say what the paid one would add.

Copy this file into a new project and follow it top to bottom. Every code block below is
production code lifted from a shipped app — paste it as-is and rename `app_name`.

---

### 0. The rules (short version)

| Concern | Decision | Never |
|---|---|---|
| State | `flutter_bloc` **Cubit** + `equatable` states with `copyWith` | `Bloc` with event classes (overkill), `setState` for data |
| Loading/error | one `BaseStatus` enum on the state | a `bool isLoading` + `String? error` pair per screen |
| HTTP | `NetworkService` interface, `DioService` impl, `NetworkRequest` descriptors | importing `dio` inside a feature |
| Errors | `ServerException` → `Failure` → `Result<T, Failure>` | `try/catch` inside a Cubit or a widget |
| DI | `get_it` singletons for network + long-lived cubits | service locator calls from widgets (use `context.read`) |
| Logging | `MyLogger` (no-op in release) | `print` / `debugPrint` at call sites |
| JSON | every model parses through `Json` helpers | `json['price'] as num` |
| Storage | `CacheStorage` (prefs) for settings, `SecureStorage` for tokens | tokens in SharedPreferences |
| Loading UI | `Skeletonizer` for content, `ButtonSpinner` for buttons | a centred `CircularProgressIndicator` |
| Strings | `easy_localization` + generated `LocaleKeys` | hard-coded user-facing text |
| Toolchain | Flutter pinned per project with FVM (`.fvmrc`) | upgrading or switching the machine's global Flutter |
| Config | `--dart-define-from-file=env/<env>.json` → `AppEnv` | hosts or keys hard-coded or committed |
| Colours | `colorScheme` first, then `context.colors` (`AppColors`) | `brightness == Brightness.dark ? a : b` at call sites |
| Motion | `AppMotion` durations, transform/opacity only | invented durations, `Future.delayed` delays, idle loops |
| Empty vs failed | `EmptyState` for nothing, `LoadFailedState` for a failed load | a failed fetch drawn as an empty list |
| Actions | the button locks while its request runs | a double tap that sends twice |
| Layout | `MediaQuery.sizeOf`, `…Directional` widgets, 44 dp targets | `MediaQuery.of(context).size`, `left:`/`right:` |

The layering is strict and one-directional:

```
Widget  →  Cubit  →  Repository  →  NetworkService  →  Dio
          (state)   (Result)       (exceptions)
```

A widget never sees an exception. A cubit never sees Dio. A repository never sees a widget.

---

### 1. `pubspec.yaml` baseline

```yaml
name: app_name
description: "…"
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.13.0 <4.0.0'   # material_ui needs Dart 3.13 / Flutter 3.47 (§1.4)
  flutter: '>=3.47.0'

dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.9

  # State management
  flutter_bloc: ^9.1.2
  equatable: ^2.1.0

  # Networking
  dio: ^5.11.1

  # Dependency injection
  get_it: ^8.3.0

  # Functional result type (Result<Success, Failure>)
  multiple_result: ^5.3.0

  # Localization
  easy_localization: ^3.0.8

  # Local storage
  shared_preferences: ^2.5.6
  flutter_secure_storage: ^9.2.4

  # UI
  material_ui: ^1.11.1      # Material widgets since Flutter 3.47 (§1.4)
  skeletonizer: ^2.1.3

  # Utilities
  intl: ^0.20.3
  connectivity_plus: ^6.1.5
  package_info_plus: ^10.2.2   # the installed version, never a constant (§7.6)

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
  bloc_test: ^10.0.1
  mocktail: ^1.0.5
  flutter_launcher_icons: ^0.14.4

flutter:
  uses-material-design: true
  assets:
    - assets/translations/
    - assets/branding/
  fonts:
    - family: AppFont
      fonts:
        - asset: assets/fonts/AppFont.ttf
```

`AppFont` is one bundled family that covers **Latin and Arabic** (free, OFL: Alexandria,
Cairo, Tajawal, IBM Plex Sans Arabic, Noto Sans Arabic). Never leave `fontFamily` null:
that is Roboto on Android, San Francisco on iOS and a stub font under test — three apps.

#### Version check (2026-11-30)

Current stable: **Flutter 3.50.1 / Dart 3.14.0** (2026-11-20). Every pin above is the newest
release **within its major**; together they need Flutter ≥ 3.41 (≥ 3.47 with `material_ui`),
hence §1.1. Six packages have a **new major that is not applied**:

| Package | Pinned | New major | What moving would take |
|---|---|---|---|
| `skeletonizer` | 2.1.3 | 3.0.0 | `SkeletonizerConfigData` is no longer a `ThemeExtension` (already provided through `SkeletonizerConfig` here, §1.4); `.light()`/`.dark()` removed — it resolves the shimmer from brightness, pass `brightness:` when the app theme differs from the platform's; `effect:` → `effectResolver:`; `BoneButtonType` values renamed. 3.x is Material-free — the natural partner of `material_ui`. |
| `flutter_secure_storage` | 9.2.4 | 10.x / 11.2.0 | v10 rewrites Android storage and **migrates** v9 data on first read; v11 deletes the old ciphers and `encryptedSharedPreferences`. An app with users ships a v10 release first, then v11 — 9 → 11 directly loses every stored token. A brand-new app may start on `^11.2.0` and drop the `aOptions` line in §7.3 (minSdk 24). |
| `equatable` | 2.1.0 | 3.0.0 | `EquatableMixin` removed (`with Equatable`), no `toString` override, and equality **stops comparing `runtimeType`** — two subclasses with equal `props` become equal. Audit sealed states and `Failure`-like hierarchies first. |
| `get_it` | 8.3.0 | 9.3.0 | Disposal becomes strict LIFO; `strictDisposalOrder:` removed from `reset()`/scopes. Nothing here uses it — bump after a green test run. |
| `connectivity_plus` | 6.1.5 | 7.3.2 | Android: AGP ≥ 8.12.1, Gradle ≥ 8.13, Kotlin 2.2.0 — the same build bump `package_info_plus` 10 already requires, so it costs nothing extra. API unchanged. |
| `cupertino_icons` | 1.0.9 | 2.0.0 | Flutter 3.44 / Dart 3.12 and built on `cupertino_ui`; take it when the app imports `cupertino_ui`. |

#### 1.1 Pin Flutter per project — FVM

FVM (free: `dart pub global activate fvm`) gives each project its own Flutter. The machine's
**global Flutter stays exactly as it is** — other projects build against it. So never run
`flutter upgrade`, `flutter channel`, `flutter downgrade` or `fvm global`; a newer Flutter is
tried by pinning it in one project, on a branch.

```bash
fvm install 3.50.1
fvm spawn 3.50.1 create --org com.yourco --platforms=android,ios app_name
cd app_name && fvm use 3.50.1     # writes .fvmrc, links .fvm/, git-ignores .fvm/
```

Commit `.fvmrc`, never `.fvm/`. Every command goes through the pin — `fvm flutter …`,
`fvm dart …` (this file omits the prefix). FVM points VS Code at the pin; in Android Studio
set the Flutter SDK path to `.fvm/flutter_sdk`. An existing project keeps its pin; moving it
is one deliberate change (`fvm use <new>`, `fvm flutter pub upgrade`, `tool/check.sh`, gallery).

#### 1.2 Environments — `--dart-define-from-file`

Per-environment values are compile-time defines from `env/<name>.json` (`dev`, `staging`,
`prod`) — never constants in code, never committed. Only `env/example.json` (every key,
placeholder values) is in git: `.gitignore` gets `env/*.json` and `!env/example.json`.

```dart
// config/env/app_env.dart — the only reader of the defines.
class AppEnv {
  AppEnv._();
  static const String name = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
  static const String baseUrl = String.fromEnvironment('API_BASE_URL');
  static bool get isProd => name == 'prod';
  static bool get isConfigured => baseUrl.isNotEmpty; // false → "not configured" screen
}
```

`ConstantManager.baseUrl` is `AppEnv.baseUrl`. Run with
`fvm flutter run --dart-define-from-file=env/dev.json` (VS Code: one `launch.json` entry per
environment, the flag in `toolArgs`). Defines are compiled into the binary and readable by
anyone holding it — **configuration, not secrets** (§21). Add flavors (separate app ids)
only when two environments must be installed side by side.

#### 1.3 Lints — `analysis_options.yaml`

```yaml
include: package:flutter_lints/flutter.yaml

analyzer:
  exclude: [lib/**/*.g.dart, build/**]
  language:
    strict-casts: true      # no silent casts from dynamic — that is what `Json` is for

linter:
  rules: # unawaited_futures: a dropped Future is a dropped error
    [prefer_single_quotes, prefer_const_constructors, prefer_final_locals,
     always_declare_return_types, unawaited_futures, cancel_subscriptions,
     close_sinks, directives_ordering]
```

`flutter analyze` treats infos as fatal, so "clean" means zero issues; suppress per line with
`// ignore: rule — why`. One script is the gate, locally and in CI — `tool/check.sh`
(`set -euo pipefail`): `fvm flutter pub get`, `fvm dart run tool/l10n_check.dart` (§15.2),
`fvm dart format --output=none --set-exit-if-changed lib test tool`, `fvm flutter analyze`,
`fvm flutter test`.

#### 1.4 Material is a package since Flutter 3.47

From 3.47 Material ships as the `material_ui` package and Cupertino as `cupertino_ui`, as an opt-in.
Since **3.50** the in-SDK `package:flutter/material.dart` and `cupertino.dart` are **formally
deprecated** ([migration guide](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui)).
The API is the same and only the import changes. On 3.50.1 every old import is a fatal analyzer info.

- Import `package:material_ui/material_ui.dart` (`widgets`, `foundation`, `services` stay in
  the SDK). Every `Theme`, `MaterialApp` and `Icons` in this file means the `material_ui` one.
  Migrate a project with `fvm dart fix --apply --code=migrate_design_widgets`.
- Material localizations come from `material_ui`: add `...GlobalMaterialLocalizations.delegates`.
- A dependency still on the old import reads the **old** `Theme` (it sees defaults), and its
  `ThemeExtension`s don't fit the new `ThemeData.extensions`. On 2026-11-30 that is
  `easy_localization` 3.0.8 and `skeletonizer` 2.x — so `MaterialApp.builder` (§11) wraps the
  app in `MaterialUiCompatibilityBridge`, and skeleton colours go in through the
  `SkeletonizerConfig` widget (works on 2.x, the only way on 3.x).
- A project pinned below 3.47 keeps `flutter/material.dart` and drops `material_ui`.

---

### 2. Folder structure

Feature-first inside `lib/src`. Anything shared by two or more features moves to `core/`.

```
lib/
  main.dart
  src/
    app/                    root widget + flow gate + splash
      app.dart              MaterialApp, MultiBlocProvider, theme, locale
      app_gate.dart         decides which top-level screen to show
      splash_screen.dart
    config/
      env/app_env.dart           the only reader of --dart-define values (§1.2)
      res/
        constants_manager.dart   timeouts, storage keys, magic numbers
        color_manager.dart       raw brand colours
        values_manager.dart      AppSize: spacing / radii / heights
      theme/app_theme.dart       light + dark ThemeData
      theme/app_colors.dart      AppColors ThemeExtension — per-mode decisions (§14.6)
      language/                  generated locale_keys.g.dart
      branding/app_logo.dart
    core/
      di/service_locator.dart
      error/
        exceptions.dart          ServerException hierarchy (thrown)
        failure.dart             Failure hierarchy (returned) + mapper
      helpers/
        my_logger.dart
        cache_service.dart       SharedPreferences facade
        secure_storage.dart      encrypted storage facade
        json_parse.dart          tolerant JSON readers
        amount_input.dart        Arabic-digit-safe amount parsing + formatter (§14.11)
        app_info.dart            installed version via package_info_plus (§7.6)
        client_identity.dart     headers naming the client on every request (§5.7)
      navigation/navigator.dart  context-free navigation
      network/
        network_service.dart     abstract interface
        network_request.dart     request descriptor
        network_extensions.dart  form-data / multipart helpers
        dio_service.dart         the only file that imports dio
        api_constants.dart       every endpoint, one place
        configuration_interceptor.dart
        log_interceptor.dart
      shared/
        base_state.dart          BaseStatus enum + extension
        repository/base_repository.dart
        cubits/                  app-lifetime cubits (user, settings)
        models/                  models used by more than one feature
      widgets/                   ButtonSpinner, skeletons, snackbars, motion, empty_state,
                                 sheet_scaffold, confirm_dialog, responsive
    features/
      <feature>/
        data/
          models/                *_model.dart
          repositories/          *_repository.dart
        domain/                  pure logic (calculators, resolvers) — optional
        cubit/
          <feature>_cubit.dart
          <feature>_state.dart   `part of` the cubit
        presentation/            screens + widgets
test/
  support/                       pumpApp, fake NetworkService, JSON fixtures (§16)
  tool/ui_gallery_test.dart      renders screens to PNG (§16)
  core/
  features/<feature>/
env/                             define files — only example.json committed (§1.2)
tool/                            check.sh, l10n_check.dart
```

**`domain/` is optional.** Add it only when a feature has real logic worth unit-testing
without Flutter (money maths, reconciliation rules, validators). Plain CRUD features go
straight `data → cubit → presentation`.

---

### 3. Core: state status

`lib/src/core/shared/base_state.dart` — every state field that can load uses this instead
of its own booleans.

```dart
enum BaseStatus { initial, loading, success, error, empty }

extension BaseStatusX on BaseStatus {
  bool get isInitial => this == BaseStatus.initial;
  bool get isLoading => this == BaseStatus.loading;
  bool get isSuccess => this == BaseStatus.success;
  bool get isError   => this == BaseStatus.error;
  bool get isEmpty   => this == BaseStatus.empty;

  T when<T>({
    required T Function() initial,
    required T Function() loading,
    required T Function() success,
    required T Function() error,
    T Function()? empty,
  }) {
    switch (this) {
      case BaseStatus.initial: return initial();
      case BaseStatus.loading: return loading();
      case BaseStatus.success: return success();
      case BaseStatus.error:   return error();
      case BaseStatus.empty:   return (empty ?? success)();
    }
  }
}
```

A state with two independent async operations carries **two** statuses (`searchStatus`,
`saveStatus`) — never one shared flag, or saving blanks the list.

---

### 4. Core: errors

Two parallel hierarchies. Exceptions are **thrown** by the network layer; failures are
**returned** to cubits. The boundary between them is `BaseRepository.guard`.

`core/error/exceptions.dart`:

```dart
class ServerException implements Exception {
  final String message;
  const ServerException(this.message);
}

class BadRequestException          extends ServerException { const BadRequestException(super.message); }
class UnauthorizedException        extends ServerException { const UnauthorizedException(super.message); }
class ForbiddenException           extends ServerException { const ForbiddenException(super.message); }
class NotFoundException            extends ServerException { const NotFoundException(super.message); }
class ConflictException            extends ServerException { const ConflictException(super.message); }
class InternalServerErrorException extends ServerException { const InternalServerErrorException(super.message); }
class NoInternetConnectionException extends ServerException { const NoInternetConnectionException(super.message); }
```

`core/error/failure.dart`:

```dart
import 'exceptions.dart';

abstract class Failure {
  final String message;
  const Failure(this.message);
}

class ServerFailure       extends Failure { const ServerFailure(super.message); }
class BadRequestFailure   extends Failure { const BadRequestFailure(super.message); }
class UnauthorizedFailure extends Failure { const UnauthorizedFailure(super.message); }
class ForbiddenFailure    extends Failure { const ForbiddenFailure(super.message); }
class NotFoundFailure     extends Failure { const NotFoundFailure(super.message); }
class ConflictFailure     extends Failure { const ConflictFailure(super.message); }
class NoInternetFailure   extends Failure { const NoInternetFailure(super.message); }

Failure mapExceptionToFailure(Object error) {
  if (error is NoInternetConnectionException) return NoInternetFailure(error.message);
  if (error is BadRequestException)   return BadRequestFailure(error.message);
  if (error is UnauthorizedException) return UnauthorizedFailure(error.message);
  if (error is ForbiddenException)    return ForbiddenFailure(error.message);
  if (error is NotFoundException)     return NotFoundFailure(error.message);
  if (error is ConflictException)     return ConflictFailure(error.message);
  if (error is ServerException)       return ServerFailure(error.message);
  return ServerFailure(error.toString());
}
```

Why two hierarchies instead of one: the exception type is an HTTP fact, the failure type is
a UI decision. The UI branches on `UnauthorizedFailure` to send the user to login without
ever importing anything HTTP-shaped, and the mapper is the single place a new status code
is handled.

When the API returns machine codes beside its sentence (`{"code": "ALREADY_PAID",
"message": "…"}`), add `final String? code` to both `ServerException` and `Failure`, fill it
in `_handleError`, and **branch on the code, never on the sentence** — the sentence is
localized server-side and changes; the code is the contract. Show the sentence verbatim.

---

### 5. Core: network

#### 5.1 The interface — features depend on this, not on Dio

```dart
// core/network/network_service.dart
import 'network_request.dart';

abstract interface class NetworkService {
  Future<Model> callApi<Model>(
    NetworkRequest networkRequest, {
    Model Function(dynamic json)? mapper,
  });

  void setToken(String token);
  void removeToken();
  void setBaseUrl(String baseUrl);
  String get baseUrl;
}
```

`setBaseUrl` is on the interface even for a fixed-host app: it costs nothing and it is what
lets you point at staging, or at a runtime-discovered server, without touching DI.

#### 5.2 The request descriptor

```dart
// core/network/network_request.dart
import 'package:dio/dio.dart';

enum RequestMethod { get, post, put, delete, patch }

class NetworkRequest<GenericModel> {
  final String path;
  final RequestMethod method;
  final Map<String, dynamic>? body;
  final Map<String, dynamic>? queryParameters;
  final Map<String, dynamic>? headers;
  bool isFormData;
  final ProgressCallback? onSendProgress;
  final ProgressCallback? onReceiveProgress;

  NetworkRequest({
    required this.method,
    required this.path,
    this.body,
    this.queryParameters,
    this.isFormData = false,
    this.onSendProgress,
    this.headers,
    this.onReceiveProgress,
  });

  NetworkRequest copyWith({
    String? path,
    RequestMethod? method,
    Map<String, dynamic>? body,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    bool? isFormData,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) {
    return NetworkRequest(
      path: path ?? this.path,
      method: method ?? this.method,
      body: body ?? this.body,
      headers: headers ?? this.headers,
      queryParameters: queryParameters ?? this.queryParameters,
      isFormData: isFormData ?? this.isFormData,
      onSendProgress: onSendProgress ?? this.onSendProgress,
      onReceiveProgress: onReceiveProgress ?? this.onReceiveProgress,
    );
  }
}
```

A repository describes **what** to call; `DioService` decides **how**. That indirection is
what makes repositories testable with a mock `NetworkService` and no HTTP mocking library.

#### 5.3 Extensions — automatic multipart

```dart
// core/network/network_extensions.dart
import 'dart:io';
import 'package:dio/dio.dart';
import 'network_request.dart';

extension NetworkRequestExtension on NetworkRequest {
  bool get _canBeConvertedToFormData =>
      hasBodyAndProgress() && body != null && body!.entries.isNotEmpty;

  bool hasBodyAndProgress() =>
      method == RequestMethod.post ||
      method == RequestMethod.put ||
      method == RequestMethod.patch ||
      method == RequestMethod.delete;

  String asString() => method.toString().split('.').last.toUpperCase();

  /// Any `File` / `List<File>` in the body flips the request to multipart.
  Future<void> prepareRequestData() async {
    if (_canBeConvertedToFormData) {
      final entries = body!.entries.toList();
      for (var i = 0; i < entries.length; i++) {
        final value = entries[i].value;
        if (value is File) {
          isFormData = true;
          body![entries[i].key] = value.toMultiPart();
        } else if (value is List<File>) {
          isFormData = true;
          body![entries[i].key] = value.toMultiPart();
        }
      }
    }
  }
}

extension MultiPartFileConverter on File {
  MultipartFile toMultiPart() =>
      MultipartFile.fromFileSync(path, contentType: getTypeOfFile());
}

extension MultiPartFileListConverter on List<File> {
  List<MultipartFile> toMultiPart() => [for (final f in this) f.toMultiPart()];
}

extension MediaTypeHelper on File {
  DioMediaType getTypeOfFile() {
    switch (path.split('.').last.toLowerCase()) {
      case 'jpg':
      case 'jpeg': return DioMediaType('image', 'jpeg');
      case 'png':  return DioMediaType('image', 'png');
      case 'gif':  return DioMediaType('image', 'gif');
      case 'webp': return DioMediaType('image', 'webp');
      case 'pdf':  return DioMediaType('application', 'pdf');
      default:     return DioMediaType('application', 'octet-stream');
    }
  }
}
```

Upload becomes `body: {'avatar': File(path)}` — no `FormData` at the call site.

#### 5.4 `DioService` — the only file importing Dio

```dart
// core/network/dio_service.dart
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../config/language/locale_keys.g.dart';
import '../../config/res/constants_manager.dart';
import '../error/exceptions.dart';
import 'configuration_interceptor.dart';
import 'log_interceptor.dart';
import 'network_extensions.dart';
import 'network_request.dart';
import 'network_service.dart';

class DioService implements NetworkService {
  late final Dio _dio;

  DioService({String? baseUrl}) {
    _dio = Dio()
      ..options.contentType = Headers.jsonContentType
      ..options.baseUrl = baseUrl ?? ConstantManager.baseUrl
      ..options.connectTimeout =
          const Duration(seconds: ConstantManager.connectTimeoutDuration)
      ..options.receiveTimeout =
          const Duration(seconds: ConstantManager.receiveTimeoutDuration)
      ..options.responseType = ResponseType.json
      ..interceptors.add(ConfigurationInterceptor());
    if (kDebugMode) _dio.interceptors.add(LoggerInterceptor());
  }

  /// Exposed for streaming use cases (SSE / download) that need the raw client.
  Dio get raw => _dio;

  @override
  String get baseUrl => _dio.options.baseUrl;

  @override
  void setBaseUrl(String baseUrl) => _dio.options.baseUrl = baseUrl;

  @override
  void setToken(String token) =>
      _dio.options.headers[HttpHeaders.authorizationHeader] = 'Bearer $token';

  @override
  void removeToken() =>
      _dio.options.headers.remove(HttpHeaders.authorizationHeader);

  @override
  Future<Model> callApi<Model>(
    NetworkRequest networkRequest, {
    Model Function(dynamic json)? mapper,
  }) async {
    try {
      await networkRequest.prepareRequestData();
      final response = await _dio.request(
        networkRequest.path,
        data: networkRequest.hasBodyAndProgress()
            ? (networkRequest.isFormData
                ? FormData.fromMap(networkRequest.body!)
                : networkRequest.body)
            : networkRequest.body,
        queryParameters: networkRequest.queryParameters,
        onSendProgress: networkRequest.hasBodyAndProgress()
            ? networkRequest.onSendProgress
            : null,
        onReceiveProgress: networkRequest.hasBodyAndProgress()
            ? networkRequest.onReceiveProgress
            : null,
        options: Options(
          method: networkRequest.asString(),
          headers: networkRequest.headers,
        ),
      );
      return mapper != null ? mapper(response.data) : response.data as Model;
    } on DioException catch (e) {
      return _handleError(e);
    }
  }

  /// `Never` — the analyzer then proves every branch throws.
  Never _handleError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        throw NoInternetConnectionException(LocaleKeys.checkInternet);
      case DioExceptionType.badResponse:
        final data = error.response?.data;
        // Prefer the server's own message — it is already user-facing and
        // localized; the generic key is only the fallback.
        final msg = (data is Map && data['message'] != null)
            ? data['message'].toString()
            : null;
        switch (error.response?.statusCode) {
          case HttpStatus.badRequest:
            throw BadRequestException(msg ?? LocaleKeys.badRequest);
          case HttpStatus.unauthorized:
            throw UnauthorizedException(msg ?? LocaleKeys.unauthorized);
          case HttpStatus.forbidden:
            throw ForbiddenException(msg ?? LocaleKeys.forbidden);
          case HttpStatus.notFound:
            throw NotFoundException(msg ?? LocaleKeys.notFound);
          case HttpStatus.conflict:
            throw ConflictException(msg ?? LocaleKeys.serverError);
          case HttpStatus.internalServerError:
            throw InternalServerErrorException(msg ?? LocaleKeys.serverError);
          default:
            throw ServerException(msg ?? LocaleKeys.serverError);
        }
      case DioExceptionType.cancel:
        throw ServerException(LocaleKeys.requestCancelled);
      case DioExceptionType.unknown:
      default:
        throw ServerException(LocaleKeys.exceptionError);
    }
  }
}
```

#### 5.5 Interceptors

**Configuration** — headers on the way out, global auth handling on the way back:

```dart
// core/network/configuration_interceptor.dart
class ConfigurationInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final lang = CacheStorage.read(ConstantManager.localeKey) as String? ?? 'en';
    options.headers['lang'] = lang;
    options.headers['Accept'] = 'application/json';
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // A 401 anywhere means the token was rejected → one clean forced logout.
    // UserCubit ignores it when nobody is logged in (e.g. a failed login call).
    if (err.response?.statusCode == HttpStatus.unauthorized) {
      if (GetIt.I.isRegistered<UserCubit>()) {
        GetIt.I<UserCubit>().handleUnauthorized();
      }
    }
    handler.next(err);
  }
}
```

**Logger** — registered only in `kDebugMode`, ANSI-coloured:

```dart
// core/network/log_interceptor.dart
class _Ansi {
  static const reset = '\x1B[0m';
  static const red = '\x1B[31m';
  static const green = '\x1B[32m';
  static const yellow = '\x1B[33m';
  static const cyan = '\x1B[36m';
}

class LoggerInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions o, RequestInterceptorHandler handler) {
    MyLogger.log('${_Ansi.cyan}→ ${o.method} ${_fullPath(o)}${_Ansi.reset}');
    if (o.data != null) {
      MyLogger.log('${_Ansi.cyan}  body: ${_pretty(o.data)}${_Ansi.reset}');
    }
    handler.next(o);
  }

  @override
  void onResponse(Response r, ResponseInterceptorHandler handler) {
    MyLogger.log('${_Ansi.green}← ${r.statusCode} '
        '${_fullPath(r.requestOptions)}${_Ansi.reset}');
    handler.next(r);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final o = err.requestOptions;
    MyLogger.log('${_Ansi.red}✕ ${err.response?.statusCode} '
        '${o.method} ${_fullPath(o)}${_Ansi.reset}');
    MyLogger.log('${_Ansi.yellow}  ${err.message} | '
        '${_pretty(err.response?.data)}${_Ansi.reset}');
    handler.next(err);
  }

  String _fullPath(RequestOptions o) {
    final q = o.queryParameters.isEmpty
        ? ''
        : '?${o.queryParameters.entries.map((e) => '${e.key}=${e.value}').join('&')}';
    return '${o.baseUrl}${o.path}$q';
  }

  String _pretty(dynamic data) {
    try {
      return const JsonEncoder.withIndent('  ').convert(data);
    } catch (_) {
      return '$data';
    }
  }
}
```

#### 5.6 `ApiConstants` — every endpoint in one file

Constants for static paths, **functions** for parameterised ones. No string interpolation
of URLs at call sites, ever.

```dart
class ApiConstants {
  ApiConstants._();

  // ── Auth ───────────────────────────────
  static const String login  = '/auth/login';
  static const String logout = '/auth/logout';
  static const String me     = '/auth/me';

  // ── Resource ───────────────────────────
  static const String items = '/items';
  static String itemById(int id) => '/items/$id';

  static String search({String? q, int? page}) {
    final params = <String>[];
    // Encoded: an Arabic name, `&`, `+` (phone numbers) or `#` must arrive as typed.
    if (q != null && q.isNotEmpty) params.add('q=${Uri.encodeQueryComponent(q)}');
    if (page != null) params.add('page=$page');
    return '/items${params.isNotEmpty ? '?${params.join('&')}' : ''}';
  }
}
```

Anything user-typed in a path or query is `Uri.encodeQueryComponent`-ed (or passed as
`queryParameters`, which Dio encodes). Unencoded, `fish & chips` reaches the server as `fish `.

#### 5.7 Client identity — every request names its sender

```dart
// core/helpers/client_identity.dart
class ClientIdentity {
  ClientIdentity._();
  static Map<String, String> get headers => {
        'X-Client': 'mobile',                  // 'desktop' on §23 targets
        'X-App-Version': ?AppInfo.wireVersion, // left off while unknown (§7.6)
      };
}
```

`options.headers.addAll(ClientIdentity.headers)` in `ConfigurationInterceptor.onRequest` —
and on **every** other `Dio` the app builds (health probe, update check): a header on three
clients of four is a server log that guesses on the rest. The **actor** is never a header
or a `user_id` in the body — it is the token.

---

### 6. Core: the repository base

This is the seam where exceptions become results. It is the **only** `try/catch` in the
data path.

```dart
// core/shared/repository/base_repository.dart
import 'package:get_it/get_it.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../error/failure.dart';
import '../../helpers/my_logger.dart';
import '../../network/network_request.dart';
import '../../network/network_service.dart';

abstract class BaseRepository {
  NetworkService get network => GetIt.I<NetworkService>();

  Future<Result<T, Failure>> guard<T>(
    NetworkRequest request, {
    required T Function(dynamic json) mapper,
  }) async {
    try {
      final data = await network.callApi<dynamic>(request);
      return Success(mapper(data));
    } catch (e, s) {
      MyLogger.error('Repository error on ${request.path}: $e', s);
      return Error(mapExceptionToFailure(e));
    }
  }
}
```

The `mapper` runs **inside** the guard on purpose: a malformed payload is a failure the same
as a 500, not an uncaught crash in the cubit.

A concrete repository is then pure declaration — no error handling, no state:

```dart
// features/item/data/repositories/item_repository.dart
class ItemRepository extends BaseRepository {
  Future<Result<List<ItemModel>, Failure>> search({
    required String query,
    int page = 1,
  }) {
    return guard(
      NetworkRequest(
        method: RequestMethod.get,
        path: ApiConstants.search(q: query, page: page),
      ),
      mapper: (json) {
        // Backends disagree on envelopes: root list, or {data: []}.
        final list = json is List
            ? json
            : (json is Map ? (json['data'] ?? json['items'] ?? []) : []);
        return (list as List)
            .whereType<Map>()
            .map((e) => ItemModel.fromJson(e.cast<String, dynamic>()))
            .toList();
      },
    );
  }

  Future<Result<ItemModel, Failure>> create({
    required String name,
    required double price,
  }) {
    return guard(
      NetworkRequest(
        method: RequestMethod.post,
        path: ApiConstants.items,
        body: {'name': name, 'price': price},
      ),
      mapper: (json) {
        final map = (json is Map && json['data'] is Map)
            ? (json['data'] as Map).cast<String, dynamic>()
            : (json as Map).cast<String, dynamic>();
        return ItemModel.fromJson(map);
      },
    );
  }

  Future<Result<bool, Failure>> delete(int id) {
    return guard(
      NetworkRequest(method: RequestMethod.delete, path: ApiConstants.itemById(id)),
      mapper: (_) => true,
    );
  }
}
```

**Repositories are constructed on demand** (`ItemRepository()`), not registered in GetIt —
they hold no state and reach the network through `GetIt.I<NetworkService>()` in the base.

---

### 7. Core: helpers

#### 7.1 Logger — call sites never touch `print`

```dart
// core/helpers/my_logger.dart
import 'package:flutter/foundation.dart';

class MyLogger {
  MyLogger._();

  static void log(Object? message)     { if (kDebugMode) debugPrint('$message'); }
  static void info(Object? message)    { if (kDebugMode) debugPrint('ℹ️  $message'); }
  static void warning(Object? message) { if (kDebugMode) debugPrint('⚠️  $message'); }

  static void error(Object? message, [StackTrace? stackTrace]) {
    if (kDebugMode) {
      debugPrint('⛔  $message');
      if (stackTrace != null) debugPrint('$stackTrace');
    }
  }

  /// Boxed key/value block for tracing a request / response / failure.
  ///
  /// ```
  /// 🔎 ┌─ Login · request ─────────────────────────────
  ///    │ endpoint : POST /auth/login
  ///    │ token    : ABCD•••WXYZ (20)
  ///    └────────────────────────────────────────────────
  /// ```
  static void pretty(String title, Map<String, Object?> fields,
      {String emoji = '🔎'}) {
    if (!kDebugMode) return;
    const width = 50;
    final keyWidth =
        fields.keys.fold<int>(0, (max, k) => k.length > max ? k.length : max);
    final header = ' $title ';
    final pad = width - header.length;
    final buffer = StringBuffer()
      ..writeln('$emoji ┌─$header${'─' * (pad > 0 ? pad : 0)}');
    fields.forEach((k, v) => buffer.writeln('   │ ${k.padRight(keyWidth)} : ${v ?? '—'}'));
    buffer.write('   └${'─' * (width + 1)}');
    debugPrint(buffer.toString());
  }

  /// Masks the middle of a secret so it is safe to log.
  static String redact(String? value, {int keep = 4}) {
    if (value == null || value.isEmpty) return '—';
    if (value.length <= keep * 2) return '${value[0]}${'•' * (value.length - 1)}';
    return '${value.substring(0, keep)}•••'
        '${value.substring(value.length - keep)} (${value.length})';
  }
}
```

Every method is a **no-op in release** — so logging calls can be left in place permanently
instead of being added and deleted around each bug. `pretty` does no masking of its own:
always pass secrets through `redact` first.

#### 7.2 Cache (SharedPreferences) — synchronous reads

```dart
// core/helpers/cache_service.dart
class CacheStorage {
  CacheStorage._();

  static SharedPreferences? _prefs;

  static Future<void> init() async => _prefs ??= await SharedPreferences.getInstance();

  static SharedPreferences get _instance {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('CacheStorage.init() must be awaited before use.');
    }
    return prefs;
  }

  static Object? read(String key) => _instance.get(key);

  static Future<bool> write(String key, Object value) {
    if (value is String)       return _instance.setString(key, value);
    if (value is bool)         return _instance.setBool(key, value);
    if (value is int)          return _instance.setInt(key, value);
    if (value is double)       return _instance.setDouble(key, value);
    if (value is List<String>) return _instance.setStringList(key, value);
    return _instance.setString(key, value.toString());
  }

  static Future<bool> delete(String key) => _instance.remove(key);
  static bool contains(String key) => _instance.containsKey(key);
}
```

`init()` is awaited once in `main()`. Everything after that reads synchronously, which is
what lets an interceptor read the locale and a state be built with `fromCache()` in its
constructor — no `FutureBuilder` around the theme.

#### 7.3 Secure storage — tokens only

```dart
// core/helpers/secure_storage.dart
class SecureStorage {
  SecureStorage._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static Future<String?> read(String key)  => _storage.read(key: key);
  static Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
  static Future<void> delete(String key)   => _storage.delete(key: key);
  static Future<void> deleteAll()          => _storage.deleteAll();
}
```

Split rule: **secure** = token, refresh token, licence, device secret. **Cache** = theme,
locale, last-used ids, feature flags.

#### 7.4 Tolerant JSON — `Json`

Real backends are loose about types: booleans arrive as `1`/`0`, decimals arrive quoted
(`"7.00"`), and the same field is `unit_price` on one endpoint and `unitPrice` on the next.
`json['price'] as num?` fails two ways — `null` (a price rendered `0.00`) or a throw
mid-`map` that drops the whole list. Route every model through this:

```dart
// core/helpers/json_parse.dart
class Json {
  const Json._();

  static num? _num(dynamic value) {
    if (value is num) return value;
    if (value is bool) return value ? 1 : 0;
    if (value is String) {
      final t = value.trim();
      if (t.isEmpty) return null;
      return num.tryParse(t);
    }
    return null;
  }

  static num? _pickNum(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final parsed = _num(json[key]);
      if (parsed != null) return parsed;
    }
    return null;
  }

  static double? doubleOrNull(dynamic value) => _num(value)?.toDouble();
  static int? intOrNull(dynamic value) => _num(value)?.toInt();

  /// A money amount under any of [keys], defaulting to 0.
  static double money(Map<String, dynamic> json, List<String> keys) =>
      _pickNum(json, keys)?.toDouble() ?? 0;

  /// An id/count under any of [keys], or null when absent.
  static int? integer(Map<String, dynamic> json, List<String> keys) =>
      _pickNum(json, keys)?.toInt();

  /// `1`, `"1"`, `"true"`, `true` → true; anything else (incl. absent) → false.
  static bool boolean(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value == null) continue;
      if (value is bool) return value;
      if (value is num) return value != 0;
      if (value is String) {
        final s = value.trim().toLowerCase();
        if (s.isEmpty) continue;
        return s == '1' || s == 'true' || s == 'yes';
      }
    }
    return false;
  }

  /// The first non-empty string under [keys], or null.
  static String? text(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value == null) continue;
      final s = value.toString().trim();
      if (s.isNotEmpty) return s;
    }
    return null;
  }

  /// Key spellings a unit price turns up under across an API.
  static const priceKeys = [
    'price', 'unitPrice', 'unit_price', 'basePrice', 'base_price',
    'salePrice', 'sale_price', 'defaultPrice', 'default_price',
  ];
}
```

When a new spelling appears, it costs **one entry in a key list** instead of a field-by-field
bug hunt.

#### 7.5 Context-free navigation

```dart
// core/navigation/navigator.dart
class Go {
  Go._();

  static final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();

  static NavigatorState get _nav => key.currentState!;
  static BuildContext? get context => key.currentContext;

  static Future<T?> to<T>(Widget page) =>
      _nav.push<T>(MaterialPageRoute(builder: (_) => page));

  static Future<T?> off<T>(Widget page) =>
      _nav.pushReplacement(MaterialPageRoute<T>(builder: (_) => page));

  static Future<T?> offAll<T>(Widget page) => _nav.pushAndRemoveUntil<T>(
        MaterialPageRoute(builder: (_) => page),
        (route) => false,
      );

  static void back<T>([T? result]) {
    if (_nav.canPop()) _nav.pop(result);
  }
}
```

Wire it with `navigatorKey: Go.key` on `MaterialApp`. This is what lets a cubit or an
interceptor navigate and show a snackbar — e.g. forced logout on 401 — with no context.

#### 7.6 App version — asked of the platform, never a constant

The release pipeline sets the version (`--build-name` / `--build-number`), which overrides
`pubspec.yaml`, so a Dart constant cannot follow it — one such constant read `1.0.0` on
every build an app ever shipped. Unknown stays unknown: nothing prints or sends a guess.

```dart
// core/helpers/app_info.dart
class AppInfo {
  AppInfo._();
  static String? version;   // `1.2.0`, null while unknown
  static String? build;     // `17`

  /// `1.2.0+17` for the request header (§5.7); screens print `v1.2.0 (17)`.
  static String? get wireVersion =>
      version == null ? null : (build == null ? version : '$version+$build');

  /// Once in `main()`; never throws — the app is correct without it.
  static Future<void> load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      String? clean(String s) => s.trim().isEmpty ? null : s.trim();
      version = clean(info.version);
      build = clean(info.buildNumber);
    } catch (e) {
      MyLogger.warning('AppInfo unavailable: $e');
    }
  }
}
```

---

### 8. Core: models

`Equatable`, `const` constructor, `fromJson` factory, an `initial()` factory when the model
has a "nothing yet" state, `toJson` only if you actually send it.

```dart
class ItemModel extends Equatable {
  final int id;
  final String name;
  final double price;
  final bool isActive;

  const ItemModel({
    required this.id,
    required this.name,
    required this.price,
    required this.isActive,
  });

  factory ItemModel.initial() =>
      const ItemModel(id: 0, name: '', price: 0, isActive: false);

  factory ItemModel.fromJson(Map<String, dynamic> json) => ItemModel(
        id: Json.integer(json, ['id', 'itemId', 'item_id']) ?? 0,
        name: Json.text(json, ['name', 'title']) ?? '',
        price: Json.money(json, Json.priceKeys),
        isActive: Json.boolean(json, ['isActive', 'is_active', 'active']),
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'price': price, 'is_active': isActive};

  ItemModel copyWith({int? id, String? name, double? price, bool? isActive}) =>
      ItemModel(
        id: id ?? this.id,
        name: name ?? this.name,
        price: price ?? this.price,
        isActive: isActive ?? this.isActive,
      );

  @override
  List<Object?> get props => [id, name, price, isActive];
}
```

Domain helpers (`can()`, `isAllowed()`, computed getters) belong **on the model**, not in
the widget — that keeps permission logic testable and identical everywhere.

No `json_serializable` / `build_runner`: hand-written `fromJson` through `Json` handles the
messy real-world shapes generated code cannot, and there is no codegen step to forget.

---

### 9. State: Cubits

#### 9.1 The state — `part of` the cubit file

```dart
// features/item/cubit/item_state.dart
part of 'item_cubit.dart';

class ItemState extends Equatable {
  final BaseStatus listStatus;
  final List<ItemModel> items;
  final BaseStatus saveStatus;
  final ItemModel? savedItem;
  final String? errorMessage;

  const ItemState({
    this.listStatus = BaseStatus.initial,
    this.items = const [],
    this.saveStatus = BaseStatus.initial,
    this.savedItem,
    this.errorMessage,
  });

  ItemState copyWith({
    BaseStatus? listStatus,
    List<ItemModel>? items,
    BaseStatus? saveStatus,
    ItemModel? savedItem,
    String? errorMessage,
  }) {
    return ItemState(
      listStatus: listStatus ?? this.listStatus,
      items: items ?? this.items,
      saveStatus: saveStatus ?? this.saveStatus,
      savedItem: savedItem ?? this.savedItem,
      // Deliberately NOT `?? this.errorMessage` — omitting it clears the error,
      // so a stale message can't survive into the next attempt.
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props =>
      [listStatus, items, saveStatus, savedItem, errorMessage];
}
```

That `errorMessage` line is the one deliberate asymmetry in `copyWith` and it matters: with
`?? this.errorMessage`, a failed request's message reappears under the next success.

#### 9.2 The cubit

```dart
// features/item/cubit/item_cubit.dart
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/shared/base_state.dart';
import '../data/models/item_model.dart';
import '../data/repositories/item_repository.dart';

part 'item_state.dart';

class ItemCubit extends Cubit<ItemState> {
  /// Repository is injectable so tests pass a mock; production uses the default.
  ItemCubit({ItemRepository? repository})
      : _repo = repository ?? ItemRepository(),
        super(const ItemState());

  final ItemRepository _repo;

  /// Emits are guarded: async callbacks can land after the cubit is closed.
  @override
  void emit(ItemState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load({String query = ''}) async {
    emit(state.copyWith(listStatus: BaseStatus.loading));

    final result = await _repo.search(query: query);

    result.when(
      (items) => emit(state.copyWith(
        listStatus: items.isEmpty ? BaseStatus.empty : BaseStatus.success,
        items: items,
      )),
      (failure) => emit(state.copyWith(
        listStatus: BaseStatus.error,
        errorMessage: failure.message,
      )),
    );
  }

  Future<void> create({required String name, required double price}) async {
    if (state.saveStatus.isLoading) return; // a second tap never sends twice
    emit(state.copyWith(saveStatus: BaseStatus.loading, errorMessage: null));

    final result = await _repo.create(name: name, price: price);

    result.when(
      (item) => emit(state.copyWith(
        saveStatus: BaseStatus.success,
        savedItem: item,
        items: [item, ...state.items],
        // The first item of an empty list must leave `empty`, or the screen keeps
        // drawing the empty state over a list that now has a row.
        listStatus: state.listStatus.isEmpty ? BaseStatus.success : null,
      )),
      (failure) => emit(state.copyWith(
        saveStatus: BaseStatus.error,
        errorMessage: failure.message,
      )),
    );
  }
}
```

Cubit rules:

1. **`result.when(onSuccess, onError)`** — no `if (result.isSuccess)`, no `try/catch`.
2. **Always emit `loading` first**, so the UI can never miss the transition.
3. **Empty is a status, not an inference** — `items.isEmpty ? empty : success`. The widget
   should not have to decide whether an empty list means "no data" or "not loaded yet".
4. **Override `emit` with an `isClosed` guard** on any cubit that survives an await while
   its screen can pop.
5. **The cubit holds no `BuildContext`**, no controllers, no timers that belong to a widget.
   Text controllers and debounce timers stay in the `State` — they're UI, not app state.
6. **Never `emit` from a getter.** A method mutates, a getter reads.
7. **A write refuses to start while its own status is `loading`** (first line of the
   method) — the button is locked too (§14.10), but the cubit is the last defence.
8. **Per-user data resets with the session** — an app-lifetime cubit's cache is cleared on
   logout, or the next user inherits it.

#### 9.3 Which cubit goes where

| Lifetime | Registration | Example |
|---|---|---|
| Whole app | `registerLazySingleton` + `BlocProvider.value` at root | `UserCubit`, `AppSettingsCubit`, `CatalogCubit` |
| One flow, isolated per run | `registerFactory` | a draft/wizard cubit — a fresh one per session so nothing leaks between runs |
| One screen / sheet | `BlocProvider(create: …)` on the screen | `ItemCubit`, a picker cubit |

Screen-scoped cubits are created by the screen and disposed with it. Don't register a
cubit in GetIt just to avoid passing it down one widget.

---

### 10. Dependency injection

```dart
// core/di/service_locator.dart
final GetIt getIt = GetIt.instance;

/// Registers in dependency order: network → global cubits → feature cubits.
/// Repositories are lightweight and created on demand, so only the shared
/// network client and app-lifetime cubits live here.
void setUpServiceLocator() {
  _setUpNetwork();
  _setUpGlobalCubits();
  _setUpFeatureCubits();
}

void _setUpNetwork() {
  getIt.registerLazySingleton<NetworkService>(() => DioService());
}

void _setUpGlobalCubits() {
  getIt.registerLazySingleton<AppSettingsCubit>(() => AppSettingsCubit());
  getIt.registerLazySingleton<UserCubit>(() => UserCubit());
}

void _setUpFeatureCubits() {
  getIt.registerLazySingleton<CatalogCubit>(() => CatalogCubit());
  // Per-session state: a factory keeps each run isolated.
  getIt.registerFactory<DraftCubit>(() => DraftCubit());
}
```

Register against the **interface** (`registerLazySingleton<NetworkService>`), so a test can
`unregister` and swap in a mock with no production change.

Widgets read cubits through `context.read` / `context.watch`. `GetIt.I<X>()` is for
non-widget code — interceptors, other cubits, services.

---

### 11. App bootstrap

```dart
// main.dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await CacheStorage.init();      // before anything reads settings
  await AppInfo.load();           // optional: never throws, version may stay unknown
  setUpServiceLocator();          // before the first widget builds

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      child: const App(),
    ),
  );
}
```

```dart
// src/app/app.dart
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: getIt<AppSettingsCubit>()),
        BlocProvider.value(value: getIt<UserCubit>()),
        BlocProvider.value(value: getIt<CatalogCubit>()),
      ],
      child: BlocBuilder<AppSettingsCubit, AppSettingsState>(
        builder: (context, settings) {
          return MaterialApp(
            title: ConstantManager.appName,
            debugShowCheckedModeBanner: false,
            navigatorKey: Go.key,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.themeMode,
            localizationsDelegates: [
              ...context.localizationDelegates,
              ...GlobalMaterialLocalizations.delegates, // material_ui's (§1.4)
            ],
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            builder: (context, child) => MaterialUiCompatibilityBridge( // §1.4
              child: SkeletonizerConfig(                                // §14.2
                data: context.colors.isDark
                    ? const SkeletonizerConfigData.dark()
                    : const SkeletonizerConfigData.light(),
                child: MediaQuery.withClampedTextScaling(               // §20
                  maxScaleFactor: AppSize.maxTextScale,
                  child: child!,
                ),
              ),
            ),
            home: const AppGate(),
          );
        },
      ),
    );
  }
}
```

`BlocProvider.value` (not `create:`) for GetIt singletons — the locator owns them, the
provider only exposes them.

#### The gate

One widget decides the top-level screen from bootstrap facts. No route strings, no
redirect guards scattered across screens.

```dart
// src/app/app_gate.dart
class AppGate extends StatefulWidget {
  const AppGate({super.key});
  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  bool _bootstrapped = false;

  /// Guarantees the splash plays through even when bootstrap resolves instantly.
  bool _minSplashElapsed = false;
  static const Duration _minSplash = Duration(milliseconds: 2000);

  /// A `Timer`, not `Future.delayed`: it is cancelled in `dispose`, so a widget test
  /// that mounts the gate doesn't fail with "a Timer is still pending".
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    _bootstrap();
    _splashTimer = Timer(_minSplash, () {
      if (mounted) setState(() => _minSplashElapsed = true);
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    // Capture cubits BEFORE any await — never use context across an async gap.
    final user = context.read<UserCubit>();
    await user.restoreSession();
    if (mounted) setState(() => _bootstrapped = true);
  }

  @override
  Widget build(BuildContext context) {
    final showSplash = !_bootstrapped || !_minSplashElapsed;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      child: showSplash ? const SplashScreen() : _buildFlow(),
    );
  }

  Widget _buildFlow() {
    return BlocBuilder<UserCubit, UserState>(
      builder: (_, state) =>
          state.status.isLoggedIn ? const HomeScreen() : const LoginScreen(),
    );
  }
}
```

---

### 12. Session cubit pattern (auth)

The shape to copy for any app with a login. It owns token persistence, restore-on-launch,
and the forced-logout path the interceptor triggers.

```dart
class UserCubit extends Cubit<UserState> {
  UserCubit({AuthRepository? repository})
      : _repo = repository ?? AuthRepository(),
        super(UserState.initial());

  final AuthRepository _repo;
  static UserCubit get instance => GetIt.I<UserCubit>();
  NetworkService get _network => GetIt.I<NetworkService>();

  @override
  void emit(UserState state) { if (!isClosed) super.emit(state); }

  bool get isLoggedIn => state.status == UserStatus.loggedIn;

  // ── Restore on launch ────────────────────────────────
  Future<bool> restoreSession() async {
    final token = await SecureStorage.read(ConstantManager.tokenKey);
    if (token == null || token.isEmpty) return false;

    _network.setToken(token);
    final result = await _repo.me();

    return result.when(
      (user) {
        emit(state.copyWith(user: user, status: UserStatus.loggedIn));
        return true;
      },
      (failure) {
        // Auth failures invalidate the token; a transient server error keeps it
        // and lets the user retry from home instead of forcing a re-login.
        if (failure is UnauthorizedFailure || failure is ForbiddenFailure) {
          return false;
        }
        emit(state.copyWith(status: UserStatus.loggedIn));
        return true;
      },
    );
  }

  // ── Login ────────────────────────────────────────────
  Future<void> login(String password) async {
    emit(state.copyWith(loginStatus: BaseStatus.loading, errorMessage: null));

    final result = await _repo.login(password);

    await result.when(
      (session) async {
        await SecureStorage.write(ConstantManager.tokenKey, session.token);
        _network.setToken(session.token);
        emit(state.copyWith(
          user: session.user,
          status: UserStatus.loggedIn,
          loginStatus: BaseStatus.success,
        ));
      },
      (failure) async => emit(state.copyWith(
        loginStatus: BaseStatus.error,
        errorMessage: failure.message,
      )),
    );
  }

  Future<void> logout() async {
    if (!isLoggedIn) return;
    await _repo.logout();   // tell the server first, while the token still works
    await _clearSession();
  }

  // ── Forced logout on 401 (called by the interceptor) ──
  bool _handlingUnauthorized = false;

  void handleUnauthorized() {
    // Re-entrancy guard: a burst of parallel 401s must produce ONE logout,
    // not one snackbar and one state reset per in-flight request.
    if (_handlingUnauthorized || !isLoggedIn) return;
    _handlingUnauthorized = true;

    MyLogger.warning('Session expired (401) — forcing logout.');
    MessageUtils.showSnackBar(LocaleKeys.sessionExpired.tr(),
        type: MessageType.warning);
    // Release the guard only once the session is gone. A microtask reset let a 401
    // landing while the token was still being deleted (isLoggedIn still true) run a
    // second logout and a second snackbar.
    _clearSession().whenComplete(() => _handlingUnauthorized = false);
  }

  Future<void> _clearSession() async {
    await SecureStorage.delete(ConstantManager.tokenKey);
    _network.removeToken();
    emit(UserState.initial());
  }
}
```

**With refresh tokens**, a 401 triggers **one** shared refresh (every request awaits the
same in-flight `Future`, then retries once — parallel refreshes of a single-use token end the
session); only a refused refresh calls `handleUnauthorized`, a timed-out one keeps the tokens.

---

### 13. Settings cubit (theme + locale)

Persisted, and built synchronously from cache so the first frame is already correct.

```dart
class AppSettingsCubit extends Cubit<AppSettingsState> {
  AppSettingsCubit() : super(AppSettingsState.fromCache());

  void setThemeMode(ThemeMode mode) {
    CacheStorage.write(ConstantManager.themeModeKey, mode.name);
    emit(state.copyWith(themeMode: mode));
  }

  void toggleTheme() => setThemeMode(
      state.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);

  Future<void> setLocale(BuildContext context, Locale locale) async {
    await CacheStorage.write(ConstantManager.localeKey, locale.languageCode);
    if (context.mounted) await context.setLocale(locale);
    emit(state.copyWith(locale: locale));
  }
}

class AppSettingsState extends Equatable {
  final ThemeMode themeMode;
  final Locale locale;

  const AppSettingsState({required this.themeMode, required this.locale});

  factory AppSettingsState.fromCache() {
    final themeName = CacheStorage.read(ConstantManager.themeModeKey) as String?;
    final localeCode = CacheStorage.read(ConstantManager.localeKey) as String?;
    return AppSettingsState(
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == themeName,
        orElse: () => ThemeMode.system,
      ),
      locale: Locale(localeCode ?? 'en'),
    );
  }

  bool get isArabic => locale.languageCode == 'ar';

  AppSettingsState copyWith({ThemeMode? themeMode, Locale? locale}) =>
      AppSettingsState(
        themeMode: themeMode ?? this.themeMode,
        locale: locale ?? this.locale,
      );

  @override
  List<Object?> get props => [themeMode, locale];
}
```

---

### 14. UI conventions

#### 14.1 Builder vs Consumer vs Listener

| Widget | Use for |
|---|---|
| `BlocBuilder` | pure rendering from state |
| `BlocListener` | one-shot side effects: snackbar, navigation, clearing a field |
| `BlocConsumer` | both at once — the common case for a form |
| `BlocSelector` | rebuilding on one field of a fat state |

Always narrow with `buildWhen` / `listenWhen` when the state has several statuses:

```dart
BlocConsumer<ItemCubit, ItemState>(
  listenWhen: (p, c) => p.saveStatus != c.saveStatus,
  listener: (context, state) {
    if (state.saveStatus.isSuccess) {
      Go.back(state.savedItem);
      MessageUtils.showSnackBar(LocaleKeys.saved.tr(), type: MessageType.success);
    }
    if (state.saveStatus.isError) {
      MessageUtils.showSnackBar(state.errorMessage ?? LocaleKeys.serverError,
          type: MessageType.error);
    }
  },
  buildWhen: (p, c) => p.listStatus != c.listStatus || p.items != c.items,
  builder: (context, state) => state.listStatus.when(
    initial: () => const SizedBox.shrink(),
    loading: () => const ItemListSkeleton(),
    success: () => _List(items: state.items),
    empty:   () => const EmptyView(),
    error:   () => ErrorView(
      message: state.errorMessage,
      onRetry: () => context.read<ItemCubit>().load(),
    ),
  ),
)
```

`BaseStatus.when` makes it structurally impossible to forget the empty or error branch.
`EmptyView` / `ErrorView` stand for the shared `EmptyState` / `LoadFailedState` (§14.8).
A failed **re**load over data already shown keeps the data, with a banner and *Retry*.

#### 14.2 Loading: skeletons for content, spinner for buttons

Never a centred `CircularProgressIndicator` for a list. Each skeleton mirrors the real
widget it replaces — same card shape, same grid delegate, same row rhythm — so the swap to
real content is seamless.

```dart
class ItemListSkeleton extends StatelessWidget {
  const ItemListSkeleton({super.key, this.itemCount = 7});
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Skeletonizer.zone(
      child: ListView.builder(
        padding: const EdgeInsets.all(AppSize.s12),
        itemCount: itemCount,
        itemBuilder: (_, _) => const _ItemCardBone(),
      ),
    );
  }
}

class _ItemCardBone extends StatelessWidget {
  const _ItemCardBone();

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSize.s12),
      child: Padding(
        padding: const EdgeInsets.all(AppSize.s12),
        child: Row(
          children: const [
            Bone.square(size: 52, uniRadius: AppSize.radiusSmall),
            SizedBox(width: AppSize.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Bone.text(width: 130),
                  SizedBox(height: AppSize.s8),
                  Bone.text(width: 68, fontSize: 12),
                ],
              ),
            ),
            Bone.text(width: 44),
          ],
        ),
      ),
    );
  }
}
```

`Skeletonizer.zone` renders real chrome (Card, ListTile, Container) as-is and shimmers only
the `Bone`s. Provide the colours once, through `SkeletonizerConfig` in `MaterialApp.builder`
(§11), and every skeleton is light/dark aware with no per-call configuration. (Not as a
`ThemeData` extension: under `material_ui` the type no longer fits, and 3.x removed it.)

Buttons get the one standard spinner:

```dart
class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key, this.size = 18, this.color, this.strokeWidth = 2})
      : _followLabel = false;

  /// Stands in for a button's label: drawn in the colour the label would have. A
  /// waiting button is a *disabled* one, and white on the disabled grey is invisible —
  /// the button just pressed looks blank, i.e. hung.
  const ButtonSpinner.onButton({super.key, this.size = 18, this.strokeWidth = 2})
      : color = null,
        _followLabel = true;

  final double size;
  final Color? color;      // null → theme primary (or the label colour for .onButton)
  final double strokeWidth;
  final bool _followLabel;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(
          strokeWidth: strokeWidth,
          color: color ??
              (_followLabel ? DefaultTextStyle.of(context).style.color : null),
        ),
      );
}

// usage
ElevatedButton(
  onPressed: loading ? null : _submit,
  child: loading
      ? const ButtonSpinner.onButton(size: 20)
      : Text(LocaleKeys.save.tr()),
)
```

#### 14.3 Context-free snackbars

```dart
enum MessageType { info, success, error, warning }

class MessageUtils {
  MessageUtils._();

  /// A failure message is either a server sentence or a locale key (`checkInternet`).
  /// Keys never contain a space, so a sentence passes straight through instead of being
  /// looked up, missed and logged as a "missing key". Use it wherever a message is
  /// printed (`LoadFailedState`, dialogs) — never `failure.message.tr()`.
  static String resolve(String text) => text.contains(' ') ? text : text.tr();

  /// [text] may be a raw string or a locale key — keys resolve, others pass through.
  static void showSnackBar(String text, {MessageType type = MessageType.info}) {
    final ctx = Go.context;
    if (ctx == null) return;
    final messenger = ScaffoldMessenger.maybeOf(ctx);
    if (messenger == null) return;

    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(resolve(text), style: TextStyle(color: _onColor(ctx, type))),
        backgroundColor: _color(ctx, type),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ));
  }

  // Each fill has its own text colour, AA (4.5:1) in both themes. The old fills sat
  // under the default onInverseSurface text: green.shade600 3.3:1 and orange.shade700
  // 2.7:1 in light, and dark text on them in dark mode.
  static Color _color(BuildContext ctx, MessageType type) {
    final scheme = Theme.of(ctx).colorScheme;
    switch (type) {
      case MessageType.success: return Colors.green.shade800;       // 5.1:1 under white
      case MessageType.error:   return scheme.error;
      case MessageType.warning: return const Color(0xFFB45309);     // 5.0:1 under white
      case MessageType.info:    return scheme.inverseSurface;
    }
  }

  static Color _onColor(BuildContext ctx, MessageType type) {
    final scheme = Theme.of(ctx).colorScheme;
    switch (type) {
      case MessageType.success:
      case MessageType.warning: return Colors.white;
      case MessageType.error:   return scheme.onError;
      case MessageType.info:    return scheme.onInverseSurface;
    }
  }
}
```

- *Undo* / *Retry* is a `SnackBarAction` and stays ≥ 5 s; a long sentence gets ~1 s per extra
  60 characters (cap 8 s). **Say success after every write**, failures in the server's words.

#### 14.4 Sizing scale — no magic numbers

```dart
class AppSize {
  AppSize._();

  // Spacing
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s48 = 48;

  // Radii
  static const double radiusSmall = 8;
  static const double radius = 14;      // chips, small elements
  static const double radius2xl = 16;   // cards, buttons, list items
  static const double radius3xl = 24;   // gate cards, bottom sheets
  static const double radiusFull = 999; // dots, avatars, pills

  // Fixed heights
  static const double buttonHeight = 56;
  static const double buttonHeightSecondary = 48;
  static const double chipHeight = 36;
  static const double topBarHeight = 56;

  // Accessibility (§20)
  static const double minTouchTarget = 44; // hit-box floor; a control may be *drawn* smaller
  static const double maxTextScale = 1.3;  // system font size followed up to here, then held
}
```

#### 14.5 Theme

One `_build(Brightness)` producing both themes from a seeded `ColorScheme`, with every
component theme set once so screens never restyle a button:

```dart
class AppTheme {
  AppTheme._();
  static const String fontFamily = 'AppFont';

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark  => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final scheme = ColorScheme.fromSeed(
      seedColor: ColorManager.primary,
      brightness: brightness,
      primary: ColorManager.primary,
      error: ColorManager.danger,
      surface: isDark ? ColorManager.darkSurface : ColorManager.lightSurface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor:
          isDark ? ColorManager.darkBackground : ColorManager.lightBackground,
      appBarTheme: AppBarTheme(/* … */),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSize.radius2xl),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSize.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSize.radius2xl),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(/* … */),
      // Android pushes take the app's transition; iOS keeps Cupertino for edge-swipe back.
      // A custom slide must flip under RTL (§15.1).
      pageTransitionsTheme: const PageTransitionsTheme(/* … */),
      extensions: [isDark ? AppColors.dark : AppColors.light], // §14.6
    );
  }
}
```

Widgets read `Theme.of(context).colorScheme.*` and `textTheme.*`. `ColorManager` constants
are for the theme file and for brand-fixed surfaces (splash gradient, logo) only.

- **Theme every button family once** (`ElevatedButton` page-level, `FilledButton` inline
  primary, `OutlinedButton`, `TextButton`) — unthemed, two primaries come out two shapes.
- **`styleFrom(textStyle:)` replaces the theme's text style and drops `fontFamily`** — an
  Arabic label falls back to a font that may lack the glyphs. Style the `Text` instead.
- No `textColor` in `ListTileTheme` (it overrides the muted subtitle too); money and times
  in a column use `FontFeature.tabularFigures()`.

#### 14.6 Colours — the `AppColors` theme extension

`ColorManager` holds raw tokens; `AppColors` holds the **per-mode decisions** and is
registered on both `ThemeData`s. Widgets read `colorScheme` first and `context.colors` for
what Material has no name for. Never `brightness == Brightness.dark ? a : b` at a call
site — screens written that way end up light-only, because they never asked.

```dart
// config/theme/app_colors.dart
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({required this.isDark, required this.page, required this.surface,
      required this.surfaceRaised, required this.heading, required this.muted,
      required this.brand, required this.success, required this.warning,
      required this.danger});

  final bool isDark;
  final Color page, surface, surfaceRaised; // three steps, in dark too
  final Color heading, muted;               // heading: off-white in dark, never #FFFFFF
  final Color brand;                        // brand as a FOREGROUND (text, icons, outlines)
  final Color success, warning, danger;     // lifted variants in dark

  /// The only way to tint a badge background: dark needs ~2× the alpha of light.
  Color tint(Color c) => c.withValues(alpha: isDark ? 0.22 : 0.12);

  static const light = AppColors(/* ColorManager light tokens */);
  static const dark = AppColors(/* ColorManager dark tokens */);

  @override
  AppColors copyWith() => this;
  @override
  AppColors lerp(AppColors? other, double t) => t < 0.5 ? this : (other ?? this);
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
```

- **Three dark surfaces** (page → surface → raised): with one, cards lose their edges.
- **Write-brand ≠ fill-brand:** a saturated blue is ~3.6:1 as text on a dark page (fails AA);
  `colors.brand` is the light foreground, `colorScheme.primary` the fill under white labels.
- **Semantic colours are lifted for dark** — store a tone (`StatusTone.success`), never a hex.
- **Dark text is off-white (≈ #E7EBF3)**, never #FFFFFF — pure white blooms on near-black;
  off-white still clears 13:1. Opacity is not hierarchy (white at 72% fell to 3.4:1).
- **A gradient never fades to `Colors.transparent`** (transparent *black* — the midpoint
  goes grey); fade to the same colour at alpha 0. A test holds text ≥ 4.5:1 (§20).

#### 14.7 Motion — one vocabulary

`core/widgets/motion.dart` is the only place a duration or curve is chosen:

```dart
class AppMotion {
  AppMotion._();
  static const micro = Duration(milliseconds: 120);      // press, chip fill
  static const quick = Duration(milliseconds: 200);      // one widget changes state
  static const standard = Duration(milliseconds: 300);   // section, route
  static const deliberate = Duration(milliseconds: 420); // the eye must follow it
  static const leaving = Duration(milliseconds: 180);    // leaving is faster than arriving
  static const Curve enter = Cubic(0.05, 0.7, 0.1, 1.0); // M3 emphasized decelerate

  static bool reduced(BuildContext c) => MediaQuery.maybeDisableAnimationsOf(c) ?? false;
  static Duration of(BuildContext c, Duration d) => reduced(c) ? Duration.zero : d;

  /// Stops growing after [cap] items, so row 200 arrives with row 1.
  static Duration stagger(int i, {int cap = 8}) => Duration(milliseconds: 40 * i.clamp(0, cap));
}
```

- **Nothing invents a duration** (six timings feel assembled); past `deliberate` is lag.
- **Only transform and opacity** — no `BackdropFilter`, animated blur or `BoxShadow`: they
  re-rasterise every frame and drop frames on mid-range Android.
- **Never animate what the user is aiming at** — a sliding keypad makes taps miss.
- **No `Future.delayed` delays** — uncancellable, and `testWidgets` fails on pending timers.
  Use dead time at the head of an `Interval` on the widget's own controller.
- **No loop on a screen nobody waits on** — it keeps the raster thread awake and
  `pumpAndSettle` hangs. A deliberate exception: one shared ticker, transform only, whole
  turns per cycle (no seam). **Reduced motion renders the end state.**

#### 14.8 Empty and failed states — two opposite facts

- **`EmptyState`** is the only empty view — a mark, the fact, the reason, the way out:
  icon medallion, `title` and/or `message`, an `action` ≤ 240 dp wide, `compact` inside
  cards and sheets, muted tone. One-shot entrance that settles.
- **`LoadFailedState(message:, onRetry:, retrying:)`** — `EmptyState` in the danger tone,
  `MessageUtils.resolve(message)`, a *Retry* that waits while `retrying`. **A failed load is
  never drawn as empty**: "nothing here" over a failed fetch is a false statement.
- A filter matching nothing says so with *Clear filters*. A search still running is not
  empty; its skeleton mirrors the head matter too, or the screen jumps when data lands.

#### 14.9 Sheets and confirmations

- **Every bottom sheet is a `SheetScaffold`:** handle, title, close, scrolling body,
  **pinned footer**, lifted by `MediaQuery.viewInsetsOf(context).bottom`, ≤ 92 % tall, shown
  with `isScrollControlled`, `useSafeArea` and `maxWidth: Breakpoints.columnWide`. Typed
  input or a money write opens it non-dismissible (a drag doesn't ask); `busy` holds it open.
- **Every confirm is `confirmAction(context, title:, message:, confirmLabel:,
  destructive:) → Future<bool>`:** a title always, the consequence in the message, confirm
  as a `FilledButton` in `colorScheme.error` when it deletes, closes, cancels or moves money
  — one look for every confirm teaches people to tap through. Background news is a snackbar,
  never a dialog over a form in progress.

#### 14.10 Locking an action while its request runs

- **Every action that starts a request locks until it returns:** the pressed button on
  `ButtonSpinner.onButton()`, the others disabled, back held (`PopScope`) through a loop of
  requests, and the cubit refusing a second start (§9.2 rule 7).
- **A timeout on a write is "outcome unknown", not "failed":** a connection error never
  arrived; a send/receive timeout may have landed. Map them apart and never blindly re-`POST`
  a create — keep the returned id as a checkpoint, look the record up, or send an
  idempotency key. A code meaning "already done" (`ALREADY_PAID`) is success.
- **A slow reply to an older query is dropped:** number each search and ignore any answer
  that isn't the latest, or "ab" can paint the results for "a".

#### 14.11 Forms and amount input

```dart
// core/helpers/amount_input.dart
/// Western digits and one `.` for whatever was typed: ٠-٩ and ۰-۹, `٫` or `,` as the point.
String normaliseDigits(String raw) => String.fromCharCodes(raw.trim().runes.map((r) =>
    r >= 0x0660 && r <= 0x0669 ? r - 0x0660 + 0x30
    : r >= 0x06F0 && r <= 0x06F9 ? r - 0x06F0 + 0x30
    : r == 0x066B || r == 0x002C ? 0x2E : r));

/// 0 for anything unusable — it runs on every keystroke, empty field included.
double parseAmount(String raw) {
  final v = double.tryParse(normaliseDigits(raw)) ?? 0;
  return v.isFinite && v > 0 ? v : 0;
}

/// Digits from either keyboard and ONE separator (refuses `1.2.3`).
class AmountInputFormatter extends TextInputFormatter {
  const AmountInputFormatter();
  static final _ok = RegExp(r'^[0-9٠-٩۰-۹]*([.,٫][0-9٠-٩۰-۹]*)?$');
  static const List<TextInputFormatter> list = [AmountInputFormatter()];

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      _ok.hasMatch(newValue.text) ? newValue : oldValue;
}
```

- **Every amount field** uses `AmountInputFormatter.list` + `parseAmount` — an Arabic
  keyboard types `٣٫٥`, which `[0-9.]` blocks and `double.parse` refuses.
- **Blank sends `null`, never `""`** (`copyWith` then needs a `clearX` flag). **Commit on
  every keystroke** — a button tap doesn't unfocus, so a blur-committed value goes out empty.
- **A number is never ellipsised** (`33.6…` is another number) — `FittedBox(fit: BoxFit.scaleDown)`.

#### 14.12 Responsive layout

`core/widgets/responsive.dart`: `Breakpoints.tablet = 600`, `wide = 900` (two panes),
`column = 560` (widest a column of text and controls gets), `columnWide = 640` (lists,
details, sheets); `context.isTablet` / `isWideScreen` read `MediaQuery.sizeOf`.

- **`MediaQuery.sizeOf(context)`, never `MediaQuery.of(context).size`** — `.of` rebuilds on
  every inset, keyboard and text-scale change. Use `sizeOf`, `viewInsetsOf`, `paddingOf`.
- **Phones and tablets, both orientations:** one capped, centred column by default; a second
  pane only where landscape would waste half the width. Phone landscape is ~360–390 dp tall.
- Centre content by widening a scroll view's **own padding**; components measure
  **themselves** (`LayoutBuilder`). A `Wrap` of chips packs one end of a row; a `Flexible`
  beside a `Spacer` splits width evenly (make the label `Expanded`). No `IntrinsicHeight` in
  list rows; decode images at `cacheWidth`.

---

### 15. Localization

```bash
flutter pub add easy_localization
mkdir -p assets/translations   # en.json, ar.json
```

Regenerate keys after every edit to the JSON:

```bash
dart run easy_localization:generate -S assets/translations -O lib/src/config/language -o locale_keys.g.dart -f keys
dart run easy_localization:generate -S assets/translations -O lib/src/config/language -o codegen_loader.g.dart
```

Usage: `LocaleKeys.save.tr()`. Never a bare string in the UI. `LocaleKeys` constants are
also what the network layer throws as fallback messages, so an error surfaces already
translated.

RTL comes free from `MaterialApp.locale`; check padding with `EdgeInsetsDirectional` and
icons that imply direction.

English is `fallbackLocale` and `startLocale`; Arabic is the second locale, and every key
exists in both files from the first commit.

#### 15.1 RTL rules

- **Directional everything:** `EdgeInsetsDirectional`, `AlignmentDirectional`,
  `PositionedDirectional`, `BorderRadiusDirectional`, `TextAlign.start` — never `left`/`right`;
  custom pointing icons get `matchTextDirection: true`.
- **Keypads stay left-to-right** — a mirrored PIN pad puts `3` where `1` was and muscle
  memory types the wrong code. Wrap keypads, phone numbers and codes in
  `Directionality(textDirection: TextDirection.ltr)`.
- **Route transitions flip:** forward is leftward in Arabic; a custom slide reads
  `Directionality.of(context)`, or it looks like going back.
- **Signed amounts carry a left-to-right mark** (`'\u200E$amount'`), or the minus of `-4.90`
  lands on the far side (`4.90-`).
- **Arabic needs vertical room:** no fixed text heights; check Arabic at 1.3× in the gallery.

#### 15.2 Keys, numbers and dates

```dart
// tool/l10n_check.dart — key parity is a build failure, not a review comment.
import 'dart:convert';
import 'dart:io';

Iterable<String> keys(Map m, [String p = '']) => m.entries.expand((e) =>
    e.value is Map ? keys(e.value as Map, '$p${e.key}.') : ['$p${e.key}']);

void main() {
  Set<String> read(String l) => keys(jsonDecode(
      File('assets/translations/$l.json').readAsStringSync()) as Map).toSet();
  final en = read('en'), ar = read('ar');
  final bad = {...en.difference(ar), ...ar.difference(en)};
  if (bad.isEmpty) return;
  stderr.writeln('Keys in only one language:\n${bad.join('\n')}');
  exit(1);
}
```

- **A sentence is one key with placeholders** (`'Order #{}'` / `'طلب رقم {}'`), never two
  keys joined — word order differs per language.
- **Digits are decided once per app:** `NumberFormat`/`DateFormat` under `ar` print `٢٠٢٦`;
  values matching another system (server dates, ids) use `'en'`. An explicit-locale
  `DateFormat` throws unless `initializeDateFormatting()` ran. Input accepts both (§14.11).
- **Timestamps are instants, business dates are not:** a zoned stamp (`…Z`) is shown via
  `.toLocal()`; a calendar date (even `…T00:00:00Z`) never is — it would move a day west.
- **Bilingual server data** (`name` / `name_ar`): the app's language, then the other, never
  blank — read through `Json.text`, which trims (`??` skips only a *missing* key).

---

### 16. Testing

Structure mirrors `lib/`. Three kinds of test, in value order:

**1. Pure logic** (`domain/`, models, mappers) — no Flutter, no mocks, fastest and highest value:

```dart
test('failure mapping covers every exception', () {
  expect(mapExceptionToFailure(const UnauthorizedException('x')),
      isA<UnauthorizedFailure>());
  expect(mapExceptionToFailure(const NoInternetConnectionException('x')),
      isA<NoInternetFailure>());
});

test('price parses from a quoted decimal under an alternate key', () {
  final item = ItemModel.fromJson({'id': 1, 'unit_price': '7.50'});
  expect(item.price, 7.5);
});
```

**2. Cubits** with `bloc_test` + `mocktail` on the repository:

```dart
class _MockItemRepo extends Mock implements ItemRepository {}

void main() {
  late _MockItemRepo repo;
  setUp(() => repo = _MockItemRepo());

  blocTest<ItemCubit, ItemState>(
    'load success → loading then success with items',
    build: () {
      when(() => repo.search(query: any(named: 'query')))
          .thenAnswer((_) async => Success([const ItemModel(
              id: 1, name: 'A', price: 5, isActive: true)]));
      return ItemCubit(repository: repo);
    },
    act: (c) => c.load(),
    expect: () => [
      predicate<ItemState>((s) => s.listStatus.isLoading),
      predicate<ItemState>((s) => s.listStatus.isSuccess && s.items.length == 1),
    ],
  );

  blocTest<ItemCubit, ItemState>(
    'empty result → empty status, not success',
    build: () {
      when(() => repo.search(query: any(named: 'query')))
          .thenAnswer((_) async => const Success<List<ItemModel>, Failure>([]));
      return ItemCubit(repository: repo);
    },
    act: (c) => c.load(),
    expect: () => [
      predicate<ItemState>((s) => s.listStatus.isLoading),
      predicate<ItemState>((s) => s.listStatus.isEmpty),
    ],
  );
}
```

**3. Cubits that touch GetIt or plugins** — swap the singleton and mock the channels:

```dart
setUpAll(() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (_) async => null);
  SharedPreferences.setMockInitialValues({});
  await CacheStorage.init();
});

setUp(() {
  network = _MockNetwork();
  if (GetIt.I.isRegistered<NetworkService>()) {
    GetIt.I.unregister<NetworkService>();
  }
  GetIt.I.registerSingleton<NetworkService>(network);
  when(() => network.setToken(any())).thenReturn(null);
  when(() => network.removeToken()).thenReturn(null);
});
```

Registering against the interface is what makes this a two-line swap. Assert with
`predicate<State>((s) => …)` rather than full state equality — a new state field then
doesn't break twenty unrelated tests.

**4. Widgets and journeys** — the shipping repositories, models and cubits with only the
transport faked: a `FakeNetworkService` registered as `NetworkService` that routes on the
path, records every call (assert the **payload**) and answers with the backend's own JSON
(quoted decimals, `1`/`0`, envelopes) — proving the screen *shows* 7.00, not just that the
model parses `"7.00"`. Every widget test mounts through one `pumpApp`:

```dart
// test/support/app_harness.dart
Future<void> pumpApp(WidgetTester tester, Widget child, {
  List<BlocProvider> providers = const [],
  Locale locale = const Locale('en'),
  ThemeMode themeMode = ThemeMode.light,
  Size surfaceSize = const Size(420, 900),
}) async {
  // View AND surface must agree: the canvas is the surface, MediaQuery is the view.
  // Left alone, the test paints 420×900 while MediaQuery.sizeOf says 800×600.
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = surfaceSize;
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() {
    tester.view.reset();
    return tester.binding.setSurfaceSize(null);
  });

  final app = Builder(builder: (context) => MaterialApp(
        navigatorKey: Go.key, // context-free snackbars land
        theme: AppTheme.light, darkTheme: AppTheme.dark, themeMode: themeMode,
        localizationsDelegates: [
          ...context.localizationDelegates, ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: context.supportedLocales,
        locale: context.locale,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppSize.maxTextScale, child: child!), // the app's cap
        home: child,
      ));

  await tester.pumpWidget(EasyLocalization(
    supportedLocales: const [Locale('en'), Locale('ar')],
    path: 'assets/translations',
    assetLoader: const CodegenLoader(), // real strings: a raw-key assertion passes even
    fallbackLocale: const Locale('en'), // when the key is missing
    startLocale: locale,
    saveLocale: false,
    // Providers ABOVE MaterialApp, as in the app, so modal routes see them.
    child: providers.isEmpty ? app : MultiBlocProvider(providers: providers, child: app),
  ));
  await tester.pump(); // EasyLocalization resolves its loader on a future
  await tester.pump();
}
```

`setUpAll`: `SharedPreferences.setMockInitialValues({})`, `await CacheStorage.init()`,
`await EasyLocalization.ensureInitialized()`. Other sizes go through `surfaceSize` only.

**5. The UI gallery** — `test/tool/ui_gallery_test.dart` is a camera, not an assertion: it
renders the main screens to PNG (`UI_GALLERY_OUT=build/gallery fvm flutter test
test/tool/ui_gallery_test.dart`, skipped without the variable) at phone 390×844 light /
dark / **Arabic**, 360×640, phone landscape 844×390, tablet 1180×820 and 820×1180, and
**1.3× text** (`tester.platformDispatcher.textScaleFactorTestValue`). Per shot: load the
bundled fonts with `FontLoader` inside `tester.runAsync` (or every glyph is a box),
`pumpApp`, then capture inside `runAsync` (protected member — `// ignore:` it):
`(tester.binding.renderViews.first.debugLayer! as OffsetLayer).toImage(…)` →
`toByteData(format: ui.ImageByteFormat.png)` → file. A layout is looked at, not reasoned about.

Harness rules, each learned the hard way:

- **Fakes answer on a microtask, never a timer** (the test clock moves only on `pump`; a
  delayed fake deadlocks the first frame). Hold a fake on a `Completer` to see an in-flight frame.
- **No `pumpAndSettle` near a repeating animation** — use `pumpFrames`. **No real `dart:io`
  in `testWidgets`** (fake-async never completes it) — use an in-memory store; a `Future`
  made in `setUp` and awaited in the test hangs the same way.
- **Reset prefs through the live instance** (`setMockInitialValues` after `init` is ignored).
- **`find.byType` matches the exact `runtimeType`** — `OutlinedButton.icon` is a private
  subclass; use `find.byWidgetPredicate((w) => w is OutlinedButton)` or a key.
- **Arabic shaping and overflow are real only on a rasteriser** with the bundled fonts —
  the gallery, or `integration_test/` on a device.

---

### 17. Adding a feature — the checklist

1. `mkdir -p lib/src/features/<f>/{data/models,data/repositories,cubit,presentation}`
2. Add endpoints to `ApiConstants` (constants for static, functions for parameterised).
3. Model: `Equatable` + `fromJson` through `Json` + `props` + `copyWith` if it's mutated.
4. Repository: `extends BaseRepository`, one method per endpoint, each a single `guard(...)`.
5. State: `part of` the cubit, `BaseStatus` per async operation, `copyWith` with
   `errorMessage: errorMessage` (no `??`).
6. Cubit: injectable repository default, emit `loading` → `result.when(...)`, `isClosed`
   guard on `emit`.
7. Register it — GetIt only if app-lifetime; otherwise `BlocProvider(create:)` on the screen.
8. Screen: `BlocConsumer`, `status.when(...)`, a skeleton for content, `ButtonSpinner` in
   buttons, `MessageUtils` for feedback.
   - `EmptyState` for empty, `LoadFailedState` for a failed load (§14.8).
   - Every write locks its button with `ButtonSpinner.onButton()` (§14.10).
   - Sheets are `SheetScaffold`, confirms are `confirmAction` (§14.9).
   - Colours from `colorScheme` / `context.colors`, motion from `AppMotion`, layout with
     `MediaQuery.sizeOf` and `…Directional` widgets, 44 dp hit boxes.
9. Strings into **both** `assets/translations/en.json` and `ar.json`, regenerate `LocaleKeys`.
10. Tests: model parsing + cubit success/empty/error; a widget test through `pumpApp` for
    anything with money or a form.
11. Look at it: the UI gallery for the new screens — light, dark, Arabic, landscape, 1.3×.
12. `tool/check.sh` (format, l10n parity, analyze, test) is green.

---

### 18. Commands

```bash
flutter pub get
flutter analyze              # must be clean before every commit
flutter test
flutter build apk --debug
flutter build apk --release
flutter build appbundle --release
flutter build ipa --release

# Localization keys
dart run easy_localization:generate -S assets/translations -O lib/src/config/language -o locale_keys.g.dart -f keys

# Launcher icons (config lives in pubspec.yaml)
dart run flutter_launcher_icons
```

`analysis_options.yaml` starts from `package:flutter_lints/flutter.yaml`. Suppress per-line
with `// ignore:` rather than switching a rule off project-wide.

In practice every command is prefixed with `fvm` (§1.1), runs and builds pass
`--dart-define-from-file=env/<env>.json` (§1.2), release builds add `--obfuscate
--split-debug-info` (§22), and `tool/check.sh` (§1.3) is the pre-commit gate.

---

### 19. Anti-patterns — the failures this structure exists to prevent

| Anti-pattern | What goes wrong |
|---|---|
| `try/catch` in a cubit or widget | error handling drifts per screen; a stack trace reaches the user |
| `bool isLoading` + `String? error` | states like loading-with-a-stale-error become representable |
| `errorMessage ?? this.errorMessage` in `copyWith` | last failure's message reappears under the next success |
| `json['price'] as num` | a quoted decimal throws mid-`map` and drops the whole list |
| Token in SharedPreferences | readable on a rooted device |
| Centred spinner for a list | screen jumps on load; no sense of the incoming layout |
| Importing `dio` in a feature | the client can no longer be swapped or mocked |
| Registering every cubit as a singleton | a wizard's state leaks into the next run |
| `context` after an `await` | "used across async gaps" — capture cubits before the await |
| `emit` after the screen popped | `emit was called after close` — override `emit` with the `isClosed` guard |
| Hard-coded user strings | no translation, and the same wording drifts across screens |
| URL built at the call site | endpoint changes turn into a grep-and-pray |
| Upgrading the machine's global Flutter | every other project on the machine breaks at once |
| `MediaQuery.of(context).size` in a build | the widget rebuilds on every keyboard, inset and text-scale change |
| A failed load drawn as an empty list | people act on "there is nothing" when the truth is "we couldn't look" |
| A button left live while its request runs | a double tap sends twice — two orders, two payments |
| `Future.delayed` for a UI delay | can't be cancelled; widget tests fail with "pending timers" |
| `[0-9.]` filter or `double.parse` on an amount | an Arabic keyboard types nothing, or `٣٫٥` reads as missing |
| `left:`/`right:` padding, a mirrored keypad | Arabic layout breaks; a PIN typed from muscle memory comes out wrong |
| A version constant in Dart | every build ever shipped reports the same version |
| Secrets in the repo or in `--dart-define` | anyone with the source or the binary has them |

---

### 20. Accessibility

- **Text scale** is followed up to `AppSize.maxTextScale` (1.3) and held
  (`MediaQuery.withClampedTextScaling` in §11 and `pumpApp`) — unbounded, fixed-height
  controls clip; ignored, people who need it can't read the app.
- **Touch targets:** hit boxes ≥ `AppSize.minTouchTarget` (44 dp); a control may be *drawn*
  smaller inside one.
- **Semantics:** icon-only buttons carry `tooltip:`; custom tappables get
  `Semantics(button: true, label: …)`; decorative images `excludeFromSemantics: true`; a row
  read as one fact is `MergeSemantics`. Colour is never the only signal.
- **Contrast** ≥ 4.5:1 for text on every surface, both themes, held by a unit test over
  `AppColors` — contrast is `(max(La, Lb) + 0.05) / (min(La, Lb) + 0.05)` with
  `L = color.computeLuminance()`. Per screen: `tester.ensureSemantics()`, then
  `meetsGuideline(iOSTapTargetGuideline)` (44 dp), `labeledTapTargetGuideline`,
  `textContrastGuideline`.

---

### 21. Security

- **No secrets in the repo:** `env/*.json`, `key.properties`, `*.jks`, `*.keystore`, `*.p8`,
  `*.p12`, `.env` are git-ignored from the first commit. A real secret (payment, admin,
  third-party server keys) never ships in the app, not even as a define — it lives on the
  server; the app holds only the user's own token.
- **Tokens only in `SecureStorage`** (§7.3) — never in prefs, logs (`MyLogger.redact`),
  URLs, analytics or crash reports.
- **An uninstall leaves no session:** iOS keeps the Keychain after deletion and Android
  restores app data onto other phones. Exclude secure storage from Android backup
  (`dataExtractionRules`), and from the first release (added later, it signs everyone out
  once) wipe it on a fresh install — in `main()` after `CacheStorage.init()`:
  `if (!CacheStorage.contains(installMarkerKey)) { await SecureStorage.deleteAll();
  await CacheStorage.write(installMarkerKey, true); }`.
- **HTTPS in release;** cleartext only for a LAN/dev host, scoped to it (Android
  `network_security_config.xml`, iOS ATS exception) — never app-wide.

---

### 22. Release hardening

```bash
# same flags for ipa, macos and windows
fvm flutter build appbundle --release --obfuscate \
  --split-debug-info=build/symbols/1.2.0+17 --dart-define-from-file=env/prod.json
```

- **Keep each build's symbols** (outside git, backed up) — an obfuscated trace is unreadable
  without them (`fvm flutter symbolize`). Never branch on `runtimeType.toString()`; persist
  enums by `.name`. One version source; the build number rises on **every** upload.
- **Signing:** Android upload keystore + `key.properties` outside git, Play App Signing; iOS
  automatic signing. Never a debug-signed release.
- **iOS UIScene life cycle:** iOS 27 traps on launch without a scene manifest. `Info.plist`
  names `FlutterSceneDelegate` **and** `UISceneStoryboardFile = Main` (else a black screen),
  plugins register in `didInitializeImplicitFlutterEngine`; launch anything changed under
  `ios/Runner/` on a simulator before it ships.
- **Icons:** no alpha on iOS (`remove_alpha_ios: true`); the Android adaptive background
  fills the 108 dp tile, foreground inset ~16 %.
- **Run the release build on a device before upload.** Free test channels: Firebase App
  Distribution, TestFlight, a GitHub release APK.

---

### 23. Desktop targets — macOS and Windows

- `fvm flutter create --platforms=macos,windows .`; macOS builds on a Mac (Xcode), Windows on
  Windows (Visual Studio 2022 Community, free). Requests send `X-Client: desktop`.
- **Window size** needs no package — a first-launch size and the layout's minimum. macOS:
  in `MainFlutterWindow.awakeFromNib()` after `setFrame`,
  `self.setContentSize(NSSize(width: 1280, height: 800))` and
  `self.contentMinSize = NSSize(width: 960, height: 640)`. Windows: the first size is
  `Win32Window::Size size(1280, 800)` in `main.cpp`; the minimum goes in the switch of
  `FlutterWindow::MessageHandler` (`flutter_window.cpp`), in physical pixels:

```cpp
case WM_GETMINMAXINFO: {
  const double s = FlutterDesktopGetDpiForHWND(hwnd) / 96.0;
  reinterpret_cast<MINMAXINFO*>(lparam)->ptMinTrackSize = {LONG(960 * s), LONG(640 * s)};
  return 0;
}
```

  `window_manager` (free) only when Dart must drive the window; pin it (0.7.x needs Flutter
  3.50 and was rebuilt on `nativeapi` in 0.6).
- **Desktop = wide layout + mouse and keyboard:** hover states, `SelectionArea` for copyable
  text, `CallbackShortcuts` (Ctrl/Cmd+S, Esc closes a sheet), Tab order, visible scrollbars,
  a refresh button (`RefreshIndicator` ignores a mouse).
- **Platform channels:** a free plugin first; otherwise one Dart class per channel in
  `core/platform/` behind an interface (mocked in tests), named `app_name/<feature>`, with
  `FlutterMethodChannel` in `MainFlutterWindow.swift` and
  `flutter::MethodChannel<flutter::EncodableValue>` in `flutter_window.cpp`. A
  `MissingPluginException` is a typed failure, never a crash; many methods → Pigeon.
- **macOS sandbox:** HTTP needs `com.apple.security.network.client` in **both**
  `DebugProfile.entitlements` and `Release.entitlements` (else it fails in release only);
  `flutter_secure_storage` needs Keychain Sharing.
- **Signing:** macOS outside the App Store needs Developer ID + notarization (paid) — free
  route: unsigned builds for internal machines. Windows certificates cost money — free route:
  an MSIX (`msix` package) with a self-signed certificate trusted internally, or a zip.

---

### Changelog

**2.0 — 2026-11-30**

- **Added:** version header and the bilingual / free-only constants; Version check; §1.1–§1.4
  (FVM, environments, lints + `tool/check.sh`, `material_ui`); §5.7; §7.6; cubit rules 7–8;
  refresh-token note (§12); §14.6–§14.12; §15.1–§15.2; §16 parts 4–5 and harness rules;
  §20–§23; new rows in §0, §17 and §19.
- **Changed:** pubspec bumped within majors (Version check); `material_ui` and
  `package_info_plus` added; floor Dart 3.13 / Flutter 3.47; `App` gets `material_ui`
  localizations and a `builder` (bridge, `SkeletonizerConfig`, text-scale cap); skeleton
  colours leave `ThemeData.extensions`; `AppColors` in `AppTheme`; `MessageUtils.resolve`;
  `AppSize.minTouchTarget` / `maxTextScale`; `AppInfo.load()` in `main`.
- **Fixed:** unencoded `q` in `ApiConstants.search`; `ItemCubit.create` left `listStatus` at
  `empty`; `handleUnauthorized` released its guard before the session cleared (double
  logout); `ButtonSpinner` white on a disabled button; snackbar fills below AA;
  `AppGate`'s uncancellable `Future.delayed`.

**1.0** — the original technique.

