import 'dart:async';
import 'dart:io';

import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/helpers/external_links.dart';
import '../../../core/shared/cubits/online/online_cubit.dart';
import '../cubit/active_orders_cubit.dart';
import '../cubit/order_cubit.dart';
import '../data/driver_order.dart';
import 'delivered_screen.dart';
import 'failed_flow.dart';
import 'widgets/order_widgets.dart';
import 'widgets/swipe_to_confirm.dart';

/// One order: what to collect, who and where, what's in it, and the one
/// next step as a swipe (BUILD-PLAN §8.2).
class OrderScreen extends StatelessWidget {
  const OrderScreen({super.key, required this.order});

  final DriverOrder order;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => OrderCubit(order: order, list: getIt<ActiveOrdersCubit>())..load(),
    child: const _OrderView(),
  );
}

class _OrderView extends StatefulWidget {
  const _OrderView();

  @override
  State<_OrderView> createState() => _OrderViewState();
}

class _OrderViewState extends State<_OrderView> {
  final _photoKey = GlobalKey();
  bool _wentOut = false;

  /// The delivery photo, kept only until this screen closes.
  XFile? _photo;

  @override
  void dispose() {
    final photo = _photo;
    if (photo != null) unawaited(File(photo.path).delete().then((_) {}, onError: (_) {}));
    super.dispose();
  }

  OrderCubit get _cubit => context.read<OrderCubit>();

  Future<bool> _report(Future<Failure?> step) async {
    final failure = await step;
    if (failure != null && mounted && _cubit.state.gone == OrderGone.none) {
      MessageUtils.showSnackBar(MessageUtils.resolve(failure), type: MessageType.error);
    }
    return failure == null;
  }

  Future<bool> _pickUp() => _report(_cubit.pickUp());

  Future<bool> _goOut() async {
    final ok = await _report(_cubit.goOut());
    if (ok && mounted) setState(() => _wentOut = true);
    return ok;
  }

  Future<bool> _deliver() async {
    final list = getIt<ActiveOrdersCubit>();
    final result = await _cubit.deliver();
    if (!mounted) return false;
    return result.when(
      (delivered) {
        Go.off(DeliveredScreen(result: delivered, next: list.nextAfter(delivered.reference)));
        return true;
      },
      (failure) {
        if (_cubit.state.gone != OrderGone.none) return false;
        MessageUtils.showSnackBar(MessageUtils.resolve(failure), type: MessageType.error);
        if (failure.hasCode('delivery.photoRequired')) {
          final target = _photoKey.currentContext;
          if (target != null) unawaited(Scrollable.ensureVisible(target, duration: AppMotion.standard));
        }
        return false;
      },
    );
  }

  Future<void> _couldntDeliver() async {
    final reference = _cubit.reference;
    final reason = await FailedSheet.show(context, onSubmit: (reason, note) => _cubit.fail(reason, note: note));
    if (reason != null && mounted) unawaited(Go.off(FailedReportedScreen(reference: reference, reason: reason)));
  }

