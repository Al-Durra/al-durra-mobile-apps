import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../config/language/locale_keys.g.dart';
import '../core/di/service_locator.dart';
import '../core/push/push_coordinator.dart';
import '../features/cash/cash_screen.dart';
import '../features/history/history_screen.dart';
import '../features/orders/cubit/active_orders_cubit.dart';
import '../features/orders/presentation/orders_screen.dart';
import '../features/profile/profile_screen.dart';

enum DriverTab { orders, history, cash, profile }

/// Four tabs (BUILD-PLAN §8.1). History and cash load fresh each time they
/// are opened; the orders tab stays alive.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with SingleTickerProviderStateMixin {
  DriverTab _tab = DriverTab.orders;
  late final AnimationController _fade = AnimationController(vsync: this, duration: AppMotion.quick, value: 1);

  @override
  void initState() {
    super.initState();
    // A push that launched the app, and the one-time permission ask.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && getIt.isRegistered<PushCoordinator>()) getIt<PushCoordinator>().afterSignIn(context);
    });
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  void _select(int i) {
    final tab = DriverTab.values[i];
    if (tab == _tab) return;
    Haptics.selection();
    setState(() => _tab = tab);
    if (!AppMotion.reduced(context)) _fade.forward(from: 0);
  }

  Widget _page(DriverTab tab) => switch (tab) {
    DriverTab.orders => const OrdersScreen(),
    DriverTab.history => const HistoryScreen(),
    DriverTab.cash => const CashScreen(),
    DriverTab.profile => const ProfileScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final active = context.select((ActiveOrdersCubit c) => c.state.orders.length);
    return PopScope(
      canPop: _tab == DriverTab.orders,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(DriverTab.orders.index);
      },
      child: Scaffold(
        body: FadeTransition(
          opacity: CurvedAnimation(parent: _fade, curve: Curves.easeOut),
          child: IndexedStack(
            index: _tab == DriverTab.orders ? 0 : 1,
            children: [
              TickerMode(enabled: _tab == DriverTab.orders, child: const OrdersScreen()),
              if (_tab == DriverTab.orders)
                const SizedBox.shrink()
              else
                KeyedSubtree(key: ValueKey(_tab), child: _page(_tab)),
            ],
          ),
        ),
        bottomNavigationBar: DurraNavBar(
          index: _tab.index,
          onSelect: _select,
          items: [
            DurraNavItem(icon: LucideIcons.listTodo, label: LocaleKeys.app_tabs_orders.tr(), badge: active),
            DurraNavItem(icon: LucideIcons.history, label: LocaleKeys.app_tabs_history.tr()),
            DurraNavItem(icon: LucideIcons.wallet, label: LocaleKeys.app_tabs_cash.tr()),
            DurraNavItem(icon: LucideIcons.user, label: LocaleKeys.app_tabs_profile.tr()),
          ],
        ),
      ),
    );
  }
}
