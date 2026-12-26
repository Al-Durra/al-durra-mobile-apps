import 'package:material_ui/material_ui.dart';

import '../motion/app_motion.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_size.dart';
import '../tokens/color_manager.dart';
import 'button_spinner.dart';

/// The website's button variants (`ui/button.tsx`).
enum DurraButtonVariant { primary, gold, outline, light, ghost, link }

enum DurraButtonSize { sm, md, lg }

/// A button that locks while its request runs (technique §14.10) and presses in.
class DurraButton extends StatefulWidget {
  const DurraButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = DurraButtonVariant.primary,
    this.size = DurraButtonSize.md,
    this.icon,
    this.trailingIcon,
    this.busy = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final DurraButtonVariant variant;
  final DurraButtonSize size;
  final IconData? icon;

  /// An arrow after the label; mirrored in Arabic.
  final IconData? trailingIcon;
  final bool busy;
  final bool expand;

  @override
  State<DurraButton> createState() => _DurraButtonState();
}

class _DurraButtonState extends State<DurraButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final scheme = Theme.of(context).colorScheme;
    final enabled = widget.onPressed != null && !widget.busy;

    final (Color bg, Color fg, BorderSide side) = switch (widget.variant) {
      DurraButtonVariant.primary => (scheme.primary, scheme.onPrimary, BorderSide.none),
      DurraButtonVariant.gold => (colors.accent, colors.onAccent, BorderSide.none),
      DurraButtonVariant.outline => (
        Colors.transparent,
        colors.heading,
        BorderSide(color: scheme.primary.withValues(alpha: 0.15)),
      ),
      DurraButtonVariant.light => (
        Colors.white.withValues(alpha: 0.05),
        Colors.white,
        BorderSide(color: Colors.white.withValues(alpha: 0.25)),
      ),
      DurraButtonVariant.ghost => (Colors.transparent, colors.heading, BorderSide.none),
      DurraButtonVariant.link => (Colors.transparent, colors.brand, BorderSide.none),
    };
    final pressedBg = switch (widget.variant) {
      DurraButtonVariant.gold => ColorManager.lightAccentInk,
      DurraButtonVariant.primary => scheme.primary.withValues(alpha: 0.9),
      DurraButtonVariant.light => Colors.white.withValues(alpha: 0.1),
      _ => colors.surfaceRaised,
    };

    final (double height, double padding, double font) = switch (widget.size) {
      DurraButtonSize.sm => (AppSize.buttonSm, 14.0, 13.0),
      DurraButtonSize.md => (AppSize.buttonMd, 20.0, 14.0),
      DurraButtonSize.lg => (AppSize.buttonLg, 28.0, 15.0),
    };

    final label = Text(
      widget.label,
      maxLines: 1,
      style: TextStyle(fontSize: font, fontWeight: FontWeight.w500, color: fg, height: 1.2),
    );

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.busy)
          ButtonSpinner(color: fg)
        else ...[
          if (widget.icon != null) ...[Icon(widget.icon, size: 18, color: fg), const SizedBox(width: 8)],
          // A long label shrinks a little before it would lose letters.
          Flexible(
            child: FittedBox(fit: BoxFit.scaleDown, child: label),
          ),
          if (widget.trailingIcon != null) ...[
            const SizedBox(width: 8),
            Directionality.of(context) == TextDirection.rtl
                ? Transform.flip(flipX: true, child: Icon(widget.trailingIcon, size: 16, color: fg))
                : Icon(widget.trailingIcon, size: 16, color: fg),
          ],
        ],
      ],
    );

    final reduced = AppMotion.reduced(context);
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.busy ? widget.label : null,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: enabled ? widget.onPressed : null,
        child: AnimatedScale(
          scale: _pressed && !reduced ? 0.97 : 1,
          duration: AppMotion.micro,
          child: AnimatedOpacity(
            opacity: (enabled || widget.busy) ? 1 : 0.45,
            duration: AppMotion.quick,
            child: AnimatedContainer(
              duration: AppMotion.micro,
              height: height,
              constraints: const BoxConstraints(minWidth: AppSize.minTouchTarget),
              padding: EdgeInsets.symmetric(horizontal: widget.variant == DurraButtonVariant.link ? 4 : padding),
              decoration: BoxDecoration(
                color: _pressed ? pressedBg : bg,
                borderRadius: BorderRadius.circular(AppSize.radiusMd),
                border: side == BorderSide.none ? null : Border.fromBorderSide(side),
              ),
              alignment: Alignment.center,
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
