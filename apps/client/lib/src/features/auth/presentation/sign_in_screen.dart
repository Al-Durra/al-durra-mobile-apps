import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../core/helpers/field_errors.dart';
import '../../../core/widgets/support_actions.dart';
import '../cubit/auth_cubit.dart';
import 'auth_scaffold.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';
import 'two_factor_screen.dart';

/// Sign in (website auth/login.tsx): one field for the mobile number or the
/// email, and the password. Returns to where the customer came from, or
/// continues to [then] (checkout).
class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key, this.then});

  final Widget? then;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AuthCubit(),
    child: _SignInView(then: then),
  );
}

class _SignInView extends StatefulWidget {
  const _SignInView({required this.then});

  final Widget? then;

  @override
  State<_SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<_SignInView> {
  final _login = TextEditingController();
  final _password = TextEditingController();
  String? _loginError;
  String? _passwordError;

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  /// A number goes as E.164 (Egyptian numbers may start with 01); anything else is an email.
  String _normalised(String input) {
    final value = normaliseDigits(input.trim());
    final looksLikePhone = RegExp(r'^\+?[\d\s\-()]{7,}$').hasMatch(value);
    if (!looksLikePhone) return value;
    return Phone.toE164(value) ?? value;
  }

  void _submit() {
    final login = _login.text.trim();
    setState(() {
      _loginError = login.isEmpty ? LocaleKeys.web_auth_errors_login.tr() : null;
      _passwordError = _password.text.isEmpty ? LocaleKeys.web_auth_errors_password.tr() : null;
    });
    if (_loginError != null || _passwordError != null) return;
    FocusScope.of(context).unfocus();
    context.read<AuthCubit>().login(login: _normalised(login), password: _password.text);
  }

  void _finish() {
    final then = widget.then;
    then == null ? Go.back() : Go.off(then);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return BlocConsumer<AuthCubit, AuthState>(
      // The code screen shares the cubit and answers for itself.
      listenWhen: (_, state) => state.action == AuthAction.login,
      listener: (context, state) async {
        if (state.done(AuthAction.login)) {
          if (!state.needsCode || await TwoFactorScreen.open(context)) _finish();
        } else if (state.status.isError && state.failure is! ValidationFailure) {
          MessageUtils.showFailure(state.failure!);
        }
      },
      builder: (context, state) {
        final busy = state.busy(AuthAction.login);
        final failure = state.failure;
        return AuthScaffold(
          busy: busy,
          eyebrow: LocaleKeys.web_auth_eyebrow.tr(),
          title: LocaleKeys.web_auth_title.tr(),
          description: LocaleKeys.web_auth_description.tr(),
          children: [
            DurraField(
              label: LocaleKeys.web_auth_login.tr(),
              helper: LocaleKeys.web_auth_loginHint.tr(),
              controller: _login,
              enabled: !busy,
              ltr: true,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.username, AutofillHints.telephoneNumber, AutofillHints.email],
              errorText: _loginError ?? fieldMessage(failure, 'login', namespace: 'web.auth.errors'),
              onChanged: (_) => context.read<AuthCubit>().clearError(),
            ),
            if (failure?.fieldError('login') == 'accountDeleted') ...[
              const SizedBox(height: 10),
              const SupportActions(),
            ],
            const SizedBox(height: 16),
            PasswordField(
              label: LocaleKeys.web_auth_password.tr(),
              controller: _password,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              errorText: _passwordError ?? fieldMessage(failure, 'password', namespace: 'web.auth.errors'),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: busy ? null : () => Go.to(const ForgotPasswordScreen()),
                child: Text(LocaleKeys.web_auth_forgotLink.tr()),
              ),
            ),
            const SizedBox(height: 8),
            DurraButton(
              label: busy ? LocaleKeys.web_auth_signingIn.tr() : LocaleKeys.web_auth_submit.tr(),
              size: DurraButtonSize.lg,
              expand: true,
              busy: busy,
              onPressed: _submit,
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(child: Divider(color: colors.border)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(LocaleKeys.web_auth_noAccount.tr(), style: Theme.of(context).textTheme.bodySmall),
                ),
                Expanded(child: Divider(color: colors.border)),
              ],
            ),
            const SizedBox(height: 14),
            DurraButton(
              label: LocaleKeys.web_auth_registerLink.tr(),
              variant: DurraButtonVariant.outline,
              size: DurraButtonSize.lg,
              expand: true,
              onPressed: busy ? null : () => Go.off(RegisterScreen(then: widget.then)),
            ),
          ],
        );
      },
    );
  }
}
