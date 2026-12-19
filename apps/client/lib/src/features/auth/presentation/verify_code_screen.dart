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

/// The six-digit code (website verify-phone.tsx): a 60 s resend countdown,
/// `code.throttled` sets it to the server's seconds, `code.expired` offers a new code.
/// [onVerified] spends the verification token (register, reset, set phone).
class VerifyCodeScreen extends StatefulWidget {
  const VerifyCodeScreen({
    super.key,
    required this.phone,
    required this.purpose,
    required this.onVerified,
    this.description,
  });

  final String phone;
  final CodePurpose purpose;
  final String? description;
  final Future<void> Function(BuildContext context, String token) onVerified;

  /// Opens with the flow's [AuthCubit], so the token stays with it.
  static Future<void> open(
    BuildContext context, {
    required String phone,
    required CodePurpose purpose,
    required Future<void> Function(BuildContext context, String token) onVerified,
    String? description,
  }) {
    final cubit = context.read<AuthCubit>();
    return Go.to(
      BlocProvider.value(
        value: cubit,
        child: VerifyCodeScreen(phone: phone, purpose: purpose, onVerified: onVerified, description: description),
      ),
    );
  }

  @override
  State<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends State<VerifyCodeScreen> {
  final _code = TextEditingController();
  Timer? _timer;
  int _seconds = 60;
  bool _spending = false;

  @override
  void initState() {
    super.initState();
    _countFrom(60);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _countFrom(int seconds) {
    _timer?.cancel();
    setState(() => _seconds = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_seconds <= 1) t.cancel();
      if (mounted) setState(() => _seconds = (_seconds - 1).clamp(0, 9999));
    });
  }

  void _verify(String code) {
    if (code.length != 6) return;
    context.read<AuthCubit>().verifyCode(purpose: widget.purpose, code: code, phone: widget.phone);
  }

  void _resend() {
    _code.clear();
    context.read<AuthCubit>().sendCode(purpose: widget.purpose, phone: widget.phone);
  }

  String? _codeError(AuthState state) {
    final failure = state.failure;
    if (failure == null || state.action != AuthAction.verifyCode) return null;
    if (failure.hasCode('code.invalid')) return LocaleKeys.web_auth_errors_codeInvalid.tr();
    if (failure.hasCode('code.expired')) return LocaleKeys.web_auth_errors_codeExpired.tr();
    return fieldMessage(failure, 'code', namespace: 'web.auth.errors');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) async {
        if (state.done(AuthAction.verifyCode) && !_spending) {
          _spending = true;
          await widget.onVerified(context, state.verificationToken!);
          _spending = false;
        } else if (state.done(AuthAction.sendCode)) {
          MessageUtils.showSnackBar(LocaleKeys.web_auth_codeSentToast, type: MessageType.success);
          _countFrom(60);
        } else if (state.status.isError) {
          final failure = state.failure!;
          if (failure.hasCode('code.throttled')) {
            final seconds = Json.intOrNull(failure.values['seconds']) ?? 60;
            _countFrom(seconds);
            MessageUtils.showFailure(failure);
          } else if (_codeError(state) == null && failure is! ValidationFailure) {
            MessageUtils.showFailure(failure);
          }
        }
      },
      builder: (context, state) {
        final busy = state.isBusy || _spending;
        final expired = state.failure?.hasCode('code.expired') ?? false;
        return AuthScaffold(
          busy: busy,
          eyebrow: LocaleKeys.web_auth_code.tr(),
          title: LocaleKeys.web_auth_verifyTitle.tr(),
          description:
              widget.description ??
              LocaleKeys.web_auth_verifyDescription.tr(
                namedArgs: {'phone': '\u200E${Phone.format(widget.phone)}\u200E'},
              ),
          children: [
            CodeInput(controller: _code, enabled: !busy, errorText: _codeError(state), onCompleted: _verify),
            const SizedBox(height: 20),
            DurraButton(
              label: LocaleKeys.web_auth_verifySubmit.tr(),
              size: DurraButtonSize.lg,
              expand: true,
              busy: state.busy(AuthAction.verifyCode) || _spending,
              onPressed: expired ? null : () => _verify(_code.text),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: busy ? null : () => Navigator.pop(context),
                  child: Text(LocaleKeys.web_auth_changeNumber.tr()),
                ),
                TextButton(
                  onPressed: busy || (_seconds > 0 && !expired) ? null : _resend,
                  child: state.busy(AuthAction.sendCode)
                      ? const ButtonSpinner(size: 14)
                      : Text(
                          _seconds > 0 && !expired
                              ? LocaleKeys.app_auth_resendIn.tr(namedArgs: {'seconds': '$_seconds'})
                              : LocaleKeys.web_auth_resend.tr(),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              LocaleKeys.app_auth_codeHint.tr(),
              textAlign: TextAlign.center,
              style: text.labelSmall!.copyWith(color: colors.mutedText),
            ),
          ],
        );
      },
    );
  }
}
