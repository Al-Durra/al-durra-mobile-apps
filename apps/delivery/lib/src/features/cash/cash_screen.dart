import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/language/locale_keys.g.dart';
import '../../core/shared/cubits/paged/paged_cubit.dart';
import '../orders/presentation/widgets/order_widgets.dart';
import 'cash_repository.dart';

/// Cash held now, and past settlements (BUILD-PLAN §8.2).
class CashCubit extends Cubit<CashState> {
  CashCubit({CashRepository? repository}) : _repo = repository ?? CashRepository(), super(const CashState());

  final CashRepository _repo;

  @override
  void emit(CashState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load({bool silent = false}) async {
    if (!silent || state.held == null) emit(state.copyWith(status: BaseStatus.loading));
    final result = await _repo.held();
    result.when(
      (held) => emit(state.copyWith(status: BaseStatus.success, held: held)),
      (failure) => emit(
        state.copyWith(status: silent && state.held != null ? null : BaseStatus.error, errorMessage: failure.message),
      ),
    );
  }
}

class CashState extends Equatable {
  const CashState({this.status = BaseStatus.initial, this.held, this.errorMessage});

  final BaseStatus status;
  final CashHeld? held;
  final String? errorMessage;

  CashState copyWith({BaseStatus? status, CashHeld? held, String? errorMessage}) => CashState(
    status: status ?? this.status,
    held: held ?? this.held,
    errorMessage: errorMessage ?? this.errorMessage,
  );

  @override
  List<Object?> get props => [status, held, errorMessage];
}

class CashScreen extends StatelessWidget {
  const CashScreen({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => CashCubit()..load()),
      BlocProvider(create: (_) => PagedCubit<Settlement>(CashRepository().settlements)..load()),
    ],
    child: const _CashView(),
  );
}

class _CashView extends StatelessWidget {
  const _CashView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final cash = context.watch<CashCubit>().state;
    final settlements = context.watch<PagedCubit<Settlement>>().state;
    final locale = context.locale.languageCode;

    Future<void> refresh() => Future.wait([
      context.read<CashCubit>().load(silent: true),
      context.read<PagedCubit<Settlement>>().load(silent: true),
    ]);

