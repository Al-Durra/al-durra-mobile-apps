import 'dart:async';

import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'server_keys.dart';

/// The camera, waiting for a QR code with a server address in it. Pops with
/// the normalised address; any other code only shows a hint.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  final _camera = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  bool _done = false;
  bool _wrong = false;
  Timer? _wrongTimer;

  @override
  void initState() {
    super.initState();
    // With our own controller the widget leaves pausing to us.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        // Also picks up a permission granted from the phone's settings.
        if (!_done && !_camera.value.isRunning && !_camera.value.isStarting) unawaited(_camera.start());
      case AppLifecycleState.paused:
        if (_camera.value.isRunning) unawaited(_camera.stop());
      case AppLifecycleState.inactive || AppLifecycleState.hidden || AppLifecycleState.detached:
        break; // the permission dialog makes the app inactive
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _wrongTimer?.cancel();
    unawaited(_camera.dispose());
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done || !mounted) return;
    for (final code in capture.barcodes) {
      final address = ServerAddress.normalize(code.rawValue ?? '');
      if (address == null) continue;
      _done = true;
      Haptics.confirmed();
      Navigator.of(context).pop(address);
      return;
    }
    if (capture.barcodes.isEmpty) return;
    _wrongTimer?.cancel();
    _wrongTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _wrong = false);
    });
    if (!_wrong) setState(() => _wrong = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(ServerKeys.scanTitle.tr(), style: AppText.display(17, color: Colors.white)),
        actions: [
          ValueListenableBuilder(
            valueListenable: _camera,
            builder: (context, state, _) => state.torchState == TorchState.unavailable
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: ServerKeys.torch.tr(),
                    icon: Icon(state.torchState == TorchState.on ? LucideIcons.flashlightOff : LucideIcons.flashlight),
                    onPressed: () => unawaited(_camera.toggleTorch()),
                  ),
          ),
        ],
      ),
      body: MobileScanner(
        controller: _camera,
        onDetect: _onDetect,
        placeholderBuilder: (_) => const ColoredBox(
          color: Colors.black,
          child: Center(child: DurraLoader()),
        ),
        errorBuilder: (_, error) => CameraProblem(denied: error.errorCode == MobileScannerErrorCode.permissionDenied),
        overlayBuilder: (_, _) => ScanOverlay(wrong: _wrong),
      ),
    );
  }
}

/// No camera, or no permission: the way back to typing.
class CameraProblem extends StatelessWidget {
  const CameraProblem({super.key, required this.denied});

  final bool denied;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: ColorManager.night,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.cameraOff, size: 44, color: Colors.white70),
              const SizedBox(height: 18),
              Text(
                (denied ? ServerKeys.cameraDenied : ServerKeys.noCamera).tr(),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 24),
              DurraButton(
                label: ServerKeys.typeInstead.tr(),
                variant: DurraButtonVariant.gold,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A dimmed picture with a clear square, gold corners and a slow sweep.
class ScanOverlay extends StatefulWidget {
  const ScanOverlay({super.key, this.wrong = false});

  /// The last code had no server address in it.
  final bool wrong;

  @override
  State<ScanOverlay> createState() => _ScanOverlayState();
}

class _ScanOverlayState extends State<ScanOverlay> with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _sweep.stop();
    } else if (!_sweep.isAnimating) {
      _sweep.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = AppMotion.reduced(context);
    return LayoutBuilder(
      builder: (context, box) {
        final side = (box.biggest.shortestSide * 0.7).clamp(160.0, 320.0);
        final window = Rect.fromCenter(
          center: Offset(box.maxWidth / 2, box.maxHeight * 0.44),
          width: side,
          height: side,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _WindowPainter(
                window: window,
                color: widget.wrong ? ColorManager.darkAccentInk : ColorManager.lightAccent,
                sweep: still ? null : _sweep,
              ),
            ),
            Positioned(
              top: window.bottom + 28,
              left: 24,
              right: 24,
              child: Semantics(
                liveRegion: true,
                child: AnimatedSwitcher(
                  duration: AppMotion.of(context, AppMotion.quick),
                  child: Text(
                    (widget.wrong ? ServerKeys.scanWrong : ServerKeys.scanHint).tr(),
                    key: ValueKey(widget.wrong),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _WindowPainter extends CustomPainter {
  _WindowPainter({required this.window, required this.color, this.sweep}) : super(repaint: sweep);

  final Rect window;
  final Color color;
  final Animation<double>? sweep;

  static const _radius = Radius.circular(AppSize.radiusXl);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRRect(RRect.fromRectAndRadius(window, _radius)),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.6),
    );

    // The full outline, kept only near the corners.
    const arm = 34.0;
    canvas
      ..save()
      ..clipPath(
        Path()
          ..addRect(Rect.fromLTWH(window.left - 4, window.top - 4, arm, arm))
          ..addRect(Rect.fromLTWH(window.right + 4 - arm, window.top - 4, arm, arm))
          ..addRect(Rect.fromLTWH(window.left - 4, window.bottom + 4 - arm, arm, arm))
          ..addRect(Rect.fromLTWH(window.right + 4 - arm, window.bottom + 4 - arm, arm, arm)),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(window, _radius),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      )
      ..restore();

    final t = sweep?.value;
    if (t == null) return;
    final y = window.top + 16 + (window.height - 32) * Curves.easeInOut.transform(t);
    final line = Rect.fromLTWH(window.left + 16, y - 1, window.width - 32, 2);
    canvas.drawRect(
      line,
      Paint()
        ..shader = LinearGradient(colors: [color.withValues(alpha: 0), color, color.withValues(alpha: 0)])
            .createShader(line),
    );
  }

  @override
  bool shouldRepaint(_WindowPainter old) => old.window != window || old.color != color || old.sweep != sweep;
}
