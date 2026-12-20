import 'dart:async';

import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/server_setup_screen.dart';
import '../../../config/env/app_env.dart';
import '../../../config/language/locale_keys.g.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/helpers/external_links.dart';
import '../../../core/push/push_coordinator.dart';
import '../../../core/shared/cubits/app_config/app_config_cubit.dart';
import '../../../core/shared/cubits/session/session_cubit.dart';
import '../../../core/shared/cubits/settings/settings_cubit.dart';
import '../../../core/shared/models/user_model.dart';
import '../../auth/presentation/register_screen.dart';
import '../../auth/presentation/sign_in_screen.dart';
import '../../content/presentation/about_screen.dart';
import '../../content/presentation/branches_screen.dart';
import '../../content/presentation/contact_screen.dart';
import '../../content/presentation/faq_screen.dart';
import '../../content/presentation/policies_screen.dart';
import '../../orders/cubit/orders_cubit.dart';
import '../../orders/data/order_models.dart';
import '../../orders/presentation/order_screen.dart';
import '../../orders/presentation/order_status.dart';
import '../../orders/presentation/orders_screen.dart';
import '../data/account_repository.dart';
import 'address_book_screen.dart';
import 'profile_screen.dart';
import 'security_screen.dart';

/// The account tab: a welcome for guests, the customer's corner when
/// signed in, then settings, the store's pages and help.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final user = context.select<SessionCubit, UserModel?>((c) => c.state.isSignedIn ? c.state.user : null);
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(automaticallyImplyLeading: false, title: Text(LocaleKeys.web_account_title.tr())),
      body: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.standard),
        child: user == null
            ? const _AccountList(key: ValueKey('guest'), header: _GuestHeader())
            : BlocProvider(
                key: ValueKey('user-${user.id}'),
                create: (_) => OrdersCubit()..load(),
                child: _AccountList(header: _UserHeader(user: user), signedIn: true),
              ),
      ),
    );
  }
}

class _AccountList extends StatelessWidget {
  const _AccountList({super.key, required this.header, this.signedIn = false});

  final Widget header;
  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    var i = 0;
    Widget reveal(Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Reveal.indexed(i++, child: child),
    );
    final body = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 4, AppSize.gutter, 32),
      children: [
        reveal(header),
        if (signedIn) ...[
          reveal(const _RecentOrders()),
          reveal(
            _Group(
              rows: [
                _Row(
                  icon: LucideIcons.package,
                  label: LocaleKeys.app_account_orders.tr(),
                  onTap: () => Go.to(const OrdersScreen()),
                ),
                _Row(
                  icon: LucideIcons.mapPinned,
                  label: LocaleKeys.app_account_addresses.tr(),
                  onTap: () => Go.to(const AddressBookScreen()),
                ),
                _Row(
                  icon: LucideIcons.userRound,
                  label: LocaleKeys.app_account_profile.tr(),
                  onTap: () => Go.to(const ProfileScreen()),
                ),
                _Row(
                  icon: LucideIcons.shieldCheck,
                  label: LocaleKeys.app_account_security.tr(),
                  onTap: () => Go.to(const SecurityScreen()),
                ),
              ],
            ),
          ),
        ],
        reveal(const _SettingsGroup()),
        reveal(
          _Group(
            title: LocaleKeys.app_account_store.tr(),
            rows: [
              _Row(
                icon: LucideIcons.info,
                label: LocaleKeys.web_nav_about.tr(),
                onTap: () => Go.to(const AboutScreen()),
              ),
              _Row(
                icon: LucideIcons.store,
                label: LocaleKeys.web_nav_branches.tr(),
                onTap: () => Go.to(const BranchesScreen()),
              ),
              _Row(
                icon: LucideIcons.messageCircleQuestion,
                label: LocaleKeys.web_nav_faq.tr(),
                onTap: () => Go.to(const FaqScreen()),
              ),
              _Row(
                icon: LucideIcons.fileText,
                label: LocaleKeys.web_nav_policies.tr(),
                onTap: () => Go.to(const PoliciesScreen()),
              ),
              _Row(
                icon: LucideIcons.mail,
                label: LocaleKeys.web_nav_contact.tr(),
                onTap: () => Go.to(const ContactScreen()),
              ),
            ],
          ),
        ),
        reveal(const _HelpCard()),
        if (signedIn) reveal(const _SignOut()),
        const _Footer(),
      ],
    );
    if (!signedIn) return body;
    return DurraRefresh(
      onRefresh: () async {
        await Future.wait([context.read<OrdersCubit>().load(silent: true), context.read<SessionCubit>().refreshUser()]);
      },
      child: body,
    );
  }
}

