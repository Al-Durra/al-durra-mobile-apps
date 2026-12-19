import 'package:durra_core/durra_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Json', () {
    test('reads quoted numbers, booleans as 1/0 and trims text', () {
      final json = {'price': '10050', 'inStock': 1, 'name': '  iPhone  ', 'empty': ''};
      expect(Json.money(json, ['price']), 10050);
      expect(Json.boolean(json, ['inStock']), isTrue);
      expect(Json.text(json, ['empty', 'name']), 'iPhone');
      expect(Json.moneyOrNull(json, ['missing']), isNull);
    });

    test('unwraps a data envelope', () {
      expect(
        Json.data({
          'data': {'id': 1},
        })['id'],
        1,
      );
      expect(Json.data({'id': 2})['id'], 2);
    });
  });

  group('Money (the website format)', () {
    test('Western digits in both languages', () {
      expect(Money.format(89999, 'ar'), '89,999 ج.م');
      expect(Money.format(89999, 'en'), 'EGP 89,999');
    });

    test('discount percent matches the website', () {
      expect(Money.discountPercent(88, 100), 12);
      expect(Money.discountPercent(100, 100), 0);
      expect(Money.discountPercent(100, null), 0);
    });

    test('signed amounts keep a left-to-right mark', () {
      expect(Money.signed(-100, 'en'), '\u200E−EGP 100');
    });
  });

  group('Phone', () {
    test('Egyptian mobiles in any form become E.164', () {
      expect(Phone.toE164('01001234567'), '+201001234567');
      expect(Phone.toE164('1001234567'), '+201001234567');
      expect(Phone.toE164('+201001234567'), '+201001234567');
      expect(Phone.toE164('٠١٠٠١٢٣٤٥٦٧'), '+201001234567');
    });

    test('rubbish is refused', () {
      expect(Phone.toE164('123'), isNull);
      expect(Phone.toE164(''), isNull);
    });

    test('formats and splits for display and editing', () {
      expect(Phone.format('+201001234567'), '+20 100 123 4567');
      final parts = Phone.split('+201001234567');
      expect(parts.country, 'EG');
      expect(parts.number, '1001234567');
    });

    test('the country search matches names, codes and dial codes', () {
      final egypt = Phone.country('EG');
      expect(egypt.matches('egy'), isTrue);
      expect(egypt.matches('+20'), isTrue);
      expect(egypt.matches('مصر'), isTrue);
      expect(egypt.matches('saudi'), isFalse);
    });
  });

  group('StoreDate', () {
    test('keeps the Cairo wall clock the API sent', () {
      final d = StoreDate.parse('2026-12-16T10:15:00+02:00')!;
      expect(d.hour, 10);
      expect(d.day, 16);
    });
  });

  group('Paged', () {
    test('reads Laravel paginator meta', () {
      final page = Paged<int>.fromJson({
        'data': [
          {'id': 1},
          {'id': 2},
        ],
        'meta': {'current_page': 1, 'last_page': 3, 'total': 41},
      }, (j) => Json.integer(j, ['id'])!);
      expect(page.items, [1, 2]);
      expect(page.hasMore, isTrue);
      expect(page.total, 41);
    });
  });

  group('digits', () {
    test('Arabic and Persian digits become Latin', () {
      expect(latinDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
      expect(normaliseDigits('٣٫٥'), '3.5');
    });
  });

  group('AppInfo', () {
    test('the wire version is digits and dots only', () {
      AppInfo.debugSet(version: '1.4.0', build: '12');
      expect(AppInfo.wireVersion, '1.4.0');
      AppInfo.debugSet(version: '1.4.0-beta', build: '1');
      expect(AppInfo.wireVersion, '1.4.0');
    });
  });
}
