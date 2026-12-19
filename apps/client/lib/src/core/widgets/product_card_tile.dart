import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/language/locale_keys.g.dart';
import '../../features/cart/cubit/cart_cubit.dart';
import '../../features/catalog/presentation/product/product_screen.dart';
import '../shared/models/product_card.dart';
import 'cart_actions.dart';
import 'rating_stars.dart';
import 'wishlist_heart.dart';

/// The website's `ProductCard`: photo (4:5) with the heart and badges, brand,
/// name, rating, price and the quick add.
class ProductCardTile extends StatelessWidget {
  const ProductCardTile({super.key, required this.product, required this.heroScope});

  final ProductCard product;

  /// Makes the image's hero tag unique when one product shows twice on a screen.
  final String heroScope;

  String get heroTag => 'product-${product.id}-$heroScope';

  void _open() => Go.to(ProductScreen(slug: product.slug, preview: product, heroTag: heroTag));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final discount = product.discountPercent;
    final image = ProductImage(
      source: product.image,
      kind: product.art,
      tone: product.artTone,
      semanticLabel: product.name,
    );

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        side: BorderSide(color: colors.border.withValues(alpha: 0.8)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _open,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 4 / 5,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(tag: heroTag, child: image),
                  PositionedDirectional(
                    top: 8,
                    start: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (discount > 0) DurraBadge('−$discount%', tone: BadgeTone.ink, latin: true),
                        if (discount > 0 && product.isNew) const SizedBox(height: 6),
                        if (product.isNew) DurraBadge(LocaleKeys.web_product_new.tr(), tone: BadgeTone.gold),
                      ],
                    ),
                  ),
                  PositionedDirectional(top: 2, end: 2, child: WishlistHeart(product: product)),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LatinText(
                      (product.brand ?? '').toUpperCase(),
                      maxLines: 1,
                      style: text.labelSmall!.copyWith(fontSize: 10, letterSpacing: 1.8, color: colors.mutedText),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium!.copyWith(fontWeight: FontWeight.w500, height: 1.5, color: colors.heading),
                    ),
                    if (product.showRating) ...[
                      const SizedBox(height: 4),
                      RatingSummary(rating: product.rating!, count: product.reviewCount),
                    ],
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(child: _Price(product: product)),
                        const SizedBox(width: 8),
                        _QuickAdd(product: product, image: image),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Price extends StatelessWidget {
  const _Price({required this.product});

  final ProductCard product;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final small = Theme.of(context).textTheme.labelSmall!.copyWith(color: colors.mutedText);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (product.hasManyVariants) Text(LocaleKeys.web_product_from.tr(), style: small),
        if (product.price != null)
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: PriceText(product.price!, size: 15, weight: FontWeight.w600, compareAt: product.compareAtPrice),
          ),
        if (!product.inStock)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(LocaleKeys.web_product_outOfStock.tr(), style: small.copyWith(color: colors.danger)),
          ),
      ],
    );
  }
}

/// The website's `QuickAdd`: one of the default variant.
class _QuickAdd extends StatelessWidget {
  const _QuickAdd({required this.product, required this.image});

  final ProductCard product;
  final Widget image;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final variant = product.defaultVariantId;
    final unavailable = !product.inStock || variant == null;
    final busy = context.select<CartCubit, bool>((c) => variant != null && c.state.adding.contains(variant));
    return Semantics(
      button: true,
      enabled: !unavailable,
      label: unavailable ? LocaleKeys.web_product_outOfStock.tr() : LocaleKeys.web_actions_addToCart.tr(),
      excludeSemantics: true,
      child: Builder(
        builder: (buttonContext) => SizedBox.square(
          dimension: 36,
          child: OutlinedButton(
            onPressed: unavailable || busy
                ? null
                : () => addToCart(
                    context,
                    variantId: variant,
                    imageContext: _imageContext(buttonContext) ?? buttonContext,
                    flyingImage: image,
                  ),
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size.square(36),
              side: BorderSide(color: colors.heading.withValues(alpha: 0.12)),
              backgroundColor: colors.page,
              foregroundColor: colors.heading,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSize.radiusMd)),
            ),
            child: busy ? const ButtonSpinner(size: 14) : const Icon(LucideIcons.plus, size: 16),
          ),
        ),
      ),
    );
  }

  /// The card's image box, so the flight starts from the photo, not the button.
  BuildContext? _imageContext(BuildContext context) {
    BuildContext? found;
    context.visitAncestorElements((element) {
      if (element.widget is ProductCardTile) {
        void visit(Element e) {
          if (found != null) return;
          if (e.widget is Hero) {
            found = e;
            return;
          }
          e.visitChildren(visit);
        }

        element.visitChildren(visit);
        return false;
      }
      return true;
    });
    return found;
  }
}
