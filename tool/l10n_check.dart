// Key parity is a build failure, not a review comment (technique §15.2).
import 'dart:convert';
import 'dart:io';

Iterable<String> keys(Map<dynamic, dynamic> m, [String p = '']) =>
    m.entries.expand((e) => e.value is Map ? keys(e.value as Map, '$p${e.key}.') : ['$p${e.key}']);

void main() {
  var failed = false;
  for (final app in ['apps/client', 'apps/delivery']) {
    Set<String> read(String l) =>
        keys(jsonDecode(File('$app/assets/translations/$l.json').readAsStringSync()) as Map).toSet();
    final en = read('en'), ar = read('ar');
    final bad = {...en.difference(ar), ...ar.difference(en)};
    if (bad.isNotEmpty) {
      failed = true;
      stderr.writeln('$app — keys in only one language:\n  ${bad.join('\n  ')}');
    }
  }
  if (failed) exit(1);
  stdout.writeln('Translation keys match in both languages.');
}
