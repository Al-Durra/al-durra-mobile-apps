import 'package:durra_core/durra_core.dart';
import 'package:durra_server/durra_server.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// Without EasyLocalization every text is its key, which is what these look for.
void main() {
  final connected = <String>[];
  final checked = <String>[];
  var answer = ServerCheck.ok;

  setUp(() {
    connected.clear();
    checked.clear();
    answer = ServerCheck.ok;
  });

  Future<void> open(WidgetTester tester, {String? current, bool lost = false, VoidCallback? onSkip, String? scanned}) {
    tester.view
      ..physicalSize = const Size(400, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ServerScreen(
          current: current,
          configPath: '/config',
          lost: lost,
          onSkip: onSkip,
          onConnect: (address) async => connected.add(address),
          check: (address) async {
            checked.add(address);
            return answer;
          },
          scan: (_) async => scanned,
        ),
      ),
    );
  }

  testWidgets('a typed address is checked, then connected', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'a-b.trycloudflare.com');
    await tester.tap(find.text(ServerKeys.connect));
    await tester.pumpAndSettle();
    expect(checked, ['https://a-b.trycloudflare.com/api/v1']);
    expect(connected, checked);
  });

  testWidgets('a scanned address connects without another tap', (tester) async {
    await open(tester, scanned: 'https://a-b.trycloudflare.com/api/v1');
    await tester.tap(find.text(ServerKeys.scan));
    await tester.pumpAndSettle();
    expect(connected, ['https://a-b.trycloudflare.com/api/v1']);
  });

  testWidgets('a cancelled scan changes nothing', (tester) async {
    await open(tester);
    await tester.tap(find.text(ServerKeys.scan));
    await tester.pumpAndSettle();
    expect(checked, isEmpty);
  });

  testWidgets('bad text never reaches the network', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'hello');
    await tester.tap(find.text(ServerKeys.connect));
    await tester.pumpAndSettle();
    expect(find.text(ServerKeys.invalid), findsOneWidget);
    expect(checked, isEmpty);
  });

  testWidgets('a server that fails the check is not connected', (tester) async {
    await open(tester);
    for (final (result, message) in [
      (ServerCheck.unreachable, ServerKeys.unreachable),
      (ServerCheck.notDurra, ServerKeys.notDurra),
    ]) {
      answer = result;
      await tester.enterText(find.byType(TextField), 'example.com');
      await tester.tap(find.text(ServerKeys.connect));
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
    }
    expect(connected, isEmpty);
  });

  testWidgets('paste takes the link out of a message', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async =>
          call.method == 'Clipboard.getData' ? {'text': 'server: https://a-b.trycloudflare.com/api/v1 (new)'} : null,
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await open(tester);
    await tester.tap(find.byTooltip(ServerKeys.paste));
    await tester.pumpAndSettle();
    expect(find.text('https://a-b.trycloudflare.com/api/v1'), findsOneWidget);
  });

  testWidgets('a lost server says so, and can be skipped', (tester) async {
    var skipped = false;
    await open(tester, current: 'https://a-b.trycloudflare.com/api/v1', lost: true, onSkip: () => skipped = true);
    expect(find.text(ServerKeys.lost), findsOneWidget);
    await tester.ensureVisible(find.text(ServerKeys.skip));
    await tester.tap(find.text(ServerKeys.skip));
    expect(skipped, isTrue);
  });

  testWidgets('demo data is one tap, and hidden once in use', (tester) async {
    await open(tester);
    await tester.tap(find.text(ServerKeys.demo));
    await tester.pumpAndSettle();
    expect(connected, [ServerAddress.demo]);
    await tester.pumpWidget(const SizedBox());
    await open(tester, current: ServerAddress.demo);
    expect(find.text(ServerKeys.demo), findsNothing);
    expect(find.text(ServerKeys.showQr), findsNothing);
  });

  testWidgets('the current address is shown as a QR code', (tester) async {
    const address = 'https://a-b.trycloudflare.com/api/v1';
    await open(tester, current: address);
    await tester.tap(find.text(ServerKeys.showQr));
    await tester.pumpAndSettle();
    expect(tester.widget<QrCodeView>(find.byType(QrCodeView)).data, address);
  });
}
