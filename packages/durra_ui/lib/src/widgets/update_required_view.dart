import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../brand/durra_logo.dart';
import '../brand/facet_assembly_splash.dart';
import '../motion/reveal.dart';
import 'durra_button.dart';
import 'ui_keys.dart';

/// The 426 screen (handoff "Version check"): the whole app becomes this.
class UpdateRequiredView extends StatelessWidget {
  const UpdateRequiredView({super.key, required this.storeUrl, required this.onOpenStore});

  final String? storeUrl;
  final ValueChanged<String> onOpenStore;

  @override
  Widget build(BuildContext context) {
    final url = storeUrl;
    return Scaffold(
      backgroundColor: const Color(0xFF12100F),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const HeroNightBackground(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Reveal(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const DurraLogo(height: 44, tone: LogoTone.light, heroTag: DurraLogo.heroMark),
                    const SizedBox(height: 40),
                    Text(
                      UiKeys.updateTitle.tr(),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall!.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      url == null ? UiKeys.updateNoStore.tr() : UiKeys.updateMessage.tr(),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium!
                          .copyWith(color: Colors.white.withValues(alpha: 0.65)),
                    ),
                    const SizedBox(height: 32),
                    if (url != null)
                      DurraButton(
                        label: UiKeys.updateAction.tr(),
                        variant: DurraButtonVariant.gold,
                        size: DurraButtonSize.lg,
                        expand: true,
                        onPressed: () => onOpenStore(url),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
