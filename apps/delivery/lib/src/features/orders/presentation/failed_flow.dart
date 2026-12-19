import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../config/res/constants_manager.dart';
import '../data/driver_order.dart';

IconData failReasonIcon(FailReason reason) => switch (reason) {
  FailReason.noAnswer => LucideIcons.phoneOff,
  FailReason.wrongAddress => LucideIcons.mapPinOff,
  FailReason.refused => LucideIcons.handHelping,
  FailReason.reschedule => LucideIcons.calendarClock,
  FailReason.other => LucideIcons.messageSquareMore,
};

String failReasonLabel(FailReason reason) => 'app.failed.reasons.${reason.wire}'.tr();

/// "Couldn't deliver" (BUILD-PLAN §8.2): five big reason tiles and an
/// optional note. Can't be dismissed by dragging, so it isn't lost by accident.
class FailedSheet extends StatefulWidget {
  const FailedSheet({super.key, required this.onSubmit});

  /// Sends the report; returns the failure, or null when it went through.
  final Future<Failure?> Function(FailReason reason, String note) onSubmit;

  static Future<FailReason?> show(
    BuildContext context, {
    required Future<Failure?> Function(FailReason reason, String note) onSubmit,
  }) => SheetScaffold.show<FailReason>(context, dismissible: false, builder: (_) => FailedSheet(onSubmit: onSubmit));

  @override
  State<FailedSheet> createState() => _FailedSheetState();
}

