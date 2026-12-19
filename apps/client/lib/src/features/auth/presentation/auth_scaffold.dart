import 'package:durra_ui/durra_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The frame of every auth screen: the mark, an eyebrow, the title and a
/// short line, then the form (website auth pages' header).
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.children,
    this.busy = false,
  });

  final String eyebrow;
  final String title;
  final String description;
  final List<Widget> children;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        backgroundColor: colors.page,
        appBar: AppBar(),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSize.gutter + 4, 4, AppSize.gutter + 4, 32),
                children: [
                  Reveal(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DurraMark(height: 34, color: colors.accent),
                        const SizedBox(height: 24),
                        Eyebrow(eyebrow),
                        const SizedBox(height: 12),
                        Text(title, style: AppText.display(26, color: colors.heading)),
                        const SizedBox(height: 8),
                        Text(
                          description,
                          style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: colors.mutedText, height: 1.7),
                        ),
                        const SizedBox(height: 28),
                      ],
                    ),
                  ),
                  Reveal(
                    delay: AppMotion.stagger(2),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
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
