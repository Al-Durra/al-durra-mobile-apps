import 'dart:math' as math;

import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/language/locale_keys.g.dart';
import '../../features/wishlist/cubit/wishlist_cubit.dart';
import '../shared/models/product_card.dart';

/// The heart on every product (BUILD-PLAN §6.3 E). Saving fills it with
/// gold and bursts five small facets outward; unsaving just empties it.
class WishlistHeart extends StatefulWidget {
  const WishlistHeart({super.key, required this.product, this.withLabel = false});

  final ProductCard product;

  /// The product page's wide button ("Add to wishlist" / "In wishlist").
  final bool withLabel;

  @override
  State<WishlistHeart> createState() => _WishlistHeartState();
}

class _WishlistHeartState extends State<WishlistHeart> with SingleTickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 360));

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  Future<void> _toggle(bool saved) async {
    final cubit = context.read<WishlistCubit>();
    if (!saved) {
      Haptics.added();
      if (!AppMotion.reduced(context)) _burst.forward(from: 0);
    }
    final result = await cubit.toggle(widget.product);
    result.when(
      (now) => MessageUtils.showSnackBar(now ? LocaleKeys.web_wishlist_added : LocaleKeys.web_wishlist_removed),
      (failure) => MessageUtils.showFailure(failure),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final saved = context.select<WishlistCubit, bool>((c) => c.state.isSaved(widget.product.id));
    final label = saved ? LocaleKeys.web_wishlist_removeLabel.tr() : LocaleKeys.web_wishlist_addLabel.tr();
    final icon = AnimatedSwitcher(
      duration: AppMotion.of(context, AppMotion.quick),
      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
      child: Icon(
        saved ? Icons.favorite_rounded : LucideIcons.heart,
        key: ValueKey(saved),
        size: widget.withLabel ? 18 : 17,
        color: saved ? colors.accent : colors.heading.withValues(alpha: 0.7),
      ),
    );
    final burst = IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _BurstPainter(_burst, colors.accent), size: const Size.square(56)),
      ),
    );

    if (widget.withLabel) {
      return Semantics(
        button: true,
        toggled: saved,
        child: OutlinedButton(
          onPressed: () => _toggle(saved),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, AppSize.buttonLg),
            side: BorderSide(color: saved ? colors.accentLine : colors.border),
            foregroundColor: saved ? colors.brand : colors.heading,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  OverflowBox(maxWidth: 56, maxHeight: 56, child: burst),
                  icon,
                ],
              ),
              const SizedBox(width: 8),
              Text(saved ? LocaleKeys.web_wishlist_saved.tr() : LocaleKeys.web_wishlist_save.tr()),
            ],
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      toggled: saved,
      label: label,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: AppSize.minTouchTarget,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            OverflowBox(maxWidth: 56, maxHeight: 56, child: burst),
            Material(
              color: colors.surface.withValues(alpha: 0.92),
              shape: CircleBorder(side: BorderSide(color: saved ? colors.accentLine : colors.border)),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _toggle(saved),
                child: SizedBox.square(dimension: 36, child: Center(child: icon)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Five blade-shaped facets flying out from the heart and fading.
class _BurstPainter extends CustomPainter {
  _BurstPainter(this.animation, this.color) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t == 0 || t == 1) return;
    final eased = Curves.easeOutCubic.transform(t);
    final center = size.center(Offset.zero);
    final paint = Paint()..color = color.withValues(alpha: (1 - t).clamp(0, 1));
    for (var i = 0; i < 5; i++) {
      final angle = -math.pi / 2 + i * 2 * math.pi / 5;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final at = center + direction * (12 + 16 * eased);
      final s = 4.5 * (1 - 0.4 * t);
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(angle + math.pi / 2 + t * 0.8);
      final path = Path()
        ..moveTo(0, -s)
        ..lineTo(s * 0.55, 0)
        ..lineTo(0, s * 1.2)
        ..lineTo(-s * 0.55, 0)
        ..close();
      canvas
        ..drawPath(path, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_BurstPainter oldDelegate) => oldDelegate.color != color;
}