  Future<void> _takePhoto() async {
    final XFile? shot;
    try {
      shot = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 2000, imageQuality: 80);
    } on Object {
      MessageUtils.showSnackBar(LocaleKeys.app_steps_photoFailed, type: MessageType.error);
      return;
    }
    if (shot == null || !mounted) return;
    final old = _photo;
    setState(() => _photo = shot);
    if (old != null) unawaited(File(old.path).delete().then((_) {}, onError: (_) {}));
    final failure = await _cubit.uploadPhoto(shot.path);
    if (failure != null && mounted) {
      MessageUtils.showSnackBar(MessageUtils.resolve(failure), type: MessageType.error);
    }
  }

  void _navigate(DriverOrder order) => SheetScaffold.show<void>(
    context,
    builder: (sheet) => SheetScaffold(
      title: LocaleKeys.app_order_navigateWith.tr(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!order.hasPin)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                LocaleKeys.app_order_noPin.tr(),
                style: Theme.of(sheet).textTheme.bodySmall!.copyWith(color: sheet.colors.mutedText),
              ),
            ),
          _NavTile(
            icon: LucideIcons.map,
            label: LocaleKeys.app_order_googleMaps.tr(),
            onTap: () {
              Navigator.pop(sheet);
              ExternalLinks.googleMaps(lat: order.latitude, lng: order.longitude, address: order.addressText);
            },
          ),
          const SizedBox(height: 8),
          _NavTile(
            icon: LucideIcons.navigation,
            label: LocaleKeys.app_order_waze.tr(),
            onTap: () {
              Navigator.pop(sheet);
              ExternalLinks.waze(lat: order.latitude, lng: order.longitude, address: order.addressText);
            },
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return BlocListener<OrderCubit, OrderState>(
      listenWhen: (a, b) => a.gone != b.gone && b.gone != OrderGone.none,
      listener: (context, state) {
        MessageUtils.showSnackBar(
          state.gone == OrderGone.reassigned ? LocaleKeys.app_orders_removed : LocaleKeys.app_common_notFoundBody,
          type: MessageType.warning,
        );
        Navigator.of(context).maybePop();
      },
      child: BlocBuilder<OrderCubit, OrderState>(
        builder: (context, state) {
          final order = state.order;
          final online = context.watch<OnlineCubit>().state;
          return PopScope(
            canPop: !state.stepping,
            child: Scaffold(
              backgroundColor: colors.page,
              appBar: AppBar(
                title: LatinText(
                  order.reference,
                  style: AppText.latin(16, weight: FontWeight.w600, color: colors.heading),
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    child: Center(child: DriverStatusBadge(order.status)),
                  ),
                ],
              ),
              body: Column(
                children: [
                  const OfflineBanner(),
                  Expanded(
                    child: DurraRefresh(
                      onRefresh: _cubit.load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(AppSize.gutter, 12, AppSize.gutter, 24),
                        children: [
                          if (_wentOut && order.status == DriverStatus.outForDelivery) ...[
                            const OutForDeliveryScene(),
                            const SizedBox(height: 12),
                          ],
                          Reveal(child: _CollectCard(order: order)),
                          const SizedBox(height: 12),
                          Reveal.indexed(
                            1,
                            child: _CustomerCard(
                              order: order,
                              onCall: () => ExternalLinks.call(order.phone),
                              onNavigate: () => _navigate(order),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (state.next == DriverStep.deliver) ...[
                            KeyedSubtree(
                              key: _photoKey,
                              child: _PhotoCard(state: state, file: _photo, onTake: online ? _takePhoto : null),
                            ),
                            const SizedBox(height: 12),
                          ],
                          Reveal.indexed(2, child: _ItemsCard(order: order)),
                          const SizedBox(height: 12),
                          Reveal.indexed(3, child: _MetaCard(order: order)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: _StepBar(
                state: state,
                online: online,
                onPickUp: _pickUp,
                onGoOut: _goOut,
                onDeliver: _deliver,
                onCouldntDeliver: _couldntDeliver,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The amount to collect, large, on the night card (or "nothing to collect").
class _CollectCard extends StatelessWidget {
  const _CollectCard({required this.order});

  final DriverOrder order;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const onNight = Color(0xFFFAFAF9);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ColorManager.night,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(AppSize.radiusMd),
            ),
            child: Icon(order.isCash ? LucideIcons.banknote : LucideIcons.creditCard, color: colors.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: order.isCash
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LocaleKeys.app_order_toCollect.tr(),
                        style: TextStyle(color: onNight.withValues(alpha: 0.7), fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      PriceText(order.amountToCollect, size: 28, color: colors.accent),
                    ],
                  )
                : Text(
                    LocaleKeys.app_order_nothingToCollect.tr(),
                    style: const TextStyle(color: onNight, fontSize: 16, fontWeight: FontWeight.w600, height: 1.5),
                  ),
          ),
        ],
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.order, required this.onCall, required this.onNavigate});

  final DriverOrder order;
  final VoidCallback onCall;
  final VoidCallback onNavigate;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return SectionCard(
      title: LocaleKeys.app_order_customer.tr(),
      icon: LucideIcons.user,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(order.recipient, style: text.titleMedium!.copyWith(color: colors.heading)),
          const SizedBox(height: 2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LatinText(order.phoneFormatted, style: AppText.latin(14, color: colors.mutedText)),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(LucideIcons.mapPin, size: 18, color: colors.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.streetLine, style: text.bodyMedium!.copyWith(color: colors.heading, height: 1.5)),
                    Text(order.area, style: text.bodySmall!.copyWith(color: colors.mutedText)),
                  ],
                ),
              ),
            ],
          ),
          if (order.notes != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(AppSize.radiusMd),
                border: Border.all(color: colors.accentLine),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(LucideIcons.stickyNote, size: 16, color: colors.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(LocaleKeys.app_order_notes.tr(), style: text.labelMedium!.copyWith(color: colors.brand)),
                        Text(order.notes!, style: text.bodySmall!.copyWith(color: colors.heading, height: 1.6)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: DurraButton(
                  label: LocaleKeys.app_order_call.tr(),
                  icon: LucideIcons.phone,
                  variant: DurraButtonVariant.outline,
                  expand: true,
                  onPressed: onCall,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DurraButton(
                  label: LocaleKeys.app_order_navigate.tr(),
                  icon: LucideIcons.navigation,
                  expand: true,
                  onPressed: onNavigate,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(AppSize.radiusMd),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSize.radiusMd),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSize.radiusMd),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Icon(icon, color: colors.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label, style: Theme.of(context).textTheme.bodyLarge!.copyWith(color: colors.heading)),
              ),
              Icon(LucideIcons.externalLink, size: 18, color: colors.mutedText),
            ],
          ),
        ),
      ),
    );
  }
}

/// The delivery photo: optional unless the store says so; upload with a ring.
class _PhotoCard extends StatelessWidget {
  const _PhotoCard({required this.state, required this.file, required this.onTake});

  final OrderState state;
  final XFile? file;
  final VoidCallback? onTake;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final uploading = state.photo == PhotoStatus.uploading;
    final has = state.hasPhoto;
    return AnimatedContainer(
      duration: AppMotion.standard,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSize.radiusLg + 2),
        border: Border.all(color: state.deliverLocked ? colors.danger : Colors.transparent, width: 2),
      ),
      child: SectionCard(
        title: LocaleKeys.app_steps_photoTitle.tr(),
        icon: LucideIcons.camera,
        trailing: has ? Icon(LucideIcons.circleCheck, size: 18, color: colors.success) : null,
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSize.radiusMd),
              child: Container(
                width: 72,
                height: 72,
                color: colors.muted,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (file != null)
                      Image.file(File(file!.path), fit: BoxFit.cover, cacheWidth: 216)
                    else
                      Icon(LucideIcons.imagePlus, color: colors.mutedText),
                    if (uploading)
                      ColoredBox(
                        color: Colors.black.withValues(alpha: 0.45),
                        child: Center(
                          child: SizedBox.square(
                            dimension: 34,
                            child: CircularProgressIndicator(
                              value: state.photoProgress > 0 ? state.photoProgress : null,
                              strokeWidth: 3,
                              color: colors.accent,
                              backgroundColor: Colors.white24,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    uploading
                        ? LocaleKeys.app_steps_photoUploading.tr()
                        : has
                        ? LocaleKeys.app_steps_photoDone.tr()
                        : state.deliverLocked
                        ? LocaleKeys.app_steps_photoRequired.tr()
                        : LocaleKeys.app_steps_photoOptional.tr(),
                    style: text.bodySmall!.copyWith(
                      color: state.deliverLocked ? colors.danger : colors.mutedText,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DurraButton(
                    label: has || file != null
                        ? LocaleKeys.app_steps_photoRetake.tr()
                        : LocaleKeys.app_steps_photoTake.tr(),
                    icon: LucideIcons.camera,
                    size: DurraButtonSize.sm,
                    variant: has ? DurraButtonVariant.outline : DurraButtonVariant.primary,
                    busy: uploading,
                    onPressed: onTake,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  const _ItemsCard({required this.order});

  final DriverOrder order;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return SectionCard(
      title: LocaleKeys.app_order_items.tr(),
      icon: LucideIcons.package,
      trailing: Text(
        LocaleKeys.app_common_items.plural(order.itemCount),
        style: text.labelMedium!.copyWith(color: colors.mutedText),
      ),
      child: Column(
        children: [
          for (var i = 0; i < order.items.length; i++) ...[
            if (i > 0) Divider(height: 20, color: colors.border),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(AppSize.radiusMd),
                  ),
                  child: LatinText(
                    '×${order.items[i].quantity}',
                    style: AppText.latin(13, weight: FontWeight.w600, color: colors.brand),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.items[i].name, style: text.bodyMedium!.copyWith(color: colors.heading)),
                      if (order.items[i].variantLabel != null)
                        Text(order.items[i].variantLabel!, style: text.bodySmall!.copyWith(color: colors.mutedText)),
                      if (order.items[i].sku != null)
                        Row(
                          children: [
                            Text(
                              '${LocaleKeys.app_order_sku.tr()} ',
                              style: text.bodySmall!.copyWith(color: colors.mutedText),
                            ),
                            LatinText(
                              order.items[i].sku!,
                              style: AppText.latin(12, color: colors.mutedText, letterSpacing: 0.4),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaCard extends StatelessWidget {
  const _MetaCard({required this.order});

  final DriverOrder order;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    Widget row(IconData icon, String label, Widget value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: colors.mutedText),
          const SizedBox(width: 8),
          Text(label, style: text.bodySmall!.copyWith(color: colors.mutedText)),
          const Spacer(),
          value,
        ],
      ),
    );
    return SectionCard(
      child: Column(
        children: [
          row(
            LucideIcons.wallet,
            LocaleKeys.app_order_payment.tr(),
            Text(
              'web.paymentMethods.${order.paymentMethod}'.tr(),
              style: text.bodySmall!.copyWith(color: colors.heading, fontWeight: FontWeight.w600),
            ),
          ),
          row(LucideIcons.receipt, LocaleKeys.web_order_total.tr(), PriceText(order.total, size: 14)),
          if (order.placedAt != null)
            row(LucideIcons.clock, placedLabel(context, order.placedAt), const SizedBox.shrink()),
        ],
      ),
    );
  }
}

/// The one next action, pinned to the bottom (6.3 H). The next step's
/// slider slides in once the current one turns into a check.
class _StepBar extends StatelessWidget {
  const _StepBar({
    required this.state,
    required this.online,
    required this.onPickUp,
    required this.onGoOut,
    required this.onDeliver,
    required this.onCouldntDeliver,
  });

  final OrderState state;
  final bool online;
  final Future<bool> Function() onPickUp;
  final Future<bool> Function() onGoOut;
  final Future<bool> Function() onDeliver;
  final VoidCallback onCouldntDeliver;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final next = state.next;
    if (next == null) return const SizedBox.shrink();

    final Widget body = switch (next) {
      DriverStep.waitForPacking => Row(
        key: const ValueKey('wait'),
        children: [
          Icon(LucideIcons.hourglass, color: colors.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(LocaleKeys.app_order_waitingPack.tr(), style: text.titleSmall!.copyWith(color: colors.heading)),
                Text(
                  LocaleKeys.app_order_waitingPackBody.tr(),
                  style: text.bodySmall!.copyWith(color: colors.mutedText),
                ),
              ],
            ),
          ),
        ],
      ),
      DriverStep.pickUp => SwipeToConfirm(
        key: const ValueKey('pickUp'),
        label: LocaleKeys.app_steps_pickedUp.tr(),
        semanticAction: LocaleKeys.app_steps_a11yPickedUp.tr(),
        enabled: online,
        onConfirm: onPickUp,
      ),
      DriverStep.goOut => SwipeToConfirm(
        key: const ValueKey('goOut'),
        label: LocaleKeys.app_steps_out.tr(),
        semanticAction: LocaleKeys.app_steps_a11yOut.tr(),
        enabled: online,
        onConfirm: onGoOut,
      ),
      DriverStep.deliver => Column(
        key: const ValueKey('deliver'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwipeToConfirm(
            label: LocaleKeys.app_steps_delivered.tr(),
            semanticAction: LocaleKeys.app_steps_a11yDelivered.tr(),
            enabled: online && !state.deliverLocked && state.photo != PhotoStatus.uploading,
            onConfirm: onDeliver,
          ),
          const SizedBox(height: 8),
          DurraButton(
            label: LocaleKeys.app_steps_couldntDeliver.tr(),
            icon: LucideIcons.circleAlert,
            variant: DurraButtonVariant.outline,
            expand: true,
            onPressed: online && !state.stepping ? onCouldntDeliver : null,
          ),
        ],
      ),
    };

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSize.gutter, 12, AppSize.gutter, 12),
          child: AnimatedSwitcher(
            duration: AppMotion.of(context, const Duration(milliseconds: 760)),
            // The old step holds its check for a beat, then the next slides in.
            switchInCurve: const Interval(0.45, 1, curve: AppMotion.enter),
            switchOutCurve: const Interval(0, 0.45),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                // From the end side, in the reading direction.
                position: Tween(
                  begin: Offset(Directionality.of(context) == TextDirection.rtl ? -0.25 : 0.25, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            layoutBuilder: (current, previous) =>
                Stack(alignment: Alignment.bottomCenter, children: [...previous, ?current]),
            child: body,
          ),
        ),
      ),
    );
  }
}
