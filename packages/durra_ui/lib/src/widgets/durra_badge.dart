import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_size.dart';
import '../tokens/app_text.dart';

/// The website's badge variants (`ui/badge.tsx`).
enum BadgeTone { neutral, gold, ink, outline, success, danger, warning }

class DurraBadge extends StatelessWidget {
  const DurraBadge(this.label, {super.key, this.tone = BadgeTone.neutral, this.latin = false, this.icon});

  final String label;
  final BadgeTone tone;

  /// Numbers and codes (`−12%`) in the Latin face, left to right.
  final bool latin;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final scheme = Theme.of(context).colorScheme;
    final (Color bg, Color fg, Color line) = switch (tone) {
      BadgeTone.neutral => (colors.surfaceRaised, colors.heading, colors.border),
      BadgeTone.gold => (colors.accentSoft, colors.brand, colors.accentLine),
      BadgeTone.ink => (scheme.primary, scheme.onPrimary, scheme.primary),
      BadgeTone.outline => (Colors.transparent, colors.heading, scheme.primary.withValues(alpha: 0.2)),
      BadgeTone.success => (colors.tint(colors.success), colors.success, colors.success.withValues(alpha: 0.25)),
      BadgeTone.danger => (colors.tint(colors.danger), colors.danger, colors.danger.withValues(alpha: 0.25)),
      BadgeTone.warning => (colors.tint(colors.warning), colors.warning, colors.warning.withValues(alpha: 0.25)),
    };
    final style = latin
        ? AppText.latin(11, weight: FontWeight.w500, color: fg, letterSpacing: 0.4)
        : TextStyle(fontFamily: AppFonts.body, fontSize: 11, fontWeight: FontWeight.w500, color: fg, height: 1.45);
    Widget text = Text(label, style: style);
    if (latin) text = Directionality(textDirection: TextDirection.ltr, child: text);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(AppSize.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 4)],
          text,
        ],
      ),
    );
  }
}
