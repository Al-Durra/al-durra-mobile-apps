import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_size.dart';
import 'durra_button.dart';
import 'ui_keys.dart';

/// Every bottom sheet: handle, title, close, scrolling body, pinned footer,
/// lifted by the keyboard, ≤ 92 % tall (technique §14.9).
class SheetScaffold extends StatelessWidget {
  const SheetScaffold({
    super.key,
    required this.title,
    required this.child,
    this.footer,
    this.busy = false,
    this.padding = const EdgeInsets.fromLTRB(AppSize.gutter, 4, AppSize.gutter, AppSize.gutter),
  });

  final String title;
  final Widget child;
  final Widget? footer;
  final bool busy;
  final EdgeInsetsGeometry padding;

  static Future<T?> show<T>(BuildContext context, {required WidgetBuilder builder, bool dismissible = true}) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: dismissible,
      enableDrag: dismissible,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: builder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final media = MediaQuery.sizeOf(context);
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return PopScope(
      canPop: !busy,
      child: Padding(
        padding: EdgeInsets.only(bottom: inset),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.height * 0.92),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: colors.border, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(AppSize.gutter, 8, 4, 4),
                child: Row(
                  children: [
                    Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
                    IconButton(
                      tooltip: UiKeys.close.tr(),
                      onPressed: busy ? null : () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(padding: padding, child: child),
              ),
              if (footer != null)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: colors.border)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(padding: const EdgeInsets.all(AppSize.gutter), child: footer),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Every confirmation (technique §14.9): a title, the consequence, and the
/// confirm in the error colour when it deletes, cancels or moves money.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final colors = context.colors;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        Row(
          children: [
            Expanded(
              child: DurraButton(
                label: UiKeys.cancel.tr(),
                variant: DurraButtonVariant.outline,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: destructive
                  ? FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: colors.danger, foregroundColor: Colors.white),
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(confirmLabel),
                    )
                  : DurraButton(label: confirmLabel, onPressed: () => Navigator.of(context).pop(true)),
            ),
          ],
        ),
      ],
    ),
  );
  return result ?? false;
}
