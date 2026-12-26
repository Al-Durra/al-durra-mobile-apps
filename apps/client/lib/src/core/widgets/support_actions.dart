import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/language/locale_keys.g.dart';
import '../helpers/external_links.dart';
import '../shared/cubits/app_config/app_config_cubit.dart';

/// Call, WhatsApp or email the store (`GET /config` → `store`). Nothing when it gave none.
class SupportActions extends StatelessWidget {
  const SupportActions({super.key});

  static bool available(StoreInfo store) => store.hotline != null || store.whatsapp != null || store.email != null;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final store = context.select<AppConfigCubit, StoreInfo>((c) => c.state.store);
    final actions = <(IconData, String, VoidCallback)>[
      if (store.hotline != null)
        (
          LucideIcons.phone,
          LocaleKeys.app_account_call.tr(namedArgs: {'number': store.hotline!}),
          () => ExternalLinks.call(store.hotline!),
        ),
      if (store.whatsapp != null)
        (
          LucideIcons.messageCircle,
          LocaleKeys.app_account_whatsapp.tr(),
          () => ExternalLinks.whatsapp(store.whatsapp!),
        ),
      if (store.email != null)
        (LucideIcons.mail, LocaleKeys.app_account_email.tr(), () => ExternalLinks.email(store.email!)),
    ];
    if (actions.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (icon, label, onTap) in actions)
          ActionChip(
            avatar: Icon(icon, size: 16, color: colors.accent),
            label: Text(label),
            onPressed: onTap,
            backgroundColor: colors.surface,
            side: BorderSide(color: colors.accentLine),
          ),
      ],
    );
  }
}
