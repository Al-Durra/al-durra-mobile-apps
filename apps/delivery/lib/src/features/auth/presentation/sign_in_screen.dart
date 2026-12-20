import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/main_shell.dart';
import '../../../app/server_setup_screen.dart';
import '../../../config/env/app_env.dart';
import '../../../config/language/locale_keys.g.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/fixtures/driver_fixtures.dart';
import '../../../core/helpers/external_links.dart';
import '../../../core/shared/cubits/app_config/app_config_cubit.dart';
import '../../../core/shared/cubits/session/session_cubit.dart';
import '../data/auth_repository.dart';

/// Phone and password from the store (BUILD-PLAN §8.2). No sign-up.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, this.repository});

  final AuthRepository? repository;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  String _country = Phone.defaultCountry;
  String? _phoneError;
  String? _passwordError;
  bool _busy = false;

  late final AuthRepository _repo = widget.repository ?? AuthRepository();

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  /// The handoff's field codes, in the driver's words.
  static String? _phoneMessage(String? code) => switch (code) {
    null => null,
    'failed' => LocaleKeys.app_auth_failed.tr(),
    'throttled' => LocaleKeys.app_auth_throttled.tr(),
    'deactivated' => LocaleKeys.app_auth_deactivated.tr(),
    'required' => LocaleKeys.app_auth_phoneRequired.tr(),
    _ => LocaleKeys.errors_validation.tr(),
  };

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final number = _phone.text.trim();
    final e164 = Phone.toE164(number, country: _country);
    setState(() {
      _phoneError = number.isEmpty
          ? LocaleKeys.app_auth_phoneRequired.tr()
          : e164 == null
          ? LocaleKeys.ui_phone_invalid.tr()
          : null;
      _passwordError = _password.text.isEmpty ? LocaleKeys.app_auth_passwordRequired.tr() : null;
    });
    if (_phoneError != null || _passwordError != null) return;

    final session = context.read<SessionCubit>();
    setState(() => _busy = true);
    final result = await _repo.login(phone: e164!, password: _password.text);
    if (!mounted) return;
    await result.when(
      (s) async {
        await session.signedIn(s);
        Haptics.confirmed();
        await Go.fadeOffAll(const MainShell());
      },
      (failure) async {
        setState(() {
          _busy = false;
          final phoneCode = failure.fieldError('phone');
          _phoneError = _phoneMessage(phoneCode);
          _passwordError = failure.fieldError('password') == null ? null : LocaleKeys.app_auth_passwordRequired.tr();
          if (phoneCode == null && _passwordError == null) {
            MessageUtils.showSnackBar(MessageUtils.resolve(failure), type: MessageType.error);
          }
        });
        if (failure.fieldError('phone') == 'failed') Haptics.alarm();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final hotline = context.select((AppConfigCubit c) => c.state.store.hotline);
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: colors.page,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: AutofillGroup(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(AppSize.gutter + 4, 32, AppSize.gutter + 4, 32),
                  children: [
                    Reveal(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              DurraMark(height: 38, color: colors.accent),
                              const Spacer(),
                              DurraBadge(LocaleKeys.app_badge.tr(), tone: BadgeTone.gold, icon: LucideIcons.bike),
                            ],
                          ),
                          const SizedBox(height: 28),
                          Eyebrow(LocaleKeys.app_auth_eyebrow.tr()),
                          const SizedBox(height: 12),
                          Text(LocaleKeys.app_auth_title.tr(), style: AppText.display(26, color: colors.heading)),
                          const SizedBox(height: 8),
                          Text(
                            LocaleKeys.app_auth_body.tr(),
                            style: text.bodyMedium!.copyWith(color: colors.mutedText, height: 1.7),
                          ),
                          const SizedBox(height: 28),
                        ],
                      ),
                    ),
                    Reveal(
                      delay: AppMotion.stagger(2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PhoneField(
                            label: LocaleKeys.app_auth_phone.tr(),
                            controller: _phone,
                            country: _country,
                            onCountryChanged: (c) => setState(() => _country = c),
                            errorText: _phoneError,
                            enabled: !_busy,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) {
                              if (_phoneError != null) setState(() => _phoneError = null);
                            },
                          ),
                          const SizedBox(height: 14),
                          PasswordField(
                            label: LocaleKeys.app_auth_password.tr(),
                            controller: _password,
                            errorText: _passwordError,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: 24),
                          DurraButton(
                            label: LocaleKeys.app_auth_submit.tr(),
                            size: DurraButtonSize.lg,
                            expand: true,
                            busy: _busy,
                            onPressed: _submit,
                          ),
                          if (isDemo) ...[
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${LocaleKeys.app_auth_demo.tr()}  ',
                                  style: Theme.of(context).textTheme.bodySmall!.copyWith(color: colors.mutedText),
                                ),
                                LatinText(
                                  '01112345678 · ${DriverFixtures.demoPassword}',
                                  style: AppText.latin(12, color: colors.mutedText),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 28),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(AppSize.radiusMd),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              children: [
                                Icon(LucideIcons.info, size: 18, color: colors.mutedText),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    LocaleKeys.app_auth_noAccount.tr(),
                                    style: text.bodySmall!.copyWith(color: colors.mutedText, height: 1.5),
                                  ),
                                ),
                                if (hotline != null)
                                  IconButton(
                                    tooltip: LocaleKeys.app_auth_callStore.tr(),
                                    icon: Icon(LucideIcons.phone, color: colors.accent),
                                    onPressed: () => ExternalLinks.call(hotline),
                                  ),
                              ],
                            ),
                          ),
                          if (!AppEnv.isProd) ...[
                            const SizedBox(height: 12),
                            DurraButton(
                              label: LocaleKeys.app_server_title.tr(),
                              icon: LucideIcons.server,
                              variant: DurraButtonVariant.ghost,
                              onPressed: _busy ? null : () => Go.to(const ServerSetupScreen()),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
