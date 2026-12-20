import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'qr_code_view.dart';
import 'scan_screen.dart';
import 'server_keys.dart';

/// Where a test build gets its server: scan a QR code, or paste the link.
/// The address is checked before [onConnect] switches the app to it.
class ServerScreen extends StatefulWidget {
  const ServerScreen({
    super.key,
    required this.current,
    required this.configPath,
    required this.onConnect,
    this.lost = false,
    this.onSkip,
    this.check,
    this.scan,
  });

  /// The address in use; null before the first one, [ServerAddress.demo] on demo data.
  final String? current;

  /// The app's public config endpoint, which the check reads.
  final String configPath;

  /// Saves the address and restarts the app on it. Also gets [ServerAddress.demo].
  final Future<void> Function(String address) onConnect;

  /// The app came here by itself, because [current] didn't answer.
  final bool lost;

  /// "Continue without a server", offered at launch only.
  final VoidCallback? onSkip;

  /// Test seams: the network check and the camera.
  final Future<ServerCheck> Function(String address)? check;
  final Future<String?> Function(BuildContext context)? scan;

  @override
  State<ServerScreen> createState() => _ServerScreenState();
}

class _ServerScreenState extends State<ServerScreen> {
  late final _field = TextEditingController(text: _isServer ? widget.current : null);
  String? _error;
  bool _busy = false;

  bool get _isServer => widget.current != null && widget.current != ServerAddress.demo;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    FocusScope.of(context).unfocus();
    final address =
        await (widget.scan?.call(context) ??
            Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const ScanScreen())));
    if (address == null || !mounted) return;
    _field.text = address;
    await _connect();
  }

  Future<void> _paste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (text == null || text.trim().isEmpty || !mounted) return;
    setState(() {
      _field.text = ServerAddress.normalize(text) ?? text.trim();
      _error = null;
    });
  }

  Future<void> _connect() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final address = ServerAddress.normalize(_field.text);
    if (address == null) {
      setState(() => _error = ServerKeys.invalid.tr());
      return;
    }
    setState(() {
      _field.text = address;
      _error = null;
      _busy = true;
    });
    final result = await (widget.check?.call(address) ?? checkServer(address, configPath: widget.configPath));
    if (!mounted) return;
    if (result == ServerCheck.ok) {
      Haptics.confirmed();
      await widget.onConnect(address);
      if (mounted) setState(() => _busy = false);
      return;
    }
    setState(() {
      _busy = false;
      _error = (result == ServerCheck.unreachable ? ServerKeys.unreachable : ServerKeys.notDurra).tr();
    });
  }

  Future<void> _demo() async {
    if (_busy) return;
    setState(() => _busy = true);
    await widget.onConnect(ServerAddress.demo);
    if (mounted) setState(() => _busy = false);
  }

  void _share() => SheetScaffold.show<void>(context, builder: (_) => ServerQrSheet(address: widget.current!));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(title: Text(ServerKeys.title.tr())),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSize.gutter, 12, AppSize.gutter, 32),
              children: [
                if (widget.lost) ...[
                  _Notice(icon: LucideIcons.unplug, color: colors.danger, text: ServerKeys.lost.tr()),
                  const SizedBox(height: 20),
                ],
                Text(ServerKeys.heading.tr(), style: AppText.display(22, color: colors.heading)),
                const SizedBox(height: 8),
                Text(ServerKeys.body.tr(), style: text.bodyMedium!.copyWith(color: colors.mutedText)),
                const SizedBox(height: 24),
                DurraButton(
                  label: ServerKeys.scan.tr(),
                  icon: LucideIcons.scanQrCode,
                  variant: DurraButtonVariant.gold,
                  size: DurraButtonSize.lg,
                  expand: true,
                  onPressed: _busy ? null : _scan,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: Divider(color: colors.border)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(ServerKeys.or.tr(), style: text.bodySmall),
                    ),
                    Expanded(child: Divider(color: colors.border)),
                  ],
                ),
                const SizedBox(height: 16),
                DurraField(
                  label: ServerKeys.field.tr(),
                  controller: _field,
                  hint: 'https://example.trycloudflare.com',
                  errorText: _error,
                  enabled: !_busy,
                  ltr: true,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.go,
                  onSubmitted: (_) => _connect(),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  suffix: IconButton(
                    tooltip: ServerKeys.paste.tr(),
                    icon: const Icon(LucideIcons.clipboardPaste, size: 20),
                    onPressed: _busy ? null : _paste,
                  ),
                ),
                const SizedBox(height: 16),
                DurraButton(
                  label: ServerKeys.connect.tr(),
                  size: DurraButtonSize.lg,
                  expand: true,
                  busy: _busy,
                  onPressed: _connect,
                ),
                if (_isServer) ...[
                  const SizedBox(height: 24),
                  _CurrentServer(address: widget.current!, onShare: _share),
                ],
                const SizedBox(height: 20),
                if (widget.current != ServerAddress.demo)
                  DurraButton(
                    label: ServerKeys.demo.tr(),
                    variant: DurraButtonVariant.ghost,
                    expand: true,
                    onPressed: _busy ? null : _demo,
                  ),
                if (widget.onSkip != null)
                  DurraButton(
                    label: ServerKeys.skip.tr(),
                    variant: DurraButtonVariant.ghost,
                    expand: true,
                    onPressed: _busy ? null : widget.onSkip,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: colors.tint(color), borderRadius: BorderRadius.circular(AppSize.radiusMd)),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall!.copyWith(color: colors.heading)),
          ),
        ],
      ),
    );
  }
}

class _CurrentServer extends StatelessWidget {
  const _CurrentServer({required this.address, required this.onShare});

  final String address;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(ServerKeys.current.tr(), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LatinText(ServerAddress.host(address), style: AppText.latin(14, color: colors.heading)),
          ),
          const SizedBox(height: 12),
          DurraButton(
            label: ServerKeys.showQr.tr(),
            icon: LucideIcons.qrCode,
            variant: DurraButtonVariant.outline,
            expand: true,
            onPressed: onShare,
          ),
        ],
      ),
    );
  }
}

/// The address as a QR code, for the next phone to scan.
class ServerQrSheet extends StatelessWidget {
  const ServerQrSheet({super.key, required this.address});

  final String address;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SheetScaffold(
      title: ServerKeys.current.tr(),
      child: Column(
        children: [
          Text(ServerKeys.shareBody.tr(), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSize.radiusLg),
            child: QrCodeView(data: address, size: 248),
          ),
          const SizedBox(height: 16),
          LatinText(address, style: AppText.latin(13, color: colors.mutedText)),
          const SizedBox(height: 16),
          DurraButton(
            label: ServerKeys.copy.tr(),
            icon: LucideIcons.copy,
            variant: DurraButtonVariant.outline,
            expand: true,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: address));
              if (!context.mounted) return;
              Navigator.of(context).pop();
              MessageUtils.showSnackBar(ServerKeys.copied.tr(), type: MessageType.success);
            },
          ),
        ],
      ),
    );
  }
}
