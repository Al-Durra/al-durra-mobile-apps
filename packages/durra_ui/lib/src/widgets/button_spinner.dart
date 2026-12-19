import 'package:material_ui/material_ui.dart';

/// The one spinner, for buttons only (technique §14.2).
class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key, this.size = 18, this.color, this.strokeWidth = 2});

  /// Inside a button: takes the button's own foreground colour.
  const ButtonSpinner.onButton({super.key, this.size = 18, this.strokeWidth = 2}) : color = null;

  final double size;
  final Color? color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? DefaultTextStyle.of(context).style.color ?? IconTheme.of(context).color;
    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(strokeWidth: strokeWidth, color: fg),
    );
  }
}
