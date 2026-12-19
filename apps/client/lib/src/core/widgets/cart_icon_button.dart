import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell_tabs.dart';
import '../../config/language/locale_keys.g.dart';
import '../../features/cart/cubit/cart_cubit.dart';
import 'cart_flight.dart';

/// The cart in a pushed screen's app bar: a flight target with the count.
class CartIconButton extends StatelessWidget {
  const CartIconButton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final count = context.select<CartCubit, int>((c) => c.state.count);
    return ValueListenableBuilder<int?>(
      valueListenable: CartFlight.held,
      builder: (context, held, _) {
        final shown = held ?? count;
        return IconButton(
          tooltip: LocaleKeys.web_actions_cart.tr(),
          onPressed: () {
            Go.popToFirst();
            ShellTabs.select(ShellTab.cart);
          },
          icon: CartFlightTarget(
            child: Badge(
              isLabelVisible: shown > 0,
              backgroundColor: colors.accent,
              textColor: colors.onAccent,
              label: Text(Money.number(shown)),
              child: const Icon(LucideIcons.shoppingBag, size: 22),
            ),
          ),
        );
      },
    );
  }
}
