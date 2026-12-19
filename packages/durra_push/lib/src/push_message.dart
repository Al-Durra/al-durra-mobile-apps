import 'package:equatable/equatable.dart';

/// What a push is about (push handoff, "Messages"). Every `data` value is a string.
enum PushType { order, review, account, driverOrder, unknown }

/// The driver's events (`data.event`).
enum DriverPushEvent { assigned, unassigned, cancelled, unknown }

class PushMessage extends Equatable {
  const PushMessage({required this.type, this.id, this.event = DriverPushEvent.unknown, this.title, this.body});

  factory PushMessage.fromData(Map<String, dynamic> data, {String? title, String? body}) {
    final type = switch ('${data['type'] ?? ''}') {
      'order' => PushType.order,
      'review' => PushType.review,
      'account' => PushType.account,
      'driver_order' => PushType.driverOrder,
      _ => PushType.unknown,
    };
    final event = switch ('${data['event'] ?? ''}') {
      'assigned' => DriverPushEvent.assigned,
      'unassigned' => DriverPushEvent.unassigned,
      'cancelled' => DriverPushEvent.cancelled,
      _ => DriverPushEvent.unknown,
    };
    final id = data['id']?.toString().trim();
    return PushMessage(type: type, id: id == null || id.isEmpty ? null : id, event: event, title: title, body: body);
  }

  final PushType type;

  /// The order reference, the product slug, or the account reason.
  final String? id;
  final DriverPushEvent event;

  /// Already in the account's language.
  final String? title;
  final String? body;

  @override
  List<Object?> get props => [type, id, event, title, body];
}
