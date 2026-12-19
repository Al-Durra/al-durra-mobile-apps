import 'package:material_ui/material_ui.dart';

/// The only place a duration or curve is chosen for everyday motion (technique §14.7).
/// Signature moments keep their own timelines in `motion/signature/`.
abstract final class AppMotion {
  static const micro = Duration(milliseconds: 120); // press, chip fill
  static const quick = Duration(milliseconds: 200); // one widget changes state
  static const standard = Duration(milliseconds: 300); // section, route
  static const deliberate = Duration(milliseconds: 420); // the eye must follow it
  static const leaving = Duration(milliseconds: 180); // leaving is faster than arriving

  static const Curve enter = Cubic(0.05, 0.7, 0.1, 1.0); // M3 emphasized decelerate
  static const Curve exit = Cubic(0.3, 0.0, 0.8, 0.15); // M3 emphasized accelerate
  static const Curve overshoot = Cubic(0.34, 1.45, 0.64, 1.0); // a gentle back-out

  static bool reduced(BuildContext c) => MediaQuery.maybeDisableAnimationsOf(c) ?? false;
  static Duration of(BuildContext c, Duration d) => reduced(c) ? Duration.zero : d;

  /// Stops growing after [cap] items, so row 200 arrives with row 1.
  static Duration stagger(int i, {int cap = 8}) => Duration(milliseconds: 40 * i.clamp(0, cap));
}
