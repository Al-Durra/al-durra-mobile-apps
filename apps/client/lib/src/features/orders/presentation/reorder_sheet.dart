import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../app/shell_tabs.dart';
import '../../../config/language/locale_keys.g.dart';
import '../../cart/data/models/cart_model.dart';

/// After "Order again": what went back into the cart and what could not.
class ReorderSheet extends StatelessWidget {
  const ReorderSheet({super.key, required this.result});

  final ReorderResult result;

  static Future<void> show(BuildContext context, {required ReorderResult result}) =>
      SheetScaffold.show<void>(context, builder: (_) => ReorderSheet(result: result));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final nothing = result.added == 0;
    return SheetScaffold(
      title: nothing ? LocaleKeys.web_order_reorder.tr() : LocaleKeys.app_orders_reorderTitle.tr(),
      footer: Row(
        children: [
          Expanded(
            child: DurraButton(
              label: LocaleKeys.app_orders_keepShopping.tr(),
              variant: DurraButtonVariant.outline,
              onPressed: () => Navigator.pop(context),
            ),
          ),
          if (!nothing) ...[
            const SizedBox(width: 10),
            Expanded(
              child: DurraButton(
                label: LocaleKeys.app_orders_goToCart.tr(),
                trailingIcon: LucideIcons.arrowRight,
                onPressed: () {
                  ShellTabs.select(ShellTab.cart);
                  Go.popToFirst();
                },
              ),
            ),
          ],
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: nothing ? colors.danger.withValues(alpha: 0.1) : colors.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  nothing ? LucideIcons.packageX : LucideIcons.shoppingBag,
                  color: nothing ? colors.danger : colors.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  nothing
                      ? LocaleKeys.web_order_reorderNothing.tr()
                      : result.skipped.isEmpty
                      ? LocaleKeys.web_order_reordered.tr()
                      : LocaleKeys.app_orders_reorderAdded.tr(),
                  style: text.bodyMedium!.copyWith(color: colors.heading, height: 1.6),
                ),
              ),
            ],
          ),
          if (result.skipped.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(LocaleKeys.app_orders_reorderSkipped.tr(), style: text.labelMedium!.copyWith(color: colors.mutedText)),
            const SizedBox(height: 6),
            for (final name in result.skipped)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(LucideIcons.circleSlash, size: 15, color: colors.mutedText),
                    const SizedBox(width: 8),
                    Expanded(child: Text(name, style: text.bodyMedium)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
