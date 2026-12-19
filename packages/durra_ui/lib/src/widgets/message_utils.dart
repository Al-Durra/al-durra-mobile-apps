import 'package:durra_core/durra_core.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../navigation/go.dart';
import '../tokens/app_colors.dart';
import 'ui_keys.dart';

enum MessageType { info, success, error, warning }

/// Context-free snackbars and message resolution (technique §14.3).
class MessageUtils {
  MessageUtils._();

  /// The text for a failure: its code's message with `values` as named args,
  /// or the generic error when the app has no text for that code.
  static String resolve(Object? source) {
    if (source is Failure) return resolveKey(source.message, values: source.values);
    if (source is String) return resolveKey(source);
    return UiKeys.genericError.tr();
  }

  static String resolveKey(String key, {Map<String, Object?> values = const {}}) {
    if (!trExists(key)) return trExists(UiKeys.genericError) ? UiKeys.genericError.tr() : key;
    final args = {for (final e in values.entries) e.key: '${e.value ?? ''}'};
    return key.tr(namedArgs: args);
  }

  /// [text] may be a translation key or a ready string.
  static void showSnackBar(String text, {MessageType type = MessageType.info, SnackBarAction? action}) {
    final ctx = Go.context;
    if (ctx == null) return;
    final messenger = ScaffoldMessenger.maybeOf(ctx);
    if (messenger == null) return;
    final colors = ctx.colors;
    final scheme = Theme.of(ctx).colorScheme;
    final (Color? background, IconData? icon) = switch (type) {
      MessageType.success => (colors.success, Icons.check_circle_outline_rounded),
      MessageType.error => (scheme.error, Icons.error_outline_rounded),
      MessageType.warning => (colors.warning, Icons.warning_amber_rounded),
      MessageType.info => (null, null),
    };
    final message = trExists(text) ? text.tr() : text;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          backgroundColor: background,
          action: action,
          duration: const Duration(seconds: 4),
          content: Row(
            children: [
              if (icon != null) ...[Icon(icon, color: Colors.white, size: 20), const SizedBox(width: 10)],
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(ctx).textTheme.bodyMedium!
                      .copyWith(color: background == null ? scheme.onInverseSurface : Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
  }

  static void showFailure(Failure failure) => showSnackBar(resolve(failure), type: MessageType.error);
}
