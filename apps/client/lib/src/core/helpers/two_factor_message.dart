import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;

import '../../config/language/locale_keys.g.dart';

/// `14:32`, left to right inside Arabic.
String waitTime(int seconds) => '\u200E${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}\u200E';

/// Seconds left when an account's codes are paused, else null.
int? twoFactorWait(Failure? failure) =>
    failure != null && failure.hasCode('twoFactor.throttled') ? Json.intOrNull(failure.values['seconds']) : null;

/// The text under a code field, or null when [failure] isn't about the code.
String? twoFactorMessage(Failure? failure) {
  if (failure == null || !(failure.code ?? '').startsWith('twoFactor.')) return null;
  final wait = twoFactorWait(failure);
  return wait == null
      ? MessageUtils.resolve(failure)
      : LocaleKeys.app_auth_twoFactorWait.tr(namedArgs: {'time': waitTime(wait)});
}
