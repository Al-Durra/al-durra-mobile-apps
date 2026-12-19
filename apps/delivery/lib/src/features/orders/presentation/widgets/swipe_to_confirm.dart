import 'dart:math' as math;

import 'package:durra_ui/durra_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../config/res/constants_manager.dart';

enum _Phase { idle, dragging, busy, done }

/// 6.3 H: every status step is a swipe, so a pocket tap can't trigger it.
/// The scooter thumb follows the finger in the reading direction; past 85%
/// it snaps home, runs [onConfirm], and turns into a check or springs back.
class SwipeToConfirm extends StatefulWidget {
  const SwipeToConfirm({
    super.key,
    required this.label,
    required this.semanticAction,
    required this.onConfirm,
    this.enabled = true,
  });

  final String label;

  /// The screen-reader action ("Confirm pickup").
  final String semanticAction;

  /// Runs the step; true when it went through.
  final Future<bool> Function() onConfirm;
  final bool enabled;

  @override
  State<SwipeToConfirm> createState() => _SwipeToConfirmState();
}

class _SwipeToConfirmState extends State<SwipeToConfirm> with TickerProviderStateMixin {
  static const _thumb = 48.0;
  static const _inset = 4.0;

  /// The thumb's travel in logical pixels from the start edge.
  late final AnimationController _pos = AnimationController.unbounded(vsync: this);
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  _Phase _phase = _Phase.idle;
  double _max = 0;

  double get _progress => _max <= 0 ? 0 : (_pos.value / _max).clamp(0.0, 1.0);
  bool get _canDrag => widget.enabled && (_phase == _Phase.idle || _phase == _Phase.dragging);

  @override
  void dispose() {
    _pos.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _update(DragUpdateDetails details, bool rtl) {
    if (!_canDrag) return;
    final dx = rtl ? -details.delta.dx : details.delta.dx;
    _pos.value = (_pos.value + dx).clamp(0.0, _max);
    if (_phase != _Phase.dragging) setState(() => _phase = _Phase.dragging);
  }

  void _end(DragEndDetails _) {
    if (_phase != _Phase.dragging) return;
    if (_progress >= ConstantManager.swipeThreshold) {
      _confirm();
    } else {
      setState(() => _phase = _Phase.idle);
      _springBack();
    }
  }

  void _springBack() => _pos.animateWith(
    SpringSimulation(const SpringDescription(mass: 1, stiffness: 420, damping: 24), _pos.value, 0, 0),
  );

  Future<void> _confirm() async {
    setState(() => _phase = _Phase.busy);
    Haptics.confirmed();
    await _pos.animateTo(
      _max,
      duration: AppMotion.of(context, const Duration(milliseconds: 140)),
      curve: Curves.easeOut,
    );
    final ok = await widget.onConfirm();
    if (!mounted) return;
    if (ok) {
      setState(() => _phase = _Phase.done);
    } else {
      setState(() => _phase = _Phase.idle);
      Haptics.alarm();
      _springBack();
      await _shake.forward(from: 0);
    }
  }

  /// The same step for a screen reader.
  void _fromSemantics() {
    if (!_canDrag) return;
    _pos.value = _max;
    _confirm();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      excludeSemantics: true, // the label is said once, here
      label: widget.label,
      customSemanticsActions: {CustomSemanticsAction(label: widget.semanticAction): _fromSemantics},
      child: AnimatedBuilder(
        animation: Listenable.merge([_pos, _shake]),
        builder: (context, _) {
          // A short decaying shake after a failure.
          final shake = math.sin(_shake.value * math.pi * 6) * 8 * (1 - _shake.value);
          return Transform.translate(
            offset: Offset(shake, 0),
            child: LayoutBuilder(
              builder: (context, box) {
                _max = math.max(0, box.maxWidth - _thumb - _inset * 2);
                final travel = _pos.value.clamp(0.0, _max);
                final filled = _phase == _Phase.busy || _phase == _Phase.done;
                final fade = (1 - _progress * 1.6).clamp(0.0, 1.0);
                return Opacity(
                  opacity: widget.enabled ? 1 : 0.5,
                  child: Container(
                    height: AppSize.swipeTrack,
                    decoration: BoxDecoration(
                      color: colors.muted,
                      borderRadius: BorderRadius.circular(AppSize.radiusMd),
                      border: Border.all(color: filled ? colors.accent : colors.border),
                    ),
                    child: Stack(
                      children: [
                        // The fill trails the thumb, then floods the track.
                        PositionedDirectional(
                          start: 0,
                          top: 0,
                          bottom: 0,
                          child: AnimatedContainer(
                            duration: AppMotion.quick,
                            width: filled ? box.maxWidth : travel + _thumb + _inset * 2,
                            decoration: BoxDecoration(
                              color: filled ? colors.accent : colors.accentSoft,
                              borderRadius: BorderRadius.circular(AppSize.radiusMd - 1),
                            ),
                          ),
                        ),
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: _thumb + 12),
                            child: Opacity(
                              opacity: filled ? 0 : fade,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      widget.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.titleSmall!.copyWith(color: colors.heading),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _Chevrons(color: colors.accent),
                                ],
                              ),
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          start: _inset + travel,
                          top: _inset,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onHorizontalDragUpdate: (d) => _update(d, rtl),
                            onHorizontalDragEnd: _end,
                            child: _Thumb(phase: _phase, size: _thumb),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.phase, required this.size});

  final _Phase phase;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final Widget face = switch (phase) {
      _Phase.busy => ButtonSpinner(key: const ValueKey('busy'), color: colors.onAccent, size: 22),
      _Phase.done => Icon(LucideIcons.check, key: const ValueKey('done'), color: colors.onAccent, size: 26),
      _ => Container(
        key: const ValueKey('scooter'),
        width: size - 8,
        height: size - 8,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: colors.surface, shape: BoxShape.circle),
        child: DeliveryVehicle(
          kind: VehicleKind.scooter,
          width: 30,
          moving: phase == _Phase.dragging,
          speedLines: false,
        ),
      ),
    };
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.accent,
        borderRadius: BorderRadius.circular(AppSize.radiusMd - 2),
        boxShadow: AppShadows.card(Theme.of(context).brightness == Brightness.dark),
      ),
      child: AnimatedSwitcher(
        duration: AppMotion.quick,
        transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
        child: face,
      ),
    );
  }
}

/// Three chevrons that shimmer toward the end: "this way".
class _Chevrons extends StatefulWidget {
  const _Chevrons({required this.color});

  final Color color;

  @override
  State<_Chevrons> createState() => _ChevronsState();
}

class _ChevronsState extends State<_Chevrons> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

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
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Opacity(
              // Each chevron brightens a third of a beat after the one before it.
              opacity: 0.3 + 0.7 * (1 - (_c.value - i / 3) % 1),
              child: Icon(LucideIcons.chevronRight, size: 14, color: widget.color).mirrored(context),
            ),
        ],
      ),
    );
  }
}
