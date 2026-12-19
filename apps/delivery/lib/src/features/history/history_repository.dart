import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';

import '../../core/network/api_constants.dart';

/// One order this driver moved. No customer details: the API never sends them.
class HistoryEntry extends Equatable {
  const HistoryEntry({
    required this.reference,
    required this.result,
    this.at,
    this.total = 0,
    this.paymentMethod = 'cod',
    this.cashCollected,
  });

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
    reference: Json.text(json, ['reference']) ?? '',
    result: Json.text(json, ['result']) ?? '',
    at: StoreDate.parse(Json.text(json, ['at'])),
    total: Json.money(json, ['total']),
    paymentMethod: Json.text(json, ['paymentMethod']) ?? 'cod',
    cashCollected: Json.integer(json, ['cashCollected']),
  );

  static final placeholder = HistoryEntry(
    reference: 'AD-2026-00000',
    result: 'delivered',
    at: DateTime(2026),
    total: 10050,
    cashCollected: 10050,
  );

  final String reference;
  final String result;
  final DateTime? at;
  final int total;
  final String paymentMethod;
  final int? cashCollected;

  @override
  List<Object?> get props => [reference, result, at, total, paymentMethod, cashCollected];
}

class HistoryRepository extends BaseRepository {
  Future<Result<Paged<HistoryEntry>, Failure>> page(int page) => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.history, queryParameters: {'page': page}),
    mapper: (json) => Paged.fromJson(json, HistoryEntry.fromJson),
  );
}
