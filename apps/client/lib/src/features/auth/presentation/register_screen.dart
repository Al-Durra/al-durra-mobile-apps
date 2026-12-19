import 'dart:async';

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
import 'sign_in_screen.dart';
import 'verify_code_screen.dart';

/// Create an account (website auth/register.tsx + verify-phone.tsx):
/// the details, then the code sent to the phone, then the account.
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key, this.then});

  final Widget? then;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AuthCubit(),
    child: _RegisterView(then: then),
  );
}

class _RegisterView extends StatefulWidget {
  const _RegisterView({required this.then});

  final Widget? then;

  @override
  State<_RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<_RegisterView> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String _country = Phone.defaultCountry;
  Map<String, String> _errors = const {};
  String? _e164;

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> _check() {
    final email = _email.text.trim();
    return {
      if (_name.text.trim().length < 2) 'name': LocaleKeys.web_auth_errors_name.tr(),
      if (Phone.toE164(_phone.text, country: _country) == null) 'phone': LocaleKeys.web_auth_errors_phone.tr(),
      if (email.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email))
        'email': LocaleKeys.web_auth_errors_email.tr(),
      if (_password.text.length < 8) 'password': LocaleKeys.web_auth_errors_passwordWeak.tr(),
      if (_confirm.text != _password.text) 'password_confirmation': LocaleKeys.web_auth_errors_passwordMismatch.tr(),
    };
  }

  void _submit() {
    final errors = _check();
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;
    FocusScope.of(context).unfocus();
    _e164 = Phone.toE164(_phone.text, country: _country);
    context.read<AuthCubit>().sendCode(purpose: CodePurpose.register, phone: _e164);
  }

  Future<void> _onVerified(BuildContext codeContext, String token) async {
    final cubit = context.read<AuthCubit>();
    final email = _email.text.trim();
    await cubit.register(
      name: _name.text.trim(),
      phone: _e164!,
      password: _password.text,
      email: email.isEmpty ? null : email,
    );
    final state = cubit.state;
    if (state.done(AuthAction.register)) {
      MessageUtils.showSnackBar(LocaleKeys.web_auth_registeredToast, type: MessageType.success);
      final then = widget.then;
      Go.popToFirst();
      if (then != null) unawaited(Go.to(then));
    } else if (state.failure != null) {
      // Details the server refused (email taken, weak password): back to the form.
      if (codeContext.mounted) Navigator.pop(codeContext);
      if (state.failure is ValidationFailure) {
        setState(
          () => _errors = {
            for (final f in const ['name', 'phone', 'email', 'password', 'password_confirmation'])
              f: ?fieldMessage(state.failure, f, namespace: 'web.auth.errors'),
          },
        );
      } else {
        MessageUtils.showFailure(state.failure!);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      // Only while this form is on top: a resend from the code screen is its own business.
      listenWhen: (a, b) => b.action == AuthAction.sendCode && a != b && (ModalRoute.of(context)?.isCurrent ?? false),
      listener: (context, state) {
        if (state.done(AuthAction.sendCode)) {
          unawaited(
            VerifyCodeScreen.open(context, phone: _e164!, purpose: CodePurpose.register, onVerified: _onVerified),
          );
        } else if (state.status.isError) {
          final failure = state.failure!;
          if (failure.hasCode('phone.taken')) {
            setState(() => _errors = {'phone': LocaleKeys.web_auth_errors_phoneTaken.tr()});
          } else if (failure is ValidationFailure) {
            setState(() => _errors = {'phone': ?fieldMessage(failure, 'phone', namespace: 'web.auth.errors')});
          } else {
            MessageUtils.showFailure(failure);
          }
        }
      },
      builder: (context, state) {
        final busy = state.isBusy;
        return AuthScaffold(
          busy: busy,
          eyebrow: LocaleKeys.web_auth_registerEyebrow.tr(),
          title: LocaleKeys.web_auth_registerTitle.tr(),
          description: LocaleKeys.web_auth_registerDescription.tr(),
          children: [
            DurraField(
              label: LocaleKeys.web_auth_name.tr(),
              controller: _name,
              enabled: !busy,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              errorText: _errors['name'],
            ),
            const SizedBox(height: 16),
            PhoneField(
              label: LocaleKeys.web_auth_phone.tr(),
              controller: _phone,
              country: _country,
              enabled: !busy,
              onCountryChanged: (c) => setState(() => _country = c),
              textInputAction: TextInputAction.next,
              errorText: _errors['phone'],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(LocaleKeys.web_auth_phoneCodeHint.tr(), style: Theme.of(context).textTheme.labelSmall),
            ),
            const SizedBox(height: 16),
            DurraField(
              label: LocaleKeys.web_auth_emailOptional.tr(),
              hint: LocaleKeys.web_auth_emailOptionalHint.tr(),
              controller: _email,
              enabled: !busy,
              ltr: true,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              errorText: _errors['email'],
            ),
            const SizedBox(height: 16),
            PasswordField(
              label: LocaleKeys.web_auth_password.tr(),
              controller: _password,
              newPassword: true,
              textInputAction: TextInputAction.next,
              errorText: _errors['password'],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(LocaleKeys.web_auth_passwordHint.tr(), style: Theme.of(context).textTheme.labelSmall),
            ),
            const SizedBox(height: 16),
            PasswordField(
              label: LocaleKeys.web_auth_passwordConfirmation.tr(),
              controller: _confirm,
              newPassword: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              errorText: _errors['password_confirmation'],
            ),
            const SizedBox(height: 24),
            DurraButton(
              label: state.busy(AuthAction.sendCode)
                  ? LocaleKeys.web_auth_sending.tr()
                  : LocaleKeys.web_auth_registerSubmit.tr(),
              size: DurraButtonSize.lg,
              expand: true,
              busy: state.busy(AuthAction.sendCode),
              onPressed: _submit,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(LocaleKeys.web_auth_haveAccount.tr(), style: Theme.of(context).textTheme.bodySmall),
                TextButton(
                  onPressed: busy ? null : () => Go.off(SignInScreen(then: widget.then)),
                  child: Text(LocaleKeys.web_auth_loginLink.tr()),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
