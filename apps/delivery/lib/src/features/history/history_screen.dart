import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/language/locale_keys.g.dart';
import '../../core/shared/cubits/paged/paged_cubit.dart';
import '../orders/presentation/widgets/order_widgets.dart';
import 'history_repository.dart';

/// Orders this driver moved, newest first. No customer details (BUILD-PLAN §8.2).
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PagedCubit<HistoryEntry>(HistoryRepository().page)..load(),
    child: const _HistoryView(),
  );
}

class _HistoryView extends StatelessWidget {
  const _HistoryView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final cubit = context.read<PagedCubit<HistoryEntry>>();
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(title: Text(LocaleKeys.app_history_title.tr())),
      body: BlocBuilder<PagedCubit<HistoryEntry>, PagedState<HistoryEntry>>(
        builder: (context, state) {
          if (state.status == BaseStatus.error) {
            return LoadFailedState(message: state.errorMessage, onRetry: cubit.load);
          }
          if (state.status == BaseStatus.empty) {
            return DurraRefresh(
              onRefresh: () => cubit.load(silent: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 80),
                  EmptyState(
                    icon: LucideIcons.history,
                    title: LocaleKeys.app_history_emptyTitle.tr(),
                    message: LocaleKeys.app_history_emptyBody.tr(),
                  ),
                ],
              ),
            );
          }
          final loading = state.status == BaseStatus.loading || state.status == BaseStatus.initial;
          final items = loading ? List.filled(6, HistoryEntry.placeholder) : state.items;
          return DurraRefresh(
            onRefresh: () => cubit.load(silent: true),
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.extentAfter < 400) cubit.loadMore();
                return false;
              },
              child: Skeletonizer(
                enabled: loading,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSize.gutter),
                  itemCount: items.length + 2,
                  separatorBuilder: (_, i) => SizedBox(height: i == 0 ? 4 : 10),
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return Text(
                        LocaleKeys.app_history_subtitle.tr(),
                        style: Theme.of(context).textTheme.bodySmall!.copyWith(color: colors.mutedText),
                      );
                    }
                    if (i == items.length + 1) {
                      return state.loadingMore
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(child: ButtonSpinner()),
                            )
                          : const SizedBox(height: 8);
                    }
                    return Reveal.indexed(
                      i,
                      enabled: !loading,
                      child: _HistoryTile(entry: items[i - 1]),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry});

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final locale = context.locale.languageCode;
    final delivered = entry.result == 'delivered';
    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.tint(delivered ? colors.success : colors.warning),
                  borderRadius: BorderRadius.circular(AppSize.radiusMd),
                ),
                child: Icon(
                  delivered ? LucideIcons.packageCheck : LucideIcons.packageX,
                  size: 18,
                  color: delivered ? colors.success : colors.warning,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LatinText(
                      entry.reference,
                      style: AppText.latin(13, weight: FontWeight.w600, color: colors.heading, letterSpacing: 0.4),
                    ),
                    if (entry.at != null)
                      Text(
                        StoreDate.dateTime(entry.at!, locale),
                        style: AppText.latin(12, color: colors.mutedText).copyWith(fontFamily: AppFonts.body),
                      ),
                  ],
                ),
              ),
              DriverStatusBadge(entry.result),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: colors.border),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('${LocaleKeys.app_history_total.tr()} ', style: text.bodySmall!.copyWith(color: colors.mutedText)),
              PriceText(entry.total, size: 13),
              const SizedBox(width: 8),
              DurraBadge('web.paymentMethods.${entry.paymentMethod}'.tr()),
              const Spacer(),
              if (entry.cashCollected != null) ...[
                Icon(LucideIcons.banknote, size: 15, color: colors.accent),
                const SizedBox(width: 4),
                PriceText(entry.cashCollected!, size: 13, color: colors.brand),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
