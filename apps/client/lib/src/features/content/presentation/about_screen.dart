import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../app/shell_tabs.dart';
import '../../../config/language/locale_keys.g.dart';
import '../data/content_repository.dart';
import 'branches_screen.dart';
import 'store_page.dart';

/// The website's about page (pages/about.tsx): the night hero, numbers that
/// count up, the story, what we stand for and the group.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) => StorePage<AboutStats>(
    title: LocaleKeys.web_nav_about.tr(),
    fetch: ContentRepository().about,
    placeholder: const AboutStats(branches: 4, brands: 12, products: 300),
    builder: (context, stats) => _AboutBody(stats: stats),
  );
}

class _AboutBody extends StatelessWidget {
  const _AboutBody({required this.stats});

  final AboutStats stats;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final values = [
      (
        LucideIcons.badgeCheck,
        LocaleKeys.web_about_values_original_title.tr(),
        LocaleKeys.web_about_values_original_body.tr(),
      ),
      (
        LucideIcons.wrench,
        LocaleKeys.web_about_values_afterSales_title.tr(),
        LocaleKeys.web_about_values_afterSales_body.tr(),
      ),
      (
        LucideIcons.truck,
        LocaleKeys.web_about_values_delivery_title.tr(),
        LocaleKeys.web_about_values_delivery_body.tr(),
      ),
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 12, AppSize.gutter, 32),
      children: [
        Reveal(
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSize.radiusXl),
              gradient: const RadialGradient(
                center: AlignmentDirectional(0.8, -0.8),
                radius: 1.4,
                colors: [ColorManager.heroGlow, ColorManager.heroMid, ColorManager.night],
              ),
            ),
            child: Stack(
              children: [
                PositionedDirectional(
                  end: -12,
                  bottom: -14,
                  child: Opacity(opacity: 0.12, child: DurraMark(height: 110, color: colors.accent)),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(LocaleKeys.web_about_eyebrow.tr(), onNight: true),
                    const SizedBox(height: 12),
                    Text(LocaleKeys.web_about_title.tr(), style: AppText.display(23, color: Colors.white, height: 1.4)),
                    const SizedBox(height: 10),
                    Text(
                      LocaleKeys.web_about_description.tr(),
                      style: text.bodyMedium!.copyWith(color: Colors.white.withValues(alpha: 0.72), height: 1.7),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Reveal(
          delay: AppMotion.stagger(1),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.7,
            children: [
              _Stat(
                value: int.parse(LocaleKeys.web_about_foundedYear.tr()),
                label: LocaleKeys.web_about_stats_founded.tr(),
                plain: true,
              ),
              _Stat(value: stats.branches, label: LocaleKeys.web_about_stats_branches.tr()),
              _Stat(value: stats.brands, label: LocaleKeys.web_about_stats_brands.tr(), plus: true),
              _Stat(value: stats.products, label: LocaleKeys.web_about_stats_products.tr(), plus: true),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Reveal(
          delay: AppMotion.stagger(2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(LocaleKeys.web_about_storyTitle.tr(), style: AppText.display(19, color: colors.heading)),
              const SizedBox(height: 8),
              Text(LocaleKeys.web_about_story.tr(), style: text.bodyMedium!.copyWith(height: 1.85)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(LocaleKeys.web_about_valuesTitle.tr(), style: AppText.display(19, color: colors.heading)),
        const SizedBox(height: 12),
        for (var i = 0; i < values.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Reveal.indexed(
              i + 3,
              child: SurfaceCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.accentSoft,
                        borderRadius: BorderRadius.circular(AppSize.radiusMd),
                      ),
                      child: Icon(values[i].$1, size: 20, color: colors.accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(values[i].$2, style: text.titleSmall!.copyWith(color: colors.heading)),
                          const SizedBox(height: 4),
                          Text(values[i].$3, style: text.bodySmall!.copyWith(height: 1.65)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 14),
        HelpCard(
          title: LocaleKeys.web_about_groupTitle.tr(),
          body: LocaleKeys.web_about_groupBody.tr(),
          action: LocaleKeys.web_about_ctaBranches.tr(),
          onAction: () => Go.to(const BranchesScreen()),
        ),
        const SizedBox(height: 12),
        DurraButton(
          label: LocaleKeys.web_about_ctaShop.tr(),
          variant: DurraButtonVariant.outline,
          size: DurraButtonSize.lg,
          expand: true,
          onPressed: () {
            ShellTabs.select(ShellTab.shop);
            Go.popToFirst();
          },
        ),
      ],
    );
  }
}

/// A number that counts up as it appears.
class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.plus = false, this.plain = false});

  final int value;
  final String label;
  final bool plus;

  /// A year: no thousands separator.
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: plain ? value.toDouble() : 0, end: value.toDouble()),
            duration: AppMotion.of(context, const Duration(milliseconds: 1200)),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => LatinText(
              '${plain ? '${v.round()}' : Money.number(v.round())}${plus ? '+' : ''}',
              style: AppText.latin(24, weight: FontWeight.w600, color: colors.accent),
            ),
          ),
          const SizedBox(height: 2),
          Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}
