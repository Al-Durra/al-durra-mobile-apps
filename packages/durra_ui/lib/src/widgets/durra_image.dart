import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';

/// A product image from the API's `{src, srcset}` (WebP 400 / 800 / 1200):
/// picks the smallest width that covers the box at the screen's density.
class DurraImageSource {
  const DurraImageSource({required this.src, this.widths = const {}});

  /// Parses `"https://…-400.webp 400w, https://…-800.webp 800w"`.
  factory DurraImageSource.fromJson(Map<String, dynamic> json) {
    final src = json['src']?.toString() ?? '';
    final widths = <int, String>{};
    final set = json['srcset']?.toString() ?? '';
    for (final part in set.split(',')) {
      final bits = part.trim().split(RegExp(r'\s+'));
      if (bits.length == 2 && bits[1].endsWith('w')) {
        final w = int.tryParse(bits[1].substring(0, bits[1].length - 1));
        if (w != null) widths[w] = bits[0];
      }
    }
    return DurraImageSource(src: src, widths: widths);
  }

  final String src;
  final Map<int, String> widths;

  bool get isEmpty => src.isEmpty && widths.isEmpty;

  /// The URL for a box [logicalWidth] wide at [dpr].
  String urlFor(double logicalWidth, double dpr) {
    if (widths.isEmpty) return src;
    final need = logicalWidth * dpr;
    final sorted = widths.keys.toList()..sort();
    for (final w in sorted) {
      if (w >= need) return widths[w]!;
    }
    return widths[sorted.last]!;
  }

  @override
  bool operator ==(Object other) => other is DurraImageSource && other.src == src;

  @override
  int get hashCode => src.hashCode;
}

class DurraImage extends StatelessWidget {
  const DurraImage({super.key, required this.source, this.fit = BoxFit.cover, this.placeholder, this.semanticLabel});

  final DurraImageSource? source;
  final BoxFit fit;

  /// Shown when there is no image, and while it loads (the DeviceArt fallback).
  final Widget? placeholder;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final fallback = placeholder ?? ColoredBox(color: context.colors.muted);
    final s = source;
    if (s == null || s.isEmpty) return fallback;
    return LayoutBuilder(
      builder: (context, box) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final width = box.maxWidth.isFinite ? box.maxWidth : MediaQuery.sizeOf(context).width;
        final url = s.urlFor(width, dpr);
        // Fixtures mode bundles the catalogue's images (`asset:assets/…`).
        if (url.startsWith('asset:')) {
          return Image.asset(
            url.substring(6),
            fit: fit,
            cacheWidth: (width * dpr).round(),
            semanticLabel: semanticLabel,
            errorBuilder: (_, _, _) => fallback,
          );
        }
        return CachedNetworkImage(
          imageUrl: url,
          fit: fit,
          memCacheWidth: (width * dpr).round(),
          fadeInDuration: const Duration(milliseconds: 200),
          placeholder: (_, _) => fallback,
          errorWidget: (_, _, _) => fallback,
          imageBuilder: semanticLabel == null
              ? null
              : (context, provider) => Image(image: provider, fit: fit, semanticLabel: semanticLabel),
        );
      },
    );
  }
}
