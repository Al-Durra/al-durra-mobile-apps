import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../config/language/locale_keys.g.dart';
import '../../cubit/product_cubit.dart';
import '../../data/models/catalog_models.dart';
import '../../data/repositories/catalog_repository.dart';

/// Write or edit a review (`PUT /products/{slug}/review`). Staff approve it
/// before it shows; once approved it is locked.
class ReviewSheet extends StatefulWidget {
  const ReviewSheet({super.key, required this.product, this.onSaved});

  final ProductDetail product;
  final ValueChanged<MyReview>? onSaved;

  /// From the product page: the page's cubit learns the new review.
  static Future<void> open(BuildContext context, {required ProductDetail product}) {
    final cubit = context.read<ProductCubit>();
    return SheetScaffold.show<void>(
      context,
      builder: (_) => ReviewSheet(product: product, onSaved: cubit.reviewSaved),
    );
  }

  /// From an order: no product page behind it.
  static Future<void> openFor(BuildContext context, {required String slug, required String name}) =>
      SheetScaffold.show<void>(
        context,
        builder: (_) => ReviewSheet(
          product: ProductDetail(id: 0, slug: slug, sku: '', name: name),
        ),
      );

  @override
  State<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<ReviewSheet> {
  late int _rating = widget.product.reviewForm?.mine?.rating ?? 0;
  late final _title = TextEditingController(text: widget.product.reviewForm?.mine?.title);
  late final _body = TextEditingController(text: widget.product.reviewForm?.mine?.body);
  final _repo = CatalogRepository();
  bool _busy = false;
  Map<String, String> _errors = const {};

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Map<String, String> _check() => {
    if (_rating < 1) 'rating': LocaleKeys.web_product_reviewErrors_rating,
    if (_title.text.trim().length < 2 || _title.text.trim().length > 120)
      'title': LocaleKeys.web_product_reviewErrors_title,
    if (_body.text.trim().length < 10) 'body': LocaleKeys.web_product_reviewErrors_body,
  };

  Future<void> _submit() async {
    if (_busy) return;
    final errors = _check();
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;
    setState(() => _busy = true);
    final result = await _repo.saveReview(
      widget.product.slug,
      rating: _rating,
      title: _title.text.trim(),
      body: _body.text.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    result.when(
      (review) {
        widget.onSaved?.call(review);
        Navigator.pop(context);
        MessageUtils.showSnackBar(LocaleKeys.web_product_reviewSent, type: MessageType.success);
      },
      (failure) {
        if (failure is ValidationFailure) {
          setState(
            () => _errors = {
              for (final field in const ['rating', 'title', 'body'])
                if (failure.fieldError(field) != null) field: 'web.product.reviewErrors.$field',
            },
          );
          return;
        }
        MessageUtils.showFailure(failure);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final editing = widget.product.reviewForm?.mine != null;
    return SheetScaffold(
      title: editing ? LocaleKeys.web_product_reviewEditTitle.tr() : LocaleKeys.web_product_reviewWriteTitle.tr(),
      busy: _busy,
      footer: DurraButton(
        label: LocaleKeys.web_product_reviewSubmit.tr(),
        expand: true,
        busy: _busy,
        onPressed: _submit,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.product.name, style: text.titleSmall!.copyWith(color: colors.mutedText)),
          const SizedBox(height: 16),
          Text(LocaleKeys.web_product_reviewRating.tr(), style: text.labelLarge),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: '$i',
                  onPressed: _busy
                      ? null
                      : () {
                          Haptics.selection();
                          setState(() => _rating = i);
                        },
                  icon: AnimatedScale(
                    scale: i <= _rating ? 1.08 : 1,
                    duration: AppMotion.of(context, AppMotion.quick),
                    curve: AppMotion.overshoot,
                    child: Icon(
                      i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 32,
                      color: i <= _rating ? colors.accent : colors.border,
                    ),
                  ),
                ),
            ],
          ),
          if (_errors['rating'] != null)
            Text(_errors['rating']!.tr(), style: text.labelSmall!.copyWith(color: colors.danger)),
          const SizedBox(height: 12),
          DurraField(
            label: LocaleKeys.web_product_reviewTitleLabel.tr(),
            controller: _title,
            enabled: !_busy,
            maxLength: 120,
            errorText: _errors['title']?.tr(),
          ),
          const SizedBox(height: 12),
          DurraField(
            label: LocaleKeys.web_product_reviewBodyLabel.tr(),
            controller: _body,
            enabled: !_busy,
            maxLines: 5,
            maxLength: 2000,
            errorText: _errors['body']?.tr(),
          ),
        ],
      ),
    );
  }
}
