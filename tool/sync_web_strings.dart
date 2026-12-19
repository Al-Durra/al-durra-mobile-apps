// Copies the website's own words into the apps (BUILD-PLAN §9).
//
//   fvm dart run tool/sync_web_strings.dart [path/to/al-durra-store-backend]
//
// Reads resources/js/i18n/{ar,en}.json and writes the chosen namespaces under
// `web` in each app's assets/translations/{ar,en}.json, keeping every other key.
// `{name}` placeholders already match easy_localization's named args.
import 'dart:convert';
import 'dart:io';

const namespaces = {
  'apps/client': [
    'brand',
    'nav',
    'actions',
    'home',
    'product',
    'shop',
    'cart',
    'wishlist',
    'checkout',
    'order',
    'tracking',
    'auth',
    'account',
    'brands',
    'brandPage',
    'common',
    'about',
    'branches',
    'contact',
    'faq',
    'policyPage',
    'paymentMethods',
    'phone',
    'errors',
    'notFound',
    'footer',
  ],
  'apps/delivery': ['brand', 'common', 'order', 'paymentMethods', 'phone', 'errors'],
};

void main(List<String> args) {
  final backend = args.isNotEmpty ? args.first : '../al-durra-store-backend';
  for (final locale in ['ar', 'en']) {
    final source = File('$backend/resources/js/i18n/$locale.json');
    if (!source.existsSync()) {
      stderr.writeln('Missing ${source.path}: pass the backend path.');
      exit(1);
    }
    final web = jsonDecode(source.readAsStringSync()) as Map<String, dynamic>;
    namespaces.forEach((app, keys) {
      final target = File('$app/assets/translations/$locale.json');
      final current = target.existsSync()
          ? jsonDecode(target.readAsStringSync()) as Map<String, dynamic>
          : <String, dynamic>{};
      current['web'] = {
        for (final k in keys)
          if (web.containsKey(k)) k: web[k],
      };
      target
        ..createSync(recursive: true)
        ..writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(current)}\n');
      stdout.writeln('${target.path}: web ← ${keys.length} namespaces');
    });
  }
}
