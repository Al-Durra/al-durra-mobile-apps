import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../config/language/locale_keys.g.dart';
import '../../../../core/shared/cubits/settings/settings_cubit.dart';
import '../../../../core/widgets/cart_icon_button.dart';
import '../../../../core/widgets/product_grid.dart';
import '../../../../core/widgets/store_search_bar.dart';
import '../../cubit/brands_cubit.dart';
import '../../cubit/listing_cubit.dart';
import '../../data/models/catalog_models.dart';
import 'listing_sheets.dart';

enum _ListingKind { shop, category, brand }

/// The shop, a category or a brand: one screen with preset filters
/// (website shop/index.tsx, category/show.tsx, brand/show.tsx).
class ListingScreen extends StatelessWidget {
  /// The Shop tab.
  const ListingScreen.shop({super.key})
    : _kind = _ListingKind.shop,
      _query = const ProductQuery(),
      title = null,
      brand = null;

  ListingScreen.category(CategoryModel category, {super.key})
    : _kind = _ListingKind.category,
      _query = ProductQuery(category: category.slug),
      title = category.name,
      brand = null;

  ListingScreen.brand(BrandModel this.brand, {super.key})
    : _kind = _ListingKind.brand,
      _query = ProductQuery(brands: [brand.slug]),
      title = brand.name;

  final _ListingKind _kind;
  final ProductQuery _query;
  final String? title;
  final BrandModel? brand;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ListingCubit(query: _query)..load()),
        if (_kind == _ListingKind.shop) BlocProvider(create: (_) => BrandsCubit()..load()),
      ],
      child: BlocListener<SettingsCubit, SettingsState>(
        listenWhen: (a, b) => a.locale != b.locale,
        listener: (context, _) {
          context.read<ListingCubit>().load(silent: true);
          if (_kind == _ListingKind.shop) context.read<BrandsCubit>().load(silent: true);
        },
        child: _ListingView(kind: _kind, title: title, brand: brand),
      ),
    );
  }
}

class _ListingView extends StatelessWidget {
  const _ListingView({required this.kind, required this.title, required this.brand});

  final _ListingKind kind;
  final String? title;
  final BrandModel? brand;

  bool _onScroll(BuildContext context, ScrollNotification n) {
    if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 600) context.read<ListingCubit>().loadMore();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTab = kind == _ListingKind.shop;
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(
        title: Text(title ?? LocaleKeys.web_shop_title.tr()),
        automaticallyImplyLeading: !isTab,
        actions: [if (!isTab) const CartIconButton()],
      ),
      body: NotificationListener<ScrollNotification>(
        onNotification: (n) => _onScroll(context, n),
        child: DurraRefresh(
          onRefresh: () => context.read<ListingCubit>().load(silent: true),
          child: CustomScrollView(
            slivers: [
              if (isTab) ...[
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(AppSize.gutter, 4, AppSize.gutter, 8),
                    child: StoreSearchBar(),
                  ),
                ),
                const SliverToBoxAdapter(child: _DepartmentChips()),
              ],
              if (brand != null) SliverToBoxAdapter(child: _BrandIntro(brand: brand!)),
              const SliverToBoxAdapter(child: ListingToolbar()),
              const ListingResults(),
            ],
          ),
        ),
      ),
    );
  }
}

/// "All · Phones · TVs · Appliances" on the Shop tab (the website's `CategoryChips`).
class _DepartmentChips extends StatelessWidget {
  const _DepartmentChips();

  @override
  Widget build(BuildContext context) {
    final categories = context.select<BrandsCubit, List<CategoryModel>>((c) => c.state.categories);
    final selected = context.select<ListingCubit, String?>((c) => c.state.query.category);
    if (categories.isEmpty) return const SizedBox(height: 8);
    final chips = [(null, LocaleKeys.web_shop_all.tr()), for (final c in categories) (c.slug, c.name)];
    return SizedBox(
      height: AppSize.chip + 16,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSize.gutter, vertical: 8),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (slug, label) = chips[i];
          return ChoiceChip(
            label: Text(label),
            selected: selected == slug,
            onSelected: (_) {
              Haptics.selection();
              final cubit = context.read<ListingCubit>();
              cubit.apply(cubit.state.query.copyWith(category: () => slug, brands: const []));
            },
          );
        },
      ),
    );
  }
}

