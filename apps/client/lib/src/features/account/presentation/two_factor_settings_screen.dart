import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../core/helpers/identity_proof.dart';
import '../../../core/helpers/two_factor_message.dart';
import '../../../core/shared/cubits/session/session_cubit.dart';
import '../../../core/shared/models/user_model.dart';
import '../../../core/widgets/secure_window.dart';
import '../cubit/two_factor_cubit.dart';
import '../data/two_factor_repository.dart';
import 'identity_field.dart';
import 'phone_screen.dart';

/// Turning two-factor login on or off, and new recovery codes (website
/// account/two-factor.tsx). One screen, one [TwoFactorStep] at a time.
class TwoFactorSettingsScreen extends StatelessWidget {
  const TwoFactorSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => TwoFactorCubit(), child: const _TwoFactorSettingsView());
}

class _TwoFactorSettingsView extends StatefulWidget {
  const _TwoFactorSettingsView();

  @override
  State<_TwoFactorSettingsView> createState() => _TwoFactorSettingsViewState();
}

class _TwoFactorSettingsViewState extends State<_TwoFactorSettingsView> {
  bool _codesSaved = false;

  void _listen(BuildContext context, TwoFactorState state) {
    if (state.done(TwoFactorAction.confirm)) {
      Haptics.confirmed();
      MessageUtils.showSnackBar(LocaleKeys.web_account_twoFactorOnToast, type: MessageType.success);
    } else if (state.done(TwoFactorAction.disable)) {
      MessageUtils.showSnackBar(LocaleKeys.web_account_twoFactorOffToast, type: MessageType.success);
      Navigator.pop(context);
    } else if (state.status.isError) {
      final failure = state.failure!;
      // Beside the field when it's about the password or the code; else here.
      final besideCode = switch (state.action) {
        TwoFactorAction.begin => false,
        TwoFactorAction.confirm => state.step == TwoFactorStep.setup,
        _ => state.step == TwoFactorStep.manage,
      };
      if (failure.fieldErrors.isEmpty && !(besideCode && twoFactorMessage(failure) != null)) {
        MessageUtils.showFailure(failure);
      }
    }
  }

