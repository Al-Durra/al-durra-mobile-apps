import 'package:material_ui/material_ui.dart';

import 'app_motion.dart';

/// A one-shot entrance: fade + a short rise. The [delay] is dead time at the head
/// of the widget's own controller (no `Future.delayed`), and it runs once per mount.
class Reveal extends StatefulWidget {
  const Reveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = AppMotion.deliberate,
    this.rise = 12,
    this.enabled = true,
  });

  /// Staggered by list index ([AppMotion.stagger]).
  Reveal.indexed(int index, {Key? key, required Widget child, bool enabled = true})
    : this(key: key, child: child, delay: AppMotion.stagger(index), enabled: enabled);

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double rise;

  /// False draws [child] as it is: an item scrolled back into view has already entered.
  final bool enabled;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _t;

  @override
  void initState() {
    super.initState();
    final total = widget.delay + widget.duration;
    _controller = AnimationController(vsync: this, duration: total);
    final head = total.inMicroseconds == 0 ? 0.0 : widget.delay.inMicroseconds / total.inMicroseconds;
    _t = CurvedAnimation(
      parent: _controller,
      curve: Interval(head, 1, curve: AppMotion.enter),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isDismissed) {
      if (!widget.enabled || AppMotion.reduced(context)) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _t.value,
        child: Transform.translate(offset: Offset(0, widget.rise * (1 - _t.value)), child: child),
      ),
    );
  }
}
