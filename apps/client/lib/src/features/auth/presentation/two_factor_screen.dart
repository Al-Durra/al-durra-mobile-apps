import 'dart:async';

import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../core/helpers/identity_proof.dart';
import '../../../core/helpers/two_factor_message.dart';
import '../../../core/widgets/support_actions.dart';
import '../cubit/auth_cubit.dart';
import 'auth_scaffold.dart';

/// The code after the password, for an account with two-factor login: from
/// the authenticator app, or a recovery code (two-factor login handoff).
class TwoFactorScreen extends StatefulWidget {
  const TwoFactorScreen({super.key});

  /// Opens with the sign-in's [AuthCubit], which holds the wait. True once signed in.
  static Future<bool> open(BuildContext context) async {
    final cubit = context.read<AuthCubit>();
    return await Go.to<bool>(BlocProvider.value(value: cubit, child: const TwoFactorScreen())) ?? false;
  }

  @override
  State<TwoFactorScreen> createState() => _TwoFactorScreenState();
}

class _TwoFactorScreenState extends State<TwoFactorScreen> {
  final _code = TextEditingController();
  final _recovery = TextEditingController();
  bool _useRecovery = false;
  String? _error;

  /// Seconds until codes work again, after too many wrong ones.
  int _wait = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _recovery.dispose();
    super.dispose();
  }

  void _countFrom(int seconds) {
    _timer?.cancel();
    setState(() => _wait = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_wait <= 1) t.cancel();
      setState(() => _wait = _wait <= 1 ? 0 : _wait - 1);
    });
  }

  void _submit() {
    if (_wait > 0) return;
    final typed = _useRecovery ? _recovery.text.trim() : _code.text;
    if (_useRecovery ? typed.isEmpty : typed.length != 6) {
      setState(() => _error = LocaleKeys.errors_twoFactor_required.tr());
      return;
    }
    setState(() => _error = null);
    context.read<AuthCubit>().twoFactor(_useRecovery ? SecondFactor.recovery(typed) : SecondFactor.app(typed));
  }

  void _switch() => setState(() {
    _useRecovery = !_useRecovery;
    _error = null;
  });

  void _failed(Failure failure) {
    if (failure.hasCode('twoFactor.challengeExpired')) {
      Navigator.pop(context, false);
      MessageUtils.showSnackBar(LocaleKeys.web_auth_twoFactorExpiredToast, type: MessageType.warning);
      return;
    }
    _code.clear(); // a used code never works twice
    final wait = twoFactorWait(failure);
    if (wait != null) {
      _countFrom(wait);
      return;
    }
    final message = twoFactorMessage(failure);
    setState(() => _error = message);
    if (message == null) MessageUtils.showFailure(failure);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (_, state) => state.action == AuthAction.twoFactor,
      listener: (context, state) {
        if (state.done(AuthAction.twoFactor)) {
          Navigator.pop(context, true);
        } else if (state.status.isError) {
          _failed(state.failure!);
        }
      },
      builder: (context, state) {
        final busy = state.busy(AuthAction.twoFactor);
        final error = _wait > 0 ? LocaleKeys.app_auth_twoFactorWait.tr(namedArgs: {'time': waitTime(_wait)}) : _error;
        return AuthScaffold(
          busy: busy,
          eyebrow: LocaleKeys.web_account_twoFactorTitle.tr(),
          title: LocaleKeys.web_auth_twoFactorTitle.tr(),
          description: _useRecovery
              ? LocaleKeys.web_auth_twoFactorRecoveryDescription.tr()
              : LocaleKeys.web_auth_twoFactorDescription.tr(),
          children: [
            if (_useRecovery)
              DurraField(
                key: const ValueKey('recovery'),
                label: LocaleKeys.web_auth_recoveryCode.tr(),
                controller: _recovery,
                enabled: !busy,
                ltr: true,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.done,
                errorText: error,
                onSubmitted: (_) => _submit(),
              )
            else
              CodeInput(
                key: const ValueKey('app'),
                controller: _code,
                enabled: !busy && _wait == 0,
                errorText: error,
                pasteLabel: LocaleKeys.app_auth_paste.tr(),
                onCompleted: (_) => _submit(),
              ),
            const SizedBox(height: 20),
            DurraButton(
              label: LocaleKeys.web_auth_verifySubmit.tr(),
              size: DurraButtonSize.lg,
              expand: true,
              busy: busy,
              onPressed: _wait > 0 ? null : _submit,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: busy ? null : _switch,
              child: Text(
                _useRecovery ? LocaleKeys.web_auth_useAppCode.tr() : LocaleKeys.web_auth_useRecoveryCode.tr(),
              ),
            ),
            Divider(color: colors.border, height: 40),
            Text(
              LocaleKeys.web_auth_twoFactorHelp.tr(),
              style: Theme.of(context).textTheme.bodySmall!.copyWith(height: 1.6),
            ),
            const SizedBox(height: 10),
            const SupportActions(),
          ],
        );
      },
    );
  }
}
