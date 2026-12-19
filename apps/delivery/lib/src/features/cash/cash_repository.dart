import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';

import '../../core/network/api_constants.dart';

class CashOrder extends Equatable {
  const CashOrder({required this.reference, this.deliveredAt, this.amount = 0});

  factory CashOrder.fromJson(Map<String, dynamic> json) => CashOrder(
    reference: Json.text(json, ['reference']) ?? '',
    deliveredAt: StoreDate.parse(Json.text(json, ['deliveredAt'])),
    amount: Json.money(json, ['amount']),
  );

  final String reference;
  final DateTime? deliveredAt;
  final int amount;

  @override
  List<Object?> get props => [reference, deliveredAt, amount];
}

/// `GET /driver/cash`: delivered cash orders not settled yet.
class CashHeld extends Equatable {
  const CashHeld({this.held = 0, this.orders = const []});

  factory CashHeld.fromJson(dynamic raw) {
    final json = Json.map(Json.map(raw)['data']);
    return CashHeld(held: Json.money(json, ['held']), orders: Json.list(json['orders'], CashOrder.fromJson));
  }

  static final placeholder = CashHeld(
    held: 20100,
    orders: [CashOrder(reference: 'AD-2026-00000', deliveredAt: DateTime(2026), amount: 10050)],
  );

  final int held;
  final List<CashOrder> orders;

  @override
  List<Object?> get props => [held, orders];
}

class Settlement extends Equatable {
  const Settlement({
    required this.id,
    this.receivedAt,
    this.amount = 0,
    this.amountReceived = 0,
    this.difference = 0,
    this.note,
  });

  factory Settlement.fromJson(Map<String, dynamic> json) => Settlement(
    id: Json.integer(json, ['id']) ?? 0,
    receivedAt: StoreDate.parse(Json.text(json, ['receivedAt'])),
    amount: Json.money(json, ['amount']),
    amountReceived: Json.money(json, ['amountReceived']),
    difference: Json.integer(json, ['difference']) ?? 0,
    note: Json.text(json, ['note']),
  );

  final int id;
  final DateTime? receivedAt;
  final int amount;
  final int amountReceived;

  /// Received minus due: negative when the driver handed in less.
  final int difference;
  final String? note;

  @override
  List<Object?> get props => [id, receivedAt, amount, amountReceived, difference, note];
}

class CashRepository extends BaseRepository {
  Future<Result<CashHeld, Failure>> held() => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.cash),
    mapper: CashHeld.fromJson,
  );

  Future<Result<Paged<Settlement>, Failure>> settlements(int page) => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.settlements, queryParameters: {'page': page}),
    mapper: (json) => Paged.fromJson(json, Settlement.fromJson),
  );
}