/// The night card: the mark, a welcome and the two ways in.
class _GuestHeader extends StatelessWidget {
  const _GuestHeader();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return _NightCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DurraMark(height: 30, color: colors.accent),
          const SizedBox(height: 16),
          Text(LocaleKeys.app_account_guestTitle.tr(), style: AppText.display(22, color: Colors.white)),
          const SizedBox(height: 6),
          Text(
            LocaleKeys.app_account_guestBody.tr(),
            style: text.bodyMedium!.copyWith(color: Colors.white.withValues(alpha: 0.72), height: 1.6),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: DurraButton(
                  label: LocaleKeys.web_auth_submit.tr(),
                  variant: DurraButtonVariant.gold,
                  onPressed: () => Go.to(const SignInScreen()),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DurraButton(
                  label: LocaleKeys.app_account_createAccount.tr(),
                  variant: DurraButtonVariant.light,
                  onPressed: () => Go.to(const RegisterScreen()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UserHeader extends StatelessWidget {
  const _UserHeader({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final initials = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((w) => w.isEmpty ? '' : w.characters.first)
        .join();
    return _NightCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [colors.accent, colors.accentLine]),
                ),
                child: Text(initials.toUpperCase(), style: AppText.display(18, color: ColorManager.night)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LocaleKeys.web_account_greeting.tr(namedArgs: {'name': user.firstName}),
                      style: AppText.display(20, color: Colors.white),
                    ),
                    const SizedBox(height: 2),
                    if (user.phone != null)
                      LatinText(user.phone!, style: AppText.latin(13, color: Colors.white.withValues(alpha: 0.7)))
                    else if (user.email != null)
                      LatinText(user.email!, style: AppText.latin(13, color: Colors.white.withValues(alpha: 0.7))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            LocaleKeys.web_account_subtitle.tr(),
            style: text.bodySmall!.copyWith(color: Colors.white.withValues(alpha: 0.65)),
          ),
          if (!user.phoneVerified) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppSize.radiusMd),
                border: Border.all(color: colors.accent.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.smartphone, size: 16, color: colors.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      LocaleKeys.web_account_completeToast.tr(),
                      style: text.labelSmall!.copyWith(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NightCard extends StatelessWidget {
  const _NightCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSize.radiusXl),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: AlignmentDirectional(0.9, -0.9),
            radius: 1.5,
            colors: [ColorManager.heroGlow, ColorManager.heroMid, ColorManager.night],
          ),
        ),
        child: Stack(
          children: [
            PositionedDirectional(
              end: -24,
              bottom: -30,
              child: Opacity(opacity: 0.08, child: DurraMark(height: 140, color: colors.accent)),
            ),
            Padding(padding: const EdgeInsets.all(20), child: child),
          ],
        ),
      ),
    );
  }
}

/// The last two orders, and how many are on their way.
class _RecentOrders extends StatelessWidget {
  const _RecentOrders();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return BlocBuilder<OrdersCubit, OrdersState>(
      builder: (context, state) {
        if (state.status.isError || state.status.isEmpty) return const SizedBox.shrink();
        final loading = !state.status.isSuccess;
        final orders = loading ? [OrderSummary.placeholder, OrderSummary.placeholder] : state.orders.take(2).toList();
        final active = state.orders.where((o) => OrderStatusText.isOpen(o.status)).length;
        return Skeletonizer(
          enabled: loading,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(LocaleKeys.app_account_recentOrders.tr(), style: AppText.display(16, color: colors.heading)),
                  if (active > 0) ...[
                    const SizedBox(width: 8),
                    DurraBadge(
                      LocaleKeys.app_account_activeOrders.tr(namedArgs: {'count': '$active'}),
                      tone: BadgeTone.gold,
                    ),
                  ],
                  const Spacer(),
                  TextButton(
                    onPressed: () => Go.to(const OrdersScreen()),
                    child: Text(
                      LocaleKeys.app_common_seeAll.tr(),
                      style: text.labelLarge!.copyWith(color: colors.accent),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              for (final o in orders)
                OrderCard(
                  order: o,
                  onTap: loading
                      ? null
                      : () async {
                          final cubit = context.read<OrdersCubit>();
                          await Go.to(OrderScreen(reference: o.reference));
                          await cubit.load(silent: true);
                        },
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.rows, this.title});

  final List<_Row> rows;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
            child: Text(title!, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: colors.mutedText)),
          ),
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppSize.radiusLg),
            border: Border.all(color: colors.border),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSize.radiusLg),
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) Divider(height: 1, indent: 52, color: colors.border),
                  rows[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.onTap, this.value});

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 20, color: colors.accent),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: text.bodyMedium!.copyWith(color: colors.heading, fontWeight: FontWeight.w500),
                ),
              ),
              if (value != null) ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 170),
                  child: Text(
                    value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall!.copyWith(color: colors.mutedText),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Icon(LucideIcons.chevronRight, size: 18, color: colors.mutedText).mirrored(context),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup();

  static String themeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.light => LocaleKeys.app_account_themes_light.tr(),
    ThemeMode.dark => LocaleKeys.app_account_themes_dark.tr(),
    ThemeMode.system => LocaleKeys.app_account_themes_system.tr(),
  };

  Future<void> _pickLanguage(BuildContext context) async {
    final settings = context.read<SettingsCubit>();
    final session = context.read<SessionCubit>();
    final code = await SheetScaffold.show<String>(
      context,
      builder: (_) => _ChoiceSheet<String>(
        title: LocaleKeys.app_account_language.tr(),
        selected: settings.state.locale.languageCode,
        options: {'ar': LocaleKeys.web_account_languages_ar.tr(), 'en': LocaleKeys.web_account_languages_en.tr()},
      ),
    );
    if (code == null || !context.mounted) return;
    await settings.setLocale(context, Locale(code));
    // Emails and pushes follow the app's language.
    if (session.isSignedIn) {
      unawaited(AccountRepository().updateProfile(locale: code).then((r) => r.when(session.updateUser, (_) {})));
    }
  }

  Future<void> _pickTheme(BuildContext context) async {
    final settings = context.read<SettingsCubit>();
    final mode = await SheetScaffold.show<ThemeMode>(
      context,
      builder: (_) => _ChoiceSheet<ThemeMode>(
        title: LocaleKeys.app_account_theme.tr(),
        selected: settings.state.themeMode,
        options: {for (final m in ThemeMode.values) m: themeLabel(m)},
        icons: const {
          ThemeMode.system: LucideIcons.smartphone,
          ThemeMode.light: LucideIcons.sun,
          ThemeMode.dark: LucideIcons.moon,
        },
      ),
    );
    if (mode != null) settings.setThemeMode(mode);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state;
    return _Group(
      title: LocaleKeys.app_account_settings.tr(),
      rows: [
        _Row(
          icon: LucideIcons.languages,
          label: LocaleKeys.app_account_language.tr(),
          value: settings.isArabic
              ? LocaleKeys.web_account_languages_ar.tr()
              : LocaleKeys.web_account_languages_en.tr(),
          onTap: () => _pickLanguage(context),
        ),
        _Row(
          icon: settings.themeMode == ThemeMode.dark ? LucideIcons.moon : LucideIcons.sun,
          label: LocaleKeys.app_account_theme.tr(),
          value: themeLabel(settings.themeMode),
          onTap: () => _pickTheme(context),
        ),
        if (!AppEnv.isProd)
          _Row(
            icon: LucideIcons.server,
            label: LocaleKeys.app_server_title.tr(),
            value: isDemo ? LocaleKeys.app_server_demoValue.tr() : ServerAddress.host(serverAddress),
            onTap: () => Go.to(const ServerSetupScreen()),
          ),
      ],
    );
  }
}

