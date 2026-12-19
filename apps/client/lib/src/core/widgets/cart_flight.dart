import 'dart:math' as math;

import 'package:durra_ui/durra_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A place a flight can land: the cart tab icon, or the cart button on a
/// product page. The newest one on the current route wins.
class CartFlightTarget extends StatefulWidget {
  const CartFlightTarget({super.key, required this.child});

  final Widget child;

  @override
  State<CartFlightTarget> createState() => _CartFlightTargetState();
}

class _CartFlightTargetState extends State<CartFlightTarget> {
  final _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    CartFlight._targets.add(_key);
  }

  @override
  void dispose() {
    CartFlight._targets.remove(_key);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => KeyedSubtree(key: _key, child: widget.child);
}

/// Add to cart (BUILD-PLAN §6.3 D): the product image flies along an arc to
/// the cart, shrinking and fading as it lands; the badge then bumps.
abstract final class CartFlight {
  static final List<GlobalKey> _targets = [];

  /// The cart tab's icon, used when the current screen has no cart button of its own.
  static GlobalKey? shellTarget;

  /// The count the badges show while an image is in the air, so the number
  /// changes when it lands, not when the server answers.
  static final held = ValueNotifier<int?>(null);

  static int _inAir = 0;

  /// Flies [image] from [source]'s box. [previousCount] is the badge before the add.
  static Future<void> launch({required BuildContext source, required Widget image, required int previousCount}) async {
    final overlay = Overlay.maybeOf(source, rootOverlay: true);
    final from = _rectOf(source);
    final target = _target();
    if (overlay == null || from == null || target == null || AppMotion.reduced(source)) {
      Haptics.added();
      return;
    }
    final to = _rectOf(target.currentContext!)!;
    held.value ??= previousCount;
    _inAir++;

    final controller = AnimationController(vsync: overlay, duration: const Duration(milliseconds: 520));
    final entry = OverlayEntry(
      builder: (_) => _Flight(animation: controller, from: from, to: to, child: image),
    );
    overlay.insert(entry);
    try {
      await controller.forward();
    } finally {
      entry.remove();
      controller.dispose();
      _inAir--;
      if (_inAir == 0) held.value = null;
      Haptics.added();
    }
  }

  static GlobalKey? _target() {
    for (final key in _targets.reversed) {
      final context = key.currentContext;
      if (context == null || !context.mounted) continue;
      final route = ModalRoute.of(context);
      if (route == null || route.isCurrent) return key;
    }
    final shell = shellTarget?.currentContext;
    if (shell != null && shell.mounted && (ModalRoute.of(shell)?.isCurrent ?? true)) return shellTarget;
    return null;
  }

  static Rect? _rectOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}

class _Flight extends StatelessWidget {
  const _Flight({required this.animation, required this.from, required this.to, required this.child});

  final Animation<double> animation;
  final Rect from;
  final Rect to;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The arc's control point sits above both ends, so the image lifts before it drops.
    final control = Offset((from.center.dx + to.center.dx) / 2, math.min(from.top, to.top) - 120);
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeInOutCubic);
    return AnimatedBuilder(
      animation: curved,
      builder: (context, _) {
        final t = curved.value;
        final p = _bezier(from.center, control, to.center, t);
        final scale = 1 - 0.82 * t;
        final opacity = t < 0.75 ? 1.0 : (1 - (t - 0.75) / 0.25);
        final size = from.size * scale;
        return Positioned(
          left: p.dx - size.width / 2,
          top: p.dy - size.height / 2,
          width: size.width,
          height: size.height,
          child: IgnorePointer(
            child: Opacity(
              opacity: opacity.clamp(0, 1),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSize.radiusLg),
                  boxShadow: AppShadows.lift(context.colors.isDark),
                ),
                child: ClipRRect(borderRadius: BorderRadius.circular(AppSize.radiusLg), child: child),
              ),
            ),
          ),
        );
      },
    );
  }

  static Offset _bezier(Offset a, Offset c, Offset b, double t) {
    final u = 1 - t;
    return a * (u * u) + c * (2 * u * t) + b * (t * t);
  }
}
