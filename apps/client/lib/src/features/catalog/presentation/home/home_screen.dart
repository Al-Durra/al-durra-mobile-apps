import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/shell_tabs.dart';
import '../../../../config/language/locale_keys.g.dart';
import '../../../../core/shared/cubits/settings/settings_cubit.dart';
import '../../../../core/shared/models/product_card.dart';
import '../../../../core/widgets/product_card_tile.dart';
import '../../../../core/widgets/store_search_bar.dart';
import '../../cubit/home_cubit.dart';
import '../../data/models/catalog_models.dart';
import '../brands/brands_screen.dart';
import '../listing/listing_screen.dart';
import '../product/product_screen.dart';

/// The website's home page (pages/home.tsx), for a phone.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HomeCubit()..load(),
      child: BlocListener<SettingsCubit, SettingsState>(
        listenWhen: (a, b) => a.locale != b.locale,
        listener: (context, _) => context.read<HomeCubit>().load(silent: true),
        child: const _HomeView(),
      ),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView();

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  final _categoriesKey = GlobalKey();

  void _toCategories() {
    final target = _categoriesKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(target, duration: AppMotion.of(context, AppMotion.deliberate), curve: AppMotion.enter);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          if (state.status.isError && state.data == null) {
            return Column(
              children: [
                const _HomeBar(),
                Expanded(
                  child: LoadFailedState(message: state.errorMessage, onRetry: () => context.read<HomeCubit>().load()),
                ),
              ],
            );
          }
          final loading = state.data == null;
          final data = state.data ?? HomeData.placeholder;
          return DurraRefresh(
            onRefresh: () => context.read<HomeCubit>().load(silent: true),
            child: CustomScrollView(
              slivers: [
                const _HomeBar(sliver: true),
                SliverToBoxAdapter(
                  child: _Hero(spotlight: data.spotlight, loading: loading, onBrowse: _toCategories),
                ),
                if (data.categories.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Skeletonizer(
                      enabled: loading,
                      child: _Categories(key: _categoriesKey, categories: data.categories),
                    ),
                  ),
                if (data.featured.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Skeletonizer(
                      enabled: loading,
                      child: _Featured(products: data.featured),
                    ),
                  ),
                if (data.brands.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Skeletonizer(
                      enabled: loading,
                      child: _Brands(brands: data.brands),
                    ),
                  ),
                const SliverToBoxAdapter(child: _Trust()),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The night top bar: the logo (where the splash mark lands) and the search field.
class _HomeBar extends StatelessWidget {
  const _HomeBar({this.sliver = false});

  final bool sliver;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bar = Container(
      color: ColorManager.night,
      padding: EdgeInsets.fromLTRB(AppSize.gutter, top + 10, AppSize.gutter, 12),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 30,
            child: DurraLogo(height: 30, tone: LogoTone.light, heroTag: DurraLogo.heroMark),
          ),
          SizedBox(height: 12),
          SizedBox(height: 48, child: StoreSearchBar(onNight: true)),
        ],
      ),
    );
    if (!sliver) return bar;
    return SliverPersistentHeader(
      pinned: true,
      delegate: _BarDelegate(child: bar, height: top + 10 + 30 + 12 + 48 + 12),
    );
  }
}

class _BarDelegate extends SliverPersistentHeaderDelegate {
  _BarDelegate({required this.child, required this.height});

  final Widget child;
  final double height;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => child;

  @override
  bool shouldRebuild(_BarDelegate oldDelegate) => oldDelegate.height != height || oldDelegate.child != child;
}

class _Hero extends StatelessWidget {
  const _Hero({required this.spotlight, required this.loading, required this.onBrowse});

