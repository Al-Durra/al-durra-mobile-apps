import 'package:durra_core/durra_core.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_text.dart';

/// A price as the website shows it (`ui/price.tsx`): Latin, tabular, left to right.
class PriceText extends StatelessWidget {
  const PriceText(
    this.amount, {
    super.key,
    this.size = 15,
    this.weight = FontWeight.w600,
    this.color,
    this.compareAt,
    this.struck = false,
  });

  final int amount;
  final double size;
  final FontWeight weight;
  final Color? color;

  /// The old price, shown struck through after it when higher.
  final int? compareAt;

  /// This price itself is the struck-through one.
  final bool struck;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final colors = context.colors;
    final main = Text(
      Money.format(amount, locale),
      maxLines: 1,
      style: AppText.latin(
        size,
        weight: weight,
        color: color ?? (struck ? colors.mutedText : colors.heading),
      ).copyWith(decoration: struck ? TextDecoration.lineThrough : null, decorationColor: colors.mutedText),
    );
    final old = compareAt;
    final showOld = old != null && old > amount;
    // `bdi`: the number never reorders inside Arabic text.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: showOld
            ? Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                textDirection: Directionality.of(context),
                children: [
                  main,
                  const SizedBox(width: 8),
                  Text(
                    Money.format(old, locale),
                    style: AppText.latin(
                      size * 0.72,
                      color: colors.mutedText,
                    ).copyWith(decoration: TextDecoration.lineThrough, decorationColor: colors.mutedText),
                  ),
                ],
              )
            : main,
      ),
    );
  }
}

/// Latin text that must not reorder inside Arabic (references, SKUs, model names).
class LatinText extends StatelessWidget {
  const LatinText(this.text, {super.key, this.style, this.maxLines, this.overflow});

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(
        text,
        maxLines: maxLines,
        overflow: overflow,
        style: base.copyWith(fontFamily: AppFonts.latin, fontFeatures: AppFonts.tabular),
      ),
    );
  }
}
