import 'dart:convert';
import 'dart:io';

import 'package:durra_core/durra_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ServerAddress.normalize', () {
    const tunnel = 'https://a-b-c.trycloudflare.com/api/v1';
    final accepted = {
      'a-b-c.trycloudflare.com': tunnel,
      'https://a-b-c.trycloudflare.com': tunnel,
      'https://a-b-c.trycloudflare.com/': tunnel,
      'https://a-b-c.trycloudflare.com/api/v1': tunnel,
      'https://a-b-c.trycloudflare.com/api/v1/config?x=1': tunnel,
      'https://a-b-c.trycloudflare.com/admin/login': tunnel,
      '  http://A-B-C.trycloudflare.com  ': tunnel,
      'new link: https://a-b-c.trycloudflare.com/api/v1.\nthanks': tunnel,
      'http://192.168.1.10:8000': 'http://192.168.1.10:8000/api/v1',
      '192.168.1.10:8000': 'http://192.168.1.10:8000/api/v1',
      'al-durra.test': 'http://al-durra.test/api/v1',
      'https://example.com/shop/api/v1': 'https://example.com/shop/api/v1',
      'https://example.com/apidocs': 'https://example.com/api/v1',
    };
    accepted.forEach((input, expected) {
      test('"${input.trim()}"', () => expect(ServerAddress.normalize(input), expected));
    });

    for (final input in [
      '',
      'hello',
      'two words.com here',
      'ftp://example.com',
      'https://',
      'https://user:pass@example.com',
      'WIFI:S:shop;T:WPA;P:secret;;',
      'tel:+201001234567',
    ]) {
      test('refuses "$input"', () => expect(ServerAddress.normalize(input), isNull));
    }

    test('is stable', () => expect(ServerAddress.normalize(tunnel), tunnel));
  });

  group('checkServer', () {
    late HttpServer server;
    late int status;
    late Object body;
    HttpHeaders? seen;

    setUp(() async {
      status = 200;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        seen = request.headers;
        request.response
          ..statusCode = status
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(body));
        await request.response.close();
      });
    });
    tearDown(() => server.close(force: true));

    Future<ServerCheck> check() => checkServer('http://127.0.0.1:${server.port}/api/v1', configPath: '/config');

    test('the store config is accepted, and no token is sent', () async {
      body = {'minVersion': <String, Object?>{}, 'store': <String, Object?>{}};
      expect(await check(), ServerCheck.ok);
      expect(seen!.value('authorization'), isNull);
    });

    test('another site is refused', () async {
      body = {'hello': 'world'};
      expect(await check(), ServerCheck.notDurra);
      status = 404;
      expect(await check(), ServerCheck.notDurra);
    });

    test('a tunnel with nothing behind it is unreachable', () async {
      body = <String, Object?>{};
      status = 530;
      expect(await check(), ServerCheck.unreachable);
    });

    test('a closed port is unreachable', () async {
      body = <String, Object?>{};
      final port = server.port;
      await server.close(force: true);
      expect(await checkServer('http://127.0.0.1:$port/api/v1', configPath: '/config'), ServerCheck.unreachable);
    });
  });
}
