import 'package:durra_ui/durra_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The 426 answer: this version may no longer run (handoff "Version check").
class UpdateScreen extends StatelessWidget {
  const UpdateScreen({super.key, required this.storeUrl});

  final String? storeUrl;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: UpdateRequiredView(
      storeUrl: storeUrl,
      onOpenStore: (url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
    ),
  );
}
