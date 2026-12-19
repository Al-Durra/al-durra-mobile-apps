import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../config/language/locale_keys.g.dart';
import '../../cubit/brands_cubit.dart';
import '../../data/models/catalog_models.dart';
import '../listing/listing_screen.dart';

/// The website's brands page (brand/index.tsx).
class BrandsScreen extends StatelessWidget {
  const BrandsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BrandsCubit()..load(),
      child: Scaffold(
        appBar: AppBar(title: Text(LocaleKeys.web_nav_brands.tr())),
        body: BlocBuilder<BrandsCubit, BrandsState>(
          builder: (context, state) {
            final cubit = context.read<BrandsCubit>();
            if (state.status.isError) return LoadFailedState(message: state.errorMessage, onRetry: cubit.load);
            final loading = !state.status.isDone;
            final brands = loading ? List.filled(8, BrandModel.placeholder) : state.brands;
            return DurraRefresh(
              onRefresh: () => cubit.load(silent: true),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 20),
                    sliver: SliverToBoxAdapter(
                      child: SectionHeading(
                        eyebrow: LocaleKeys.web_brands_eyebrow.tr(),
                        title: LocaleKeys.web_brands_title.tr(),
                        description: LocaleKeys.web_brands_description.tr(),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(AppSize.gutter, 0, AppSize.gutter, 32),
                    sliver: Skeletonizer.sliver(
                      enabled: loading,
                      child: SliverList.separated(
                        itemCount: brands.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) => Reveal.indexed(
                          i,
                          enabled: !loading,
                          child: _BrandTile(brand: brands[i]),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BrandTile extends StatelessWidget {
  const _BrandTile({required this.brand});

  final BrandModel brand;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        side: BorderSide(color: colors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        onTap: () => Go.to(ListingScreen.brand(brand)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LatinText(
                      brand.name.toUpperCase(),
                      style: AppText.latin(15, weight: FontWeight.w600, color: colors.heading, letterSpacing: 1.8),
                    ),
                    if (brand.description != null) ...[
                      const SizedBox(height: 4),
                      Text(brand.description!, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodySmall),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      LocaleKeys.web_brands_products.tr(namedArgs: {'count': Money.number(brand.productCount ?? 0)}),
                      style: text.labelSmall!.copyWith(color: colors.brand),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(LucideIcons.chevronRight, size: 18, color: colors.mutedText).mirrored(context),
            ],
          ),
        ),
      ),
    );
  }
}
