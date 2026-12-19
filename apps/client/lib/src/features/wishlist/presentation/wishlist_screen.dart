import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/shell_tabs.dart';
import '../../../config/language/locale_keys.g.dart';
import '../../../core/shared/cubits/session/session_cubit.dart';
import '../../../core/widgets/product_grid.dart';
import '../../auth/presentation/sign_in_screen.dart';
import '../cubit/wishlist_cubit.dart';

/// The website's wishlist (wishlist/index.tsx).
class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(automaticallyImplyLeading: false, title: Text(LocaleKeys.web_wishlist_title.tr())),
      body: BlocBuilder<WishlistCubit, WishlistState>(
        buildWhen: (a, b) => a.status != b.status || a.items != b.items,
        builder: (context, state) {
          final cubit = context.read<WishlistCubit>();
          final signedIn = context.select<SessionCubit, bool>((c) => c.state.isSignedIn);
          if (state.status.isError && state.items.isEmpty) {
            return LoadFailedState(message: state.errorMessage, onRetry: cubit.load);
          }
          return DurraRefresh(
            onRefresh: () => cubit.load(silent: true),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(AppSize.gutter, 4, AppSize.gutter, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(LocaleKeys.web_wishlist_description.tr(), style: text.bodySmall),
                        if (state.status.isSuccess) ...[
                          const SizedBox(height: 4),
                          Text(
                            LocaleKeys.web_wishlist_count.tr(namedArgs: {'count': Money.number(state.items.length)}),
                            style: text.labelMedium!.copyWith(color: colors.brand),
                          ),
                        ],
                        if (!signedIn) ...[
                          const SizedBox(height: 12),
                          InkWell(
                            borderRadius: BorderRadius.circular(AppSize.radiusLg),
                            onTap: () => Go.to(const SignInScreen()),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: colors.accentSoft,
                                borderRadius: BorderRadius.circular(AppSize.radiusLg),
                                border: Border.all(color: colors.accentLine.withValues(alpha: 0.7)),
                              ),
                              child: Row(
                                children: [
                                  Icon(LucideIcons.cloud, size: 18, color: colors.brand),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      LocaleKeys.app_wishlist_signInHint.tr(),
                                      style: text.bodySmall!.copyWith(color: colors.heading),
                                    ),
                                  ),
                                  Icon(LucideIcons.chevronRight, size: 16, color: colors.brand).mirrored(context),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                switch (state.status) {
                  BaseStatus.initial || BaseStatus.loading => const SliverProductGridSkeleton(count: 4),
                  _ when state.items.isEmpty => SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: LucideIcons.heart,
                      message: LocaleKeys.web_wishlist_empty.tr(),
                      actionLabel: LocaleKeys.web_wishlist_browse.tr(),
                      onAction: () => ShellTabs.select(ShellTab.shop),
                    ),
                  ),
                  _ => SliverProductGrid(products: state.items, heroScope: 'wishlist'),
                },
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          );
        },
      ),
    );
  }
}
