import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../../config/language/locale_keys.g.dart';
import '../../data/models/catalog_models.dart';

/// Swipeable photos with dots; a tap opens them full screen with pinch to zoom.
class ProductGallery extends StatefulWidget {
  const ProductGallery({super.key, required this.product, this.heroTag});

  final ProductDetail product;
  final String? heroTag;

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  final _page = PageController();
  int _index = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final p = widget.product;
    final images = p.images;
    final count = images.isEmpty ? 1 : images.length;
    Widget imageAt(int i) => ProductImage(
      source: images.isEmpty ? null : images[i],
      kind: p.art,
      tone: p.artTone,
      semanticLabel: LocaleKeys.app_product_imageOf.tr(namedArgs: {'index': '${i + 1}', 'count': '$count'}),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _page,
          itemCount: count,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (context, i) {
            final image = imageAt(i);
            return GestureDetector(
              onTap: () => Navigator.of(context).push(
                FadeRoute<void>(
                  builder: (_) => _Viewer(count: count, initial: i, builder: imageAt),
                ),
              ),
              child: i == 0 && widget.heroTag != null ? Hero(tag: widget.heroTag!, child: image) : image,
            );
          },
        ),
        if (count > 1)
          PositionedDirectional(
            bottom: 14,
            start: 0,
            end: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < count; i++)
                  AnimatedContainer(
                    duration: AppMotion.of(context, AppMotion.quick),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _index ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _index ? colors.accent : colors.heading.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Viewer extends StatefulWidget {
  const _Viewer({required this.count, required this.initial, required this.builder});

  final int count;
  final int initial;
  final Widget Function(int index) builder;

  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  late final _page = PageController(initialPage: widget.initial);

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.night,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        leading: IconButton(
          tooltip: UiKeys.close.tr(),
          icon: const Icon(LucideIcons.x),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(LocaleKeys.app_product_zoomHint.tr(), style: const TextStyle(color: Colors.white54, fontSize: 13)),
      ),
      body: PageView.builder(
        controller: _page,
        itemCount: widget.count,
        itemBuilder: (_, i) => InteractiveViewer(
          maxScale: 4,
          child: Center(
            child: AspectRatio(aspectRatio: 4 / 5, child: widget.builder(i)),
          ),
        ),
      ),
    );
  }
}
