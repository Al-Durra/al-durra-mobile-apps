import 'package:durra_core/durra_core.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../motion/app_motion.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_size.dart';
import '../tokens/app_text.dart';
import 'sheets.dart';
import 'ui_keys.dart';

/// A labelled field like the website's `ui/field.tsx`: label above, input, error below.
class DurraField extends StatelessWidget {
  const DurraField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.obscure = false,
    this.suffix,
    this.maxLines = 1,
    this.maxLength,
    this.autofillHints,
    this.inputFormatters,
    this.enabled = true,
    this.ltr = false,
    this.optionalLabel,
    this.focusNode,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;

  /// Under the field, where a sentence has room to wrap.
  final String? helper;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool obscure;
  final Widget? suffix;
  final int maxLines;
  final int? maxLength;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;

  /// Emails, passwords, codes: typed left to right even in Arabic.
  final bool ltr;

  /// "(optional)" after the label.
  final String? optionalLabel;
  final FocusNode? focusNode;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.colors;
    Widget field = TextField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscure,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      maxLines: obscure ? 1 : maxLines,
      maxLength: maxLength,
      autofillHints: autofillHints,
      inputFormatters: inputFormatters,
      enabled: enabled,
      textCapitalization: textCapitalization,
      textAlign: ltr && Directionality.of(context) == TextDirection.rtl ? TextAlign.end : TextAlign.start,
      style: text.bodyMedium,
      decoration: InputDecoration(
        hintText: hint,
        errorText: ltr ? null : errorText,
        // The message reads in the app's direction, not the field's.
        error: ltr && errorText != null
            ? SizedBox(
                width: double.infinity,
                child: Text(
                  errorText!,
                  textDirection: Directionality.of(context),
                  maxLines: 3,
                  style: text.bodySmall!.copyWith(color: colors.danger),
                ),
              )
            : null,
        errorMaxLines: 3,
        suffixIcon: suffix,
        counterText: maxLength != null && maxLines > 1 ? null : '',
      ),
    );
    if (ltr) {
      field = Directionality(textDirection: TextDirection.ltr, child: field);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: label),
              if (optionalLabel != null)
                TextSpan(
                  text: '  $optionalLabel',
                  style: text.bodySmall!.copyWith(color: colors.mutedText),
                ),
            ],
          ),
          style: text.labelMedium!.copyWith(color: colors.heading.withValues(alpha: 0.85)),
        ),
        const SizedBox(height: 6),
        field,
        if (helper != null && errorText == null) ...[
          const SizedBox(height: 6),
          Text(helper!, style: text.labelSmall!.copyWith(height: 1.5)),
        ],
      ],
    );
  }
}

/// A password field with show / hide.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.errorText,
    this.textInputAction,
    this.onSubmitted,
    this.newPassword = false,
  });

  final String label;
  final TextEditingController controller;
  final String? errorText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool newPassword;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return DurraField(
      label: widget.label,
      controller: widget.controller,
      errorText: widget.errorText,
      obscure: _hidden,
      ltr: true,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted,
      keyboardType: TextInputType.visiblePassword,
      autofillHints: [widget.newPassword ? AutofillHints.newPassword : AutofillHints.password],
      suffix: IconButton(
        tooltip: (_hidden ? UiKeys.showPassword : UiKeys.hidePassword).tr(),
        icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
        onPressed: () => setState(() => _hidden = !_hidden),
      ),
    );
  }
}

/// The website's phone field (`ui/phone-field.tsx`): `EG +20 ▾` joined to the
/// number, always left to right, a searchable country sheet, no flags.
/// The parent turns [country] + the typed number into E.164 with `Phone.toE164`.
class PhoneField extends StatefulWidget {
  const PhoneField({
    super.key,
    required this.label,
    required this.controller,
    required this.country,
    required this.onCountryChanged,
    this.errorText,
    this.onChanged,
    this.textInputAction,
    this.onSubmitted,
    this.enabled = true,
  });

  final String label;
  final TextEditingController controller;
  final String country;
  final ValueChanged<String> onCountryChanged;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;

  @override
  State<PhoneField> createState() => _PhoneFieldState();
}

class _PhoneFieldState extends State<PhoneField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final picked = await SheetScaffold.show<String>(context, builder: (_) => _CountrySheet(current: widget.country));
    if (picked != null) widget.onCountryChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final country = Phone.country(widget.country);
    final error = widget.errorText;
    final borderColor = error != null ? colors.danger : (_focus.hasFocus ? colors.accent : colors.input);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.label, style: text.labelMedium!.copyWith(color: colors.heading.withValues(alpha: 0.85))),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: AppMotion.quick,
          height: AppSize.field,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppSize.radiusMd),
            border: Border.all(color: borderColor, width: _focus.hasFocus || error != null ? 2 : 1),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                Semantics(
                  button: true,
                  label: UiKeys.phoneCountry.tr(),
                  child: InkWell(
                    onTap: widget.enabled ? _pick : null,
                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(AppSize.radiusMd)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          Text(
                            '${country.iso} +${country.dial}',
                            style: AppText.latin(14, weight: FontWeight.w500, color: colors.heading),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.expand_more_rounded, size: 18, color: colors.mutedText),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(width: 1, height: 24, color: colors.border),
                Expanded(
                  child: TextField(
                    focusNode: _focus,
                    controller: widget.controller,
                    enabled: widget.enabled,
                    keyboardType: TextInputType.phone,
                    textInputAction: widget.textInputAction,
                    onSubmitted: widget.onSubmitted,
                    onChanged: widget.onChanged,
                    autofillHints: const [AutofillHints.telephoneNumberNational],
                    inputFormatters: const [LatinDigitsFormatter(allowPlus: true)],
                    style: AppText.latin(15, color: colors.heading),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      filled: false,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      hintText: '100 123 4567',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Text(error, style: text.bodySmall!.copyWith(color: colors.danger)),
        ],
      ],
    );
  }
}