class _ChoiceSheet<T> extends StatelessWidget {
  const _ChoiceSheet({required this.title, required this.selected, required this.options, this.icons = const {}});

  final String title;
  final T selected;
  final Map<T, String> options;
  final Map<T, IconData> icons;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return SheetScaffold(
      title: title,
      child: Column(
        children: [
          for (final e in options.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: e.key == selected ? colors.accentSoft : colors.surface,
                borderRadius: BorderRadius.circular(AppSize.radiusMd),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppSize.radiusMd),
                  onTap: () {
                    Haptics.selection();
                    Navigator.pop(context, e.key);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppSize.radiusMd),
                      border: Border.all(color: e.key == selected ? colors.accent : colors.border),
                    ),
                    child: Row(
                      children: [
                        if (icons[e.key] != null) ...[
                          Icon(icons[e.key], size: 20, color: e.key == selected ? colors.accent : colors.mutedText),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Text(
                            e.value,
                            style: text.bodyMedium!.copyWith(color: colors.heading, fontWeight: FontWeight.w500),
                          ),
                        ),
                        if (e.key == selected) Icon(LucideIcons.check, size: 18, color: colors.accent),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Call, WhatsApp or email the store.
class _HelpCard extends StatelessWidget {
  const _HelpCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final store = context.select<AppConfigCubit, StoreInfo>((c) => c.state.store);
    final actions = <(IconData, String, VoidCallback)>[
      if (store.hotline != null)
        (
          LucideIcons.phone,
          LocaleKeys.app_account_call.tr(namedArgs: {'number': store.hotline!}),
          () => ExternalLinks.call(store.hotline!),
        ),
      if (store.whatsapp != null)
        (
          LucideIcons.messageCircle,
          LocaleKeys.app_account_whatsapp.tr(),
          () => ExternalLinks.whatsapp(store.whatsapp!),
        ),
      if (store.email != null)
        (LucideIcons.mail, LocaleKeys.app_account_email.tr(), () => ExternalLinks.email(store.email!)),
    ];
    if (actions.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.accentLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.headset, color: colors.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(LocaleKeys.app_account_help.tr(), style: text.titleSmall!.copyWith(color: colors.heading)),
                    Text(LocaleKeys.app_account_helpBody.tr(), style: text.labelSmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (icon, label, onTap) in actions)
                ActionChip(
                  avatar: Icon(icon, size: 16, color: colors.accent),
                  label: Text(label),
                  onPressed: onTap,
                  backgroundColor: colors.surface,
                  side: BorderSide(color: colors.accentLine),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SignOut extends StatelessWidget {
  const _SignOut();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.danger,
        side: BorderSide(color: colors.border),
        minimumSize: const Size.fromHeight(AppSize.buttonLg),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSize.radiusMd)),
      ),
      onPressed: () async {
        final session = context.read<SessionCubit>();
        final sure = await confirmAction(
          context,
          title: LocaleKeys.web_account_signOut.tr(),
          message: LocaleKeys.app_account_signOutConfirm.tr(),
          confirmLabel: LocaleKeys.web_account_signOut.tr(),
          destructive: true,
        );
        if (sure) await session.signOut(deviceToken: await getIt<PushCoordinator>().deviceToken());
      },
      icon: const Icon(LucideIcons.logOut, size: 18),
      label: Text(LocaleKeys.web_account_signOut.tr()),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          Opacity(opacity: 0.7, child: DurraLogo(height: 26, tone: colors.isDark ? LogoTone.light : LogoTone.dark)),
          const SizedBox(height: 8),
          LatinText(
            LocaleKeys.app_account_version.tr(namedArgs: {'version': AppInfo.display}),
            style: AppText.latin(11, color: colors.mutedText),
          ),
        ],
      ),
    );
  }
}
