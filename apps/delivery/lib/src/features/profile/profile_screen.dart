import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/server_setup_screen.dart';
import '../../config/env/app_env.dart';
import '../../config/language/locale_keys.g.dart';
import '../../core/di/service_locator.dart';
import '../../core/helpers/external_links.dart';
import '../../core/push/push_coordinator.dart';
import '../../core/shared/cubits/app_config/app_config_cubit.dart';
import '../../core/shared/cubits/session/session_cubit.dart';
import '../../core/shared/cubits/settings/settings_cubit.dart';

/// Name and phone, settings, the store's contacts, version, sign out.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static String themeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.light => LocaleKeys.app_profile_themes_light.tr(),
    ThemeMode.dark => LocaleKeys.app_profile_themes_dark.tr(),
    ThemeMode.system => LocaleKeys.app_profile_themes_system.tr(),
  };

  Future<void> _pickLanguage(BuildContext context) async {
    final settings = context.read<SettingsCubit>();
    final code = await SheetScaffold.show<String>(
      context,
      builder: (_) => ChoiceSheet<String>(
        title: LocaleKeys.app_profile_language.tr(),
        selected: settings.state.locale.languageCode,
        options: {'ar': LocaleKeys.app_profile_languages_ar.tr(), 'en': LocaleKeys.app_profile_languages_en.tr()},
      ),
    );
    if (code != null && context.mounted) await settings.setLocale(context, Locale(code));
  }

  Future<void> _pickTheme(BuildContext context) async {
    final settings = context.read<SettingsCubit>();
    final mode = await SheetScaffold.show<ThemeMode>(
      context,
      builder: (_) => ChoiceSheet<ThemeMode>(
        title: LocaleKeys.app_profile_theme.tr(),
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

  Future<void> _signOut(BuildContext context) async {
    final session = context.read<SessionCubit>();
    final ok = await confirmAction(
      context,
      title: LocaleKeys.app_profile_signOut.tr(),
      message: LocaleKeys.app_profile_signOutConfirm.tr(),
      confirmLabel: LocaleKeys.app_profile_signOut.tr(),
      destructive: true,
    );
    if (ok) await session.signOut(deviceToken: await getIt<PushCoordinator>().deviceToken());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final driver = context.select((SessionCubit s) => s.state.driver);
    final settings = context.watch<SettingsCubit>().state;
    final store = context.select((AppConfigCubit c) => c.state.store);
    final initials = (driver?.name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p.characters.first)
        .join();

    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(title: Text(LocaleKeys.app_profile_title.tr())),
      body: ListView(
        padding: const EdgeInsets.all(AppSize.gutter),
        children: [
          Reveal(
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: ColorManager.night,
                borderRadius: BorderRadius.circular(AppSize.radiusLg),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [colors.accent, ColorManager.darkAccentInk]),
                    ),
                    child: Text(
                      initials.isEmpty ? '—' : initials,
                      style: AppText.display(20, color: ColorManager.night),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(driver?.name ?? '—', style: AppText.display(19, color: const Color(0xFFFAFAF9))),
                        if (driver != null && driver.phoneFormatted.isNotEmpty)
                          LatinText(driver.phoneFormatted, style: AppText.latin(13, color: const Color(0xB3FAFAF9))),
                      ],
                    ),
                  ),
                  DurraBadge(LocaleKeys.app_badge.tr(), tone: BadgeTone.gold),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Reveal.indexed(
            1,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.tint(colors.success),
                borderRadius: BorderRadius.circular(AppSize.radiusMd),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.shieldCheck, size: 18, color: colors.success),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      LocaleKeys.app_profile_privacy.tr(),
                      style: text.bodySmall!.copyWith(color: colors.heading, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Reveal.indexed(
            2,
            child: MenuGroup(
              title: LocaleKeys.app_profile_settings.tr(),
              rows: [
                MenuRow(
                  icon: LucideIcons.languages,
                  label: LocaleKeys.app_profile_language.tr(),
                  value: settings.isArabic
                      ? LocaleKeys.app_profile_languages_ar.tr()
                      : LocaleKeys.app_profile_languages_en.tr(),
                  onTap: () => _pickLanguage(context),
                ),
                MenuRow(
                  icon: settings.themeMode == ThemeMode.dark ? LucideIcons.moon : LucideIcons.sun,
                  label: LocaleKeys.app_profile_theme.tr(),
                  value: themeLabel(settings.themeMode),
                  onTap: () => _pickTheme(context),
                ),
                if (!AppEnv.isProd)
                  MenuRow(
                    icon: LucideIcons.server,
                    label: LocaleKeys.app_server_title.tr(),
                    value: isDemo ? LocaleKeys.app_server_demoValue.tr() : ServerAddress.host(serverAddress),
                    onTap: () => Go.to(const ServerSetupScreen()),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Reveal.indexed(
            3,
            child: MenuGroup(
              title: LocaleKeys.app_profile_store.tr(),
              rows: [
                if (store.hotline != null)
                  MenuRow(
                    icon: LucideIcons.phone,
                    label: LocaleKeys.app_profile_callStore.tr(),
                    onTap: () => ExternalLinks.call(store.hotline!),
                  ),
                if (store.whatsapp != null)
                  MenuRow(
                    icon: LucideIcons.messageCircle,
                    label: LocaleKeys.app_profile_whatsapp.tr(),
                    onTap: () => ExternalLinks.whatsapp(store.whatsapp!),
                  ),
                if (store.email != null)
                  MenuRow(
                    icon: LucideIcons.mail,
                    label: LocaleKeys.app_profile_email.tr(),
                    onTap: () => ExternalLinks.email(store.email!),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          DurraButton(
            label: LocaleKeys.app_profile_signOut.tr(),
            icon: LucideIcons.logOut,
            variant: DurraButtonVariant.outline,
            expand: true,
            onPressed: () => _signOut(context),
          ),
          const SizedBox(height: 28),
          Center(
            child: DurraLogo(
              height: 26,
              tone: Theme.of(context).brightness == Brightness.dark ? LogoTone.light : LogoTone.dark,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              LocaleKeys.app_profile_version.tr(namedArgs: {'version': AppInfo.display}),
              style: text.bodySmall!.copyWith(color: colors.mutedText),
            ),
          ),
        ],
      ),
    );
  }
}

class MenuGroup extends StatelessWidget {
  const MenuGroup({super.key, required this.rows, this.title});

  final List<MenuRow> rows;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (rows.isEmpty) return const SizedBox.shrink();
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

class MenuRow extends StatelessWidget {
  const MenuRow({super.key, required this.icon, required this.label, required this.onTap, this.value});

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

class ChoiceSheet<T> extends StatelessWidget {
  const ChoiceSheet({
    super.key,
    required this.title,
    required this.selected,
    required this.options,
    this.icons = const {},
  });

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
