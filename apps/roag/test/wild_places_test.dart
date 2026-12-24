import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/scene.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';
import 'package:roag/wild_art.dart';
import 'package:roag/wild_places.dart';

void main() {
  String told(Iterable<WildPlace> p) =>
      p.map((e) => '${e.kind.name} ${e.x} ${e.y} ${e.look}').join(', ');

  test('every land has three kinds, and maps hold a few, far apart', () {
    for (final land in Landscape.values) {
      expect(WildKind.values.where((k) => k.landscape == land).length, 3);
      final seen = <WildKind>{};
      for (var seed = 1; seed <= 3; seed++) {
        final t = Terrain(seed, landscape: land), places = wildPlaces(t);
        final label = '${land.name} $seed';
        expect(places.length, inInclusiveRange(1, 5), reason: label);
        expect(told(places), told(wildPlaces(Terrain(seed, landscape: land))));
        for (final p in places) {
          seen.add(p.kind);
          expect(p.kind.landscape, land);
          for (final (x, y) in p.cover) {
            expect(t.inside(x, y), isTrue, reason: label);
            if (p.stands(x, y)) {
              expect(t.at(x, y), isNot(Ground.river), reason: label);
            }
          }
          for (final o in places) {
            if (o == p) continue;
            final dx = o.x - p.x, dy = o.y - p.y;
            expect(dx * dx + dy * dy, greaterThanOrEqualTo(24 * 24));
          }
        }
      }
      expect(seen.length, 3, reason: '${land.name} never shows one kind');
    }
  });

  test('building beside one leaves it, building on it makes it give way', () {
    final t = Terrain(4, landscape: Landscape.temperate), town = Town(t);
    final p = wildPlaces(t).firstWhere((p) => town.buildable(p.x, p.y));
    bool there() => standingWild(Details(town)).contains(p);
    expect(there(), isTrue);
    for (final x in [p.x + p.kind.wide + 3, p.x - 4]) {
      if (town.buildable(x, p.y)) {
        town.raise(x, p.y);
        break;
      }
    }
    expect(there(), isTrue);
    town.raise(p.x, p.y);
    expect(there(), isFalse);
    town.lower(p.x, p.y);
    expect(there(), isTrue);
  });

  testWidgets('each one draws within its bounds, snowy or not', (tester) async {
    await tester.runAsync(() async {
      final atlas = await SpriteAtlas.load();
      for (final k in WildKind.values) {
        for (final look in [2, 3]) {
          for (final snow in [0.0, 1.0]) {
            final recorder = PictureRecorder(), c = Canvas(recorder);
            final p = WildPlace(k, 1, 4, look);
            drawWildPlace(c, atlas, p, snow);
            drawWildMotion(c, p, 3);
            final image = await recorder.endRecording().toImage(80, 80);
            final bytes = (await image.toByteData())!;
            var inked = 0;
            for (var i = 3; i < bytes.lengthInBytes; i += 4) {
              if (bytes.getUint8(i) > 200) inked++;
            }
            expect(inked, greaterThan(100), reason: k.name);
          }
        }
      }
    });
  });

  testWidgets('a row is drawn again when its wild place gives way', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final atlas = await SpriteAtlas.load();
      final t = Terrain(4, landscape: Landscape.temperate), town = Town(t);
      final cache = SceneCache();
      final p = wildPlaces(t).firstWhere((p) => town.buildable(p.x, p.y));
      var scene = recordScene(town, atlas, Details(town), cache: cache);
      expect(scene.wild[p.y], contains(p));
      final before = scene.rows[p.y];
      town.raise(p.x, p.y);
      scene = recordScene(town, atlas, Details(town), cache: cache);
      expect(scene.wild[p.y] ?? const [], isNot(contains(p)));
      expect(scene.rows[p.y], isNot(same(before)));
    });
  });
}