  final ProductCard? spotlight;
  final bool loading;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isArabic = context.locale.languageCode == 'ar';
    return ClipRect(
      child: Stack(
        children: [
          const Positioned.fill(child: HeroNightBackground()),
          // The website's huge faint mark behind the hero (accent at 5.5 %).
          PositionedDirectional(
            top: -40,
            end: -120,
            child: DurraMark(height: 300, color: ColorManager.darkAccent.withValues(alpha: 0.055)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSize.gutter, 28, AppSize.gutter, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Reveal(child: Eyebrow(LocaleKeys.web_home_hero_eyebrow.tr(), onNight: true)),
                const SizedBox(height: 18),
                Reveal(
                  delay: AppMotion.stagger(1),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '${LocaleKeys.web_home_hero_titleLine1.tr()}\n'),
                        TextSpan(
                          text: LocaleKeys.web_home_hero_titleLine2.tr(),
                          style: const TextStyle(color: ColorManager.lightAccentLine),
                        ),
                      ],
                    ),
                    style: AppText.display(isArabic ? 30 : 29, color: Colors.white, height: 1.3),
                  ),
                ),
                const SizedBox(height: 14),
                Reveal(
                  delay: AppMotion.stagger(2),
                  child: Text(
                    LocaleKeys.web_home_hero_description.tr(),
                    style: text.bodyMedium!.copyWith(color: Colors.white.withValues(alpha: 0.6), height: 1.8),
                  ),
                ),
                const SizedBox(height: 24),
                Reveal(
                  delay: AppMotion.stagger(3),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      DurraButton(
                        label: LocaleKeys.web_actions_shopNow.tr(),
                        variant: DurraButtonVariant.gold,
                        size: DurraButtonSize.lg,
                        trailingIcon: LucideIcons.arrowRight,
                        onPressed: () => ShellTabs.select(ShellTab.shop),
                      ),
                      DurraButton(
                        label: LocaleKeys.web_actions_browseCategories.tr(),
                        variant: DurraButtonVariant.light,
                        size: DurraButtonSize.lg,
                        onPressed: onBrowse,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  LocaleKeys.web_home_hero_note.tr(),
                  style: text.labelSmall!.copyWith(color: Colors.white.withValues(alpha: 0.4)),
                ),
                if (spotlight != null) ...[
                  const SizedBox(height: 28),
                  Reveal(
                    delay: AppMotion.stagger(4),
                    child: Skeletonizer(
                      enabled: loading,
                      child: _Spotlight(product: spotlight!),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Spotlight extends StatelessWidget {
  const _Spotlight({required this.product});

  final ProductCard product;

  static const _hero = 'spotlight';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tag = 'product-${product.id}-$_hero';
    return Material(
      color: Colors.white.withValues(alpha: 0.035),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSize.radiusXl),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Go.to(ProductScreen(slug: product.slug, preview: product, heroTag: tag)),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 1.25,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppSize.radiusLg),
                  child: Hero(
                    tag: tag,
                    child: ProductImage(
                      source: product.image,
                      kind: product.art,
                      tone: ArtTone.ink,
                      semanticLabel: product.name,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 16, 10, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            LocaleKeys.web_home_hero_spotlight.tr().toUpperCase(),
                            style: text.labelSmall!.copyWith(
                              fontSize: 10,
                              letterSpacing: 2.4,
                              color: ColorManager.lightAccentLine.withValues(alpha: 0.8),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(product.name, style: AppText.display(16, weight: 500, color: Colors.white)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (product.price != null) PriceText(product.price!, size: 14, color: Colors.white),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              LocaleKeys.web_home_hero_spotlightCta.tr(),
                              style: text.labelSmall!.copyWith(color: ColorManager.lightAccentLine),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              LucideIcons.arrowRight,
                              size: 12,
                              color: ColorManager.lightAccentLine,
                            ).mirrored(context),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Categories extends StatelessWidget {
  const _Categories({super.key, required this.categories});

  final List<CategoryModel> categories;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSize.gutter),
            child: SectionHeading(
              eyebrow: LocaleKeys.web_home_categories_eyebrow.tr(),
              title: LocaleKeys.web_home_categories_title.tr(),
              description: LocaleKeys.web_home_categories_description.tr(),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 300,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSize.gutter),
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final category = categories[i];
                return Reveal.indexed(
                  i,
                  child: SizedBox(
                    width: 270,
                    child: Material(
                      color: colors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSize.radiusXl),
                        side: BorderSide(color: colors.border.withValues(alpha: 0.8)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Go.to(ListingScreen.category(category)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AspectRatio(
                              aspectRatio: 16 / 10,
                              child: DeviceArt(kind: category.art),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(category.name, style: AppText.display(16, color: colors.heading)),
                                      ),
                                      LatinText(
                                        Money.number(category.productCount ?? 0),
                                        style: text.labelSmall!.copyWith(color: colors.mutedText),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    category.blurb,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.bodySmall!.copyWith(height: 1.7),
                                  ),
                                  const SizedBox(height: 10),
                                  _ArrowLink(label: LocaleKeys.web_home_categories_cta.tr()),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Featured extends StatelessWidget {
  const _Featured({required this.products});

  final List<ProductCard> products;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    const width = 178.0;
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSize.gutter),
            child: SectionHeading(
              eyebrow: LocaleKeys.web_home_featured_eyebrow.tr(),
              title: LocaleKeys.web_home_featured_title.tr(),
              description: LocaleKeys.web_home_featured_description.tr(),
              action: _ViewAll(
                label: LocaleKeys.web_actions_viewAll.tr(),
                onTap: () => ShellTabs.select(ShellTab.shop),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: width * 5 / 4 + scaler.scale(150),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSize.gutter),
              itemCount: products.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) => Reveal.indexed(
                i,
                child: SizedBox(
                  width: width,
                  child: ProductCardTile(product: products[i], heroScope: 'home-featured'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Brands extends StatelessWidget {
  const _Brands({required this.brands});

  final List<BrandModel> brands;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 40, AppSize.gutter, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(
            eyebrow: LocaleKeys.web_home_brands_eyebrow.tr(),
            title: LocaleKeys.web_home_brands_title.tr(),
            description: LocaleKeys.web_home_brands_description.tr(),
            action: _ViewAll(label: LocaleKeys.web_home_brands_cta.tr(), onTap: () => Go.to(const BrandsScreen())),
          ),
          const SizedBox(height: 20),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: MediaQuery.sizeOf(context).width >= 600 ? 4 : 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: MediaQuery.textScalerOf(context).scale(76),
            ),
            itemCount: brands.length,
            itemBuilder: (context, i) {
              final brand = brands[i];
              return Material(
                color: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSize.radiusLg),
                  side: BorderSide(color: colors.border),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppSize.radiusLg),
                  onTap: () => Go.to(ListingScreen.brand(brand)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      LatinText(
                        brand.name.toUpperCase(),
                        style: AppText.latin(14, weight: FontWeight.w600, color: colors.heading, letterSpacing: 1.7),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        LocaleKeys.web_brands_products.tr(namedArgs: {'count': Money.number(brand.productCount ?? 0)}),
                        style: text.labelSmall!.copyWith(color: colors.mutedText, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Trust extends StatelessWidget {
  const _Trust();

  static const _items = [
    (LucideIcons.shieldCheck, LocaleKeys.web_home_trust_warranty_title, LocaleKeys.web_home_trust_warranty_description),
    (LucideIcons.rotateCcw, LocaleKeys.web_home_trust_returns_title, LocaleKeys.web_home_trust_returns_description),
    (LucideIcons.banknote, LocaleKeys.web_home_trust_cod_title, LocaleKeys.web_home_trust_cod_description),
    (LucideIcons.truck, LocaleKeys.web_home_trust_delivery_title, LocaleKeys.web_home_trust_delivery_description),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: Color.alphaBlend(colors.muted.withValues(alpha: 0.5), colors.page),
        border: Border.symmetric(horizontal: BorderSide(color: colors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 28, AppSize.gutter, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(LocaleKeys.web_home_trust_eyebrow.tr()),
          const SizedBox(height: 18),
          for (final (icon, title, body) in _items)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.accentSoft,
                      borderRadius: BorderRadius.circular(AppSize.radiusMd),
                      border: Border.all(color: colors.accentLine.withValues(alpha: 0.7)),
                    ),
                    child: Icon(icon, size: 20, color: colors.brand),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title.tr(), style: text.titleSmall!.copyWith(color: colors.heading)),
                        const SizedBox(height: 2),
                        Text(body.tr(), style: text.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ViewAll extends StatelessWidget {
  const _ViewAll({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: context.colors.heading,
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: 6),
          const Icon(LucideIcons.arrowRight, size: 16).mirrored(context),
        ],
      ),
    );
  }
}

class _ArrowLink extends StatelessWidget {
  const _ArrowLink({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium!.copyWith(color: colors.brand, fontWeight: FontWeight.w500),
        ),
        const SizedBox(width: 6),
        Icon(LucideIcons.arrowRight, size: 14, color: colors.brand).mirrored(context),
      ],
    );
  }
}