    if (cash.status == BaseStatus.error) {
      return Scaffold(
        appBar: AppBar(title: Text(LocaleKeys.app_cash_title.tr())),
        body: LoadFailedState(message: cash.errorMessage, onRetry: context.read<CashCubit>().load),
      );
    }
    final loading = cash.held == null;
    final held = cash.held ?? CashHeld.placeholder;
    final settling = settlements.status == BaseStatus.loading || settlements.status == BaseStatus.initial;

    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(title: Text(LocaleKeys.app_cash_title.tr())),
      body: DurraRefresh(
        onRefresh: refresh,
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.extentAfter < 400) context.read<PagedCubit<Settlement>>().loadMore();
            return false;
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSize.gutter),
            children: [
              Skeletonizer(
                enabled: loading,
                child: _HeldCard(held: held.held),
              ),
              const SizedBox(height: 20),
              _Heading(LocaleKeys.app_cash_unsettled.tr()),
              Skeletonizer(
                enabled: loading,
                child: held.orders.isEmpty
                    ? SectionCard(
                        child: Text(
                          LocaleKeys.app_cash_noneHeld.tr(),
                          style: text.bodySmall!.copyWith(color: colors.mutedText),
                        ),
                      )
                    : SectionCard(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: Column(
                          children: [
                            for (var i = 0; i < held.orders.length; i++) ...[
                              if (i > 0) Divider(height: 1, color: colors.border),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          LatinText(
                                            held.orders[i].reference,
                                            style: AppText.latin(13, weight: FontWeight.w600, color: colors.heading),
                                          ),
                                          if (held.orders[i].deliveredAt != null)
                                            Text(
                                              LocaleKeys.app_cash_deliveredAt.tr(
                                                namedArgs: {
                                                  'date': StoreDate.dateTime(held.orders[i].deliveredAt!, locale),
                                                },
                                              ),
                                              style: text.bodySmall!.copyWith(color: colors.mutedText),
                                            ),
                                        ],
                                      ),
                                    ),
                                    PriceText(held.orders[i].amount, size: 14),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
              ),
              const SizedBox(height: 20),
              _Heading(LocaleKeys.app_cash_settlements.tr()),
              if (settlements.status == BaseStatus.empty)
                SectionCard(
                  child: Text(
                    LocaleKeys.app_cash_noSettlements.tr(),
                    style: text.bodySmall!.copyWith(color: colors.mutedText),
                  ),
                )
              else if (settlements.status == BaseStatus.error)
                LoadFailedState(
                  compact: true,
                  message: settlements.errorMessage,
                  onRetry: context.read<PagedCubit<Settlement>>().load,
                )
              else
                Skeletonizer(
                  enabled: settling,
                  child: Column(
                    children: [
                      for (final s in settling ? [Settlement(id: 0, receivedAt: DateTime(2026))] : settlements.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _SettlementTile(settlement: s),
                        ),
                      if (settlements.loadingMore) const Padding(padding: EdgeInsets.all(12), child: ButtonSpinner()),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 2, bottom: 10),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall!.copyWith(color: context.colors.heading)),
  );
}

/// The cash held, as a rolling counter on the night card.
class _HeldCard extends StatelessWidget {
  const _HeldCard({required this.held});

  final int held;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final locale = context.locale.languageCode;
    const onNight = Color(0xFFFAFAF9);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ColorManager.night,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.wallet, size: 18, color: colors.accent),
              const SizedBox(width: 8),
              Text(
                LocaleKeys.app_cash_held.tr(),
                style: TextStyle(color: onNight.withValues(alpha: 0.75), fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: held.toDouble()),
            duration: AppMotion.of(context, const Duration(milliseconds: 900)),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LatinText(
              Money.format(value.round(), locale),
              style: AppText.latin(
                32,
                weight: FontWeight.w600,
                color: colors.accent,
              ).copyWith(fontFeatures: AppFonts.tabular),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            LocaleKeys.app_cash_heldBody.tr(),
            style: TextStyle(color: onNight.withValues(alpha: 0.6), fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _SettlementTile extends StatelessWidget {
  const _SettlementTile({required this.settlement});

  final Settlement settlement;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final locale = context.locale.languageCode;
    final diff = settlement.difference;
    Widget cell(String label, Widget value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.labelSmall!.copyWith(color: colors.mutedText)),
          const SizedBox(height: 2),
          value,
        ],
      ),
    );
    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.handCoins, size: 16, color: colors.accent),
              const SizedBox(width: 8),
              if (settlement.receivedAt != null)
                Text(
                  StoreDate.dateTime(settlement.receivedAt!, locale),
                  style: AppText.latin(
                    13,
                    weight: FontWeight.w500,
                    color: colors.heading,
                  ).copyWith(fontFamily: AppFonts.body),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              cell(LocaleKeys.app_cash_due.tr(), PriceText(settlement.amount, size: 14)),
              cell(LocaleKeys.app_cash_received.tr(), PriceText(settlement.amountReceived, size: 14)),
              cell(
                LocaleKeys.app_cash_difference.tr(),
                // Signed, left to right, in danger when short.
                LatinText(
                  Money.signed(diff, locale),
                  style: AppText.latin(
                    14,
                    weight: FontWeight.w600,
                    color: diff < 0
                        ? colors.danger
                        : diff > 0
                        ? colors.success
                        : colors.mutedText,
                  ),
                ),
              ),
            ],
          ),
          if (settlement.note != null) ...[
            const SizedBox(height: 10),
            Text(settlement.note!, style: text.bodySmall!.copyWith(color: colors.mutedText)),
          ],
        ],
      ),
    );
  }
}
