import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../tokens/app_colors.dart';

export 'package:skeletonizer/skeletonizer.dart' show Bone, Skeletonizer, SkeletonizerConfig, SkeletonizerConfigData;

/// Skeleton colours from the theme, set once above the app (technique §1.4: the
/// `SkeletonizerConfig` widget, not a `ThemeExtension`).
class DurraSkeletonConfig extends StatelessWidget {
  const DurraSkeletonConfig({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SkeletonizerConfig(
      data: SkeletonizerConfigData(
        effect: ShimmerEffect(
          baseColor: colors.muted,
          highlightColor: colors.isDark ? colors.surfaceRaised : colors.surface,
          duration: const Duration(milliseconds: 1400),
        ),
        justifyMultiLineText: false,
        containersColor: colors.muted,
      ),
      child: child,
    );
  }
}
