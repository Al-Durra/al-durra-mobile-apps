import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../data/content_repository.dart';
import 'contact_screen.dart';
import 'store_page.dart';

/// The website's FAQ (pages/faq.tsx): an animated accordion.
class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  static const _placeholder = [
    Faq(id: 1, question: 'How long does delivery take to my governorate?', answer: ''),
    Faq(id: 2, question: 'Can I pay with my card on delivery?', answer: ''),
    Faq(id: 3, question: 'What does the warranty cover?', answer: ''),
    Faq(id: 4, question: 'How do I return a device?', answer: ''),
  ];

  @override
  Widget build(BuildContext context) => StorePage<List<Faq>>(
    title: LocaleKeys.web_nav_faq.tr(),
    fetch: ContentRepository().faqs,
    placeholder: _placeholder,
    isEmpty: (list) => list.isEmpty,
    emptyMessage: LocaleKeys.web_faq_empty.tr(),
    emptyIcon: LucideIcons.messageCircleQuestion,
    builder: (context, faqs) => ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSize.gutter, 12, AppSize.gutter, 32),
      children: [
        PageIntro(
          eyebrow: LocaleKeys.web_faq_eyebrow.tr(),
          title: LocaleKeys.web_faq_title.tr(),
          description: LocaleKeys.web_faq_description.tr(),
        ),
        for (var i = 0; i < faqs.length; i++)
          Reveal.indexed(
            i,
            child: _FaqTile(faq: faqs[i], initiallyOpen: i == 0),
          ),
        const SizedBox(height: 16),
        HelpCard(
          title: LocaleKeys.web_faq_stillTitle.tr(),
          body: LocaleKeys.web_faq_stillBody.tr(),
          action: LocaleKeys.web_faq_contactCta.tr(),
          onAction: () => Go.to(const ContactScreen()),
        ),
      ],
    ),
  );
}

class _FaqTile extends StatefulWidget {
  const _FaqTile({required this.faq, this.initiallyOpen = false});

  final Faq faq;
  final bool initiallyOpen;

  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final duration = AppMotion.of(context, AppMotion.standard);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedContainer(
        duration: duration,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppSize.radiusLg),
          border: Border.all(color: _open ? colors.accentLine : colors.border),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSize.radiusLg),
            onTap: () {
              Haptics.selection();
              setState(() => _open = !_open);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              child: Semantics(
                expanded: _open,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            widget.faq.question,
                            style: text.titleSmall!.copyWith(color: colors.heading, height: 1.5),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedRotation(
                          turns: _open ? 0.5 : 0,
                          duration: duration,
                          curve: AppMotion.enter,
                          child: Icon(
                            LucideIcons.chevronDown,
                            size: 20,
                            color: _open ? colors.accent : colors.mutedText,
                          ),
                        ),
                      ],
                    ),
                    AnimatedSize(
                      duration: duration,
                      curve: AppMotion.enter,
                      alignment: AlignmentDirectional.topStart,
                      child: _open
                          ? Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                widget.faq.answer,
                                style: text.bodyMedium!.copyWith(color: colors.mutedText, height: 1.75),
                              ),
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
