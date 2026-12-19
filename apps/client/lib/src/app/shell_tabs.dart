import 'package:material_ui/material_ui.dart';

/// The bottom bar's tabs, reachable from anywhere ("Go to cart" after a reorder).
enum ShellTab { home, shop, cart, wishlist, account }

abstract final class ShellTabs {
  static final current = ValueNotifier<ShellTab>(ShellTab.home);

  /// Where an add-to-cart flight lands.
  static final cartIconKey = GlobalKey(debugLabel: 'cart-tab-icon');

  static void select(ShellTab tab) => current.value = tab;
}
