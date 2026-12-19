import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../motion/reveal.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_size.dart';
import 'durra_button.dart';
import 'message_utils.dart';
import 'ui_keys.dart';

/// The only empty view: a mark, the fact, the reason, the way out (technique §14.8).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
    this.illustration,
    this.danger = false,
    this.busy = false,
  });

  final IconData icon;
  final String? title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  /// Replaces the icon medallion (a brand drawing).
  final Widget? illustration;
  final bool danger;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final tone = danger ? colors.danger : colors.brand;
    final medallion =
        illustration ??
        Container(
          width: compact ? 56 : 72,
          height: compact ? 56 : 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: danger ? colors.tint(colors.danger) : colors.accentSoft,
            border: Border.all(color: danger ? colors.danger.withValues(alpha: 0.2) : colors.accentLine),
          ),
          child: Icon(icon, size: compact ? 24 : 30, color: tone),
        );
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(compact ? AppSize.s16 : AppSize.s32),
        child: Reveal(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                medallion,
                SizedBox(height: compact ? 12 : 20),
                if (title != null)
                  Text(title!, textAlign: TextAlign.center, style: compact ? text.titleMedium : text.titleLarge),
                if (message != null) ...[
                  const SizedBox(height: 8),
                  Text(message!, textAlign: TextAlign.center, style: text.bodySmall!.copyWith(height: 1.6)),
                ],
                if (actionLabel != null && onAction != null) ...[
                  SizedBox(height: compact ? 14 : 22),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 240),
                    child: DurraButton(
                      label: actionLabel!,
                      onPressed: onAction,
                      busy: busy,
                      variant: danger ? DurraButtonVariant.outline : DurraButtonVariant.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A failed load — never drawn as empty (technique §14.8).
class LoadFailedState extends StatelessWidget {
  const LoadFailedState({super.key, this.message, required this.onRetry, this.retrying = false, this.compact = false});

  /// A failure, a translation key, or a ready string.
  final Object? message;
  final VoidCallback onRetry;
  final bool retrying;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.cloud_off_rounded,
      danger: true,
      compact: compact,
      title: UiKeys.loadFailedTitle.tr(),
      message: MessageUtils.resolve(message),
      actionLabel: UiKeys.retry.tr(),
      onAction: retrying ? null : onRetry,
      busy: retrying,
    );
  }
}
