import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../brand/durra_mark.dart';

/// The splash's choreography (BUILD-PLAN §6.3 A), in milliseconds on one controller.
/// Pure: every pose is a function of time, so key frames are unit-tested.
abstract final class FacetAssemblyTimeline {
  static const total = 2250;
  static const duration = Duration(milliseconds: total);

  // Night gradient and the pearl of light.
  static const background = (0, 250);
  static const pearlIn = (150, 450);
  static const pearlOut = (1000, 1300);

  // Facets: outer pair first, then the inner pair, the crown last.
  static const flight = 520;
  static const fillIn = 160;
  static const bladeStart = [660, 480, 570, 300, 390]; // by facet index (0 = crown)

  static const sheen = (1250, 1650);
  static const wordmark = (1350, 1950);
  static const tagline = (1900, 2250);

  /// When the crown lands (the haptic tick).
  static int get crownLanding => bladeStart[0] + flight;

  static const double _distance = 560; // view units (~240 dp at splash size)
  static const List<double> _spin = [-0.85, 0.80, -0.80, 1.0, -1.0]; // radians (~45–57°)
  static const List<double> _arc = [0, 90, -90, 110, -110];

  static double progress((int, int) span, double ms, {Curve curve = Curves.linear}) {
    final (start, end) = span;
    if (ms <= start) return 0;
    if (ms >= end) return 1;
    return curve.transform((ms - start) / (end - start));
  }

  /// The pose of facet [i] at [ms].
  static BladePose blade(int i, double ms) {
    final start = bladeStart[i];
    if (ms <= start) return BladePose.hidden;
    final t = ((ms - start) / flight).clamp(0.0, 1.0);
    final fill = ((ms - start - flight) / fillIn).clamp(0.0, 1.0);
    return flightPose(i, t, fill: fill);
  }

  /// Facet [i] at flight progress [t] (0 = scattered, 1 = in place). Shared by
  /// the splash and the pull-to-refresh, which drives [t] with the finger.
  static BladePose flightPose(int i, double t, {double fill = 1, double distance = _distance}) {
    if (t <= 0) return BladePose.hidden;
    final travel = Curves.easeOutBack.transform(t.clamp(0.0, 1.0));
    final remaining = 1 - travel;
    final out = DurraGeometry.outward[i];
    final perpendicular = Offset(-out.dy, out.dx);
    final arc = math.sin(math.pi * t) * (1 - t) * _arc[i] * (distance / _distance);
    return BladePose(
      offset: out * distance * remaining + perpendicular * arc,
      rotation: _spin[i] * remaining,
      scale: 0.6 + 0.4 * Curves.easeOut.transform(t.clamp(0.0, 1.0)),
      opacity: Curves.easeOut.transform((t * 2.5).clamp(0.0, 1.0)),
      fill: fill,
    );
  }

  static List<BladePose> blades(double ms) => [for (var i = 0; i < 5; i++) blade(i, ms)];

  /// Pearl scale: 0 → 1.15 → 0.6, then it fades as the crown closes over it.
  static double pearlScale(double ms) {
    final t = progress(pearlIn, ms);
    if (t <= 0) return 0;
    return t < 0.55
        ? Curves.easeOut.transform(t / 0.55) * 1.15
        : 1.15 - 0.55 * Curves.easeInOut.transform((t - 0.55) / 0.45);
  }

  static double pearlOpacity(double ms) =>
      progress(pearlIn, ms).clamp(0.0, 1.0) * (1 - progress(pearlOut, ms, curve: Curves.easeIn));

  /// Sheen position 0…1 while it runs; null before and after.
  static double? sheenAt(double ms) {
    final t = progress(sheen, ms);
    return (t <= 0 || t >= 1) ? null : Curves.easeInOut.transform(t);
  }
}
