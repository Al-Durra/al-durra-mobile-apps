import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../config/language/locale_keys.g.dart';
import '../../features/catalog/presentation/search/search_screen.dart';

/// The tappable search field at the top of Home and Shop (BUILD-PLAN §7.1).
class StoreSearchBar extends StatelessWidget {
  const StoreSearchBar({super.key, this.onNight = false});

  final bool onNight;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fg = onNight ? Colors.white.withValues(alpha: 0.6) : colors.mutedText;
    return Semantics(
      button: true,
      label: LocaleKeys.web_actions_search.tr(),
      excludeSemantics: true,
      child: Hero(
        tag: 'store-search',
        child: Material(
          color: onNight ? Colors.white.withValues(alpha: 0.06) : colors.muted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSize.radiusMd),
            side: BorderSide(color: onNight ? Colors.white.withValues(alpha: 0.12) : colors.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSize.radiusMd),
            onTap: () => Go.to(const SearchScreen()),
            child: SizedBox(
              height: AppSize.field,
              child: Row(
                children: [
                  const SizedBox(width: 14),
                  Icon(LucideIcons.search, size: 18, color: fg),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      LocaleKeys.web_actions_search.tr(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: fg),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
