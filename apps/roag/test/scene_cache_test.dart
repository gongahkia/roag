import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/scene.dart';
import 'package:roag/seasons.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a scene cache re-records only the rows that changed', () async {
    final t = Terrain(36);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    for (var i = 0; i < t.ground.length; i++) {
      if (i ~/ t.width >= 30) t.ground[i] = Ground.deep;
    }
    final town = Town(t)..now = 2.3;
    for (var x = 10; x < 20; x += 2) {
      for (final y in [12, 16, 20]) {
        town.raise(x, y);
        town.raise(x, y);
      }
    }
    town.raise(14, 32); // in the sea
    for (var x = 22; x < 34; x += 3) {
      town.raise(x, 29); // on the shore, over open water
    }
    final d = Details(town);
    final atlas = await SpriteAtlas.load();
    addTearDown(atlas.image.dispose);
    final cache = SceneCache();
    addTearDown(cache.dispose);

    final first = recordScene(town, atlas, d, cache: cache);
    final fresh = recordScene(town, atlas, d);
    addTearDown(fresh.dispose);
    // the cached scene matches a fresh one in everything it collects.
    expect(first.windows.length, fresh.windows.length);
    expect(first.lamps.length, fresh.lamps.length);
    expect(first.mirrored.length, fresh.mirrored.length);
    expect(first.mirror, isNotNull);
    for (var y = 0; y < t.height; y++) {
      expect(first.occluders[y].length, fresh.occluders[y].length);
      expect(first.chimneys[y]?.length, fresh.chimneys[y]?.length);
      expect(first.rows[y] == null, fresh.rows[y] == null);
    }

    // the same town again: every row and the reflection carry over.
    first.dispose();
    final again = recordScene(town, atlas, d, cache: cache);
    for (var y = 0; y < t.height; y++) {
      expect(identical(again.rows[y], first.rows[y]), isTrue, reason: '$y');
    }
    expect(identical(again.mirror, first.mirror), isTrue);
    expect(again.windows.length, fresh.windows.length);

    // one detail grows in row 17: only that row is drawn again.
    final items = [
      ...d.items,
      Detail(Kind.growth, 11, 17, variant: 3, sprite: 'vegetables'),
    ];
    again.dispose();
    final grown = recordScene(town, atlas, d, items: items, cache: cache);
    for (var y = 0; y < t.height; y++) {
      expect(
        identical(grown.rows[y], again.rows[y]),
        y != 17,
        reason: 'row $y',
      );
    }
    expect(grown.windows.length, fresh.windows.length);
    // zoomed out, built rows bake to images that hold the whole building.
    final baked = cache.rowImage(16)!;
    expect(baked.$2.dy, lessThanOrEqualTo((16 - 2) * 12.0));
    expect(baked.$2.dy + baked.$1.height, greaterThanOrEqualTo(17 * 12.0));
    expect(cache.groundImage(t.width * 12, t.height * 12), isNotNull);
    grown.dispose();
  });

  // the cache keeps a row unless something its drawing reads has changed. If
  // the drawing ever reads something new, this finds the stale row.
  for (final land in Landscape.values) {
    test(
      'after any edit, the cached ${land.name} looks the same as a fresh one',
      () async {
        final atlas = await SpriteAtlas.load();
        addTearDown(atlas.image.dispose);
        final rnd = Random(land.index);
        final t = Terrain(1, width: 40, height: 30, landscape: land);
        // half land, half lake and sea, so docks and reflections change too.
        for (var i = 0; i < t.ground.length; i++) {
          final x = i % t.width;
          t.ground[i] = x < 22
              ? Ground.meadow
              : x < 25
              ? Ground.river
              : x < 32
              ? Ground.meadow
              : x < 34
              ? Ground.shallows
              : Ground.deep;
        }
        final town = Town(t)..now = 2.3;
        final cache = SceneCache();
        addTearDown(cache.dispose);
        final snow = land.index.isEven ? 0.0 : .6;
        final look = PlantLook(
          Seasons(land.index.isEven ? 2.3 : 17.3, land),
          1,
        );
        Future<List<int>> draw(Details d, SceneCache? cache) async {
          final scene = recordScene(
            town,
            atlas,
            d,
            cache: cache,
            look: look,
            snow: snow,
          );
          final recorder = PictureRecorder(), canvas = Canvas(recorder);
          final mirror = scene.mirror;
          if (mirror != null) canvas.drawImage(mirror, scene.mirrorAt, Paint());
          canvas.drawPicture(scene.base);
          // each row in a band of its own, so none can hide a stale one behind.
          for (var y = 0; y < t.height; y++) {
            final row = scene.rows[y];
            if (row == null) continue;
            canvas
              ..save()
              ..translate(0, (t.height + y * 10 + 10 - y) * 12)
              ..drawPicture(row)
              ..restore();
          }
          final picture = recorder.endRecording();
          final image = await picture.toImage(t.width * 12, t.height * 11 * 12);
          final bytes = await image.toByteData();
          image.dispose();
          picture.dispose();
          scene.dispose();
          return bytes!.buffer.asUint8List();
        }

        for (var step = 0; step < 30; step++) {
          // edits crowd together, so houses join, split and become landmarks.
          for (var k = 0; k < (step < 10 ? 12 : 2); k++) {
            final x = 4 + rnd.nextInt(34), y = 4 + rnd.nextInt(18);
            rnd.nextInt(4) == 0 ? town.lower(x, y) : town.raise(x, y);
          }
          final d = Details(town);
          final same = listEquals(await draw(d, cache), await draw(d, null));
          expect(same, isTrue, reason: '${land.name}, step $step');
        }
      },
    );
  }

  // zoomed in, buildings come from baked tiles: they must look just like the
  // drawing they stand in for, also after old tiles were let go.
  test('building tiles match the drawing they replace', () async {
    final atlas = await SpriteAtlas.load();
    addTearDown(atlas.image.dispose);
    for (final land in Landscape.values) {
      final t = Terrain(1, width: 60, height: 24, landscape: land);
      t.ground.fillRange(0, t.ground.length, Ground.meadow);
      final town = Town(t)..now = 7.4;
      final rnd = Random(3);
      for (var k = 0; k < 260; k++) {
        town.raise(4 + rnd.nextInt(52), 9 + rnd.nextInt(4) * 3);
      }
      final cache = SceneCache(tileBytes: 0);
      final scene = recordScene(
        town,
        atlas,
        Details(town),
        cache: cache,
        look: PlantLook(Seasons(7.4, land), 1),
      );
      const west = Rect.fromLTWH(0, 0, 330, 288);
      const east = Rect.fromLTWH(400, 0, 320, 288);
      void frames(int n, Rect view) {
        for (var i = 0; i < n; i++) {
          cache.beginFrame();
          final recorder = PictureRecorder(), canvas = Canvas(recorder);
          for (var y = 0; y < t.height; y++) {
            cache.drawRow(canvas, y, view);
          }
          recorder.endRecording().dispose();
        }
      }

      Future<List<int>> shot(void Function(Canvas, int) row) async {
        final recorder = PictureRecorder();
        final canvas = Canvas(recorder)..scale(3);
        for (var y = 0; y < t.height; y++) {
          if (scene.rows[y] != null) row(canvas, y);
        }
        final picture = recorder.endRecording();
        final image = await picture.toImage(330 * 3, 288 * 3);
        final bytes = await image.toByteData();
        image.dispose();
        picture.dispose();
        return bytes!.buffer.asUint8List();
      }

      frames(10, west);
      expect(cache.tilesHeld, greaterThan(0));
      final near = cache.tilesHeld;
      frames(120, east); // the west is long out of view
      frames(10, west);
      expect(cache.tilesHeld, lessThan(near * 3));
      frames(60, west);
      expect(cache.tilesHeld, near, reason: 'only what is in view is kept');
      final a = await shot((c, y) => c.drawPicture(scene.rows[y]!));
      final b = await shot((c, y) => cache.drawRow(c, y, west));
      var off = 0;
      for (var i = 0; i < a.length; i += 4) {
        for (var k = 0; k < 4; k++) {
          if ((a[i + k] - b[i + k]).abs() > 2) {
            off++;
            break;
          }
        }
      }
      // sprites drawn at odd sizes may round a pixel the other way.
      expect(off / (a.length / 4), lessThan(.002), reason: land.name);
      scene.dispose();
      cache.dispose();
    }
  });

  test('the outline sheet matches outlines drawn one by one', () async {
    final atlas = await SpriteAtlas.load();
    addTearDown(atlas.image.dispose);
    Future<List<int>> shot(void Function(Canvas) draw) async {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder)
        ..drawColor(const Color(0xff77aa55), BlendMode.src)
        ..scale(3);
      draw(canvas);
      final picture = recorder.endRecording();
      final image = await picture.toImage(54, 54);
      final bytes = await image.toByteData();
      image.dispose();
      picture.dispose();
      return bytes!.buffer.asUint8List();
    }

    const dst = Rect.fromLTWH(3, 3, 12, 12);
    for (final MapEntry(key: name, value: src) in atlas.frames.entries) {
      final a = await shot(
        (c) => atlas.drawOutline(c, src, dst, SpriteAtlas.outlinePaint(1)),
      );
      final (sheet, at) = atlas.outline(name);
      final b = await shot(
        (c) => c.drawImageRect(
          sheet,
          at,
          dst.inflate(1),
          Paint()..filterQuality = FilterQuality.none,
        ),
      );
      for (var i = 0; i < a.length; i++) {
        if ((a[i] - b[i]).abs() > 2) fail('$name differs at $i');
      }
    }
  });
}
