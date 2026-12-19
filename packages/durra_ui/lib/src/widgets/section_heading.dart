import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_size.dart';
import '../tokens/app_text.dart';

/// The gold rule + label above every section (`.gold-rule` + eyebrow).
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.onNight = false, this.rule = AppSize.goldRuleWidth});

  final String text;
  final bool onNight;
  final double rule;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: rule, height: 1, color: colors.accent),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: AppFonts.body,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              height: 1.4,
              color: onNight ? const Color(0xFFE7D3AE) : colors.brand,
            ),
          ),
        ),
      ],
    );
  }
}

/// Eyebrow, title (Alexandria) and a muted description (`home.tsx` SectionHeading).
class SectionHeading extends StatelessWidget {
  const SectionHeading({super.key, this.eyebrow, required this.title, this.description, this.action});

  final String? eyebrow;
  final String title;
  final String? description;

  /// "View all" at the end of the title row.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[Eyebrow(eyebrow!), const SizedBox(height: 10)],
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: Text(title, style: text.headlineSmall)),
            ?action,
          ],
        ),
        if (description != null) ...[
          const SizedBox(height: 6),
          Text(description!, style: text.bodySmall!.copyWith(height: 1.6)),
        ],
      ],
    );
  }
}

/// The website's `.hairline`: transparent → accent-line → transparent.
class GoldHairline extends StatelessWidget {
  const GoldHairline({super.key});

  @override
  Widget build(BuildContext context) {
    final line = context.colors.accentLine;
    return Container(
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [line.withValues(alpha: 0), line, line.withValues(alpha: 0)]),
      ),
    );
  }
}
