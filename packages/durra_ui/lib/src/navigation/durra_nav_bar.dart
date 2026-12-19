import 'package:durra_core/durra_core.dart';
import 'package:material_ui/material_ui.dart';

import '../motion/app_motion.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_size.dart';
import '../tokens/app_text.dart';

class DurraNavItem {
  const DurraNavItem({required this.icon, required this.label, this.badge = 0, this.badgeKey});

  final IconData icon;
  final String label;

  /// A count on the icon (the cart). 0 hides it.
  final int badge;

  /// Gives the icon a key so a flight can find where to land (add to cart).
  final GlobalKey? badgeKey;
}

/// The bottom bar of both apps (BUILD-PLAN §6.2): the active icon rises 2 dp
/// with a gold dot under it; a badge bumps when its count changes.
class DurraNavBar extends StatelessWidget {
  const DurraNavBar({super.key, required this.items, required this.index, required this.onSelect});

  final List<DurraNavItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _NavButton(item: items[i], active: i == index, onTap: () => onSelect(i)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.active, required this.onTap});

  final DurraNavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final duration = AppMotion.of(context, AppMotion.quick);
    final color = active ? colors.heading : colors.mutedText;
    return Semantics(
      selected: active,
      button: true,
      label: item.badge > 0 ? '${item.label}, ${item.badge}' : item.label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        highlightShape: BoxShape.circle,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSlide(
              offset: Offset(0, active ? -0.08 : 0),
              duration: duration,
              curve: AppMotion.enter,
              child: _BadgeIcon(key: item.badgeKey, icon: item.icon, color: color, count: item.badge),
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall!
                  .copyWith(color: color, fontWeight: active ? FontWeight.w600 : FontWeight.w400),
            ),
            const SizedBox(height: 3),
            AnimatedScale(
              scale: active ? 1 : 0,
              duration: duration,
              curve: AppMotion.overshoot,
              child: Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(color: colors.accent, shape: BoxShape.circle),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeIcon extends StatefulWidget {
  const _BadgeIcon({super.key, required this.icon, required this.color, required this.count});

  final IconData icon;
  final Color color;
  final int count;

  @override
  State<_BadgeIcon> createState() => _BadgeIconState();
}

class _BadgeIconState extends State<_BadgeIcon> with SingleTickerProviderStateMixin {
  late final AnimationController _bump = AnimationController(vsync: this, duration: AppMotion.standard);
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween<double>(begin: 1, end: 1.25).chain(CurveTween(curve: Curves.easeOut)), weight: 40),
    TweenSequenceItem(
      tween: Tween<double>(begin: 1.25, end: 1).chain(CurveTween(curve: AppMotion.overshoot)),
      weight: 60,
    ),
  ]).animate(_bump);

  /// The icon's shake when something lands on it (±6°, 2 cycles).
  late final Animation<double> _shake = TweenSequence<double>([
    TweenSequenceItem(tween: Tween<double>(begin: 0, end: 0.105), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 0.105, end: -0.105), weight: 2),
    TweenSequenceItem(tween: Tween(begin: -0.105, end: 0.105), weight: 2),
    TweenSequenceItem(tween: Tween(begin: 0.105, end: 0), weight: 1),
  ]).animate(_bump);

  @override
  void didUpdateWidget(covariant _BadgeIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count > oldWidget.count && !AppMotion.reduced(context)) _bump.forward(from: 0);
  }

  @override
  void dispose() {
    _bump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedBuilder(
      animation: _bump,
      builder: (context, child) => Transform.rotate(angle: _shake.value, child: child),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(widget.icon, size: 24, color: widget.color),
          if (widget.count > 0)
            PositionedDirectional(
              top: -6,
              end: -10,
              child: ScaleTransition(
                scale: _scale,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 18),
                  height: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.accent,
                    borderRadius: BorderRadius.circular(AppSize.radiusFull),
                    border: Border.all(color: colors.surface, width: 1.5),
                  ),
                  child: AnimatedSwitcher(
                    duration: AppMotion.of(context, AppMotion.standard),
                    transitionBuilder: (child, animation) => SlideTransition(
                      position: Tween(begin: const Offset(0, 0.6), end: Offset.zero).animate(animation),
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Text(
                      widget.count > 99 ? '99+' : Money.number(widget.count),
                      key: ValueKey(widget.count),
                      style: AppText.latin(10, weight: FontWeight.w600, color: colors.onAccent),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