class _CountrySheet extends StatefulWidget {
  const _CountrySheet({required this.current});
  final String current;

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final colors = context.colors;
    final matches = Phone.countries.where((c) => c.matches(_query)).toList();
    return SheetScaffold(
      title: UiKeys.phoneCountry.tr(),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSize.gutter, 0, AppSize.gutter, 8),
            child: TextField(
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: UiKeys.phoneSearch.tr(),
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
              ),
            ),
          ),
          if (matches.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(UiKeys.phoneEmpty.tr(), style: Theme.of(context).textTheme.bodySmall),
            ),
          for (final c in matches)
            ListTile(
              selected: c.iso == widget.current,
              selectedTileColor: colors.accentSoft,
              onTap: () => Navigator.of(context).pop(c.iso),
              leading: SizedBox(
                width: 32,
                child: Text(
                  c.iso,
                  style: AppText.latin(13, weight: FontWeight.w600, color: colors.mutedText),
                ),
              ),
              title: Text(c.name(locale)),
              trailing: Text('+${c.dial}', style: AppText.latin(14, color: colors.heading)),
            ),
        ],
      ),
    );
  }
}

/// The six-digit code (`ui/code-input.tsx`): boxes, always left to right,
/// paste and autofill, Arabic digits accepted; it shakes when [errorText] arrives.
class CodeInput extends StatefulWidget {
  const CodeInput({
    super.key,
    required this.controller,
    this.length = 6,
    this.onCompleted,
    this.errorText,
    this.enabled = true,
    this.autofocus = true,
    this.pasteLabel,
  });

  final TextEditingController controller;
  final int length;
  final ValueChanged<String>? onCompleted;
  final String? errorText;
  final bool enabled;
  final bool autofocus;

  /// Shows a paste button: the boxes have no text selection of their own.
  final String? pasteLabel;

  @override
  State<CodeInput> createState() => _CodeInputState();
}

class _CodeInputState extends State<CodeInput> with SingleTickerProviderStateMixin {
  final _focus = FocusNode();
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 360));

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    _focus.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(CodeInput old) {
    super.didUpdateWidget(old);
    if (widget.errorText != null && widget.errorText != old.errorText && !AppMotion.reduced(context)) {
      _shake.forward(from: 0);
      HapticFeedback.mediumImpact();
    }
  }

  void _changed() {
    setState(() {});
    final value = widget.controller.text;
    if (value.length == widget.length) widget.onCompleted?.call(value);
  }

  Future<void> _paste() async {
    final copied = await Clipboard.getData(Clipboard.kTextPlain);
    final digits = normaliseDigits(copied?.text ?? '').replaceAll(RegExp('[^0-9]'), '');
    if (mounted && digits.length == widget.length) widget.controller.text = digits;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _focus.dispose();
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final value = widget.controller.text;
    final error = widget.errorText;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _shake,
          builder: (context, child) {
            final t = _shake.value;
            final dx = t == 0 ? 0.0 : 8 * (1 - t) * (t * 24).remainder(2) * ((t * 12).floor().isEven ? 1 : -1);
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Stack(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < widget.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      _box(
                        colors,
                        i < value.length ? value[i] : '',
                        active: _focus.hasFocus && i == value.length.clamp(0, widget.length - 1),
                        error: error != null,
                      ),
                    ],
                  ],
                ),
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.01,
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      autofocus: widget.autofocus,
                      enabled: widget.enabled,
                      keyboardType: TextInputType.number,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      maxLength: widget.length,
                      showCursor: false,
                      enableInteractiveSelection: false,
                      inputFormatters: const [LatinDigitsFormatter()],
                      decoration: const InputDecoration(
                        counterText: '',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 10),
          Text(
            error,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall!.copyWith(color: colors.danger),
          ),
        ],
        if (widget.pasteLabel != null) ...[
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: widget.enabled ? _paste : null,
            icon: const Icon(Icons.content_paste_rounded, size: 16),
            label: Text(widget.pasteLabel!),
          ),
        ],
      ],
    );
  }

  Widget _box(AppColors colors, String digit, {required bool active, required bool error}) {
    return AnimatedContainer(
      duration: AppMotion.quick,
      width: 46,
      height: 54,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: digit.isEmpty ? colors.surface : colors.accentSoft,
        borderRadius: BorderRadius.circular(AppSize.radiusMd),
        border: Border.all(
          color: error ? colors.danger : (active ? colors.accent : (digit.isEmpty ? colors.input : colors.accentLine)),
          width: active || error ? 2 : 1,
        ),
      ),
      child: AnimatedSwitcher(
        duration: AppMotion.quick,
        transitionBuilder: (child, a) => ScaleTransition(
          scale: a,
          child: FadeTransition(opacity: a, child: child),
        ),
        child: Text(
          digit,
          key: ValueKey('$digit${digit.isEmpty}'),
          style: AppText.latin(22, weight: FontWeight.w600, color: colors.heading),
        ),
      ),
    );
  }
}
