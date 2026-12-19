import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../core/shared/cubits/session/session_cubit.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../auth/data/repositories/auth_repository.dart';
import '../../auth/presentation/auth_scaffold.dart';
import '../../auth/presentation/verify_code_screen.dart';
import '../data/account_repository.dart';

/// Add, confirm or change the mobile number (account/phone.tsx): a code to
/// the new number (`set_phone`), then `PUT /me/phone`. With [complete] it is
/// the "complete your account" step shown before checkout.
class PhoneScreen extends StatelessWidget {
  const PhoneScreen({super.key, this.complete = false});

  final bool complete;

  /// True when the number was saved.
  static Future<bool> open({bool complete = false}) async =>
      await Go.to<bool>(PhoneScreen(complete: complete)) ?? false;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AuthCubit(),
    child: _PhoneView(complete: complete),
  );
}

class _PhoneView extends StatefulWidget {
  const _PhoneView({required this.complete});

  final bool complete;

  @override
  State<_PhoneView> createState() => _PhoneViewState();
}

class _PhoneViewState extends State<_PhoneView> {
  final _number = TextEditingController();
  String _country = Phone.defaultCountry;
  String? _error;
  String? _sentTo;

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  void _send() {
    final phone = Phone.toE164(_number.text, country: _country);
    if (phone == null) {
      setState(() => _error = LocaleKeys.web_checkout_errors_phone.tr());
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _sentTo = phone;
    });
    context.read<AuthCubit>().sendCode(purpose: CodePurpose.setPhone, phone: phone);
  }

  Future<void> _save(BuildContext verifyContext, String token) async {
    final session = context.read<SessionCubit>();
    final result = await AccountRepository().setPhone(phone: _sentTo!, verificationToken: token);
    if (!mounted) return;
    result.when(
      (user) {
        session.updateUser(user);
        Haptics.confirmed();
        MessageUtils.showSnackBar(LocaleKeys.web_account_phoneSaved, type: MessageType.success);
        Navigator.of(context)
          ..pop() // the code
          ..pop(true);
      },
      (failure) {
        MessageUtils.showFailure(failure);
        if (failure.hasCode('phone.taken')) Navigator.of(context).pop();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final current = context.select<SessionCubit, String?>((c) => c.state.user?.phone);
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
        if (state.done(AuthAction.sendCode)) {
          VerifyCodeScreen.open(context, phone: _sentTo!, purpose: CodePurpose.setPhone, onVerified: _save);
        } else if (state.status.isError && state.action == AuthAction.sendCode) {
          final failure = state.failure!;
          if (failure.hasCode('phone.taken') || failure.hasCode('phone.same') || failure is ValidationFailure) {
            setState(() => _error = MessageUtils.resolve(failure));
          } else {
            MessageUtils.showFailure(failure);
          }
        }
      },
      builder: (context, state) {
        final busy = state.busy(AuthAction.sendCode);
        return AuthScaffold(
          busy: busy,
          eyebrow: LocaleKeys.web_account_phoneTitle.tr(),
          title: widget.complete
              ? LocaleKeys.web_account_phoneCompleteTitle.tr()
              : LocaleKeys.web_account_phoneTitle.tr(),
          description: widget.complete
              ? LocaleKeys.web_account_phoneCompleteBody.tr()
              : LocaleKeys.web_account_phoneDescription.tr(),
          children: [
            if (current != null && current.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: colors.muted, borderRadius: BorderRadius.circular(AppSize.radiusMd)),
                child: Row(
                  children: [
                    Icon(LucideIcons.smartphone, size: 18, color: colors.mutedText),
                    const SizedBox(width: 10),
                    Text(LocaleKeys.web_account_phoneCurrent.tr(), style: text.bodySmall),
                    const Spacer(),
                    LatinText(
                      current,
                      style: AppText.latin(14, weight: FontWeight.w500, color: colors.heading),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            PhoneField(
              label: LocaleKeys.web_account_phoneNew.tr(),
              controller: _number,
              country: _country,
              enabled: !busy,
              errorText: _error,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _send(),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onCountryChanged: (c) => setState(() => _country = c),
            ),
            const SizedBox(height: 20),
            DurraButton(
              label: LocaleKeys.web_account_phoneSend.tr(),
              size: DurraButtonSize.lg,
              expand: true,
              busy: busy,
              onPressed: _send,
            ),
          ],
        );
      },
    );
  }
}
