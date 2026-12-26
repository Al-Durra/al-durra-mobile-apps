import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../core/helpers/field_errors.dart';
import '../../../core/helpers/identity_proof.dart';
import '../../../core/shared/cubits/session/session_cubit.dart';
import '../../../core/shared/models/user_model.dart';
import '../data/account_repository.dart';
import 'identity_field.dart';
import 'phone_screen.dart';

/// Account details (account/profile.tsx): the name, the email (a new one
/// waits for its link) and the mobile number.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _name = TextEditingController(text: context.read<SessionCubit>().state.user?.name);
  String? _nameError;
  bool _saving = false;
  bool _resending = false;
  bool _cancelling = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final name = _name.text.trim();
    if (name.length < 2) {
      setState(() => _nameError = LocaleKeys.web_checkout_errors_name.tr());
      return;
    }
    FocusScope.of(context).unfocus();
    final session = context.read<SessionCubit>();
    setState(() => _saving = true);
    final result = await AccountRepository().updateProfile(name: name);
    if (!mounted) return;
    setState(() => _saving = false);
    result.when(
      (user) {
        session.updateUser(user);
        Haptics.confirmed();
        MessageUtils.showSnackBar(LocaleKeys.web_account_profileSaved, type: MessageType.success);
      },
      (failure) {
        final field = fieldMessage(failure, 'name', namespace: 'web.checkout.errors');
        if (field != null) {
          setState(() => _nameError = field);
        } else {
          MessageUtils.showFailure(failure);
        }
      },
    );
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    final result = await AccountRepository().resendEmailVerification();
    if (!mounted) return;
    setState(() => _resending = false);
    result.when(
      (_) => MessageUtils.showSnackBar(LocaleKeys.web_auth_verificationSentToast, type: MessageType.success),
      MessageUtils.showFailure,
    );
  }

  /// Drops the new address: the current one stays.
  Future<void> _cancelPending() async {
    final session = context.read<SessionCubit>();
    setState(() => _cancelling = true);
    final result = await AccountRepository().cancelPendingEmail();
    if (result.isSuccess()) await session.refreshUser();
    if (!mounted) return;
    setState(() => _cancelling = false);
    result.when(
      (_) => MessageUtils.showSnackBar(LocaleKeys.app_account_emailPendingCancelled, type: MessageType.success),
      MessageUtils.showFailure,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final user = context.select<SessionCubit, UserModel?>((c) => c.state.user);
    if (user == null) return const Scaffold();
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(title: Text(LocaleKeys.web_account_profileTitle.tr())),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 32),
        children: [
          Reveal(
            child: _Block(
              children: [
                DurraField(
                  label: LocaleKeys.web_account_name.tr(),
                  controller: _name,
                  enabled: !_saving,
                  errorText: _nameError,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _saveName(),
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                  },
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: DurraButton(
                    label: _saving ? LocaleKeys.web_account_saving.tr() : LocaleKeys.web_account_save.tr(),
                    busy: _saving,
                    onPressed: _saveName,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Reveal(
            delay: AppMotion.stagger(1),
            child: _Block(
              children: [
                _ValueRow(
                  icon: LucideIcons.mail,
                  label: LocaleKeys.web_account_email.tr(),
                  value: user.email ?? LocaleKeys.app_account_emailNone.tr(),
                  latin: user.email != null,
                  badge: user.email != null
                      ? DurraBadge(LocaleKeys.app_account_emailVerified.tr(), tone: BadgeTone.success)
                      : null,
                  action: user.email == null
                      ? LocaleKeys.web_account_emailAdd.tr()
                      : LocaleKeys.web_account_emailChange.tr(),
                  onAction: () => _EmailSheet.open(context),
                ),
                if (user.pendingEmail != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.warning.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppSize.radiusMd),
                      border: Border.all(color: colors.warning.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocaleKeys.web_account_emailPending.tr(namedArgs: {'email': user.pendingEmail!}),
                          style: text.bodySmall!.copyWith(color: colors.heading),
                        ),
                        Wrap(
                          spacing: 16,
                          children: [
                            TextButton(
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: _resending || _cancelling ? null : _resend,
                              child: _resending
                                  ? const ButtonSpinner(size: 14)
                                  : Text(LocaleKeys.web_account_verifyResend.tr()),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                                foregroundColor: colors.danger,
                              ),
                              onPressed: _resending || _cancelling ? null : _cancelPending,
                              child: _cancelling
                                  ? const ButtonSpinner(size: 14)
                                  : Text(LocaleKeys.web_account_cancel.tr()),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                Divider(color: colors.border, height: 28),
                _ValueRow(
                  icon: LucideIcons.smartphone,
                  label: LocaleKeys.web_account_phone.tr(),
                  value: user.phone ?? LocaleKeys.app_account_phoneNone.tr(),
                  latin: user.phone != null,
                  badge: user.phoneVerified
                      ? DurraBadge(LocaleKeys.web_account_phoneVerified.tr(), tone: BadgeTone.success)
                      : null,
                  action: user.phone == null
                      ? LocaleKeys.web_account_phoneAdd.tr()
                      : LocaleKeys.web_account_phoneChange.tr(),
                  onAction: () => PhoneScreen.open(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.action,
    required this.onAction,
    this.latin = false,
    this.badge,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool latin;
  final Widget? badge;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Icon(icon, size: 20, color: colors.accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(label, style: text.labelSmall!.copyWith(color: colors.mutedText)),
                  if (badge != null) ...[const SizedBox(width: 6), badge!],
                ],
              ),
              const SizedBox(height: 2),
              latin
                  ? LatinText(
                      value,
                      style: AppText.latin(14, weight: FontWeight.w500, color: colors.heading),
                    )
                  : Text(value, style: text.bodyMedium!.copyWith(color: colors.mutedText)),
            ],
          ),
        ),
        TextButton(onPressed: onAction, child: Text(action)),
      ],
    );
  }
}

/// A new email, confirmed with the password: it waits in `pendingEmail` until
/// the customer opens the link.
class _EmailSheet extends StatefulWidget {
  const _EmailSheet();

  static Future<void> open(BuildContext context) =>
      SheetScaffold.show<void>(context, builder: (_) => const _EmailSheet());

  @override
  State<_EmailSheet> createState() => _EmailSheetState();
}

class _EmailSheetState extends State<_EmailSheet> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  String? _passwordError;
  Failure? _failure;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    final valid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    final passwordError = IdentityField.check(_password);
    setState(() {
      _error = valid ? null : LocaleKeys.web_checkout_errors_email.tr();
      _passwordError = passwordError;
      _failure = null;
    });
    if (!valid || passwordError != null) return;
    final session = context.read<SessionCubit>();
    setState(() => _busy = true);
    final result = await AccountRepository().changeEmail(email, proof: IdentityProof.password(_password.text));
    if (!mounted) return;
    setState(() => _busy = false);
    result.when(
      (user) {
        session.updateUser(user);
        MessageUtils.showSnackBar(LocaleKeys.web_auth_verificationSentToast, type: MessageType.success);
        Navigator.pop(context);
      },
      (failure) => setState(() {
        _failure = failure;
        _error = failure.fieldError('current_password') != null
            ? null
            : fieldMessage(failure, 'email', namespace: 'web.checkout.errors') ?? MessageUtils.resolve(failure);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<SessionCubit, UserModel?>((c) => c.state.user);
    return user == null ? const SizedBox.shrink() : _sheet(context, user);
  }

  Widget _sheet(BuildContext context, UserModel user) => SheetScaffold(
    title: LocaleKeys.web_account_newEmail.tr(),
    busy: _busy,
    footer: DurraButton(
      label: LocaleKeys.web_account_emailSend.tr(),
      expand: true,
      busy: _busy,
      onPressed: user.confirmsWithPassword ? _send : null,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          LocaleKeys.web_account_newEmailHint.tr(),
          style: Theme.of(context).textTheme.bodySmall!.copyWith(height: 1.6),
        ),
        const SizedBox(height: 14),
        DurraField(
          label: LocaleKeys.web_account_newEmail.tr(),
          controller: _email,
          ltr: true,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          errorText: _error,
          enabled: !_busy,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        const SizedBox(height: 14),
        IdentityField(
          user: user,
          controller: _password,
          failure: _failure,
          error: _passwordError,
          hint: LocaleKeys.web_account_confirmPasswordHint.tr(),
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => _send(),
        ),
      ],
    ),
  );
}
