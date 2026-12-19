import 'package:durra_ui/durra_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('facet assembly timeline', () {
    test('nothing is drawn before the first facet leaves', () {
      final poses = FacetAssemblyTimeline.blades(0);
      expect(poses.every((p) => p.opacity == 0), isTrue);
    });

    test('the outer facets fly first and the crown lands last', () {
      final start = FacetAssemblyTimeline.bladeStart;
      expect(start[3], lessThan(start[1]));
      expect(start[1], lessThan(start[0]));
      expect(FacetAssemblyTimeline.crownLanding, start.reduce((a, b) => a > b ? a : b) + FacetAssemblyTimeline.flight);
    });

    test('every facet is home and solid by the end', () {
      for (final pose in FacetAssemblyTimeline.blades(FacetAssemblyTimeline.total.toDouble())) {
        expect(pose.offset.distance, closeTo(0, 0.001));
        expect(pose.rotation, closeTo(0, 0.001));
        expect(pose.scale, closeTo(1, 0.001));
        expect(pose.opacity, 1);
        expect(pose.fill, 1);
      }
    });

    test('mid-flight a facet is away from home and still an outline', () {
      final pose = FacetAssemblyTimeline.blade(0, FacetAssemblyTimeline.bladeStart[0] + 120.0);
      expect(pose.offset.distance, greaterThan(50));
      expect(pose.fill, 0);
    });

    test('the sheen runs only inside its window', () {
      expect(FacetAssemblyTimeline.sheenAt(1000), isNull);
      expect(FacetAssemblyTimeline.sheenAt(1450), isNotNull);
      expect(FacetAssemblyTimeline.sheenAt(2000), isNull);
    });

    test('the pearl appears, then fades as the crown closes', () {
      expect(FacetAssemblyTimeline.pearlOpacity(100), 0);
      expect(FacetAssemblyTimeline.pearlOpacity(600), 1);
      expect(FacetAssemblyTimeline.pearlOpacity(1400), 0);
    });
  });

  group('loader', () {
    test('one facet is brightest at a time, in the travel order', () {
      for (var k = 0; k < DurraLoader.order.length; k++) {
        final glow = DurraLoader.glowAt((k + 0.5) / DurraLoader.order.length);
        final brightest = glow.indexOf(glow.reduce((a, b) => a > b ? a : b));
        expect(brightest, DurraLoader.order[k]);
      }
    });
  });

  group('pull to refresh', () {
    test('no pull, no facets; a full pull, the whole solid mark', () {
      expect(DurraRefresh.poses(0).every((p) => p.opacity == 0), isTrue);
      final full = DurraRefresh.poses(1);
      expect(full.every((p) => p.opacity == 1 && p.fill == 1), isTrue);
    });

    test('half a pull has the outer facets in before the crown', () {
      final half = DurraRefresh.poses(0.5);
      expect(half[3].opacity, greaterThan(half[0].opacity));
    });
  });

  group('image sources', () {
    test('picks the smallest width that covers the box', () {
      final s = DurraImageSource.fromJson({
        'src': 'https://x/m.webp',
        'srcset': 'https://x/t.webp 400w, https://x/m.webp 800w, https://x/l.webp 1200w',
      });
      expect(s.urlFor(180, 2), 'https://x/t.webp');
      expect(s.urlFor(180, 3), 'https://x/m.webp');
      expect(s.urlFor(600, 3), 'https://x/l.webp');
    });
  });

  group('mark goldens', () {
    Future<void> paintFrame(WidgetTester tester, double ms, String name) async {
      await tester.binding.setSurfaceSize(const Size(400, 318));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ColoredBox(
            color: ColorManager.night,
            child: CustomPaint(
              size: const Size(400, 318),
              painter: DurraMarkPainter(
                color: const Color(0xFFD9A441),
                outline: ColorManager.lightAccentLine,
                poses: FacetAssemblyTimeline.blades(ms),
                sheen: FacetAssemblyTimeline.sheenAt(ms),
              ),
            ),
          ),
        ),
      );
      await expectLater(find.byType(CustomPaint).first, matchesGoldenFile('goldens/splash_$name.png'));
    }

    testWidgets('splash at 0.5 s', (t) => paintFrame(t, 500, '0500'));
    testWidgets('splash at 0.9 s', (t) => paintFrame(t, 900, '0900'));
    testWidgets('splash at 1.45 s (sheen)', (t) => paintFrame(t, 1450, '1450'));
    testWidgets('splash at the end', (t) => paintFrame(t, 2250, '2250'));
  });
}
