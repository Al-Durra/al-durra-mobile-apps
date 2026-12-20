import 'dart:async';

import 'package:durra_core/durra_core.dart';
import 'package:durra_push/durra_push.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../config/language/locale_keys.g.dart';
import '../../features/orders/cubit/active_orders_cubit.dart';
import '../../features/orders/presentation/order_screen.dart';
import '../shared/cubits/session/session_cubit.dart';
import 'devices_repository.dart';

/// Push for the driver (BUILD-PLAN §10, 6.3 L): registers the token, keeps the
/// list right, and shows the three moments. Pushes while signed out are ignored.
class PushCoordinator {
  PushCoordinator({required this.push, required this._session, required this._orders, DevicesRepository? devices})
    : _devices = devices ?? DevicesRepository();

  static const askedKey = 'push_asked';

  final PushService push;
  final SessionCubit _session;
  final ActiveOrdersCubit _orders;
  final DevicesRepository _devices;
  final List<StreamSubscription<Object?>> _subs = [];
  PushMessage? _pending;

  Future<void> start() async {
    if (!push.enabled || _subs.isNotEmpty) return; // once, even when the gate runs again
    try {
      await push.start();
    } on Object catch (e, s) {
      MyLogger.error('Push could not start: $e', s);
      return;
    }
    _subs
      ..add(push.tokenRefresh.listen((token) => _register(token)))
      ..add(_session.stream.where((s) => s.isSignedIn).listen((_) => registerCurrent()))
      ..add(push.foreground.listen(handleForeground))
      ..add(push.opened.listen(handleOpened));
    _pending = await push.initialMessage();
    if (_session.isSignedIn) unawaited(registerCurrent());
  }

  Future<void> registerCurrent() async {
    final token = await push.token();
    if (token != null) await _register(token);
  }

  Future<void> _register(String token) async {
    if (!_session.isSignedIn) return;
    await _devices.register(token: token, platform: push.platform);
  }

  /// For the sign-out call, so this phone stops getting the driver's pushes.
  Future<String?> deviceToken() => push.enabled ? push.token() : Future.value();

  /// The shell is up: open the push that launched the app, and ask for
  /// permission once, after the first sign-in (never at launch).
  Future<void> afterSignIn(BuildContext context) async {
    final pending = _pending;
    _pending = null;
    if (pending != null) unawaited(handleOpened(pending));
    if (!push.enabled || CacheStorage.contains(askedKey)) return;
    await CacheStorage.write(askedKey, true);
    if (!context.mounted) return;
    final allow = await SheetScaffold.show<bool>(context, builder: (_) => const _PermissionSheet());
    if (allow ?? false) {
      await push.requestPermission();
      await registerCurrent();
    }
  }

  Future<void> handleForeground(PushMessage m) async {
    if (!_session.isSignedIn || m.type != PushType.driverOrder || m.id == null) return;
    final reference = m.id!;
    switch (m.event) {
      case DriverPushEvent.assigned:
        await _orders.load(silent: true);
        TopCard.show(
          title: m.title ?? LocaleKeys.app_push_assignedTitle.tr(),
          body: m.body ?? LocaleKeys.app_push_assignedBody.tr(namedArgs: {'reference': reference}),
          icon: LucideIcons.packagePlus,
          onTap: () => _open(reference),
        );
      case DriverPushEvent.unassigned:
        _orders.remove(reference);
        MessageUtils.showSnackBar(
          LocaleKeys.app_push_unassigned.tr(namedArgs: {'reference': reference}),
          type: MessageType.warning,
        );
        unawaited(_orders.load(silent: true));
      case DriverPushEvent.cancelled:
        unawaited(_orders.load(silent: true));
        Haptics.alarm();
        final context = Go.key.currentContext;
        if (context != null) await CancelledAlert.show(context, reference: reference);
      case DriverPushEvent.unknown:
        await _orders.load(silent: true);
    }
  }

  /// A tap from the background: the order, or the list when it's no longer theirs.
  Future<void> handleOpened(PushMessage m) async {
    if (!_session.isSignedIn || m.type != PushType.driverOrder || m.id == null) return;
    await _orders.load(silent: true);
    if (m.event == DriverPushEvent.cancelled) {
      final context = Go.key.currentContext;
      if (context != null && context.mounted) await CancelledAlert.show(context, reference: m.id!);
      return;
    }
    _open(m.id!);
  }

  void _open(String reference) {
    final order = _orders.state.orders.where((o) => o.reference == reference).firstOrNull;
    if (order != null && Go.isReady) unawaited(Go.to(OrderScreen(order: order)));
  }

  Future<void> dispose() async {
    for (final s in _subs) {
      await s.cancel();
    }
  }
}

class _PermissionSheet extends StatelessWidget {
  const _PermissionSheet();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return SheetScaffold(
      title: LocaleKeys.app_push_permissionTitle.tr(),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DurraButton(
            label: LocaleKeys.app_push_permissionAllow.tr(),
            icon: LucideIcons.bellRing,
            variant: DurraButtonVariant.gold,
            size: DurraButtonSize.lg,
            expand: true,
            onPressed: () => Navigator.pop(context, true),
          ),
          const SizedBox(height: 8),
          DurraButton(
            label: LocaleKeys.app_push_permissionLater.tr(),
            variant: DurraButtonVariant.outline,
            expand: true,
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(LucideIcons.bellRing, size: 36, color: colors.accent),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              LocaleKeys.app_push_permissionBody.tr(),
              style: text.bodyMedium!.copyWith(color: colors.mutedText, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

/// 6.3 L, `cancelled`: the one dialog that interrupts, because delivering a
/// cancelled order costs the store.
abstract final class CancelledAlert {
  static Future<void> show(BuildContext context, {required String reference}) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final colors = context.colors;
      final text = Theme.of(context).textTheme;
      return PopScope(
        canPop: false,
        child: Dialog(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSize.radiusLg)),
          child: Container(
            decoration: BoxDecoration(
              border: BorderDirectional(start: BorderSide(color: colors.danger, width: 6)),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.octagonX, color: colors.danger, size: 36),
                const SizedBox(height: 12),
                Text(LocaleKeys.app_push_cancelledTitle.tr(), style: AppText.display(20, color: colors.heading)),
                const SizedBox(height: 6),
                LatinText(
                  reference,
                  style: AppText.latin(15, weight: FontWeight.w600, color: colors.danger),
                ),
                const SizedBox(height: 10),
                Text(
                  LocaleKeys.app_push_cancelledBody.tr(namedArgs: {'reference': reference}),
                  style: text.bodyMedium!.copyWith(color: colors.mutedText, height: 1.6),
                ),
                const SizedBox(height: 20),
                DurraButton(
                  label: LocaleKeys.app_push_cancelledOk.tr(),
                  size: DurraButtonSize.lg,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
