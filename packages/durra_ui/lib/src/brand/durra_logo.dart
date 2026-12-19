import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_text.dart';
import '../tokens/color_manager.dart';
import 'durra_mark.dart';

enum LogoTone { dark, light }

/// The brand lock-up from the website's `brand/logo.tsx`: mark + wordmark.
/// Arabic: `الدرة` over a gold rule and `إلكترونيات`; English: `AL-DURRA` over `GROUP`.
class DurraLogo extends StatelessWidget {
  const DurraLogo({super.key, this.height = 36, this.tone = LogoTone.dark, this.withMark = true, this.heroTag});

  /// The mark's height; the wordmark scales with it.
  final double height;
  final LogoTone tone;
  final bool withMark;

  /// Lets the splash mark fly into this logo.
  final Object? heroTag;

  static const heroMark = 'durra-mark';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final light = tone == LogoTone.light;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final markColor = light ? ColorManager.lightAccentLine : colors.accent;
    final name = light ? Colors.white : colors.heading;
    final sub = light ? Colors.white.withValues(alpha: 0.55) : colors.mutedText;
    final k = height / 36;

    Widget mark = DurraMark(height: height, color: markColor);
    if (heroTag != null) mark = Hero(tag: heroTag!, child: mark);

    final wordmark = isArabic
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('الدرة', style: AppText.display(23.2 * k, color: name, height: 1)),
              SizedBox(height: 6 * k),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 14 * k, height: 1, color: colors.accent),
                  SizedBox(width: 6 * k),
                  Text(
                    'إلكترونيات',
                    style: TextStyle(fontFamily: AppFonts.body, fontSize: 9.6 * k, height: 1, color: sub),
                  ),
                ],
              ),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AL-DURRA',
                style: AppText.latin(
                  16.8 * k,
                  weight: FontWeight.w600,
                  color: name,
                  letterSpacing: 3.36 * k,
                ).copyWith(height: 1),
              ),
              SizedBox(height: 6 * k),
              Text(
                'GROUP',
                style: AppText.latin(8.8 * k, color: sub, letterSpacing: 3.7 * k).copyWith(height: 1),
              ),
            ],
          );

    return Semantics(
      label: isArabic ? 'الدرة للإلكترونيات' : 'Al-Durra Electronics',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (withMark) ...[mark, SizedBox(width: 12 * k)],
            // The website's proportions run a touch taller than the mark: scale, never overflow.
            SizedBox(
              height: height,
              child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: wordmark),
            ),
          ],
        ),
      ),
    );
  }
}
