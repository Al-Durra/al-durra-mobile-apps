import 'package:durra_delivery/src/features/orders/presentation/widgets/swipe_to_confirm.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(Widget child, {TextDirection direction = TextDirection.ltr}) => MaterialApp(
  theme: AppTheme.light,
  home: Directionality(
    textDirection: direction,
    child: Scaffold(
      body: Center(child: SizedBox(width: 320, child: child)),
    ),
  ),
);

void main() {
  Finder thumb() => find.byType(DeliveryVehicle);

  testWidgets('a short swipe springs back and does nothing', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SwipeToConfirm(
          label: 'Swipe to confirm pickup',
          semanticAction: 'Confirm pickup',
          onConfirm: () async {
            calls++;
            return true;
          },
        ),
      ),
    );
    await tester.drag(thumb(), const Offset(120, 0));
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 0);
    expect(find.byIcon(LucideIcons.check), findsNothing);
  });

  testWidgets('a full swipe runs the step and turns into a check', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SwipeToConfirm(
          label: 'Swipe to confirm pickup',
          semanticAction: 'Confirm pickup',
          onConfirm: () async {
            calls++;
            return true;
          },
        ),
      ),
    );
    await tester.drag(thumb(), const Offset(320, 0));
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 1);
    expect(find.byIcon(LucideIcons.check), findsOneWidget);
  });

  testWidgets('in Arabic the swipe goes right to left', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SwipeToConfirm(
          label: 'اسحب لتأكيد الاستلام',
          semanticAction: 'تأكيد الاستلام',
          onConfirm: () async {
            calls++;
            return true;
          },
        ),
        direction: TextDirection.rtl,
      ),
    );
    await tester.drag(thumb(), const Offset(320, 0)); // the wrong way
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 0);
    await tester.drag(thumb(), const Offset(-320, 0));
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 1);
  });

  testWidgets('a failed step springs back and can be tried again', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SwipeToConfirm(
          label: 'Swipe to confirm delivery',
          semanticAction: 'Confirm delivery',
          onConfirm: () async {
            calls++;
            return false;
          },
        ),
      ),
    );
    await tester.drag(thumb(), const Offset(320, 0));
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 1);
    expect(find.byIcon(LucideIcons.check), findsNothing);
    await tester.drag(thumb(), const Offset(320, 0));
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 2);
  });

  testWidgets('disabled while offline', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SwipeToConfirm(
          label: 'Swipe',
          semanticAction: 'Confirm',
          enabled: false,
          onConfirm: () async {
            calls++;
            return true;
          },
        ),
      ),
    );
    await tester.drag(thumb(), const Offset(320, 0));
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 0);
  });

  testWidgets('a screen reader can run the step with a custom action', (tester) async {
    final handle = tester.ensureSemantics();
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SwipeToConfirm(
          label: 'Swipe to confirm pickup',
          semanticAction: 'Confirm pickup',
          onConfirm: () async {
            calls++;
            return true;
          },
        ),
      ),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('Swipe to confirm pickup'));
    final action = CustomSemanticsAction.getIdentifier(const CustomSemanticsAction(label: 'Confirm pickup'));
    tester
        .renderObject(find.byType(SwipeToConfirm))
        .owner!
        .semanticsOwner!
        .performAction(node.id, SemanticsAction.customAction, action);
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 1);
    handle.dispose();
  });
}
