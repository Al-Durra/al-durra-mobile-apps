import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../data/content_repository.dart';
import 'contact_screen.dart';
import 'store_page.dart';

/// The website's policies index (pages/policies.tsx).
class PoliciesScreen extends StatelessWidget {
  const PoliciesScreen({super.key});

  static const _placeholder = [
    Policy(
      slug: 'shipping',
      title: 'Shipping and delivery',
      intro: 'Delivery to every governorate, with the fee shown at checkout.',
    ),
    Policy(
      slug: 'returns',
      title: 'Returns and exchange',
      intro: 'Fourteen days to return or exchange, in the original box.',
    ),
    Policy(slug: 'warranty', title: 'Warranty', intro: 'Agent warranty on every device.'),
  ];

  @override
  Widget build(BuildContext context) => StorePage<List<Policy>>(
    title: LocaleKeys.web_nav_policies.tr(),
    fetch: ContentRepository().policies,
    placeholder: _placeholder,
    isEmpty: (list) => list.isEmpty,
    emptyMessage: LocaleKeys.web_policyPage_empty.tr(),
    builder: (context, policies) => ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 12, AppSize.gutter, 32),
      children: [
        PageIntro(
          eyebrow: LocaleKeys.web_policyPage_eyebrow.tr(),
          title: LocaleKeys.web_policyPage_indexTitle.tr(),
          description: LocaleKeys.web_policyPage_indexDescription.tr(),
        ),
        for (var i = 0; i < policies.length; i++)
          Reveal.indexed(
            i,
            child: PolicyTile(
              policy: policies[i],
              onTap: () => Go.to(PolicyScreen(slug: policies[i].slug)),
            ),
          ),
      ],
    ),
  );
}

class PolicyTile extends StatelessWidget {
  const PolicyTile({super.key, required this.policy, required this.onTap});

  final Policy policy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSize.radiusLg),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSize.radiusLg),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Icon(LucideIcons.fileText, size: 20, color: colors.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(policy.title, style: text.titleSmall!.copyWith(color: colors.heading)),
                      if (policy.intro.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(policy.intro, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodySmall),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(LucideIcons.chevronRight, size: 18, color: colors.mutedText).mirrored(context),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One policy, section by section.
class PolicyScreen extends StatelessWidget {
  const PolicyScreen({super.key, required this.slug});

  final String slug;

  static const _placeholder = Policy(
    slug: '',
    title: 'Returns and exchange',
    intro: 'Fourteen days to return or exchange, in the original box with every accessory.',
    sections: [
      PolicySection(
        heading: 'What can be returned',
        body: 'Devices in their original condition, with the invoice and every accessory, within fourteen days.',
      ),
      PolicySection(
        heading: 'How refunds work',
        body: 'We refund the way you paid within seven working days of receiving the device.',
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final locale = context.locale.languageCode;
    return StorePage<Policy>(
      title: LocaleKeys.web_policyPage_eyebrow.tr(),
      fetch: () => ContentRepository().policy(slug),
      placeholder: _placeholder,
      builder: (context, policy) {
        final colors = context.colors;
        final text = Theme.of(context).textTheme;
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSize.gutter, 12, AppSize.gutter, 32),
          children: [
            PageIntro(eyebrow: LocaleKeys.web_policyPage_eyebrow.tr(), title: policy.title, description: policy.intro),
            if (policy.updatedAt != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  LocaleKeys.web_policyPage_updated.tr(namedArgs: {'date': StoreDate.date(policy.updatedAt!, locale)}),
                  style: text.labelSmall!.copyWith(color: colors.mutedText),
                ),
              ),
            for (var i = 0; i < policy.sections.length; i++)
              Reveal.indexed(
                i,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(width: 3, height: 18, color: colors.accent),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(policy.sections[i].heading, style: AppText.display(16, color: colors.heading)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(policy.sections[i].body, style: text.bodyMedium!.copyWith(height: 1.85)),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            HelpCard(
              title: LocaleKeys.web_policyPage_helpTitle.tr(),
              body: LocaleKeys.web_policyPage_helpBody.tr(),
              action: LocaleKeys.web_policyPage_helpCta.tr(),
              onAction: () => Go.to(const ContactScreen()),
            ),
          ],
        );
      },
    );
  }
}
