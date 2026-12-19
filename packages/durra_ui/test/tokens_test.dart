import 'dart:math' as math;

import 'package:durra_ui/durra_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('website tokens', () {
    test('the light palette is the website\'s, exactly', () {
      expect(AppColors.light.page, const Color(0xFFFAFAF9));
      expect(AppColors.light.accent, const Color(0xFFA16207));
      expect(AppColors.light.brand, const Color(0xFF7C4A03));
      expect(AppColors.light.danger, const Color(0xFFB42318));
      expect(AppTheme.light.colorScheme.primary, const Color(0xFF1C1917));
    });

    test('the dark palette is the website\'s, exactly', () {
      expect(AppColors.dark.page, const Color(0xFF0C0A09));
      expect(AppColors.dark.surface, const Color(0xFF171412));
      expect(AppColors.dark.accent, const Color(0xFFD9A441));
      expect(AppTheme.dark.colorScheme.primary, const Color(0xFFFAFAF9));
    });
  });

  group('text contrast ≥ 4.5:1 on every surface (technique §20)', () {
    for (final (name, c, scheme) in [
      ('light', AppColors.light, AppTheme.light.colorScheme),
      ('dark', AppColors.dark, AppTheme.dark.colorScheme),
    ]) {
      test(name, () {
        for (final surface in [c.page, c.surface, c.surfaceRaised]) {
          expect(contrast(c.heading, surface), greaterThanOrEqualTo(4.5));
          expect(contrast(c.mutedText, surface), greaterThanOrEqualTo(4.5));
          expect(contrast(c.brand, surface), greaterThanOrEqualTo(4.5));
        }
        // Error text sits on the page and on cards (the website's #F04438 is
        // 4.46:1 on the raised step in dark, so error text never goes there).
        for (final surface in [c.page, c.surface]) {
          expect(contrast(c.danger, surface), greaterThanOrEqualTo(4.5));
        }
        expect(contrast(c.brand, c.accentSoft), greaterThanOrEqualTo(4.5));
        expect(contrast(scheme.onPrimary, scheme.primary), greaterThanOrEqualTo(4.5));
        expect(contrast(c.onAccent, c.accent), greaterThanOrEqualTo(4.5));
      });
    }
  });
}
