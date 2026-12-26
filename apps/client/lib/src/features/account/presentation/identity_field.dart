import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../core/helpers/field_errors.dart';
import '../../../core/shared/models/user_model.dart';
import 'phone_screen.dart';
import 'security_screen.dart';

/// The current password before a change that could take the account over
/// (website account/identity-field.tsx). A Google or Apple account without a
/// password sets one first: those sign-ins wait for the Firebase project
/// (BUILD-PLAN §13 Q2), and then send `IdentityProof.idToken` instead.
class IdentityField extends StatelessWidget {
  const IdentityField({
    super.key,
    required this.user,
    required this.controller,
    this.failure,
    this.error,
    this.hint,
    this.onSubmitted,
    this.textInputAction,
  });

  final UserModel user;
  final TextEditingController controller;

  /// The server's answer: `current_password` errors show under the field.
  final Failure? failure;

  /// The app's own check (nothing typed).
  final String? error;
  final String? hint;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;

  /// The error for an empty password, or null.
  static String? check(TextEditingController controller) =>
      controller.text.isEmpty ? LocaleKeys.web_auth_errors_password.tr() : null;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (!user.confirmsWithPassword) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(LocaleKeys.app_account_confirmNeedsPassword.tr(), style: text.bodySmall!.copyWith(height: 1.6)),
          const SizedBox(height: 10),
          DurraButton(
            label: user.phoneVerified
                ? LocaleKeys.web_account_firstPasswordOpen.tr()
                : LocaleKeys.web_account_phoneAdd.tr(),
            variant: DurraButtonVariant.outline,
            onPressed: () => user.phoneVerified ? Go.to(const FirstPasswordScreen()) : PhoneScreen.open(),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PasswordField(
          label: LocaleKeys.web_account_currentPassword.tr(),
          controller: controller,
          errorText: error ?? fieldMessage(failure, 'current_password', namespace: 'web.auth.errors'),
          textInputAction: textInputAction ?? TextInputAction.done,
          onSubmitted: onSubmitted,
        ),
        if (hint != null) ...[const SizedBox(height: 6), Text(hint!, style: text.labelSmall!.copyWith(height: 1.5))],
      ],
    );
  }
}

/// Asks for the password again after a wrong one, without losing the step the
/// customer is on. Null when they close it.
class PasswordAgainSheet extends StatefulWidget {
  const PasswordAgainSheet({super.key, required this.user, required this.failure});

  final UserModel user;
  final Failure failure;

  static Future<String?> open(BuildContext context, {required UserModel user, required Failure failure}) =>
      SheetScaffold.show<String>(
        context,
        builder: (_) => PasswordAgainSheet(user: user, failure: failure),
      );

  @override
  State<PasswordAgainSheet> createState() => _PasswordAgainSheetState();
}

class _PasswordAgainSheetState extends State<PasswordAgainSheet> {
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final error = IdentityField.check(_password);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, _password.text);
  }

  @override
  Widget build(BuildContext context) => SheetScaffold(
    title: LocaleKeys.app_account_confirmTitle.tr(),
    footer: DurraButton(label: LocaleKeys.web_auth_verifySubmit.tr(), expand: true, onPressed: _submit),
    child: IdentityField(
      user: widget.user,
      controller: _password,
      failure: widget.failure,
      error: _error,
      onSubmitted: (_) => _submit(),
    ),
  );
}