class _BrandIntro extends StatelessWidget {
  const _BrandIntro({required this.brand});

  final BrandModel brand;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final facts = [
      if (brand.country != null) (LocaleKeys.web_brandPage_country.tr(), brand.country!),
      if (brand.founded != null) (LocaleKeys.web_brandPage_founded.tr(), '${brand.founded}'),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 4),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSize.radiusXl),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(LocaleKeys.web_brandPage_eyebrow.tr()),
          const SizedBox(height: 10),
          LatinText(
            brand.name.toUpperCase(),
            style: AppText.latin(22, weight: FontWeight.w600, color: colors.heading, letterSpacing: 2.4),
          ),
          if (brand.description != null) ...[
            const SizedBox(height: 8),
            Text(brand.description!, style: text.bodySmall!.copyWith(height: 1.7)),
          ],
          if (facts.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 24,
              runSpacing: 8,
              children: [
                for (final (label, value) in facts)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: text.labelSmall!.copyWith(color: colors.mutedText)),
                      LatinText(value, style: text.titleSmall!.copyWith(color: colors.heading)),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The count, Filters and Sort, then the applied filters as removable chips.
class ListingToolbar extends StatelessWidget {
  const ListingToolbar({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return BlocBuilder<ListingCubit, ListingState>(
      buildWhen: (a, b) => a.query != b.query || a.total != b.total || a.status != b.status || a.facets != b.facets,
      builder: (context, state) {
        final cubit = context.read<ListingCubit>();
        final query = state.query;
        final chips = <(String, ProductQuery)>[
          for (final slug in query.brands)
            if (state.facets.brands.any((b) => b.slug == slug))
              (
                state.facets.brands.firstWhere((b) => b.slug == slug).name,
                query.copyWith(brands: [...query.brands]..remove(slug)),
              ),
          if (query.minPrice != null || query.maxPrice != null)
            (_priceLabel(context, query), query.copyWith(minPrice: () => null, maxPrice: () => null)),
          if (query.inStock) (LocaleKeys.web_shop_inStockOnly.tr(), query.copyWith(inStock: false)),
        ];
        return Padding(
          padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: AppMotion.of(context, AppMotion.quick),
                      child: Text(
                        state.status.isDone
                            ? LocaleKeys.web_shop_results.tr(namedArgs: {'count': Money.number(state.total)})
                            : '',
                        key: ValueKey(state.total),
                        style: text.bodySmall!.copyWith(color: colors.mutedText),
                      ),
                    ),
                  ),
                  _ToolButton(
                    icon: LucideIcons.slidersHorizontal,
                    label: LocaleKeys.web_shop_filters.tr(),
                    count: query.activeFilters,
                    onTap: () async {
                      final next = await FilterSheet.show(context, query: query, facets: state.facets);
                      if (next != null) cubit.apply(next);
                    },
                  ),
                  const SizedBox(width: 8),
                  _ToolButton(
                    icon: LucideIcons.arrowUpDown,
                    label: _sortLabel(state.sort),
                    onTap: () async {
                      final sort = await SortSheet.show(context, current: state.sort, searching: query.isSearch);
                      if (sort != null) cubit.apply(query.copyWith(sort: () => sort));
                    },
                  ),
                ],
              ),
              if (chips.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (label, without) in chips)
                      InputChip(
                        label: Text(label),
                        onDeleted: () => cubit.apply(without),
                        deleteButtonTooltipMessage: LocaleKeys.app_shop_removeFilter.tr(namedArgs: {'name': label}),
                        deleteIcon: const Icon(LucideIcons.x, size: 14),
                      ),
                    TextButton(onPressed: cubit.clearFilters, child: Text(LocaleKeys.web_shop_clear.tr())),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  static String _priceLabel(BuildContext context, ProductQuery q) {
    final locale = context.locale.languageCode;
    if (q.minPrice != null && q.maxPrice != null) {
      return '${Money.format(q.minPrice!, locale)} – ${Money.format(q.maxPrice!, locale)}';
    }
    if (q.minPrice != null) {
      return LocaleKeys.app_shop_priceFrom.tr(namedArgs: {'amount': Money.format(q.minPrice!, locale)});
    }
    return LocaleKeys.app_shop_priceTo.tr(namedArgs: {'amount': Money.format(q.maxPrice!, locale)});
  }
}

String _sortLabel(ProductSort sort) => switch (sort) {
  ProductSort.featured => LocaleKeys.web_shop_sorts_featured.tr(),
  ProductSort.newest => LocaleKeys.web_shop_sorts_newest.tr(),
  ProductSort.priceAsc => LocaleKeys.web_shop_sorts_price_asc.tr(),
  ProductSort.priceDesc => LocaleKeys.web_shop_sorts_price_desc.tr(),
  ProductSort.relevance => LocaleKeys.web_shop_sorts_relevance.tr(),
};

class _ToolButton extends StatelessWidget {
  const _ToolButton({required this.icon, required this.label, required this.onTap, this.count = 0});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, AppSize.buttonSm),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        foregroundColor: colors.heading,
        side: BorderSide(color: count > 0 ? colors.accentLine : colors.border),
        backgroundColor: count > 0 ? colors.accentSoft : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 120),
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          if (count > 0) ...[
            const SizedBox(width: 6),
            CircleAvatar(
              radius: 9,
              backgroundColor: colors.accent,
              child: LatinText(
                '$count',
                style: AppText.latin(10, weight: FontWeight.w600, color: colors.onAccent),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ListingResults extends StatelessWidget {
  const ListingResults({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ListingCubit, ListingState>(
      buildWhen: (a, b) =>
          a.status != b.status || a.items != b.items || a.moreStatus != b.moreStatus || a.loadId != b.loadId,
      builder: (context, state) {
        final cubit = context.read<ListingCubit>();
        return switch (state.status) {
          BaseStatus.initial || BaseStatus.loading => const SliverProductGridSkeleton(),
          BaseStatus.error => SliverFillRemaining(
            hasScrollBody: false,
            child: LoadFailedState(message: state.errorMessage, onRetry: cubit.load),
          ),
          BaseStatus.empty => SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: LucideIcons.searchX,
              message: state.query.activeFilters > 0 || state.query.isSearch
                  ? LocaleKeys.web_shop_noResults.tr()
                  : LocaleKeys.web_shop_empty.tr(),
              actionLabel: state.query.activeFilters > 0 ? LocaleKeys.web_shop_clear.tr() : null,
              onAction: state.query.activeFilters > 0 ? cubit.clearFilters : null,
            ),
          ),
          BaseStatus.success => SliverMainAxisGroup(
            slivers: [
              SliverProductGrid(products: state.items, heroScope: 'listing', loadId: state.loadId),
              SliverToBoxAdapter(
                child: _MoreFooter(status: state.moreStatus, hasMore: state.hasMore, onRetry: cubit.loadMore),
              ),
            ],
          ),
        };
      },
    );
  }
}

class _MoreFooter extends StatelessWidget {
  const _MoreFooter({required this.status, required this.hasMore, required this.onRetry});

  final BaseStatus status;
  final bool hasMore;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (status.isError) {
      child = TextButton.icon(
        onPressed: onRetry,
        icon: const Icon(LucideIcons.rotateCw, size: 16),
        label: Text(UiKeys.retry.tr()),
      );
    } else if (hasMore) {
      child = DurraLoader(size: 24, semanticLabel: LocaleKeys.app_shop_loadingMore.tr());
    } else {
      child = const GoldHairline();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      child: Center(child: child),
    );
  }
}
