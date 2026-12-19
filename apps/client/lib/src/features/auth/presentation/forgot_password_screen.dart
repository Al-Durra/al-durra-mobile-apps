import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../core/helpers/field_errors.dart';
import '../cubit/auth_cubit.dart';
import '../data/repositories/auth_repository.dart';
import 'auth_scaffold.dart';
import 'verify_code_screen.dart';

/// Forgot password (website forgot-password.tsx + reset-password-code.tsx):
/// a link by email, or a code by phone and a new password here. Unknown
/// accounts get the same neutral answer.
class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => AuthCubit(), child: const _ForgotView());
}

class _ForgotView extends StatefulWidget {
  const _ForgotView();

  @override
  State<_ForgotView> createState() => _ForgotViewState();
}

class _ForgotViewState extends State<_ForgotView> {
  bool _byPhone = true;
  final _phone = TextEditingController();
  final _email = TextEditingController();
  String _country = Phone.defaultCountry;
  String? _error;
  String? _e164;
  bool _linkSent = false;

  @override
  void dispose() {
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    final cubit = context.read<AuthCubit>();
    if (_byPhone) {
      _e164 = Phone.toE164(_phone.text, country: _country);
      setState(() => _error = _e164 == null ? LocaleKeys.web_auth_errors_phone.tr() : null);
      if (_e164 != null) cubit.sendCode(purpose: CodePurpose.resetPassword, phone: _e164);
    } else {
      final email = _email.text.trim();
      final valid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
      setState(() => _error = valid ? null : LocaleKeys.web_auth_errors_email.tr());
      if (valid) cubit.sendResetLink(email);
    }
  }

  Future<void> _onVerified(BuildContext codeContext, String token) async {
    final cubit = context.read<AuthCubit>();
    await Go.to(
      BlocProvider.value(
        value: cubit,
        child: _NewPasswordScreen(phone: _e164!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (a, b) => a != b && (ModalRoute.of(context)?.isCurrent ?? false),
      listener: (context, state) {
        if (state.done(AuthAction.sendCode)) {
          VerifyCodeScreen.open(
            context,
            phone: _e164!,
            purpose: CodePurpose.resetPassword,
            description: LocaleKeys.web_auth_resetCodeDescription.tr(
              namedArgs: {'phone': '\u200E${Phone.format(_e164!)}\u200E'},
            ),
            onVerified: _onVerified,
          );
        } else if (state.done(AuthAction.resetLink)) {
          setState(() => _linkSent = true);
        } else if (state.status.isError) {
          final failure = state.failure!;
          final field = fieldMessage(failure, _byPhone ? 'phone' : 'email', namespace: 'web.auth.errors');
          if (field != null) {
            setState(() => _error = field);
          } else {
            MessageUtils.showFailure(failure);
          }
        }
      },
      builder: (context, state) {
        final busy = state.isBusy;
        return AuthScaffold(
          busy: busy,
          eyebrow: LocaleKeys.web_auth_eyebrow.tr(),
          title: LocaleKeys.web_auth_forgotTitle.tr(),
          description: LocaleKeys.web_auth_forgotDescription.tr(),
          children: [
            Text(LocaleKeys.web_auth_forgotMethod.tr(), style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: true,
                  label: Text(LocaleKeys.web_auth_byPhone.tr()),
                  icon: const Icon(LucideIcons.smartphone, size: 16),
                ),
                ButtonSegment(
                  value: false,
                  label: Text(LocaleKeys.web_auth_byEmail.tr()),
                  icon: const Icon(LucideIcons.mail, size: 16),
                ),
              ],
              selected: {_byPhone},
              onSelectionChanged: busy
                  ? null
                  : (v) => setState(() {
                      _byPhone = v.first;
                      _error = null;
                      _linkSent = false;
                    }),
            ),
            const SizedBox(height: 20),
            AnimatedSwitcher(
              duration: AppMotion.of(context, AppMotion.quick),
              child: _byPhone
                  ? PhoneField(
                      key: const ValueKey('phone'),
                      label: LocaleKeys.web_auth_phone.tr(),
                      controller: _phone,
                      country: _country,
                      enabled: !busy,
                      onCountryChanged: (c) => setState(() => _country = c),
                      onSubmitted: (_) => _submit(),
                      errorText: _error,
                    )
                  : DurraField(
                      key: const ValueKey('email'),
                      label: LocaleKeys.web_auth_email.tr(),
                      controller: _email,
                      enabled: !busy,
                      ltr: true,
                      keyboardType: TextInputType.emailAddress,
                      onSubmitted: (_) => _submit(),
                      errorText: _error,
                    ),
            ),
            if (_linkSent) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.success.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppSize.radiusLg),
                  border: Border.all(color: colors.success.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.mailCheck, size: 18, color: colors.success),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(LocaleKeys.web_auth_resetLinkSent.tr(), style: Theme.of(context).textTheme.bodySmall),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            DurraButton(
              label: busy
                  ? LocaleKeys.web_auth_sending.tr()
                  : (_byPhone ? LocaleKeys.web_auth_forgotPhoneSubmit.tr() : LocaleKeys.web_auth_forgotSubmit.tr()),
              size: DurraButtonSize.lg,
              expand: true,
              busy: busy,
              onPressed: _submit,
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: busy ? null : Go.back, child: Text(LocaleKeys.web_auth_backToLogin.tr())),
          ],
        );
      },
    );
  }
}

