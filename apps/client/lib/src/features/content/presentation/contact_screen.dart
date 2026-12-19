import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../core/helpers/external_links.dart';
import '../../../core/helpers/field_errors.dart';
import '../../../core/shared/cubits/app_config/app_config_cubit.dart';
import '../../../core/shared/cubits/session/session_cubit.dart';
import '../data/content_repository.dart';
import 'branches_screen.dart';
import 'store_page.dart';

/// The website's contact page (pages/contact.tsx): the ways to reach us,
/// the hours, and the form (name, email, phone, subject, message).
class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  late final _name = TextEditingController(text: context.read<SessionCubit>().state.user?.name);
  late final _email = TextEditingController(text: context.read<SessionCubit>().state.user?.email);
  final _phone = TextEditingController();
  final _message = TextEditingController();
  String _country = Phone.defaultCountry;
  ContactSubject? _subject;
  Map<String, List<String>> _errors = const {};
  bool _sending = false;
  bool _sent = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _message]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _error(String field) => fieldMessageIn(_errors, field, namespace: 'web.contact.errors');

  void _clear(String field) {
    if (_errors.containsKey(field)) setState(() => _errors = {..._errors}..remove(field));
  }

  Future<void> _send() async {
    final phone = _phone.text.trim().isEmpty ? null : Phone.toE164(_phone.text, country: _country);
    final errors = <String, List<String>>{
      if (_name.text.trim().length < 2) 'name': ['name'],
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim())) 'email': ['email'],
      if (_phone.text.trim().isNotEmpty && phone == null) 'phone': ['phone'],
      if (_subject == null) 'subject': ['subject'],
      if (_message.text.trim().length < 10) 'message': ['message'],
    };
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      Haptics.alarm();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    final result = await ContentRepository().contact(
      name: _name.text.trim(),
      email: _email.text.trim(),
      phone: phone,
      subject: _subject!,
      message: _message.text.trim(),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    result.when(
      (_) {
        Haptics.confirmed();
        setState(() => _sent = true);
      },
      (failure) {
        if (failure.fieldErrors.isNotEmpty) setState(() => _errors = failure.fieldErrors);
        MessageUtils.showFailure(failure);
      },
    );
  }

  void _another() {
    _message.clear();
    setState(() {
      _sent = false;
      _subject = null;
    });
  }

  static String _subjectLabel(ContactSubject s) => switch (s) {
    ContactSubject.product => LocaleKeys.web_contact_subjectProduct.tr(),
    ContactSubject.order => LocaleKeys.web_contact_subjectOrder.tr(),
    ContactSubject.warranty => LocaleKeys.web_contact_subjectWarranty.tr(),
    ContactSubject.complaint => LocaleKeys.web_contact_subjectComplaint.tr(),
    ContactSubject.other => LocaleKeys.web_contact_subjectOther.tr(),
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final store = context.select<AppConfigCubit, StoreInfo>((c) => c.state.store);
    return PopScope(
      canPop: !_sending,
      child: Scaffold(
        backgroundColor: colors.page,
        appBar: AppBar(title: Text(LocaleKeys.web_nav_contact.tr())),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(AppSize.gutter, 12, AppSize.gutter, 32),
          children: [
            PageIntro(
              eyebrow: LocaleKeys.web_contact_eyebrow.tr(),
              title: LocaleKeys.web_contact_title.tr(),
              description: LocaleKeys.web_contact_description.tr(),
            ),
            if (store.hotline != null)
              _Channel(
                icon: LucideIcons.phone,
                title: LocaleKeys.web_contact_hotlineTitle.tr(),
                value: store.hotline!,
                onTap: () => ExternalLinks.call(store.hotline!),
              ),
            if (store.whatsapp != null)
              _Channel(
                icon: LucideIcons.messageCircle,
                title: LocaleKeys.web_contact_whatsappTitle.tr(),
                value: Phone.format(store.whatsapp!),
                onTap: () => ExternalLinks.whatsapp(store.whatsapp!),
              ),
            if (store.email != null)
              _Channel(
                icon: LucideIcons.mail,
                title: LocaleKeys.web_contact_emailTitle.tr(),
                value: store.email!,
                onTap: () => ExternalLinks.email(store.email!),
              ),
            const SizedBox(height: 4),
            SurfaceCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(LucideIcons.clock, size: 20, color: colors.accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocaleKeys.web_contact_hoursTitle.tr(),
                          style: text.titleSmall!.copyWith(color: colors.heading),
                        ),
                        const SizedBox(height: 4),
                        Text(LocaleKeys.web_contact_hoursWeek.tr(), style: text.bodySmall),
                        Text(LocaleKeys.web_contact_hoursFriday.tr(), style: text.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AnimatedSwitcher(
              duration: AppMotion.of(context, AppMotion.standard),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SizeTransition(sizeFactor: animation, alignment: AlignmentDirectional.topStart, child: child),
              ),
              child: _sent ? _sentCard(context) : _form(context),
            ),
            const SizedBox(height: 20),
            HelpCard(
              title: LocaleKeys.web_contact_branchTitle.tr(),
              body: LocaleKeys.web_contact_branchBody.tr(),
              action: LocaleKeys.web_contact_branchCta.tr(),
              onAction: () => Go.to(const BranchesScreen()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sentCard(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return SurfaceCard(
      key: const ValueKey('sent'),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: AppMotion.of(context, AppMotion.deliberate),
            curve: AppMotion.overshoot,
            builder: (context, v, child) => Transform.scale(scale: v, child: child),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: colors.success.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(LucideIcons.check, size: 28, color: colors.success),
            ),
          ),
          const SizedBox(height: 14),
          Text(LocaleKeys.web_contact_successTitle.tr(), style: AppText.display(19, color: colors.heading)),
          const SizedBox(height: 6),
          Text(LocaleKeys.web_contact_successBody.tr(), textAlign: TextAlign.center, style: text.bodyMedium),
          const SizedBox(height: 16),
          DurraButton(
            label: LocaleKeys.web_contact_another.tr(),
            variant: DurraButtonVariant.outline,
            onPressed: _another,
          ),
        ],
      ),
    );
  }

  Widget _form(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    const gap = SizedBox(height: 14);
    return SurfaceCard(
      key: const ValueKey('form'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(LocaleKeys.web_contact_formTitle.tr(), style: AppText.display(17, color: colors.heading)),
          const SizedBox(height: 4),
          Text(LocaleKeys.web_contact_formHint.tr(), style: text.bodySmall),
          const SizedBox(height: 16),
          DurraField(
            label: LocaleKeys.web_contact_name.tr(),
            hint: LocaleKeys.web_contact_namePlaceholder.tr(),
            controller: _name,
            enabled: !_sending,
            errorText: _error('name'),
            textInputAction: TextInputAction.next,
            onChanged: (_) => _clear('name'),
          ),
          gap,
          DurraField(
            label: LocaleKeys.web_contact_email.tr(),
            hint: LocaleKeys.web_contact_emailPlaceholder.tr(),
            controller: _email,
            enabled: !_sending,
            ltr: true,
            keyboardType: TextInputType.emailAddress,
            errorText: _error('email'),
            textInputAction: TextInputAction.next,
            onChanged: (_) => _clear('email'),
          ),
          gap,
          PhoneField(
            label: LocaleKeys.web_contact_phone.tr(),
            controller: _phone,
            country: _country,
            enabled: !_sending,
            errorText: _error('phone'),
            onChanged: (_) => _clear('phone'),
            onCountryChanged: (c) => setState(() => _country = c),
          ),
          gap,
          Text(
            LocaleKeys.web_contact_subject.tr(),
            style: text.labelMedium!.copyWith(color: colors.heading.withValues(alpha: 0.85)),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in ContactSubject.values)
                ChoiceChip(
                  label: Text(_subjectLabel(s)),
                  selected: _subject == s,
                  onSelected: _sending
                      ? null
                      : (_) {
                          Haptics.selection();
                          setState(() => _subject = s);
                          _clear('subject');
                        },
                ),
            ],
          ),
          if (_error('subject') != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(_error('subject')!, style: text.labelSmall!.copyWith(color: colors.danger)),
            ),
          gap,
          DurraField(
            label: LocaleKeys.web_contact_message.tr(),
            hint: LocaleKeys.web_contact_messagePlaceholder.tr(),
            controller: _message,
            enabled: !_sending,
            maxLines: 5,
            maxLength: 2000,
            errorText: _error('message'),
            onChanged: (_) => _clear('message'),
          ),
          const SizedBox(height: 18),
          DurraButton(
            label: _sending ? LocaleKeys.web_contact_sending.tr() : LocaleKeys.web_contact_send.tr(),
            icon: LucideIcons.send,
            size: DurraButtonSize.lg,
            expand: true,
            busy: _sending,
            onPressed: _send,
          ),
        ],
      ),
    );
  }
}

class _Channel extends StatelessWidget {
  const _Channel({required this.icon, required this.title, required this.value, required this.onTap});

  final IconData icon;
  final String title;
  final String value;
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
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSize.radiusLg),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(color: colors.accentSoft, shape: BoxShape.circle),
                  child: Icon(icon, size: 18, color: colors.accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.labelSmall!.copyWith(color: colors.mutedText)),
                      LatinText(
                        value,
                        style: AppText.latin(15, weight: FontWeight.w500, color: colors.heading),
                      ),
                    ],
                  ),
                ),
                Icon(LucideIcons.arrowUpRight, size: 18, color: colors.mutedText).mirrored(context),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
