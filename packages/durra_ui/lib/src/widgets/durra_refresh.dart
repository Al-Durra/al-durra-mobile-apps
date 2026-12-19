import 'package:custom_refresh_indicator/custom_refresh_indicator.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../brand/durra_loader.dart';
import '../brand/durra_mark.dart';
import '../motion/app_motion.dart';
import '../motion/signature/facet_assembly_timeline.dart';
import '../tokens/app_colors.dart';

/// Pull to refresh (BUILD-PLAN §6.3 C): the pull assembles the logo facet by
/// facet; crossing the threshold ticks and fills it; while loading, the
/// loader's gold light runs; on completion it settles away.
class DurraRefresh extends StatelessWidget {
  const DurraRefresh({super.key, required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  static const double _armed = 96;
  static const double _markHeight = 30;

  /// Facets land in this order as the finger pulls (outer → inner → crown).
  static const _landOrder = [3, 4, 1, 2, 0];

  @override
  Widget build(BuildContext context) {
    return CustomRefreshIndicator(
      onRefresh: onRefresh,
      offsetToArmed: _armed,
      onStateChanged: (change) {
        if (change.didChange(to: IndicatorState.armed)) HapticFeedback.selectionClick();
      },
      builder: (context, child, controller) {
        return AnimatedBuilder(
          animation: controller,
          child: child,
          builder: (context, child) {
            final pull = controller.value.clamp(0.0, 1.5);
            final colors = context.colors;
            final loading = controller.isLoading || controller.isComplete;
            final shift = pull * _armed * 0.8;
            return Stack(
              children: [
                Transform.translate(offset: Offset(0, shift), child: child),
                if (pull > 0.01)
                  PositionedDirectional(
                    top: shift / 2 - _markHeight / 2,
                    start: 0,
                    end: 0,
                    child: Center(
                      child: Opacity(
                        opacity: controller.isFinalizing ? pull.clamp(0.0, 1.0) : 1,
                        child: loading && !AppMotion.reduced(context)
                            ? const DurraLoader(size: _markHeight)
                            : SizedBox(
                                width: _markHeight * DurraGeometry.aspect,
                                height: _markHeight,
                                child: CustomPaint(
                                  painter: DurraMarkPainter(
                                    color: colors.accent,
                                    outline: colors.accentLine,
                                    poses: poses(pull.clamp(0.0, 1.0)),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
      child: child,
    );
  }

  /// The facets at pull progress [p] (0…1). Pure, so it is tested.
  static List<BladePose> poses(double p) {
    final out = List<BladePose>.filled(5, BladePose.hidden);
    for (var k = 0; k < _landOrder.length; k++) {
      final start = k * 0.12;
      final t = ((p - start) / 0.52).clamp(0.0, 1.0);
      out[_landOrder[k]] = FacetAssemblyTimeline.flightPose(
        _landOrder[k],
        t,
        fill: p >= 1 ? 1 : (t >= 1 ? 0.55 : 0),
        distance: 260,
      );
    }
    return out;
  }
}
