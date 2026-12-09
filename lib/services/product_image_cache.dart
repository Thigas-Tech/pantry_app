/// Downloads product images once, re-encodes them as WebP (smaller than the
/// JPEG/PNG served by OFF) and stores them in the cache dir keyed by barcode.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Downloads product images once, re-encodes them as WebP (smaller than the
/// JPEG/PNG served by Open Food Facts) and stores them in the app cache dir.
///
/// The cache is keyed by barcode: `<cacheDir>/product_images/<barcode>.webp`.
/// Files live in the temporary cache directory, so the OS may evict them;
/// the next render simply re-fetches.
class ProductImageCache {
  /// Creates the cache. [client] is injectable for tests.
  ProductImageCache({http.Client? client}) : _client = client ?? http.Client();

  /// Quality of the WebP re-encode (0-100). 80 is a good size/quality balance.
  static const int webpQuality = 80;

  final http.Client _client;

  /// Directory name inside the app cache dir.
  static const String dirName = 'product_images';

  /// Returns the cached WebP file for [barcode], or null when not cached.
  Future<File?> getCached(String barcode) async {
    final file = await _fileFor(barcode);
    return file.existsSync() ? file : null;
  }

  /// Returns the cached file when present, otherwise downloads [url],
  /// re-encodes it as WebP and caches it. Returns null on any failure.
  Future<File?> getOrFetch(String barcode, String url) async {
    final cached = await getCached(barcode);
    if (cached != null) return cached;
    try {
      final response = await _client.get(Uri.parse(url));
      if (response.statusCode != 200) return null;
      final decoded = img.decodeImage(response.bodyBytes);
      if (decoded == null) return null;
      final webp = img.encodeWebP(decoded, quality: webpQuality);
      final file = await _fileFor(barcode);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(webp, flush: true);
      return file;
    } on Exception {
      return null;
    }
  }

  /// Deletes all cached product images.
  Future<void> clear() async {
    final dir = await _dir();
    if (dir.existsSync()) await dir.delete(recursive: true);
  }

  Future<Directory> _dir() async {
    final base = await getTemporaryDirectory();
    return Directory(p.join(base.path, dirName));
  }

  Future<File> _fileFor(String barcode) async {
    final dir = await _dir();
    // Barcodes are digits; sanitize defensively anyway.
    final safe = barcode.replaceAll(RegExp('[^0-9a-zA-Z]'), '_');
    return File(p.join(dir.path, '$safe.webp'));
  }
}

/// Serializes a [Uint8List] payload for tests that need raw bytes.
Uint8List encodeForTest(img.Image image) =>
    img.encodeWebP(image, quality: ProductImageCache.webpQuality);
