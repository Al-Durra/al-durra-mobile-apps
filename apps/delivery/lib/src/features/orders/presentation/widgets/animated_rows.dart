import 'package:durra_ui/durra_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A column that animates its rows by key (6.3 L): a new row expands into
/// place, a removed one slides toward the end and collapses.
class AnimatedRows<T> extends StatefulWidget {
  const AnimatedRows({super.key, required this.items, required this.keyOf, required this.builder});

  final List<T> items;
  final String Function(T item) keyOf;
  final Widget Function(T item) builder;

  @override
  State<AnimatedRows<T>> createState() => _AnimatedRowsState<T>();
}

class _Row<T> {
  _Row(this.item, this.controller);

  T item;
  final AnimationController controller;
  bool leaving = false;
}

class _AnimatedRowsState<T> extends State<AnimatedRows<T>> with TickerProviderStateMixin {
  late List<_Row<T>> _rows = [for (final item in widget.items) _Row(item, _controller(1))];

  AnimationController _controller(double value) => AnimationController(
    vsync: this,
    duration: AppMotion.deliberate,
    reverseDuration: AppMotion.standard,
    value: value,
  );

  @override
  void didUpdateWidget(AnimatedRows<T> old) {
    super.didUpdateWidget(old);
    final byKey = {for (final r in _rows) widget.keyOf(r.item): r};
    final next = <_Row<T>>[];
    final keep = <String>{};
    for (final item in widget.items) {
      final key = widget.keyOf(item);
      keep.add(key);
      final row = byKey[key];
      if (row != null) {
        // Back before it finished leaving: it turns around (a stopped reverse never completes).
        if (row.leaving) {
          row.leaving = false;
          row.controller.forward();
        }
        next.add(row..item = item);
      } else {
        final fresh = _Row(item, _controller(0));
        next.add(fresh);
        if (AppMotion.reduced(context)) {
          fresh.controller.value = 1;
        } else {
          fresh.controller.forward();
        }
      }
    }
    // Rows that left stay where they were while they animate out.
    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      if (keep.contains(widget.keyOf(row.item)) && !row.leaving) continue;
      if (!row.leaving) {
        row.leaving = true;
        row.controller.reverse().whenComplete(() {
          if (!mounted) return;
          setState(() => _rows.remove(row));
          row.controller.dispose();
        });
      }
      next.insert(i.clamp(0, next.length), row);
    }
    _rows = next;
  }

  @override
  void dispose() {
    for (final r in _rows) {
      r.controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in _rows)
          KeyedSubtree(
            key: ValueKey(widget.keyOf(row.item)),
            child: SizeTransition(
              sizeFactor: CurvedAnimation(parent: row.controller, curve: AppMotion.enter, reverseCurve: AppMotion.exit),
              alignment: Alignment.topCenter,
              child: FadeTransition(
                opacity: row.controller,
                child: row.leaving
                    ? SlideTransition(
                        position: Tween(begin: Offset(rtl ? -0.5 : 0.5, 0), end: Offset.zero).animate(row.controller),
                        child: IgnorePointer(child: widget.builder(row.item)),
                      )
                    : widget.builder(row.item),
              ),
            ),
          ),
      ],
    );
  }
}