class _FailedSheetState extends State<FailedSheet> {
  final _note = TextEditingController();
  FailReason? _reason;
  bool _busy = false;
  bool _showPick = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reason;
    if (reason == null) {
      setState(() => _showPick = true);
      return;
    }
    setState(() => _busy = true);
    final failure = await widget.onSubmit(reason, _note.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (failure == null) {
      Navigator.of(context).pop(reason);
    } else {
      MessageUtils.showSnackBar(MessageUtils.resolve(failure), type: MessageType.error);
      // The order left this driver: nothing to report any more.
      if (failure.hasCode('driver.notAssigned') || failure is NotFoundFailure) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return SheetScaffold(
      title: LocaleKeys.app_failed_title.tr(),
      busy: _busy,
      footer: Row(
        children: [
          Expanded(
            child: DurraButton(
              label: LocaleKeys.ui_cancel.tr(),
              variant: DurraButtonVariant.outline,
              size: DurraButtonSize.lg,
              expand: true,
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: DurraButton(
              label: LocaleKeys.app_failed_submit.tr(),
              size: DurraButtonSize.lg,
              expand: true,
              busy: _busy,
              onPressed: _submit,
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(LocaleKeys.app_failed_question.tr(), style: text.titleSmall!.copyWith(color: colors.heading)),
          const SizedBox(height: 10),
          for (final reason in FailReason.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _ReasonTile(
                reason: reason,
                selected: _reason == reason,
                onTap: _busy
                    ? null
                    : () {
                        Haptics.selection();
                        setState(() {
                          _reason = reason;
                          _showPick = false;
                        });
                      },
              ),
            ),
          AnimatedSize(
            duration: AppMotion.quick,
            child: _showPick
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      LocaleKeys.app_failed_pickReason.tr(),
                      style: text.bodySmall!.copyWith(color: colors.danger),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 6),
          DurraField(
            label: LocaleKeys.app_failed_note.tr(),
            hint: LocaleKeys.app_failed_noteHint.tr(),
            controller: _note,
            maxLines: 3,
            maxLength: ConstantManager.failedNoteMax,
            enabled: !_busy,
            textCapitalization: TextCapitalization.sentences,
          ),
        ],
      ),
    );
  }
}

class _ReasonTile extends StatelessWidget {
  const _ReasonTile({required this.reason, required this.selected, required this.onTap});

  final FailReason reason;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? colors.accentSoft : colors.surface,
        borderRadius: BorderRadius.circular(AppSize.radiusMd),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSize.radiusMd),
          onTap: onTap,
          child: AnimatedContainer(
            duration: AppMotion.quick,
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSize.radiusMd),
              border: Border.all(color: selected ? colors.accent : colors.border, width: selected ? 1.5 : 1),
            ),
            child: Row(
              children: [
                Icon(failReasonIcon(reason), size: 22, color: selected ? colors.accent : colors.mutedText),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        failReasonLabel(reason),
                        style: text.bodyMedium!.copyWith(color: colors.heading, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'app.failed.reasonHints.${reason.wire}'.tr(),
                        style: text.bodySmall!.copyWith(color: colors.mutedText),
                      ),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: AppMotion.quick,
                  child: Icon(
                    selected ? LucideIcons.circleCheck : LucideIcons.circle,
                    key: ValueKey(selected),
                    size: 20,
                    color: selected ? colors.accent : colors.border,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 6.3 J, calm, about 1.2 s: the scooter brakes and a small amber sign with
/// the reason's icon drops in. No confetti, no celebration.
class FailedReportedScreen extends StatefulWidget {
  const FailedReportedScreen({super.key, required this.reference, required this.reason});

  final String reference;
  final FailReason reason;

  @override
  State<FailedReportedScreen> createState() => _FailedReportedScreenState();
}

class _FailedReportedScreenState extends State<FailedReportedScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
  late final _brake = CurvedAnimation(
    parent: _c,
    curve: const Interval(0, 0.6, curve: Curves.easeOutQuart),
  );
  late final _sign = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.5, 1, curve: Curves.elasticOut),
  );
  late final _copy = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.6, 1, curve: Curves.easeOut),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isAnimating || _c.isCompleted) return;
    if (AppMotion.reduced(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(automaticallyImplyLeading: false),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSize.gutter),
          child: Column(
            children: [
              const Spacer(),
              SizedBox(
                height: 170,
                child: LayoutBuilder(
                  builder: (context, box) => AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) {
                      const scooter = 120.0;
                      final stop = box.maxWidth / 2 - scooter / 2 - 30;
                      final start = -scooter + (stop + scooter) * _brake.value;
                      final signX = box.maxWidth / 2 + 40;
                      double x(double v, double w) => rtl ? box.maxWidth - v - w : v;
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(left: 0, right: 0, top: 150, child: Container(height: 2, color: colors.border)),
                          Positioned(
                            left: x(start, scooter),
                            top: 150 - 84,
                            child: DeliveryVehicle(
                              kind: VehicleKind.scooter,
                              width: scooter,
                              moving: _brake.value < 1,
                              speedLines: _brake.value < 0.7,
                            ),
                          ),
                          Positioned(
                            left: x(signX, 52),
                            top: -60 + 120 * _sign.value,
                            child: Opacity(
                              opacity: _sign.value.clamp(0.0, 1.0),
                              child: _Sign(reason: widget.reason),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 28),
              FadeTransition(
                opacity: _copy,
                child: Column(
                  children: [
                    Text(LocaleKeys.app_failed_doneTitle.tr(), style: AppText.display(24, color: colors.heading)),
                    const SizedBox(height: 6),
                    Text(
                      failReasonLabel(widget.reason),
                      style: text.bodyMedium!.copyWith(color: colors.warning, fontWeight: FontWeight.w600),
                    ),
                    LatinText(widget.reference, style: AppText.latin(13, color: colors.mutedText)),
                    const SizedBox(height: 12),
                    Text(
                      LocaleKeys.app_failed_doneBody.tr(),
                      textAlign: TextAlign.center,
                      style: text.bodyMedium!.copyWith(color: colors.mutedText, height: 1.7),
                    ),
                  ],
                ),
              ),
              const Spacer(flex: 2),
              FadeTransition(
                opacity: _copy,
                child: DurraButton(
                  label: LocaleKeys.app_delivered_back.tr(),
                  size: DurraButtonSize.lg,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sign extends StatelessWidget {
  const _Sign({required this.reason});

  final FailReason reason;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.tint(colors.warning),
            borderRadius: BorderRadius.circular(AppSize.radiusMd),
            border: Border.all(color: colors.warning, width: 2),
          ),
          child: Icon(failReasonIcon(reason), color: colors.warning, size: 24),
        ),
        Container(width: 3, height: 38, color: colors.warning.withValues(alpha: 0.7)),
      ],
    );
  }
}
