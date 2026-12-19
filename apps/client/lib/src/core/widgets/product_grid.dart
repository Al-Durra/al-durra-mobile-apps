import 'package:durra_ui/durra_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/models/product_card.dart';
import 'product_card_tile.dart';

/// Columns and tile height for a product grid of [width].
class ProductGridMetrics {
  ProductGridMetrics(double width, TextScaler scaler) : columns = width >= 900 ? 4 : (width >= 600 ? 3 : 2) {
    final tile = (width - AppSize.gutter * 2 - spacing * (columns - 1)) / columns;
    // The photo (4:5) plus the text block, which grows with the text size.
    extent = tile * 5 / 4 + scaler.scale(150);
  }

  static const double spacing = 12;
  final int columns;
  late final double extent;
}

/// A sliver of [ProductCardTile]s. Items enter once per load ([loadId]),
/// never again when scrolled back into view.
class SliverProductGrid extends StatefulWidget {
  const SliverProductGrid({super.key, required this.products, required this.heroScope, this.loadId = 0});

  final List<ProductCard> products;
  final String heroScope;
  final Object loadId;

  @override
  State<SliverProductGrid> createState() => _SliverProductGridState();
}

class _SliverProductGridState extends State<SliverProductGrid> {
  final Set<int> _entered = {};

  @override
  void didUpdateWidget(covariant SliverProductGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loadId != widget.loadId) _entered.clear();
  }

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSize.gutter),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final metrics = ProductGridMetrics(
            constraints.crossAxisExtent + AppSize.gutter * 2,
            MediaQuery.textScalerOf(context),
          );
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: metrics.columns,
              mainAxisSpacing: ProductGridMetrics.spacing,
              crossAxisSpacing: ProductGridMetrics.spacing,
              mainAxisExtent: metrics.extent,
            ),
            itemCount: widget.products.length,
            itemBuilder: (context, index) {
              final product = widget.products[index];
              final first = _entered.add(index);
              return Reveal.indexed(
                index % 8,
                key: ValueKey('${product.id}-$index'),
                enabled: first,
                child: ProductCardTile(product: product, heroScope: widget.heroScope),
              );
            },
          );
        },
      ),
    );
  }
}

/// The same grid as a skeleton while the first page loads.
class SliverProductGridSkeleton extends StatelessWidget {
  const SliverProductGridSkeleton({super.key, this.count = 6});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Skeletonizer.sliver(
      child: SliverProductGrid(products: List.filled(count, ProductCard.placeholder), heroScope: 'skeleton'),
    );
  }
}
