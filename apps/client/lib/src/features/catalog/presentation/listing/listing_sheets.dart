import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../../config/language/locale_keys.g.dart';
import '../../data/models/catalog_models.dart';

/// Brands (with counts), a price range and "in stock only", built from the
/// listing's `facets` (website listing-filters.tsx).
class FilterSheet extends StatefulWidget {
  const FilterSheet({super.key, required this.query, required this.facets});

  final ProductQuery query;
  final ListingFacets facets;

  static Future<ProductQuery?> show(
    BuildContext context, {
    required ProductQuery query,
    required ListingFacets facets,
  }) => SheetScaffold.show<ProductQuery>(
    context,
    builder: (_) => FilterSheet(query: query, facets: facets),
  );

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late final Set<String> _brands = {...widget.query.brands};
  late bool _inStock = widget.query.inStock;
  RangeValues? _range;

  int? get _floor => widget.facets.minPrice;
  int? get _ceiling => widget.facets.maxPrice;
  bool get _hasRange => _floor != null && _ceiling != null && _ceiling! > _floor!;

  @override
  void initState() {
    super.initState();
    if (_hasRange) {
      final lo = (widget.query.minPrice ?? _floor!).clamp(_floor!, _ceiling!).toDouble();
      final hi = (widget.query.maxPrice ?? _ceiling!).clamp(_floor!, _ceiling!).toDouble();
      _range = RangeValues(lo, hi < lo ? lo : hi);
    }
  }

  ProductQuery _result() {
    final range = _range;
    final atFloor = range == null || range.start.round() <= _floor!;
    final atCeiling = range == null || range.end.round() >= _ceiling!;
    return widget.query.copyWith(
      brands: _brands.toList(),
      inStock: _inStock,
      minPrice: () => atFloor ? null : range.start.round(),
      maxPrice: () => atCeiling ? null : range.end.round(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final locale = context.locale.languageCode;
    final brands = widget.facets.brands;
    return SheetScaffold(
      title: LocaleKeys.app_shop_filterSheet.tr(),
      footer: Row(
        children: [
          Expanded(
            child: DurraButton(
              label: LocaleKeys.web_shop_clear.tr(),
              variant: DurraButtonVariant.outline,
              expand: true,
              onPressed: () => Navigator.pop(context, widget.query.cleared()),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DurraButton(
              label: LocaleKeys.web_shop_apply.tr(),
              expand: true,
              onPressed: () => Navigator.pop(context, _result()),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brands.isNotEmpty && !(widget.query.brands.length == 1 && brands.length <= 1)) ...[
            Text(LocaleKeys.web_shop_brand.tr(), style: text.titleSmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final b in brands)
                  FilterChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LatinText(b.name),
                        const SizedBox(width: 6),
                        LatinText('${b.count}', style: text.labelSmall!.copyWith(color: colors.mutedText)),
                      ],
                    ),
                    selected: _brands.contains(b.slug),
                    onSelected: (on) {
                      Haptics.selection();
                      setState(() => on ? _brands.add(b.slug) : _brands.remove(b.slug));
                    },
                  ),
              ],
            ),
            const SizedBox(height: 24),
          ],
          if (_hasRange) ...[
            Text(LocaleKeys.web_shop_price.tr(), style: text.titleSmall),
            const SizedBox(height: 6),
            Row(
              children: [
                _PriceBox(label: LocaleKeys.web_shop_priceMin.tr(), value: Money.format(_range!.start, locale)),
                const SizedBox(width: 10),
                _PriceBox(label: LocaleKeys.web_shop_priceMax.tr(), value: Money.format(_range!.end, locale)),
              ],
            ),
            // Prices grow left to right in both languages, like the numbers on them.
            Directionality(
              textDirection: TextDirection.ltr,
              child: RangeSlider(
                values: _range!,
                min: _floor!.toDouble(),
                max: _ceiling!.toDouble(),
                divisions: ((_ceiling! - _floor!) / 500).ceil().clamp(1, 400),
                onChanged: (v) => setState(() => _range = v),
              ),
            ),
            const SizedBox(height: 16),
          ],
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _inStock,
            title: Text(LocaleKeys.web_shop_inStockOnly.tr()),
            onChanged: (v) => setState(() => _inStock = v),
          ),
        ],
      ),
    );
  }
}

class _PriceBox extends StatelessWidget {
  const _PriceBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: colors.input),
          borderRadius: BorderRadius.circular(AppSize.radiusMd),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: text.labelSmall!.copyWith(color: colors.mutedText)),
            LatinText(value, style: text.titleSmall!.copyWith(color: colors.heading)),
          ],
        ),
      ),
    );
  }
}

/// The website's sorts; "Best match" only while searching.
class SortSheet extends StatelessWidget {
  const SortSheet({super.key, required this.current, required this.searching});

  final ProductSort current;
  final bool searching;

  static Future<ProductSort?> show(BuildContext context, {required ProductSort current, required bool searching}) =>
      SheetScaffold.show<ProductSort>(
        context,
        builder: (_) => SortSheet(current: current, searching: searching),
      );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final options = [
      if (searching) (ProductSort.relevance, LocaleKeys.web_shop_sorts_relevance.tr()),
      (ProductSort.featured, LocaleKeys.web_shop_sorts_featured.tr()),
      (ProductSort.newest, LocaleKeys.web_shop_sorts_newest.tr()),
      (ProductSort.priceAsc, LocaleKeys.web_shop_sorts_price_asc.tr()),
      (ProductSort.priceDesc, LocaleKeys.web_shop_sorts_price_desc.tr()),
    ];
    return SheetScaffold(
      title: LocaleKeys.app_shop_sortSheet.tr(),
      padding: const EdgeInsets.only(bottom: AppSize.gutter),
      child: RadioGroup<ProductSort>(
        groupValue: current,
        onChanged: (v) => Navigator.pop(context, v),
        child: Column(
          children: [
            for (final (sort, label) in options)
              RadioListTile<ProductSort>(
                value: sort,
                title: Text(label),
                activeColor: colors.accent,
                controlAffinity: ListTileControlAffinity.trailing,
              ),
          ],
        ),
      ),
    );
  }
}
