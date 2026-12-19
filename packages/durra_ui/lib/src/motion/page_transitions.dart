import 'package:material_ui/material_ui.dart';

import 'app_motion.dart';

/// Shared-axis horizontal: forward moves toward the reading direction's end,
/// mirrored in Arabic (technique §15.1), transform and opacity only.
class DurraPageTransitionsBuilder extends PageTransitionsBuilder {
  const DurraPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.standard;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return SharedAxisHorizontal(animation: animation, secondaryAnimation: secondaryAnimation, child: child);
  }
}

class SharedAxisHorizontal extends StatelessWidget {
  const SharedAxisHorizontal({
    super.key,
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  static const double _travel = 32;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) return child;
    final dir = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    final incoming = CurvedAnimation(parent: animation, curve: AppMotion.enter, reverseCurve: AppMotion.exit);
    final outgoing = CurvedAnimation(parent: secondaryAnimation, curve: AppMotion.enter, reverseCurve: AppMotion.exit);
    return AnimatedBuilder(
      animation: Listenable.merge([incoming, outgoing]),
      child: child,
      builder: (context, child) {
        final inX = (1 - incoming.value) * _travel * dir;
        final outX = -outgoing.value * _travel * dir;
        final opacity = (incoming.value.clamp(0.0, 1.0) * (1 - outgoing.value * 0.6)).clamp(0.0, 1.0);
        return Opacity(
          opacity: opacity,
          child: Transform.translate(offset: Offset(inX + outX, 0), child: child),
        );
      },
    );
  }
}

/// A plain cross-fade route (splash → first screen), so `Hero`s fly over it.
class FadeRoute<T> extends PageRouteBuilder<T> {
  FadeRoute({required WidgetBuilder builder, Duration duration = const Duration(milliseconds: 520)})
    : super(
        transitionDuration: duration,
        reverseTransitionDuration: AppMotion.leaving,
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (context, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      );
}
