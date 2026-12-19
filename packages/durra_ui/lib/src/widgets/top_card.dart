import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../motion/app_motion.dart';
import '../motion/haptics.dart';
import '../navigation/go.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_size.dart';
import '../tokens/color_manager.dart';

/// A card that drops from the top (6.3 L, and the customer's push toast):
/// a spring in, a swipe up or the timer to leave, a tap to open.
abstract final class TopCard {
  static OverlayEntry? _current;
  static Timer? _timer;

  static void show({
    required String title,
    String? body,
    IconData icon = Icons.notifications_none_rounded,
    VoidCallback? onTap,
    Duration duration = const Duration(seconds: 5),
    bool haptic = true,
  }) {
    final overlay = Go.key.currentState?.overlay;
    if (overlay == null) return;
    dismiss();
    if (haptic) Haptics.confirmed();
    final key = GlobalKey<_TopCardViewState>();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _TopCardView(
        key: key,
        title: title,
        body: body,
        icon: icon,
        onTap: onTap == null
            ? null
            : () {
                dismiss();
                onTap();
              },
        onGone: () {
          if (_current == entry) _current = null;
          entry.remove();
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
    _timer = Timer(duration, () => key.currentState?.leave());
  }

  static void dismiss() {
    _timer?.cancel();
    final entry = _current;
    _current = null;
    if (entry != null && entry.mounted) entry.remove();
  }
}

class _TopCardView extends StatefulWidget {
  const _TopCardView({
    super.key,
    required this.title,
    required this.body,
    required this.icon,
    required this.onTap,
    required this.onGone,
  });

  final String title;
  final String? body;
  final IconData icon;
  final VoidCallback? onTap;
  final VoidCallback onGone;

  @override
  State<_TopCardView> createState() => _TopCardViewState();
}

class _TopCardViewState extends State<_TopCardView> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.deliberate,
    reverseDuration: AppMotion.leaving,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_c.isAnimating && _c.value == 0) {
      if (AppMotion.reduced(context)) {
        _c.value = 1;
      } else {
        _c.forward();
      }
    }
  }

  Future<void> leave() async {
    if (!mounted) return;
    await _c.reverse();
    widget.onGone();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final slide = CurvedAnimation(parent: _c, curve: AppMotion.overshoot, reverseCurve: AppMotion.exit);
    return Positioned(
      left: 12,
      right: 12,
      top: MediaQuery.paddingOf(context).top + 8,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, -1.4), end: Offset.zero).animate(slide),
        child: FadeTransition(
          opacity: _c,
          child: Semantics(
            liveRegion: true,
            child: GestureDetector(
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) < 0) leave();
              },
              child: Material(
                color: ColorManager.night,
                elevation: 8,
                shadowColor: Colors.black54,
                borderRadius: BorderRadius.circular(AppSize.radiusLg),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppSize.radiusLg),
                  onTap: widget.onTap,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppSize.radiusLg),
                      border: Border.all(color: colors.accent.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.accent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(AppSize.radiusMd),
                          ),
                          child: Icon(widget.icon, color: colors.accent, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall!.copyWith(color: const Color(0xFFFAFAF9)),
                              ),
                              if (widget.body != null)
                                Text(
                                  widget.body!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodySmall!.copyWith(color: const Color(0xB3FAFAF9)),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
