import 'package:equatable/equatable.dart';

import '../helpers/json_parse.dart';

/// Laravel's paginator: `data`, `links`, `meta` (handoff "Paging").
class Paged<T> extends Equatable {
  const Paged({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    this.extra = const {},
  });

  factory Paged.fromJson(dynamic json, T Function(Map<String, dynamic> json) item) {
    final root = Json.map(json);
    final meta = Json.map(root['meta']);
    final items = Json.list(root['data'], item);
    final current = Json.integer(meta, ['current_page']) ?? 1;
    return Paged(
      items: items,
      currentPage: current,
      lastPage: Json.integer(meta, ['last_page']) ?? current,
      total: Json.integer(meta, ['total']) ?? items.length,
      extra: root,
    );
  }

  final List<T> items;
  final int currentPage;
  final int lastPage;
  final int total;

  /// The whole answer, for endpoints that add keys beside the page (`filters`, `facets`).
  final Map<String, dynamic> extra;

  bool get hasMore => currentPage < lastPage;

  @override
  List<Object?> get props => [items, currentPage, lastPage, total];
}
