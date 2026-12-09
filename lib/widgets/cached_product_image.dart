/// Product image widget backed by the local WebP cache, with placeholder and
/// error fallbacks.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/services/product_image_cache.dart';

/// Provides the shared [ProductImageCache].
final productImageCacheProvider = Provider<ProductImageCache>(
  (ref) => ProductImageCache(),
);

/// Shows the product image served from the local WebP cache, downloading and
/// re-encoding it on first use. Falls back to an icon on failure.
class CachedProductImage extends ConsumerWidget {
  /// Creates the widget for the product image of [barcode] at [url].
  const CachedProductImage({
    required this.barcode,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    super.key,
  });

  /// Barcode used as the cache key.
  final String barcode;

  /// Remote image URL (Open Food Facts).
  final String url;

  /// Optional render width.
  final double? width;

  /// Optional render height.
  final double? height;

  /// How the image should fit its box.
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cache = ref.watch(productImageCacheProvider);
    return FutureBuilder<File?>(
      future: cache.getOrFetch(barcode, url),
      builder: (context, snapshot) {
        final file = snapshot.data;
        if (file != null) {
          return Image.file(
            file,
            width: width,
            height: height,
            fit: fit,
            cacheWidth: width != null ? (width! * 2).round() : null,
            errorBuilder: (_, __, ___) =>
                Icon(Icons.image_not_supported, size: width ?? 80),
          );
        }
        if (snapshot.hasError) {
          return Icon(Icons.image_not_supported, size: width ?? 80);
        }
        return SizedBox(
          width: width,
          height: height,
          child: const Center(
            child: SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      },
    );
  }
}
