import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../config/language/locale_keys.g.dart';
import '../core/widgets/cart_flight.dart';
import '../features/account/presentation/account_screen.dart';
import '../features/cart/cubit/cart_cubit.dart';
import '../features/cart/presentation/cart_screen.dart';
import '../features/catalog/presentation/home/home_screen.dart';
import '../features/catalog/presentation/listing/listing_screen.dart';
import '../features/wishlist/presentation/wishlist_screen.dart';
import 'shell_tabs.dart';

/// Five tabs (BUILD-PLAN §7.1). Each tab is built the first time it is
/// opened and then kept, so scroll positions survive switching.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with SingleTickerProviderStateMixin {
  final Set<ShellTab> _built = {ShellTab.home};
  late final AnimationController _fade = AnimationController(vsync: this, duration: AppMotion.quick, value: 1);

  @override
  void initState() {
    super.initState();
    ShellTabs.current
      ..value = ShellTab.home
      ..addListener(_onTab);
    CartFlight.shellTarget = ShellTabs.cartIconKey;
  }

  @override
  void dispose() {
    ShellTabs.current.removeListener(_onTab);
    _fade.dispose();
    super.dispose();
  }

  void _onTab() {
    final tab = ShellTabs.current.value;
    setState(() => _built.add(tab));
    if (!AppMotion.reduced(context)) _fade.forward(from: 0);
  }

  Widget _page(ShellTab tab) => switch (tab) {
    ShellTab.home => const HomeScreen(),
    ShellTab.shop => const ListingScreen.shop(),
    ShellTab.cart => const CartScreen(),
    ShellTab.wishlist => const WishlistScreen(),
    ShellTab.account => const AccountScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final current = ShellTabs.current.value;
    return PopScope(
      // Back on another tab returns home first, like the website's logo.
      canPop: current == ShellTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ShellTabs.select(ShellTab.home);
      },
      child: Scaffold(
        body: FadeTransition(
          opacity: CurvedAnimation(parent: _fade, curve: Curves.easeOut),
          child: IndexedStack(
            index: current.index,
            children: [
              for (final tab in ShellTab.values)
                _built.contains(tab) ? TickerMode(enabled: tab == current, child: _page(tab)) : const SizedBox.shrink(),
            ],
          ),
        ),
        bottomNavigationBar: ValueListenableBuilder<int?>(
          valueListenable: CartFlight.held,
          builder: (context, held, _) {
            final count = context.select<CartCubit, int>((c) => c.state.count);
            return DurraNavBar(
              index: current.index,
              onSelect: (i) {
                Haptics.selection();
                ShellTabs.select(ShellTab.values[i]);
              },
              items: [
                DurraNavItem(icon: LucideIcons.house, label: LocaleKeys.app_tabs_home.tr()),
                DurraNavItem(icon: LucideIcons.store, label: LocaleKeys.app_tabs_shop.tr()),
                DurraNavItem(
                  icon: LucideIcons.shoppingBag,
                  label: LocaleKeys.app_tabs_cart.tr(),
                  badge: held ?? count,
                  badgeKey: ShellTabs.cartIconKey,
                ),
                DurraNavItem(icon: LucideIcons.heart, label: LocaleKeys.app_tabs_wishlist.tr()),
                DurraNavItem(icon: LucideIcons.user, label: LocaleKeys.app_tabs_account.tr()),
              ],
            );
          },
        ),
      ),
    );
  }
}