  Future<void> _leave(BuildContext context) async {
    final leave =
        _codesSaved ||
        await confirmAction(
          context,
          title: LocaleKeys.app_account_recoveryLeaveTitle.tr(),
          message: LocaleKeys.app_account_recoveryLeaveBody.tr(),
          confirmLabel: LocaleKeys.app_account_recoveryLeave.tr(),
          destructive: true,
        );
    if (leave && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final user = context.select<SessionCubit, UserModel?>((c) => c.state.user);
    if (user == null) return const Scaffold();
    return BlocConsumer<TwoFactorCubit, TwoFactorState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: _listen,
      builder: (context, state) {
        final codes = state.step == TwoFactorStep.codes;
        return PopScope(
          canPop: !state.isBusy && !codes,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && codes) _leave(context);
          },
          child: Scaffold(
            backgroundColor: colors.page,
            appBar: AppBar(
              title: Text(
                codes ? LocaleKeys.web_account_recoveryTitle.tr() : LocaleKeys.web_account_twoFactorTitle.tr(),
              ),
            ),
            body: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 32),
                    children: [
                      Text(
                        codes ? LocaleKeys.web_account_recoveryBody.tr() : LocaleKeys.web_account_twoFactorBody.tr(),
                        style: text.bodyMedium!.copyWith(color: colors.mutedText, height: 1.7),
                      ),
                      const SizedBox(height: 20),
                      switch (state.step) {
                        TwoFactorStep.start => _Start(user: user, state: state),
                        TwoFactorStep.setup => SecureWindow(
                          child: _Setup(setup: state.setup!, state: state),
                        ),
                        TwoFactorStep.codes => _RecoveryCodes(
                          codes: state.codes,
                          saved: _codesSaved,
                          onSaved: (v) => setState(() => _codesSaved = v),
                          onDone: () {
                            setState(() => _codesSaved = false);
                            context.read<TwoFactorCubit>().codesSaved();
                          },
                        ),
                        TwoFactorStep.manage => _Manage(user: user, state: state),
                      },
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Who is asking, then a new key.
class _Start extends StatefulWidget {
  const _Start({required this.user, required this.state});

  final UserModel user;
  final TwoFactorState state;

  @override
  State<_Start> createState() => _StartState();
}

class _StartState extends State<_Start> {
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final error = IdentityField.check(_password);
    setState(() => _error = error);
    if (error != null) return;
    FocusScope.of(context).unfocus();
    context.read<TwoFactorCubit>().begin(IdentityProof.password(_password.text));
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    // Support needs a way to reach someone who lost their phone.
    if (user.email == null && !user.phoneVerified) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(LocaleKeys.web_account_twoFactorNeedsContact.tr(), style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 14),
          DurraButton(
            label: user.phone == null ? LocaleKeys.web_account_phoneAdd.tr() : LocaleKeys.web_account_phoneVerify.tr(),
            variant: DurraButtonVariant.outline,
            onPressed: () => PhoneScreen.open(),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IdentityField(
          user: user,
          controller: _password,
          failure: widget.state.failure,
          error: _error,
          onSubmitted: (_) => _submit(),
        ),
        if (user.confirmsWithPassword) ...[
          const SizedBox(height: 20),
          DurraButton(
            label: LocaleKeys.web_account_twoFactorStart.tr(),
            size: DurraButtonSize.lg,
            expand: true,
            busy: widget.state.busy(TwoFactorAction.begin),
            onPressed: _submit,
          ),
        ],
      ],
    );
  }
}

/// The key, for an app on this phone or another device, and its first code.
class _Setup extends StatefulWidget {
  const _Setup({required this.setup, required this.state});

  final TwoFactorSetup setup;
  final TwoFactorState state;

  @override
  State<_Setup> createState() => _SetupState();
}

class _SetupState extends State<_Setup> {
  final _code = TextEditingController();
  bool _noApp = false;

  @override
  void didUpdateWidget(_Setup old) {
    super.didUpdateWidget(old);
    if (widget.state.status.isError && !old.state.status.isError) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _code.clear();
      });
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _openApp() async {
    final opened = await launchUrl(
      Uri.parse(widget.setup.uri),
      mode: LaunchMode.externalApplication,
    ).catchError((_) => false);
    if (mounted) setState(() => _noApp = !opened);
  }

  void _submit() {
    if (_code.text.length == 6) context.read<TwoFactorCubit>().confirm(_code.text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final busy = widget.state.busy(TwoFactorAction.confirm);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(LocaleKeys.web_account_twoFactorScan.tr(), style: text.bodySmall!.copyWith(height: 1.6)),
        const SizedBox(height: 14),
        DurraButton(
          label: LocaleKeys.web_account_twoFactorOpenApp.tr(),
          icon: LucideIcons.externalLink,
          variant: DurraButtonVariant.outline,
          expand: true,
          onPressed: _openApp,
        ),
        if (_noApp) ...[
          const SizedBox(height: 8),
          Text(
            LocaleKeys.app_account_twoFactorNoApp.tr(),
            style: text.bodySmall!.copyWith(color: colors.warning, height: 1.6),
          ),
        ],
        const SizedBox(height: 18),
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSize.radiusMd),
            // The label is what it is, never the key inside it.
            child: QrCodeView(
              data: widget.setup.uri,
              size: 200,
              semanticLabel: LocaleKeys.web_account_twoFactorKey.tr(),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(LocaleKeys.web_account_twoFactorKey.tr(), style: text.labelMedium),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsetsDirectional.only(start: 14, end: 4),
          decoration: BoxDecoration(
            color: colors.muted,
            borderRadius: BorderRadius.circular(AppSize.radiusMd),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: LatinText(
                  widget.setup.secret,
                  style: AppText.latin(14, weight: FontWeight.w500, color: colors.heading, letterSpacing: 1),
                ),
              ),
              _CopyButton(text: widget.setup.secret),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(LocaleKeys.web_auth_twoFactorCode.tr(), textAlign: TextAlign.center, style: text.labelMedium),
        const SizedBox(height: 10),
        CodeInput(
          controller: _code,
          enabled: !busy,
          autofocus: false,
          errorText: twoFactorMessage(widget.state.failure),
          pasteLabel: LocaleKeys.app_auth_paste.tr(),
          onCompleted: (_) => _submit(),
        ),
        const SizedBox(height: 16),
        DurraButton(
          label: LocaleKeys.web_account_twoFactorTurnOn.tr(),
          icon: LucideIcons.shieldCheck,
          size: DurraButtonSize.lg,
          expand: true,
          busy: busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}

/// On screen once: the server can't show them again.
class _RecoveryCodes extends StatelessWidget {
  const _RecoveryCodes({required this.codes, required this.saved, required this.onSaved, required this.onDone});

  final List<String> codes;
  final bool saved;
  final ValueChanged<bool> onSaved;
  final VoidCallback onDone;

  Future<void> _share(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?; // iPad anchors the sheet to the button
    await SharePlus.instance.share(
      ShareParams(
        text: codes.join('\n'),
        sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.muted,
            borderRadius: BorderRadius.circular(AppSize.radiusLg),
            border: Border.all(color: colors.border),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: [
                for (var i = 0; i < codes.length; i += 2)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        for (final code in codes.skip(i).take(2))
                          Expanded(
                            child: Center(
                              child: LatinText(
                                code,
                                style: AppText.latin(15, weight: FontWeight.w600, color: colors.heading),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _CopyButton(text: codes.join('\n')),
            const SizedBox(width: 8),
            Builder(
              builder: (context) => TextButton.icon(
                onPressed: () => _share(context),
                icon: const Icon(LucideIcons.share2, size: 16),
                label: Text(LocaleKeys.app_account_recoveryShare.tr()),
              ),
            ),
          ],
        ),
        CheckboxListTile(
          value: saved,
          onChanged: (v) => onSaved(v ?? false),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(LocaleKeys.web_account_recoverySaved.tr(), style: Theme.of(context).textTheme.bodyMedium),
        ),
        const SizedBox(height: 12),
        DurraButton(
          label: LocaleKeys.web_account_recoveryDone.tr(),
          size: DurraButtonSize.lg,
          expand: true,
          onPressed: saved ? onDone : null,
        ),
      ],
    );
  }
}

/// New recovery codes, or turning it off: both need the password and a code.
class _Manage extends StatefulWidget {
  const _Manage({required this.user, required this.state});

  final UserModel user;
  final TwoFactorState state;

  @override
  State<_Manage> createState() => _ManageState();
}

class _ManageState extends State<_Manage> {
  final _password = TextEditingController();
  final _code = TextEditingController();
  String? _passwordError;
  String? _codeError;

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  void _submit(Future<void> Function(IdentityProof proof, SecondFactor factor) change) {
    final passwordError = IdentityField.check(_password);
    final codeError = _code.text.trim().isEmpty ? LocaleKeys.errors_twoFactor_required.tr() : null;
    setState(() {
      _passwordError = passwordError;
      _codeError = codeError;
    });
    if (passwordError != null || codeError != null) return;
    FocusScope.of(context).unfocus();
    change(IdentityProof.password(_password.text), SecondFactor.parse(_code.text));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final cubit = context.read<TwoFactorCubit>();
    final user = widget.user;
    final state = widget.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppSize.radiusLg),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DurraBadge(
                LocaleKeys.web_account_twoFactorOn.tr(),
                tone: BadgeTone.success,
                icon: LucideIcons.shieldCheck,
              ),
              const SizedBox(height: 8),
              Text(LocaleKeys.app_account_recoveryLeft.plural(user.recoveryCodesLeft), style: text.bodySmall),
              if (user.recoveryCodesLow)
                Text(LocaleKeys.web_account_recoveryLow.tr(), style: text.bodySmall!.copyWith(color: colors.danger)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        IdentityField(
          user: user,
          controller: _password,
          failure: state.failure,
          error: _passwordError,
          textInputAction: TextInputAction.next,
        ),
        if (user.confirmsWithPassword) ...[
          const SizedBox(height: 16),
          DurraField(
            label: LocaleKeys.web_account_twoFactorCodeAny.tr(),
            controller: _code,
            enabled: !state.isBusy,
            ltr: true,
            autofillHints: const [AutofillHints.oneTimeCode],
            errorText: _codeError ?? twoFactorMessage(state.failure),
          ),
          const SizedBox(height: 6),
          Text(LocaleKeys.web_account_twoFactorCodeAnyHint.tr(), style: text.labelSmall),
          const SizedBox(height: 20),
          DurraButton(
            label: LocaleKeys.web_account_recoveryReplace.tr(),
            icon: LucideIcons.refreshCw,
            variant: DurraButtonVariant.outline,
            size: DurraButtonSize.lg,
            expand: true,
            busy: state.busy(TwoFactorAction.replaceCodes),
            onPressed: state.isBusy ? null : () => _submit(cubit.replaceCodes),
          ),
          const SizedBox(height: 6),
          Text(LocaleKeys.web_account_twoFactorManageBody.tr(), style: text.labelSmall),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.danger,
              side: BorderSide(color: colors.danger),
              minimumSize: const Size.fromHeight(AppSize.buttonLg),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSize.radiusMd)),
            ),
            onPressed: state.isBusy ? null : () => _submit(cubit.disable),
            icon: state.busy(TwoFactorAction.disable)
                ? ButtonSpinner(size: 16, color: colors.danger)
                : const Icon(LucideIcons.shieldOff, size: 18),
            label: Text(LocaleKeys.web_account_twoFactorTurnOff.tr()),
          ),
        ],
      ],
    );
  }
}

class _CopyButton extends StatefulWidget {
  const _CopyButton({required this.text});

  final String text;

  @override
  State<_CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<_CopyButton> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    Haptics.selection();
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: _copy,
    icon: Icon(_copied ? LucideIcons.check : LucideIcons.copy, size: 16),
    label: Text(_copied ? LocaleKeys.web_account_copied.tr() : LocaleKeys.web_account_copy.tr()),
  );
}
