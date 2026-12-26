import 'dart:async';

import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/shell_tabs.dart';
import '../../../config/language/locale_keys.g.dart';
import '../../../core/helpers/field_errors.dart';
import '../../../core/helpers/identity_proof.dart';
import '../../../core/helpers/two_factor_message.dart';
import '../../../core/shared/cubits/session/session_cubit.dart';
import '../../../core/shared/models/user_model.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../auth/data/repositories/auth_repository.dart';
import '../../auth/presentation/verify_code_screen.dart';
import '../data/account_repository.dart';
import 'phone_screen.dart';
import 'two_factor_settings_screen.dart';

/// Password and sign-in (account/security.tsx): how the customer signs in,
/// the password (change it, or set a first one with a code), and deleting
/// the account.
class SecurityScreen extends StatelessWidget {
  const SecurityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final user = context.select<SessionCubit, UserModel?>((c) => c.state.user);
    if (user == null) return const Scaffold();
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(title: Text(LocaleKeys.app_account_security.tr())),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 32),
        children: [
          Reveal(
            child: _Panel(
              title: LocaleKeys.web_account_signInTitle.tr(),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in user.signInMethods)
                    DurraBadge(
                      trExists('web.account.signInMethods.$m') ? 'web.account.signInMethods.$m'.tr() : m,
                      tone: BadgeTone.outline,
                      icon: switch (m) {
                        'google' => LucideIcons.globe,
                        'apple' => LucideIcons.apple,
                        _ => LucideIcons.keyRound,
                      },
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Reveal(
            delay: AppMotion.stagger(1),
            child: _Panel(
              title: user.hasPassword
                  ? LocaleKeys.web_account_passwordTitle.tr()
                  : LocaleKeys.web_account_firstPasswordOpen.tr(),
              child: user.hasPassword
                  ? Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: DurraButton(
                        label: LocaleKeys.web_account_passwordTitle.tr(),
                        icon: LucideIcons.keyRound,
                        variant: DurraButtonVariant.outline,
                        onPressed: () => _PasswordSheet.open(context),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          user.phoneVerified
                              ? LocaleKeys.web_account_firstPasswordHint.tr(
                                  namedArgs: {'phone': '\u200E${user.phone}\u200E'},
                                )
                              : LocaleKeys.web_account_firstPasswordNeedsPhone.tr(),
                          style: text.bodySmall!.copyWith(height: 1.6),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: DurraButton(
                            label: user.phoneVerified
                                ? LocaleKeys.web_account_firstPasswordOpen.tr()
                                : LocaleKeys.web_account_phoneAdd.tr(),
                            variant: DurraButtonVariant.outline,
                            onPressed: () =>
                                user.phoneVerified ? Go.to(const FirstPasswordScreen()) : PhoneScreen.open(),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Reveal(
            delay: AppMotion.stagger(2),
            child: _TwoFactorPanel(user: user),
          ),
          const SizedBox(height: 28),
          Reveal(
            delay: AppMotion.stagger(3),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.danger.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(AppSize.radiusLg),
                border: Border.all(color: colors.danger.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(LocaleKeys.web_account_deleteTitle.tr(), style: AppText.display(16, color: colors.danger)),
                  const SizedBox(height: 6),
                  Text(LocaleKeys.web_account_deleteBody.tr(), style: text.bodySmall!.copyWith(height: 1.6)),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.danger,
                      side: BorderSide(color: colors.danger),
                    ),
                    onPressed: () => Go.to(const DeleteAccountScreen()),
                    icon: const Icon(LucideIcons.trash2, size: 18),
                    label: Text(LocaleKeys.web_account_deleteOpen.tr()),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Two-factor login: on or off, and how many recovery codes are left (website two-factor-card.tsx).
class _TwoFactorPanel extends StatelessWidget {
  const _TwoFactorPanel({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final on = user.twoFactorEnabled;
    return _Panel(
      title: LocaleKeys.web_account_twoFactorTitle.tr(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DurraBadge(
            on ? LocaleKeys.web_account_twoFactorOn.tr() : LocaleKeys.web_account_twoFactorOff.tr(),
            tone: on ? BadgeTone.success : BadgeTone.neutral,
            icon: on ? LucideIcons.shieldCheck : LucideIcons.shield,
          ),
          const SizedBox(height: 10),
          Text(
            on
                ? LocaleKeys.app_account_recoveryLeft.plural(user.recoveryCodesLeft)
                : LocaleKeys.web_account_twoFactorBody.tr(),
            style: text.bodySmall!.copyWith(height: 1.6),
          ),
          if (user.recoveryCodesLow)
            Text(
              LocaleKeys.web_account_recoveryLow.tr(),
              style: text.bodySmall!.copyWith(height: 1.6, color: colors.danger),
            ),
          const SizedBox(height: 12),
          DurraButton(
            label: on ? LocaleKeys.web_account_twoFactorManage.tr() : LocaleKeys.web_account_twoFactorSetUp.tr(),
            icon: LucideIcons.shieldCheck,
            variant: DurraButtonVariant.outline,
            onPressed: () => Go.to(const TwoFactorSettingsScreen()),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});

  final String title;
  final Widget child;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppText.display(15, color: colors.heading)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Change the password. Every other device is signed out.
class _PasswordSheet extends StatefulWidget {
  const _PasswordSheet();

  static Future<void> open(BuildContext context) =>
      SheetScaffold.show<void>(context, builder: (_) => const _PasswordSheet());

  @override
  State<_PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends State<_PasswordSheet> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  Failure? _failure;
  String? _localError;
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_next.text.length < 8) {
      setState(() => _localError = LocaleKeys.web_auth_errors_passwordWeak.tr());
      return;
    }
    setState(() {
      _busy = true;
      _failure = null;
      _localError = null;
    });
    final result = await AccountRepository().changePassword(current: _current.text, password: _next.text);
    if (!mounted) return;
    setState(() => _busy = false);
    result.when(
      (_) {
        Haptics.confirmed();
        MessageUtils.showSnackBar(
          '${LocaleKeys.web_account_passwordSaved.tr()} · ${LocaleKeys.app_account_signedOutOthers.tr()}',
          type: MessageType.success,
        );
        Navigator.pop(context);
      },
      (failure) {
        setState(() => _failure = failure);
        if (failure.fieldErrors.isEmpty) MessageUtils.showFailure(failure);
      },
    );
  }

  @override
  Widget build(BuildContext context) => SheetScaffold(
    title: LocaleKeys.web_account_passwordTitle.tr(),
    busy: _busy,
    footer: DurraButton(
      label: _busy ? LocaleKeys.web_account_saving.tr() : LocaleKeys.web_account_save.tr(),
      expand: true,
      busy: _busy,
      onPressed: _save,
    ),
    child: AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PasswordField(
            label: LocaleKeys.web_account_currentPassword.tr(),
            controller: _current,
            errorText: fieldMessage(_failure, 'current_password', namespace: 'web.auth.errors'),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          PasswordField(
            label: LocaleKeys.web_account_newPassword.tr(),
            controller: _next,
            newPassword: true,
            errorText: _localError ?? fieldMessage(_failure, 'password', namespace: 'web.auth.errors'),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 8),
          Text(LocaleKeys.web_auth_passwordHint.tr(), style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    ),
  );
}

/// A first password on a Google or Apple account: type it, then confirm
/// with a code to the account's phone (`reset_password`).
class FirstPasswordScreen extends StatelessWidget {
  const FirstPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => AuthCubit(), child: const _FirstPasswordView());
}

class _FirstPasswordView extends StatefulWidget {
  const _FirstPasswordView();

  @override
  State<_FirstPasswordView> createState() => _FirstPasswordViewState();
}

class _FirstPasswordViewState extends State<_FirstPasswordView> {
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _send() {
    if (_password.text.length < 8) {
      setState(() => _error = LocaleKeys.web_auth_errors_passwordWeak.tr());
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<AuthCubit>().sendCode(purpose: CodePurpose.firstPassword);
  }

  Future<void> _spend(BuildContext verifyContext, String token) async {
    final session = context.read<SessionCubit>();
    final result = await AccountRepository().setFirstPassword(password: _password.text, verificationToken: token);
    if (!mounted) return;
    result.when((_) {
      Haptics.confirmed();
      unawaited(session.refreshUser());
      MessageUtils.showSnackBar(
        '${LocaleKeys.app_account_passwordSet.tr()} · ${LocaleKeys.app_account_signedOutOthers.tr()}',
        type: MessageType.success,
      );
      Navigator.of(context)
        ..pop()
        ..pop();
    }, MessageUtils.showFailure);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final phone = context.select<SessionCubit, String?>((c) => c.state.user?.phoneE164) ?? '';
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
        if (state.done(AuthAction.sendCode)) {
          VerifyCodeScreen.open(context, phone: phone, purpose: CodePurpose.firstPassword, onVerified: _spend);
        } else if (state.status.isError) {
          MessageUtils.showFailure(state.failure!);
        }
      },
      builder: (context, state) {
        final busy = state.busy(AuthAction.sendCode);
        return Scaffold(
          backgroundColor: colors.page,
          appBar: AppBar(title: Text(LocaleKeys.web_account_firstPasswordOpen.tr())),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 32),
            children: [
              Text(
                LocaleKeys.web_account_firstPasswordHint.tr(namedArgs: {'phone': '\u200E${Phone.format(phone)}\u200E'}),
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: colors.mutedText, height: 1.7),
              ),
              const SizedBox(height: 18),
              PasswordField(
                label: LocaleKeys.web_account_newPassword.tr(),
                controller: _password,
                newPassword: true,
                errorText: _error,
                onSubmitted: (_) => _send(),
              ),
              const SizedBox(height: 8),
              Text(LocaleKeys.web_auth_passwordHint.tr(), style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 20),
              DurraButton(
                label: LocaleKeys.web_account_phoneSend.tr(),
                size: DurraButtonSize.lg,
                expand: true,
                busy: busy,
                onPressed: _send,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Delete the account (account/delete.tsx): the password, or a code to the
/// phone when there is none, and a two-factor code when that's on.
/// `account.orderOpen` while an order is moving, `account.recentChange` soon
/// after the email or phone was replaced.
class DeleteAccountScreen extends StatelessWidget {
  const DeleteAccountScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => AuthCubit(), child: const _DeleteView());
}

class _DeleteView extends StatefulWidget {
  const _DeleteView();

  @override
  State<_DeleteView> createState() => _DeleteViewState();
}

class _DeleteViewState extends State<_DeleteView> {
  final _password = TextEditingController();
  final _factor = TextEditingController();
  Failure? _failure;
  String? _factorError;
  bool _busy = false;

  /// From the phone's code. A wrong two-factor code doesn't use it up.
  String? _token;

  @override
  void dispose() {
    _password.dispose();
    _factor.dispose();
    super.dispose();
  }

  void _start(UserModel user) {
    final missing = user.twoFactorEnabled && _factor.text.trim().isEmpty;
    setState(() => _factorError = missing ? LocaleKeys.errors_twoFactor_required.tr() : null);
    if (missing) return;
    if (user.hasPassword) {
      _delete(password: _password.text);
    } else if (_token != null) {
      _delete(token: _token);
    } else {
      context.read<AuthCubit>().sendCode(purpose: CodePurpose.deleteAccount);
    }
  }

  /// [onCodeScreen]: the phone's code was just checked, on its own screen above this one.
  Future<void> _delete({String? password, String? token, bool onCodeScreen = false}) async {
    final sure = await confirmAction(
      context,
      title: LocaleKeys.web_account_deleteConfirmQuestion.tr(),
      message: LocaleKeys.web_account_deleteBody.tr(),
      confirmLabel: LocaleKeys.web_account_deleteConfirm.tr(),
      destructive: true,
    );
    if (!sure || !mounted) return;
    final session = context.read<SessionCubit>();
    setState(() {
      _busy = true;
      _failure = null;
    });
    final factor = _factor.text.trim();
    final result = await AccountRepository().deleteAccount(
      password: password,
      verificationToken: token,
      factor: session.state.user!.twoFactorEnabled ? SecondFactor.parse(factor) : null,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    await result.when(
      (_) async {
        await session.ended();
        MessageUtils.showSnackBar(LocaleKeys.web_account_deletedToast, type: MessageType.success);
        ShellTabs.select(ShellTab.home);
        Go.popToFirst();
      },
      (failure) async {
        final aboutFactor = twoFactorMessage(failure);
        setState(() {
          _failure = failure;
          _factorError = aboutFactor;
          _token = aboutFactor != null ? token : null;
        });
        if (failure.hasCode('twoFactor.notEnabled')) await session.refreshUser();
        if (failure.fieldErrors.isEmpty && aboutFactor == null) MessageUtils.showFailure(failure);
        if (onCodeScreen && mounted) Navigator.of(context).pop();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final user = context.select<SessionCubit, UserModel?>((c) => c.state.user);
    if (user == null) return const Scaffold();
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
        if (state.done(AuthAction.sendCode)) {
          VerifyCodeScreen.open(
            context,
            phone: user.phoneE164 ?? '',
            purpose: CodePurpose.deleteAccount,
            onVerified: (_, token) => _delete(token: token, onCodeScreen: true),
          );
        } else if (state.status.isError) {
          MessageUtils.showFailure(state.failure!);
        }
      },
      builder: (context, state) {
        final busy = _busy || state.busy(AuthAction.sendCode);
        return PopScope(
          canPop: !busy,
          child: Scaffold(
            backgroundColor: colors.page,
            appBar: AppBar(title: Text(LocaleKeys.web_account_deleteTitle.tr())),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 32),
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: colors.danger.withValues(alpha: 0.1), shape: BoxShape.circle),
                    child: Icon(LucideIcons.userX, size: 34, color: colors.danger),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  LocaleKeys.web_account_deleteBody.tr(),
                  textAlign: TextAlign.center,
                  style: text.bodyMedium!.copyWith(height: 1.7),
                ),
                const SizedBox(height: 24),
                if (user.hasPassword) ...[
                  PasswordField(
                    label: LocaleKeys.web_auth_password.tr(),
                    controller: _password,
                    errorText: fieldMessage(_failure, 'password', namespace: 'web.auth.errors'),
                    onSubmitted: (_) => _start(user),
                  ),
                  const SizedBox(height: 6),
                  Text(LocaleKeys.app_account_deletePasswordHint.tr(), style: text.labelSmall),
                ] else if (user.phoneVerified)
                  Text(
                    LocaleKeys.web_account_deleteCodeHint.tr(namedArgs: {'phone': '\u200E${user.phone}\u200E'}),
                    style: text.bodySmall,
                  )
                else
                  Text(
                    LocaleKeys.errors_account_reauthRequired.tr(),
                    style: text.bodySmall!.copyWith(color: colors.warning),
                  ),
                if (user.twoFactorEnabled) ...[
                  const SizedBox(height: 16),
                  DurraField(
                    label: LocaleKeys.web_account_twoFactorCodeAny.tr(),
                    controller: _factor,
                    enabled: !busy,
                    ltr: true,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    errorText: _factorError,
                    onSubmitted: (_) => _start(user),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.danger,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(AppSize.buttonLg),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSize.radiusMd)),
                  ),
                  onPressed: busy || (!user.hasPassword && !user.phoneVerified) ? null : () => _start(user),
                  icon: busy
                      ? const ButtonSpinner(size: 16, color: Colors.white)
                      : const Icon(LucideIcons.trash2, size: 18),
                  label: Text(
                    user.hasPassword || _token != null
                        ? LocaleKeys.web_account_deleteConfirm.tr()
                        : LocaleKeys.web_account_deleteSendCode.tr(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
