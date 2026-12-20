import 'dart:async';

import 'package:durra_core/durra_core.dart';
import 'package:durra_push/durra_push.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../app/shell_tabs.dart';
import '../../config/language/locale_keys.g.dart';
import '../../features/catalog/presentation/product/product_screen.dart';
import '../../features/orders/presentation/order_screen.dart';
import '../network/api_constants.dart';
import '../shared/cubits/session/session_cubit.dart';

/// `POST /me/devices` (push handoff).
class DevicesRepository extends BaseRepository {
  Future<Result<void, Failure>> register({required String token, required String platform}) => guard(
    NetworkRequest(
      method: RequestMethod.post,
      path: ApiConstants.meDevices,
      body: {'token': token, 'platform': platform},
    ),
    mapper: (_) {},
  );
}

/// Push for the customer (BUILD-PLAN §10): token registration, a top toast
/// in the foreground, and taps routed by `data.type`.
class PushCoordinator {
  PushCoordinator({required this.push, required this._session, DevicesRepository? devices})
    : _devices = devices ?? DevicesRepository();

  static const askedKey = 'push_asked';

  final PushService push;
  final SessionCubit _session;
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
      ..add(push.tokenRefresh.listen(_register))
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

  Future<String?> deviceToken() => push.enabled ? push.token() : Future.value();

  /// The home is up: open the push that launched the app.
  void openPending() {
    final pending = _pending;
    _pending = null;
    if (pending != null) unawaited(handleOpened(pending));
  }

  /// After the first order (never at launch): a short reason first, then the OS prompt.
  Future<void> askAfterFirstOrder(BuildContext context) async {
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
    if (!_session.isSignedIn || m.type == PushType.unknown || m.type == PushType.driverOrder) return;
    if (m.type == PushType.account) unawaited(_session.refreshUser());
    TopCard.show(
      title: m.title ?? LocaleKeys.app_push_open.tr(),
      body: m.body,
      icon: switch (m.type) {
        PushType.order => LucideIcons.package,
        PushType.review => LucideIcons.star,
        _ => LucideIcons.userRound,
      },
      onTap: () => handleOpened(m),
    );
  }

  Future<void> handleOpened(PushMessage m) async {
    if (!_session.isSignedIn || !Go.isReady) return;
    switch (m.type) {
      case PushType.order when m.id != null:
        unawaited(Go.to(OrderScreen(reference: m.id!)));
      case PushType.review when m.id != null:
        unawaited(Go.to(ProductScreen(slug: m.id!)));
      case PushType.account:
        Go.popToFirst();
        ShellTabs.select(ShellTab.account);
      default:
        break;
    }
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
              style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: colors.mutedText, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}
