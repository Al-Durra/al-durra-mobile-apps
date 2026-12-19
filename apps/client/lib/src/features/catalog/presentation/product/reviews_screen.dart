import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../../config/language/locale_keys.g.dart';
import '../../../../core/widgets/rating_stars.dart';
import '../../data/models/catalog_models.dart';
import '../../data/repositories/catalog_repository.dart';

/// Every approved review, paged.
class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key, required this.slug, required this.name});

  final String slug;
  final String name;

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  final _repo = CatalogRepository();
  final List<Review> _items = [];
  BaseStatus _status = BaseStatus.loading;
  bool _hasMore = false;
  bool _loadingMore = false;
  int _page = 1;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    if (more && (_loadingMore || !_hasMore)) return;
    setState(() => more ? _loadingMore = true : _status = BaseStatus.loading);
    final result = await _repo.reviews(widget.slug, page: more ? _page + 1 : 1);
    if (!mounted) return;
    setState(() {
      _loadingMore = false;
      result.when(
        (page) {
          if (!more) _items.clear();
          _items.addAll(page.items);
          _page = page.currentPage;
          _hasMore = page.hasMore;
          _status = _items.isEmpty ? BaseStatus.empty : BaseStatus.success;
        },
        (failure) {
          if (!more) _status = BaseStatus.error;
          _error = failure;
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(LocaleKeys.app_product_allReviews.tr())),
      body: switch (_status) {
        BaseStatus.error => LoadFailedState(message: _error, onRetry: _load),
        BaseStatus.empty => EmptyState(
          icon: LucideIcons.messageSquare,
          message: LocaleKeys.web_product_reviewsEmpty.tr(),
        ),
        _ => NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.extentAfter < 400) _load(more: true);
            return false;
          },
          child: DurraRefresh(
            onRefresh: _load,
            child: Skeletonizer(
              enabled: _status.isLoading,
              child: ListView.builder(
                padding: const EdgeInsets.all(AppSize.gutter),
                itemCount: _status.isLoading ? 5 : _items.length + (_hasMore ? 1 : 0),
                itemBuilder: (context, i) {
                  if (_status.isLoading) return const ReviewTile(review: Review.placeholder);
                  if (i == _items.length) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: DurraLoader(size: 24)),
                    );
                  }
                  return Reveal.indexed(i % 8, child: ReviewTile(review: _items[i]));
                },
              ),
            ),
          ),
        ),
      },
    );
  }
}

/// One review (website product-reviews.tsx).
class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final locale = context.locale.languageCode;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              RatingStars(rating: review.rating.toDouble()),
              const Spacer(),
              if (review.createdAt != null)
                Text(
                  StoreDate.date(review.createdAt!, locale),
                  style: text.labelSmall!.copyWith(color: colors.mutedText),
                ),
            ],
          ),
          if (review.title.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(review.title, style: text.titleSmall!.copyWith(color: colors.heading)),
          ],
          const SizedBox(height: 4),
          Text(review.body, style: text.bodyMedium!.copyWith(color: colors.mutedText, height: 1.7)),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                review.author ?? LocaleKeys.web_product_reviewAnonymous.tr(),
                style: text.labelMedium!.copyWith(color: colors.heading),
              ),
              if (review.verified) ...[
                const SizedBox(width: 8),
                Icon(LucideIcons.badgeCheck, size: 14, color: colors.success),
                const SizedBox(width: 4),
                Text(
                  LocaleKeys.web_product_reviewVerified.tr(),
                  style: text.labelSmall!.copyWith(color: colors.success),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
