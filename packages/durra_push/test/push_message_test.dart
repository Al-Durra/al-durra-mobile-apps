import 'package:durra_push/durra_push.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads the handoff payloads', () {
    expect(
      PushMessage.fromData({'type': 'order', 'id': 'AD-2026-00042'}),
      const PushMessage(type: PushType.order, id: 'AD-2026-00042'),
    );
    final driver = PushMessage.fromData({'type': 'driver_order', 'id': 'AD-2026-00042', 'event': 'cancelled'});
    expect(driver.type, PushType.driverOrder);
    expect(driver.event, DriverPushEvent.cancelled);
    expect(PushMessage.fromData({'type': 'review', 'id': 'galaxy-s25'}).type, PushType.review);
  });

  test('anything else is unknown, never a crash', () {
    final m = PushMessage.fromData({'type': 'promo', 'id': ''});
    expect(m.type, PushType.unknown);
    expect(m.id, isNull);
    expect(PushMessage.fromData(const {}).event, DriverPushEvent.unknown);
  });
}
