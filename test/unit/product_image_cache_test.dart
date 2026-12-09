/// Unit tests for the WebP image cache: download, re-encode (RIFF/WEBP magic
/// bytes), and cache hits (mocked http.Client + fake PathProvider).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:mocktail/mocktail.dart';
import 'package:pantry_app/services/product_image_cache.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _MockClient extends Mock implements http.Client {}

class _FakePathProvider extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  _FakePathProvider(this.dir);

  final Directory dir;

  @override
  Future<String?> getTemporaryPath() async => dir.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockClient client;
  late Directory tempDir;

  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.invalid'));
  });

  setUp(() {
    client = _MockClient();
    tempDir = Directory.systemTemp.createTempSync('pantry_img_test');
    PathProviderPlatform.instance = _FakePathProvider(tempDir);
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  test(
    'getOrFetch downloads, re-encodes as WebP and caches by barcode',
    () async {
      // Build a small PNG in memory (red 8x8).
      final png = img.encodePng(img.Image(width: 8, height: 8));
      when(
        () => client.get(any()),
      ).thenAnswer((_) async => http.Response.bytes(png, 200));

      final cache = ProductImageCache(client: client);
      final file = await cache.getOrFetch(
        '1234567890123',
        'https://img.test/p.png',
      );

      expect(file, isNotNull);
      expect(file!.path.endsWith('1234567890123.webp'), isTrue);
      expect(file.existsSync(), isTrue);

      // The cached file must be a WebP (RIFF....WEBP magic bytes).
      final bytes = file.readAsBytesSync();
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP');

      // Second call must be served from cache (no extra HTTP call).
      final again = await cache.getOrFetch(
        '1234567890123',
        'https://img.test/p.png',
      );
      expect(again!.path, file.path);
      verify(() => client.get(any())).called(1);
    },
  );

  test('getOrFetch returns null on HTTP error and does not cache', () async {
    when(
      () => client.get(any()),
    ).thenAnswer((_) async => http.Response('nope', 404));
    final cache = ProductImageCache(client: client);
    expect(await cache.getOrFetch('999', 'https://img.test/x.png'), isNull);
    expect(await cache.getCached('999'), isNull);
  });
}
