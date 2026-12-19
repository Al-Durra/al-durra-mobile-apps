// Renders the launcher icons and the native splash mark from the DurraMark
// geometry, so the store icon is the website's mark exactly:
//   BRAND_OUT=../../apps fvm flutter test test/tool/brand_assets_test.dart
// Then run flutter_launcher_icons and flutter_native_splash in each app.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:durra_ui/durra_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _out = Platform.environment['BRAND_OUT'];

const _gold = Color(0xFFD9A441);

/// [markWidth] is the mark's share of the canvas width.
Future<void> _render(
  String path, {
  Color? background,
  required Color mark,
  required double markWidth,
  bool glow = false,
}) async {
  const size = 1024.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (background != null) canvas.drawRect(const Rect.fromLTWH(0, 0, size, size), Paint()..color = background);
  if (glow) {
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size * 0.42,
      Paint()
        ..shader = ui.Gradient.radial(const Offset(size / 2, size / 2), size * 0.42, [
          _gold.withValues(alpha: 0.22),
          _gold.withValues(alpha: 0),
        ]),
    );
  }
  final w = size * markWidth;
  final h = w / DurraGeometry.aspect;
  canvas
    ..save()
    ..translate((size - w) / 2, (size - h) / 2 + h * 0.03);
  DurraMarkPainter(color: mark).paint(canvas, Size(w, h));
  canvas.restore();
  final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  test('brand assets', () async {
    final out = _out!;
    // Customer: the gold mark on night, like the website's dark header.
    await _render(
      '$out/client/assets/brand/icon.png',
      background: ColorManager.night,
      mark: _gold,
      markWidth: 0.6,
      glow: true,
    );
    await _render('$out/client/assets/brand/icon_foreground.png', mark: _gold, markWidth: 0.46);
    // Driver: inverted, a night mark on gold, so the two never get mixed up on a phone.
    await _render('$out/delivery/assets/brand/icon.png', background: _gold, mark: ColorManager.night, markWidth: 0.6);
    await _render('$out/delivery/assets/brand/icon_foreground.png', mark: ColorManager.night, markWidth: 0.46);
    // The native splash shows the resting mark; the animated splash takes over from it.
    for (final app in ['client', 'delivery']) {
      await _render('$out/$app/assets/brand/splash.png', mark: _gold, markWidth: 0.42);
    }
  }, skip: _out == null);
}
