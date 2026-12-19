import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../config/language/locale_keys.g.dart';

/// Five stars, filled to [rating] (half stars round to the nearer half).
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.rating, this.size = 14});

  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final halves = (rating * 2).round();
    return Semantics(
      label: LocaleKeys.web_product_ratingOf.tr(namedArgs: {'rating': rating.toStringAsFixed(1)}),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 5; i++)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 1),
              child: Icon(
                halves >= (i + 1) * 2
                    ? Icons.star_rounded
                    : halves == i * 2 + 1
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded,
                size: size,
                color: halves > i * 2 ? colors.accent : colors.border,
              ),
            ),
        ],
      ),
    );
  }
}

/// "★ 4.8 | 214 reviews", as on the website's product card.
class RatingSummary extends StatelessWidget {
  const RatingSummary({super.key, required this.rating, required this.count, this.compact = true});

  final double rating;
  final int count;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.labelSmall!.copyWith(color: colors.mutedText);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (compact)
          Icon(Icons.star_rounded, size: 15, color: colors.accent)
        else
          RatingStars(rating: rating, size: 16),
        const SizedBox(width: 4),
        LatinText(
          rating.toStringAsFixed(1),
          style: style.copyWith(color: colors.heading, fontWeight: FontWeight.w600),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text('|', style: style.copyWith(color: colors.border)),
        ),
        Flexible(
          child: Text(
            '${Money.number(count)} ${LocaleKeys.web_product_reviews.tr()}',
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
