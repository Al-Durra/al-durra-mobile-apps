import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../core/helpers/external_links.dart';
import '../../../core/shared/cubits/app_config/app_config_cubit.dart';
import '../data/content_repository.dart';
import 'store_page.dart';

/// The website's branches (pages/branches.tsx): a card per branch with
/// "Call" and "Directions", then the delivery note.
class BranchesScreen extends StatelessWidget {
  const BranchesScreen({super.key});

  static const _placeholder = [
    Branch(
      id: 1,
      name: 'Nasr City',
      city: 'Cairo',
      address: '12 Abbas El Akkad St.',
      hours: '10:00 – 22:00',
      phoneDisplay: '02 2270 0000',
    ),
    Branch(
      id: 2,
      name: 'Heliopolis',
      city: 'Cairo',
      address: '40 El Merghany St.',
      hours: '10:00 – 22:00',
      phoneDisplay: '02 2415 0000',
    ),
  ];

  @override
  Widget build(BuildContext context) => StorePage<List<Branch>>(
    title: LocaleKeys.web_nav_branches.tr(),
    fetch: ContentRepository().branches,
    placeholder: _placeholder,
    isEmpty: (list) => list.isEmpty,
    emptyMessage: LocaleKeys.web_branches_empty.tr(),
    emptyIcon: LucideIcons.store,
    builder: (context, branches) => ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 12, AppSize.gutter, 32),
      children: [
        PageIntro(
          eyebrow: LocaleKeys.web_branches_eyebrow.tr(),
          title: LocaleKeys.web_branches_title.tr(),
          description: LocaleKeys.web_branches_description.tr(),
        ),
        for (var i = 0; i < branches.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Reveal.indexed(i, child: _BranchCard(branch: branches[i])),
          ),
        const SizedBox(height: 6),
        const _DeliveryNote(),
      ],
    ),
  );
}

class _BranchCard extends StatelessWidget {
  const _BranchCard({required this.branch});

  final Branch branch;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final b = branch;
    Widget line(IconData icon, String label, Widget value) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: colors.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: text.labelSmall!.copyWith(color: colors.mutedText)),
                value,
              ],
            ),
          ),
        ],
      ),
    );
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(AppSize.radiusMd),
                ),
                child: Icon(LucideIcons.store, size: 20, color: colors.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(b.name, style: AppText.display(17, color: colors.heading)),
              ),
              if (b.city.isNotEmpty) DurraBadge(b.city, tone: BadgeTone.outline),
            ],
          ),
          const SizedBox(height: 4),
          if (b.address.isNotEmpty)
            line(LucideIcons.mapPin, LocaleKeys.web_footer_branchLabel.tr(), Text(b.address, style: text.bodyMedium)),
          if (b.hours.isNotEmpty)
            line(LucideIcons.clock, LocaleKeys.web_branches_hoursLabel.tr(), Text(b.hours, style: text.bodyMedium)),
          if (b.phoneDisplay != null)
            line(
              LucideIcons.phone,
              LocaleKeys.web_branches_phoneLabel.tr(),
              LatinText(
                b.phoneDisplay!,
                style: AppText.latin(14, weight: FontWeight.w500, color: colors.heading),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (b.phone != null) ...[
                Expanded(
                  child: DurraButton(
                    label: LocaleKeys.web_branches_callCta.tr(),
                    icon: LucideIcons.phone,
                    variant: DurraButtonVariant.outline,
                    size: DurraButtonSize.sm,
                    onPressed: () => ExternalLinks.call(b.phone!),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: DurraButton(
                  label: LocaleKeys.web_branches_directions.tr(),
                  icon: LucideIcons.navigation,
                  size: DurraButtonSize.sm,
                  onPressed: () => ExternalLinks.web(b.directions),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DeliveryNote extends StatelessWidget {
  const _DeliveryNote();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final threshold = context.select<AppConfigCubit, int?>((c) => c.state.store.freeShippingThreshold);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.accentLine),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.truck, color: colors.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LocaleKeys.web_branches_deliveryTitle.tr(),
                  style: text.titleSmall!.copyWith(color: colors.heading),
                ),
                const SizedBox(height: 4),
                Text(
                  threshold == null
                      ? LocaleKeys.web_branches_deliveryBody.tr()
                      : LocaleKeys.web_branches_deliveryBodyFree.tr(
                          namedArgs: {'amount': Money.format(threshold, context.locale.languageCode)},
                        ),
                  style: text.bodySmall!.copyWith(height: 1.6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