class _NewPasswordScreen extends StatefulWidget {
  const _NewPasswordScreen({required this.phone});

  final String phone;

  @override
  State<_NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<_NewPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  Map<String, String> _errors = const {};

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    final errors = {
      if (_password.text.length < 8) 'password': LocaleKeys.web_auth_errors_passwordWeak.tr(),
      if (_confirm.text != _password.text) 'password_confirmation': LocaleKeys.web_auth_errors_passwordMismatch.tr(),
    };
    setState(() => _errors = errors);
    if (errors.isEmpty) context.read<AuthCubit>().resetPassword(phone: widget.phone, password: _password.text);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state.done(AuthAction.resetPassword)) {
          MessageUtils.showSnackBar(LocaleKeys.web_auth_resetDoneToast, type: MessageType.success);
          // The reset ended every session: back to the start, signed out.
          Go.popToFirst();
        } else if (state.status.isError && state.action == AuthAction.resetPassword) {
          final failure = state.failure!;
          if (failure is ValidationFailure) {
            setState(
              () => _errors = {
                for (final f in const ['password', 'password_confirmation'])
                  f: ?fieldMessage(failure, f, namespace: 'web.auth.errors'),
              },
            );
          } else {
            MessageUtils.showFailure(failure);
          }
        }
      },
      builder: (context, state) {
        final busy = state.isBusy;
        return AuthScaffold(
          busy: busy,
          eyebrow: LocaleKeys.web_auth_eyebrow.tr(),
          title: LocaleKeys.web_auth_resetTitle.tr(),
          description: LocaleKeys.web_auth_resetDescription.tr(),
          children: [
            PasswordField(
              label: LocaleKeys.web_account_newPassword.tr(),
              controller: _password,
              newPassword: true,
              textInputAction: TextInputAction.next,
              errorText: _errors['password'],
            ),
            const SizedBox(height: 16),
            PasswordField(
              label: LocaleKeys.web_auth_passwordConfirmation.tr(),
              controller: _confirm,
              newPassword: true,
              onSubmitted: (_) => _submit(),
              errorText: _errors['password_confirmation'],
            ),
            const SizedBox(height: 24),
            DurraButton(
              label: busy ? LocaleKeys.web_auth_saving.tr() : LocaleKeys.web_auth_resetSubmit.tr(),
              size: DurraButtonSize.lg,
              expand: true,
              busy: busy,
              onPressed: _submit,
            ),
          ],
        );
      },
    );
  }
}
