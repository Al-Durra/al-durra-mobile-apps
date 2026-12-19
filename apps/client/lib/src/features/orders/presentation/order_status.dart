import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../data/order_models.dart';

/// The website's words and colours for an order's status.
abstract final class OrderStatusText {
  /// The five stops of the progress (tracking/shipment-progress.tsx).
  static List<String> steps() => [
    LocaleKeys.web_tracking_steps_placed.tr(),
    LocaleKeys.web_tracking_steps_packed.tr(),
    LocaleKeys.web_tracking_steps_inTransit.tr(),
    LocaleKeys.web_tracking_steps_outForDelivery.tr(),
    LocaleKeys.web_tracking_steps_delivered.tr(),
  ];

  static String label(String status) {
    final key = 'web.order.status.$status';
    return trExists(key) ? key.tr() : status;
  }

  static String courier(String? code) {
    if (code == null) return '';
    final key = 'web.order.couriers.$code';
    return trExists(key) ? key.tr() : code;
  }

  /// Problem in danger, delivered in success, on the road in gold.
  static BadgeTone tone(String status, {bool isProblem = false}) {
    if (isProblem || status == OrderStatuses.cancelled) return BadgeTone.danger;
    if (status == OrderStatuses.delivered) return BadgeTone.success;
    if (const [OrderStatuses.outForDelivery, OrderStatuses.inTransit, OrderStatuses.pickedUp].contains(status)) {
      return BadgeTone.gold;
    }
    return BadgeTone.neutral;
  }

  static bool isOpen(String status) =>
      !const [OrderStatuses.delivered, OrderStatuses.cancelled, OrderStatuses.returned].contains(status);
}

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.status, this.isProblem = false});

  final String status;
  final bool isProblem;

  @override
  Widget build(BuildContext context) =>
      DurraBadge(OrderStatusText.label(status), tone: OrderStatusText.tone(status, isProblem: isProblem));
}
