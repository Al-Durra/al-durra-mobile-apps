import 'dart:async';

import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../config/language/locale_keys.g.dart';
import '../../../../config/res/constants_manager.dart';
import '../../../../core/widgets/cart_icon_button.dart';
import '../../cubit/listing_cubit.dart';
import '../../data/models/catalog_models.dart';
import '../listing/listing_screen.dart';

/// Search (BUILD-PLAN §7.2): debounced, only the newest answer drawn,
/// recent searches kept on the phone, results in the listing grid.
class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => ListingCubit(), child: const _SearchView());
}

class _SearchView extends StatefulWidget {
  const _SearchView();

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<String> _recent = CacheStorage.readStringList(ConstantManager.recentSearchesKey);
  String _searched = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(ConstantManager.searchDebounce, () => _search(value, remember: false));
    setState(() {});
  }

  void _search(String value, {bool remember = true}) {
    final q = value.trim();
    _debounce?.cancel();
    if (q == _searched && !remember) return;
    setState(() => _searched = q);
    if (q.isEmpty) return;
    final cubit = context.read<ListingCubit>();
    cubit.apply(ProductQuery(q: q, sort: null).copyWith(brands: cubit.state.query.brands));
    if (remember) _remember(q);
  }

  void _remember(String q) {
    final next = [
      q,
      ..._recent.where((r) => r.toLowerCase() != q.toLowerCase()),
    ].take(ConstantManager.recentSearchesMax).toList();
    CacheStorage.write(ConstantManager.recentSearchesKey, next);
    setState(() => _recent = next);
  }

  void _clearRecent() {
    CacheStorage.delete(ConstantManager.recentSearchesKey);
    setState(() => _recent = const []);
  }

  void _pick(String q) {
    _controller
      ..text = q
      ..selection = TextSelection.collapsed(offset: q.length);
    FocusScope.of(context).unfocus();
    _search(q);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(
        titleSpacing: 0,
        title: Hero(
          tag: 'store-search',
          child: Material(
            type: MaterialType.transparency,
            child: TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: LocaleKeys.app_search_hint.tr(),
                prefixIcon: const Icon(LucideIcons.search, size: 18),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: UiKeys.close.tr(),
                        icon: const Icon(LucideIcons.x, size: 18),
                        onPressed: () {
                          _controller.clear();
                          _onChanged('');
                        },
                      ),
                isDense: true,
              ),
            ),
          ),
        ),
        actions: const [CartIconButton()],
      ),
      body: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.quick),
        child: _searched.isEmpty
            ? _Start(key: const ValueKey('start'), recent: _recent, onPick: _pick, onClear: _clearRecent)
            : NotificationListener<ScrollNotification>(
                key: const ValueKey('results'),
                onNotification: (n) {
                  if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 600) {
                    context.read<ListingCubit>().loadMore();
                  }
                  if (n is ScrollStartNotification) FocusScope.of(context).unfocus();
                  return false;
                },
                child: const CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: ListingToolbar()),
                    ListingResults(),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Start extends StatelessWidget {
  const _Start({super.key, required this.recent, required this.onPick, required this.onClear});

  final List<String> recent;
  final ValueChanged<String> onPick;
  final VoidCallback onClear;

  static const _popular = ['iPhone', 'Galaxy', 'OLED', 'Samsung', 'LG', 'Xiaomi'];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(AppSize.gutter),
      children: [
        if (recent.isNotEmpty) ...[
          Row(
            children: [
              Expanded(child: Text(LocaleKeys.app_search_recent.tr(), style: text.titleSmall)),
              TextButton(onPressed: onClear, child: Text(LocaleKeys.app_search_clear.tr())),
            ],
          ),
          for (final q in recent)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(LucideIcons.history, size: 18, color: colors.mutedText),
              title: Text(q),
              trailing: Icon(LucideIcons.arrowUpLeft, size: 16, color: colors.mutedText).mirrored(context),
              onTap: () => onPick(q),
            ),
          const SizedBox(height: 16),
        ] else ...[
          const SizedBox(height: 24),
          Center(child: DurraMark(height: 44, color: colors.accentLine)),
          const SizedBox(height: 16),
          Text(
            LocaleKeys.app_search_start.tr(),
            textAlign: TextAlign.center,
            style: AppText.display(18, color: colors.heading),
          ),
          const SizedBox(height: 6),
          Text(LocaleKeys.app_search_startBody.tr(), textAlign: TextAlign.center, style: text.bodySmall),
          const SizedBox(height: 28),
        ],
        Text(LocaleKeys.app_search_suggestions.tr(), style: text.titleSmall),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final q in _popular) ActionChip(label: LatinText(q), onPressed: () => onPick(q))],
        ),
      ],
    );
  }
}
