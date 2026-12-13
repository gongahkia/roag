import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/terrain_view_cache.dart';

Image source({int width = 80, int height = 60, int shift = 0}) {
  final r = PictureRecorder(), c = Canvas(r);
  for (var y = 4; y < height - 4; y++) {
    for (var x = 4; x < width - 4; x++) {
      c.drawRect(
        Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
        Paint()
          ..color = Color.fromARGB(
            (x + y) % 7 == 0 ? 128 : 255,
            (x * 7 + shift) % 255,
            (y * 11) % 255,
            130,
          ),
      );
    }
  }
  final p = r.endRecording(), image = p.toImageSync(width, height);
  p.dispose();
  return image;
}

Future<List<int>> frame(
  Image source,
  Offset pan,
  int zoom, {
  TerrainViewCache? cache,
  bool allow = true,
  Offset origin = const Offset(-6, -6),
}) async {
  final r = PictureRecorder(), c = Canvas(r);
  c.drawRect(
    const Rect.fromLTWH(0, 0, 144, 96),
    Paint()..color = const Color(0xff253544),
  );
  c.clipRect(const Rect.fromLTWH(0, 0, 144, 96));
  c.scale(zoom.toDouble());
  c.translate(-pan.dx, -pan.dy);
  final visible = Rect.fromLTWH(pan.dx, pan.dy, 144 / zoom, 96 / zoom);
  if (cache?.draw(c, source, origin, visible, zoom, allowBuild: allow) !=
      true) {
    c.drawImage(
      source,
      origin,
      Paint()
        ..filterQuality = FilterQuality.none
        ..isAntiAlias = false,
    );
  }
  final p = r.endRecording(), image = p.toImageSync(144, 96);
  p.dispose();
  final bytes = (await image.toByteData(format: ImageByteFormat.rawRgba))!
      .buffer
      .asUint8List()
      .toList();
  image.dispose();
  return bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('screen-resolution terrain preserves nearest pixels, alpha borders, fractional pans and every integer zoom', () async {
    final image = source(), cache = TerrainViewCache();
    for (final zoom in [1, 2, 3, 4, 5, 6, 8, 12]) {
      for (final pan in [
        const Offset(-8, -4),
        const Offset(3.125, 9.875),
        const Offset(13.5, 17.25),
      ]) {
        cache.clear();
        for (var i = 0; i < 3; i++) {
          await frame(image, pan, zoom, cache: cache);
        }
        expect(cache.pixelBytes, greaterThan(0));
        expect(
          await frame(image, pan, zoom, cache: cache),
          await frame(image, pan, zoom),
        );
      }
    }
    cache.clear();
    const pan = Offset(3.125, 9.875);
    for (var i = 0; i < 3; i++) {
      await frame(image, pan, 4, cache: cache);
    }
    for (final zoom in [3, 12, 1, 2, 8, 6, 4]) {
      for (final allow in [true, false, true, true]) {
        expect(
          await frame(image, pan, zoom, cache: cache, allow: allow),
          await frame(image, pan, zoom),
        );
      }
    }
    expect(cache.hits, greaterThan(10));
    cache.clear();
    expect(cache.pixelBytes, 0);
    image.dispose();
  });
  test('preview work, moving views and over-budget rasters use the original image; replaced terrain cannot show stale pixels', () async {
    final a = source(), b = source(shift: 70), cache = TerrainViewCache();
    for (var i = 0; i < 4; i++) {
      await frame(a, const Offset(0, 0), 4, cache: cache, allow: false);
    }
    expect(cache.builds, 0);
    await frame(a, const Offset(0, 0), 4, cache: cache);
    expect(cache.builds, 0);
    await frame(a, const Offset(0, 0), 4, cache: cache);
    expect(cache.builds, 1);
    expect(
      await frame(
        a,
        const Offset(0, 0),
        4,
        cache: cache,
        origin: const Offset(-7, -5),
      ),
      await frame(a, const Offset(0, 0), 4, origin: const Offset(-7, -5)),
    );
    expect(
      await frame(b, const Offset(0, 0), 4, cache: cache),
      await frame(b, const Offset(0, 0), 4),
    );
    cache.clear();
    for (var i = 0; i < 4; i++) {
      await frame(a, Offset(i * 4.0, 0), 4, cache: cache);
    }
    expect(cache.pixelBytes, 0);
    final large = source(width: 512, height: 512),
        r = PictureRecorder(),
        c = Canvas(r);
    for (var i = 0; i < 4; i++) {
      expect(
        cache.draw(
          c,
          large,
          Offset.zero,
          const Rect.fromLTWH(0, 0, 512, 512),
          24,
          allowBuild: true,
        ),
        isFalse,
      );
    }
    expect(cache.pixelBytes, 0);
    r.endRecording().dispose();
    cache.clear();
    a.dispose();
    b.dispose();
    large.dispose();
  });
}
