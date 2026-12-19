import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../config/language/locale_keys.g.dart';
import '../../../../config/res/constants_manager.dart';
import '../../../../core/shared/cubits/session/session_cubit.dart';
import '../../../../core/shared/cubits/settings/settings_cubit.dart';
import '../../../../core/shared/models/product_card.dart';
import '../../../../core/widgets/cart_actions.dart';
import '../../../../core/widgets/cart_icon_button.dart';
import '../../../../core/widgets/rating_stars.dart';
import '../../../../core/widgets/wishlist_heart.dart';
import '../../../auth/presentation/sign_in_screen.dart';
import '../../../cart/cubit/cart_cubit.dart';
import '../../cubit/product_cubit.dart';
import '../../data/models/catalog_models.dart';
import 'product_gallery.dart';
import 'review_sheet.dart';
import 'reviews_screen.dart';

/// The website's product page (product/show.tsx + ProductPurchase).
class ProductScreen extends StatelessWidget {
  const ProductScreen({super.key, required this.slug, this.preview, this.heroTag});

  final String slug;

  /// The tapped card: the page draws it at once while the rest loads.
  final ProductCard? preview;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          ProductCubit(slug: slug, preview: preview == null ? null : ProductDetail.fromCard(preview!))..load(),
      child: MultiBlocListener(
        listeners: [
          BlocListener<SettingsCubit, SettingsState>(
            listenWhen: (a, b) => a.locale != b.locale,
            listener: (context, _) => context.read<ProductCubit>().load(silent: true),
          ),
          // Signing in brings the review form.
          BlocListener<SessionCubit, SessionState>(
            listenWhen: (a, b) => a.status != b.status,
            listener: (context, _) => context.read<ProductCubit>().load(silent: true),
          ),
        ],
        child: _ProductView(heroTag: heroTag, preview: preview),
      ),
    );
  }
}

class _ProductView extends StatefulWidget {
  const _ProductView({required this.heroTag, required this.preview});

  final String? heroTag;
  final ProductCard? preview;

  @override
  State<_ProductView> createState() => _ProductViewState();
}

