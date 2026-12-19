// Renders the delivery illustrations to PNG frames so they can be looked at:
//   UI_GALLERY_OUT=build/gallery fvm flutter test test/tool/illustration_gallery_test.dart
// Skipped without the variable (technique §16).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:durra_ui/durra_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _out = Platform.environment['UI_GALLERY_OUT'];

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final f in files) {
      loader.addFont(File(f).readAsBytes().then((b) => b.buffer.asByteData()));
    }
    await loader.load();
  }

  await family('packages/durra_ui/PlexArabic', [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
  ]);
  final icons = FontLoader('packages/lucide_icons_flutter/Lucide')
    ..addFont(rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'));
  await icons.load();
  await family('packages/durra_ui/PlexLatin', [
    'assets/fonts/IBMPlexSans-Regular.ttf',
    'assets/fonts/IBMPlexSans-Medium.ttf',
  ]);
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_out/$name.png')..createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Widget _frame(GlobalKey key, Widget child, {bool dark = false, TextDirection direction = TextDirection.ltr}) =>
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.dark : AppTheme.light,
      home: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: Center(
            child: RepaintBoundary(
              key: key,
              child: Builder(
                builder: (context) => ColoredBox(
                  color: context.colors.page,
                  child: Padding(padding: const EdgeInsets.all(16), child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  setUpAll(() async {
    if (_out != null) await _loadFonts();
  });

  testWidgets('durra box frames', (tester) async {
    for (final dark in [false, true]) {
      final key = GlobalKey();
      await tester.pumpWidget(_frame(key, const DurraBoxSeal(size: 200), dark: dark));
      var elapsed = 0;
      for (final ms in [200, 600, 1000, 1350, 1600, 1800, 2050, 2400]) {
        await tester.pump(Duration(milliseconds: ms - elapsed));
        elapsed = ms;
        await _capture(tester, key, 'box_${dark ? 'dark' : 'light'}_$ms');
      }
      await tester.pumpWidget(const SizedBox());
    }
  }, skip: _out == null);

  testWidgets('vehicles', (tester) async {
    for (final dark in [false, true]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        _frame(
          key,
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DeliveryVehicle(width: 180, headlight: true),
              SizedBox(width: 24),
              DeliveryVehicle(kind: VehicleKind.scooter, width: 180, headlight: true),
            ],
          ),
          dark: dark,
        ),
      );
      await tester.pump(const Duration(milliseconds: 230));
      await _capture(tester, key, 'vehicles_${dark ? 'dark' : 'light'}');
      await tester.pumpWidget(const SizedBox());
    }
  }, skip: _out == null);

  testWidgets('route strip', (tester) async {
    const labels = ['Ordered', 'Packed', 'In transit', 'Out for delivery', 'Delivered'];
    const ar = ['تم الطلب', 'تم التغليف', 'في الطريق', 'خرج للتوصيل', 'تم التوصيل'];
    final cases = <(String, int, bool, TextDirection, bool)>[
      ('route_out_ltr', 3, false, TextDirection.ltr, false),
      ('route_delivered_rtl', 4, false, TextDirection.rtl, false),
      ('route_problem_ltr_dark', 3, true, TextDirection.ltr, true),
      ('route_placed_rtl_dark', 0, false, TextDirection.rtl, true),
    ];
    for (final (name, step, problem, dir, dark) in cases) {
      final key = GlobalKey();
      await tester.pumpWidget(
        _frame(
          key,
          SizedBox(
            width: 360,
            child: RouteStrip(step: step, labels: dir == TextDirection.rtl ? ar : labels, problem: problem),
          ),
          dark: dark,
          direction: dir,
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await _capture(tester, key, '${name}_mid');
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await _capture(tester, key, name);
      await tester.pumpWidget(const SizedBox());
    }
  }, skip: _out == null);
}
