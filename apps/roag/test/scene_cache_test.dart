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
}