class _ProductViewState extends State<_ProductView> {
  final _reviewsKey = GlobalKey();
  final _galleryKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return BlocBuilder<ProductCubit, ProductState>(
      builder: (context, state) {
        final product = state.product;
        if (product == null || (state.status.isError && !state.isLoaded)) {
          return Scaffold(
            appBar: AppBar(actions: const [CartIconButton()]),
            body: state.notFound
                ? EmptyState(
                    icon: LucideIcons.packageX,
                    title: LocaleKeys.app_common_notFoundTitle.tr(),
                    message: LocaleKeys.app_common_notFoundBody.tr(),
                    actionLabel: LocaleKeys.app_common_backHome.tr(),
                    onAction: Go.popToFirst,
                  )
                : state.status.isError
                ? LoadFailedState(message: state.errorMessage, onRetry: context.read<ProductCubit>().load)
                : const Center(child: DurraLoader()),
          );
        }
        final loading = !state.isLoaded;
        final card = widget.preview ?? _cardOf(product, state.variant);
        return Scaffold(
          backgroundColor: colors.page,
          bottomNavigationBar: _BuyBar(state: state, card: card, galleryKey: _galleryKey),
          body: DurraRefresh(
            onRefresh: () => context.read<ProductCubit>().load(silent: true),
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  expandedHeight: MediaQuery.sizeOf(context).width.clamp(0, 520) * 0.92,
                  backgroundColor: colors.page,
                  surfaceTintColor: Colors.transparent,
                  actions: [
                    if (state.isLoaded) WishlistHeart(product: card),
                    const CartIconButton(),
                    const SizedBox(width: 4),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    collapseMode: CollapseMode.parallax,
                    background: KeyedSubtree(
                      key: _galleryKey,
                      child: ProductGallery(product: product, heroTag: widget.heroTag),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Skeletonizer(
                    enabled: loading,
                    child: _Details(
                      state: state,
                      onRatingTap: () {
                        final target = _reviewsKey.currentContext;
                        if (target != null) {
                          Scrollable.ensureVisible(target, duration: AppMotion.of(context, AppMotion.deliberate));
                        }
                      },
                    ),
                  ),
                ),
                if (state.isLoaded) ...[
                  SliverToBoxAdapter(child: _Overview(product: product)),
                  if (product.specs.isNotEmpty) SliverToBoxAdapter(child: _Specs(specs: product.specs)),
                  SliverToBoxAdapter(
                    child: _Reviews(key: _reviewsKey, state: state),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        );
      },
    );
  }

  /// A card for the heart and the flight when the page wasn't opened from a card (a push, a link).
  ProductCard _cardOf(ProductDetail p, ProductVariant? v) => ProductCard(
    id: p.id,
    slug: p.slug,
    name: p.name,
    brand: p.brandName,
    art: p.art,
    artTone: p.artTone,
    image: p.images.isEmpty ? null : p.images.first,
    price: v?.price,
    compareAtPrice: v?.compareAtPrice,
    defaultVariantId: v?.id,
    hasManyVariants: p.variants.length > 1,
    inStock: p.inStock,
    rating: p.rating,
    reviewCount: p.reviewCount,
  );
}

class _Details extends StatelessWidget {
  const _Details({required this.state, required this.onRatingTap});

  final ProductState state;
  final VoidCallback onRatingTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final product = state.product!;
    final variant = state.variant;
    final badges = [
      if (product.badges.contains('new')) DurraBadge(LocaleKeys.web_product_new.tr(), tone: BadgeTone.gold),
      if (product.badges.contains('bestseller'))
        DurraBadge(LocaleKeys.web_product_bestseller.tr(), tone: BadgeTone.gold),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 16, AppSize.gutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (product.brandName != null)
                Flexible(
                  child: LatinText(
                    product.brandName!.toUpperCase(),
                    style: text.labelSmall!.copyWith(
                      letterSpacing: 2.2,
                      color: colors.brand,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              for (final b in badges) Padding(padding: const EdgeInsetsDirectional.only(start: 8), child: b),
            ],
          ),
          const SizedBox(height: 8),
          Text(product.name, style: AppText.display(24, color: colors.heading, height: 1.35)),
          if (product.tagline.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(product.tagline, style: text.bodyMedium!.copyWith(color: colors.mutedText)),
          ],
          if (product.rating != null && product.reviewCount > 0) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: onRatingTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: RatingSummary(rating: product.rating!, count: product.reviewCount, compact: false),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Divider(color: colors.border, height: 1),
          const SizedBox(height: 18),
          if (variant != null) _PriceRow(variant: variant),
          if (product.variants.length > 1) ...[
            const SizedBox(height: 20),
            Text(
              LocaleKeys.web_product_option.tr(),
              style: text.labelLarge!.copyWith(color: colors.heading.withValues(alpha: 0.8)),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in product.variants)
                  _VariantChip(variant: option, selected: option.id == variant?.id),
              ],
            ),
          ],
          const SizedBox(height: 22),
          Divider(color: colors.border, height: 1),
          const SizedBox(height: 16),
          _Note(icon: LucideIcons.truck, text: LocaleKeys.web_product_deliveryNote.tr()),
          if (product.warrantyMonths != null)
            _Note(
              icon: LucideIcons.shieldCheck,
              text: LocaleKeys.web_product_warranty.tr(namedArgs: {'months': '${product.warrantyMonths}'}),
            ),
          _Note(icon: LucideIcons.rotateCcw, text: LocaleKeys.web_product_returnsNote.tr()),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({required this.variant});

  final ProductVariant variant;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final small = Theme.of(context).textTheme.labelMedium!;
    final (String label, Color color) = variant.stock == 0
        ? (LocaleKeys.web_product_outOfStock.tr(), colors.danger)
        : variant.stock <= ConstantManager.lowStock
        ? (LocaleKeys.web_product_lowStock.tr(namedArgs: {'count': '${variant.stock}'}), colors.warning)
        : (LocaleKeys.web_product_inStock.tr(), colors.success);
    return AnimatedSwitcher(
      duration: AppMotion.of(context, AppMotion.quick),
      child: Wrap(
        key: ValueKey(variant.id),
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 12,
        runSpacing: 4,
        children: [
          PriceText(variant.price, size: 26, weight: FontWeight.w600, compareAt: variant.compareAtPrice),
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Text(label, style: small.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

class _VariantChip extends StatelessWidget {
  const _VariantChip({required this.variant, required this.selected});

  final ProductVariant variant;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final scheme = Theme.of(context).colorScheme;
    final soldOut = !variant.inStock;
    return Semantics(
      selected: selected,
      button: true,
      enabled: !soldOut,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.quick),
        height: 40,
        decoration: BoxDecoration(
          color: selected ? scheme.primary : colors.surface,
          borderRadius: BorderRadius.circular(AppSize.radiusMd),
          border: Border.all(color: selected ? scheme.primary : colors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSize.radiusMd),
          onTap: soldOut
              ? null
              : () {
                  Haptics.selection();
                  context.read<ProductCubit>().selectVariant(variant.id);
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              widthFactor: 1,
              child: Text(
                variant.label,
                style: Theme.of(context).textTheme.labelLarge!.copyWith(
                  color: selected ? scheme.onPrimary : (soldOut ? colors.mutedText : colors.heading),
                  decoration: soldOut ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: colors.brand),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall!.copyWith(height: 1.6))),
        ],
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.product});

  final ProductDetail product;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 20, AppSize.gutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(LocaleKeys.web_product_overview.tr(), style: AppText.display(19, color: colors.heading)),
          const SizedBox(height: 10),
          Text(product.description, style: text.bodyMedium!.copyWith(color: colors.mutedText, height: 1.9)),
          const SizedBox(height: 10),
          LatinText(
            '${LocaleKeys.web_product_sku.tr()} ${product.sku}',
            style: text.labelSmall!.copyWith(letterSpacing: 1.6, color: colors.mutedText),
          ),
        ],
      ),
    );
  }
}

class _Specs extends StatelessWidget {
  const _Specs({required this.specs});

  final List<ProductSpec> specs;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 28, AppSize.gutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(LocaleKeys.web_product_specifications.tr(), style: AppText.display(19, color: colors.heading)),
          const SizedBox(height: 10),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.symmetric(horizontal: BorderSide(color: colors.border)),
            ),
            child: Column(
              children: [
                for (var i = 0; i < specs.length; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: i == 0 ? null : Border(top: BorderSide(color: colors.border)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 120,
                          child: Text(specs[i].key, style: text.bodySmall!.copyWith(color: colors.mutedText)),
                        ),
                        Expanded(
                          child: Text(specs[i].value, style: text.bodyMedium!.copyWith(color: colors.heading)),
                        ),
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

class _Reviews extends StatelessWidget {
  const _Reviews({super.key, required this.state});

  final ProductState state;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final product = state.product!;
    final signedIn = context.select<SessionCubit, bool>((c) => c.state.isSignedIn);
    final form = product.reviewForm;
    final mine = form?.mine;
    final shown = state.reviews.take(3).toList();

    Widget? action;
    String? note;
    if (!signedIn) {
      note = LocaleKeys.web_product_reviewSignIn.tr();
      action = DurraButton(
        label: LocaleKeys.web_auth_loginLink.tr(),
        variant: DurraButtonVariant.outline,
        size: DurraButtonSize.sm,
        onPressed: () => Go.to(const SignInScreen()),
      );
    } else if (mine != null) {
      note = switch (mine.status) {
        'approved' => LocaleKeys.web_product_reviewStatus_approved.tr(),
        'rejected' => LocaleKeys.web_product_reviewStatus_rejected.tr(),
        _ => LocaleKeys.web_product_reviewStatus_pending.tr(),
      };
      if (!mine.isApproved) {
        action = DurraButton(
          label: LocaleKeys.app_product_editReview.tr(),
          variant: DurraButtonVariant.outline,
          size: DurraButtonSize.sm,
          icon: LucideIcons.pencil,
          onPressed: () => ReviewSheet.open(context, product: product),
        );
      }
    } else if (form?.canWrite ?? false) {
      action = DurraButton(
        label: LocaleKeys.app_product_writeReview.tr(),
        variant: DurraButtonVariant.outline,
        size: DurraButtonSize.sm,
        icon: LucideIcons.penLine,
        onPressed: () => ReviewSheet.open(context, product: product),
      );
    } else {
      note = LocaleKeys.web_product_reviewNotReceived.tr();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 32, AppSize.gutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(LocaleKeys.web_product_reviewsTitle.tr(), style: AppText.display(19, color: colors.heading)),
          const SizedBox(height: 14),
          if (product.rating != null && product.reviewCount > 0)
            Row(
              children: [
                LatinText(
                  product.rating!.toStringAsFixed(1),
                  style: AppText.latin(34, weight: FontWeight.w600, color: colors.heading),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RatingStars(rating: product.rating!, size: 18),
                    const SizedBox(height: 2),
                    Text(
                      '${Money.number(product.reviewCount)} ${LocaleKeys.web_product_reviews.tr()}',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          if (note != null || action != null)
            Container(
              margin: const EdgeInsets.only(top: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(AppSize.radiusLg),
                border: Border.all(color: colors.accentLine.withValues(alpha: 0.7)),
              ),
              child: Row(
                children: [
                  if (note != null)
                    Expanded(
                      child: Text(note, style: text.bodySmall!.copyWith(color: colors.heading)),
                    ),
                  if (note == null) const Spacer(),
                  if (action != null) ...[const SizedBox(width: 10), action],
                ],
              ),
            ),
          const SizedBox(height: 8),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(LocaleKeys.app_product_noReviewsYet.tr(), style: text.bodySmall),
            )
          else ...[
            for (final review in shown) ReviewTile(review: review),
            if (state.reviewTotal > shown.length)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => Go.to(ReviewsScreen(slug: product.slug, name: product.name)),
                  child: Text(
                    LocaleKeys.app_product_seeAllReviews.tr(namedArgs: {'count': Money.number(state.reviewTotal)}),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// The sticky bottom bar: the quantity (capped at min(stock, 10)) and "Add to cart".
class _BuyBar extends StatelessWidget {
  const _BuyBar({required this.state, required this.card, required this.galleryKey});

  final ProductState state;
  final ProductCard card;
  final GlobalKey galleryKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final variant = state.variant;
    final soldOut = variant == null || !variant.inStock;
    final busy = context.select<CartCubit, bool>((c) => variant != null && c.state.adding.contains(variant.id));
    final cubit = context.read<ProductCubit>();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSize.gutter, 10, AppSize.gutter, 10),
          child: Row(
            children: [
              QuantityStepper(
                value: state.quantity,
                max: state.maxQuantity,
                enabled: state.isLoaded && !soldOut,
                onChanged: cubit.setQuantity,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DurraButton(
                  label: soldOut && state.isLoaded
                      ? LocaleKeys.web_product_outOfStock.tr()
                      : LocaleKeys.web_actions_addToCart.tr(),
                  icon: LucideIcons.shoppingBag,
                  size: DurraButtonSize.lg,
                  expand: true,
                  busy: busy,
                  onPressed: !state.isLoaded || soldOut
                      ? null
                      : () => addToCart(
                          context,
                          variantId: variant.id,
                          quantity: state.quantity,
                          imageContext: galleryKey.currentContext ?? context,
                          flyingImage: ProductImage(source: card.image, kind: card.art, tone: card.artTone),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// − n + in a bordered box (the website's quantity control). Digits stay Latin.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.max,
    required this.onChanged,
    this.enabled = true,
    this.min = 1,
    this.height = AppSize.buttonLg,
    this.busy = false,
  });

  final int value;
  final int min;
  final int max;
  final bool enabled;
  final bool busy;
  final double height;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget button(IconData icon, String label, int next, bool allowed) => SizedBox(
      width: 40,
      height: height,
      child: IconButton(
        tooltip: label,
        padding: EdgeInsets.zero,
        onPressed: enabled && allowed && !busy
            ? () {
                Haptics.selection();
                onChanged(next);
              }
            : null,
        icon: Icon(icon, size: 15),
      ),
    );
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSize.radiusMd),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(LucideIcons.minus, LocaleKeys.web_product_decrease.tr(), value - 1, value > min),
          SizedBox(
            width: 28,
            child: Center(
              child: busy
                  ? const ButtonSpinner(size: 14)
                  : AnimatedSwitcher(
                      duration: AppMotion.of(context, AppMotion.quick),
                      transitionBuilder: (child, a) => FadeTransition(
                        opacity: a,
                        child: SlideTransition(
                          position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a),
                          child: child,
                        ),
                      ),
                      child: LatinText(
                        '$value',
                        key: ValueKey(value),
                        style: AppText.latin(14, weight: FontWeight.w500, color: colors.heading),
                      ),
                    ),
            ),
          ),
          button(LucideIcons.plus, LocaleKeys.web_product_increase.tr(), value + 1, value < max),
        ],
      ),
    );
  }
}
