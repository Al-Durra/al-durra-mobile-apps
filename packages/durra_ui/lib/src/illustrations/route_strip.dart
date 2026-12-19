import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../motion/app_motion.dart';
import '../tokens/app_colors.dart';
import 'vehicles.dart';

/// The order page's route (BUILD-PLAN §6.3 G): five stops on a road, a gold
/// trail and the Al Durra van driving to the current stop. Out for delivery,
/// it keeps driving; delivered, it parks by the door; a problem turns the
/// road ahead red and the van stops with a warning.
class RouteStrip extends StatefulWidget {
  const RouteStrip({super.key, required this.step, required this.labels, this.problem = false, this.semanticLabel})
    : assert(labels.length >= 2);

  /// 0-based stop the parcel reached.
  final int step;
  final List<String> labels;
  final bool problem;
  final String? semanticLabel;

  @override
  State<RouteStrip> createState() => _RouteStripState();
}

class _RouteStripState extends State<RouteStrip> with SingleTickerProviderStateMixin {
  late final AnimationController _drive = AnimationController(vsync: this);
  late Animation<double> _position = const AlwaysStoppedAnimation(0);
  bool _started = false;

  int get _last => widget.labels.length - 1;
  int get _target => widget.step.clamp(0, _last);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _driveTo(_target, from: 0);
    }
  }

  @override
  void didUpdateWidget(RouteStrip old) {
    super.didUpdateWidget(old);
    if (old.step != widget.step) _driveTo(_target, from: _position.value);
  }

  void _driveTo(int stop, {required double from}) {
    final distance = (stop - from).abs();
    final reduced = AppMotion.reduced(context);
    if (reduced || distance == 0) {
      _position = AlwaysStoppedAnimation(stop.toDouble());
      _drive.value = 1;
      setState(() {});
      return;
    }
    _drive.duration = Duration(milliseconds: (500 + 380 * distance).round());
    _position = Tween(
      begin: from,
      end: stop.toDouble(),
    ).animate(CurvedAnimation(parent: _drive, curve: Curves.easeInOutCubic));
    _drive.forward(from: 0);
  }

  @override
  void dispose() {
    _drive.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final delivered = !widget.problem && _target == _last;
    return Semantics(
      label: widget.semanticLabel ?? widget.labels[_target],
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            const inset = 22.0;
            final span = width - inset * 2;
            final vanWidth = math.min(84.0, width * 0.24);
            double xOf(double stop) {
              final ltr = inset + span * stop / _last;
              return rtl ? width - ltr : ltr;
            }

            return SizedBox(
              height: 132,
              child: AnimatedBuilder(
                animation: _drive,
                builder: (context, _) {
                  final p = _position.value;
                  final driving = _drive.isAnimating;
                  final live = driving || (!widget.problem && _target == _last - 1);
                  final parkShift = delivered && !driving ? vanWidth * 0.82 : 0.0;
                  final vanX = (xOf(p) + (rtl ? parkShift : -parkShift)).clamp(
                    vanWidth / 2 - 4,
                    width - vanWidth / 2 + 4,
                  );
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // The road.
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 64,
                        height: 8,
                        child: CustomPaint(
                          painter: _RoadPainter(
                            from: xOf(0),
                            to: xOf(_last.toDouble()),
                            progress: xOf(p),
                            base: colors.muted,
                            edge: colors.border,
                            trail: colors.accent,
                            ahead: widget.problem ? colors.danger.withValues(alpha: 0.5) : null,
                            dash: live ? (_drive.lastElapsedDuration?.inMilliseconds ?? 0) / 600 : 0,
                          ),
                        ),
                      ),
                      // Stops and their names.
                      for (var i = 0; i <= _last; i++)
                        Positioned(
                          left: xOf(i.toDouble()) - span / _last / 2,
                          width: span / _last,
                          top: 60,
                          child: _Stop(
                            label: widget.labels[i],
                            reached: p >= i - 0.02,
                            current: i == _target,
                            problem: widget.problem && i == _target,
                            textStyle: text.labelSmall!,
                          ),
                        ),
                      // The door, when it arrives.
                      if (delivered)
                        Positioned(
                          left: xOf(_last.toDouble()) - 18,
                          top: 22,
                          child: _Door(show: !driving),
                        ),
                      // The van.
                      Positioned(
                        left: vanX - vanWidth / 2,
                        top: 66 - vanWidth * 64 / 120 + 2,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            DeliveryVehicle(width: vanWidth, moving: live, speedLines: driving),
                            if (widget.problem && !driving)
                              PositionedDirectional(
                                top: -14,
                                end: -6,
                                child: _Pop(
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(color: colors.danger, shape: BoxShape.circle),
                                    child: const Icon(LucideIcons.triangleAlert, size: 12, color: Colors.white),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RoadPainter extends CustomPainter {
  _RoadPainter({
    required this.from,
    required this.to,
    required this.progress,
    required this.base,
    required this.edge,
    required this.trail,
    required this.ahead,
    required this.dash,
  });

  final double from, to, progress;
  final Color base, edge, trail;
  final Color? ahead;
  final double dash;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final r = Radius.circular(h / 2);
    final left = math.min(from, to), right = math.max(from, to);
    canvas.drawRRect(RRect.fromLTRBR(left - 6, 0, right + 6, h, r), Paint()..color = base);
    canvas.drawRRect(
      RRect.fromLTRBR(left - 6, 0, right + 6, h, r),
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    if (ahead != null) {
      final a = math.min(progress, to), b = math.max(progress, to);
      canvas.drawRRect(RRect.fromLTRBR(a, 0, b, h, r), Paint()..color = ahead!);
    }
    // Lane dashes, scrolling while the van drives.
    final dashPaint = Paint()
      ..color = edge
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final step = 14.0;
    final shift = (dash * step) % step;
    final dir = to >= from ? 1 : -1;
    for (var x = left + shift; x < right; x += step) {
      canvas.drawLine(Offset(x, h / 2), Offset(math.min(x + 5, right), h / 2), dashPaint);
    }
    final a = math.min(from, progress), b = math.max(from, progress);
    if (b > a) {
      canvas.drawRRect(
        RRect.fromLTRBR(a - 6 * (dir > 0 ? 1 : 0), 0, b + 6 * (dir < 0 ? 1 : 0), h, r),
        Paint()
          ..shader = LinearGradient(
            colors: [trail.withValues(alpha: 0.55), trail],
            begin: dir > 0 ? Alignment.centerLeft : Alignment.centerRight,
            end: dir > 0 ? Alignment.centerRight : Alignment.centerLeft,
          ).createShader(Rect.fromLTRB(a, 0, b, h)),
      );
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.progress != progress || old.dash != dash || old.ahead != ahead || old.trail != trail || old.base != base;
}

class _Stop extends StatelessWidget {
  const _Stop({
    required this.label,
    required this.reached,
    required this.current,
    required this.problem,
    required this.textStyle,
  });

  final String label;
  final bool reached, current, problem;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fill = problem ? colors.danger : (reached ? colors.accent : colors.surface);
    final ring = problem ? colors.danger : (reached ? colors.accent : colors.input);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: AppMotion.quick,
          width: current ? 16 : 12,
          height: current ? 16 : 12,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: Border.all(color: current ? colors.surface : ring, width: current ? 3 : 2),
            boxShadow: current
                ? [BoxShadow(color: ring.withValues(alpha: 0.45), blurRadius: 0, spreadRadius: 2)]
                : null,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textStyle.copyWith(
            fontSize: 11,
            height: 1.25,
            color: problem
                ? colors.danger
                : (current ? colors.heading : (reached ? colors.heading.withValues(alpha: 0.8) : colors.mutedText)),
            fontWeight: current ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

class _Door extends StatelessWidget {
  const _Door({required this.show});

  final bool show;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedScale(
      scale: show ? 1 : 0.4,
      duration: AppMotion.deliberate,
      curve: AppMotion.overshoot,
      child: AnimatedOpacity(
        opacity: show ? 1 : 0,
        duration: AppMotion.quick,
        child: SizedBox(
          width: 36,
          height: 38,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(LucideIcons.house, size: 34, color: colors.heading),
              PositionedDirectional(
                top: -6,
                end: -8,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: colors.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.surface, width: 2),
                  ),
                  child: const Icon(LucideIcons.check, size: 11, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pop extends StatelessWidget {
  const _Pop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: AppMotion.of(context, AppMotion.deliberate),
    curve: AppMotion.overshoot,
    builder: (context, v, child) => Transform.scale(scale: v, child: child),
    child: child,
  );
}
