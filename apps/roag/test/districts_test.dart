import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/landmarks.dart';
import 'package:roag/scene.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Terrain t;
  late Town town;
  void reset([Landscape land = Landscape.temperate]) {
    t = Terrain(36, width: 24, height: 16, landscape: land);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    t.props.clear();
    town = Town(t);
  }

  setUp(reset);

  void row(int x, int y, String heights) {
    for (var k = 0; k < heights.length; k++) {
      for (var n = 0; n < int.parse(heights[k]); n++) {
        expect(town.raise(x + k, y), isTrue);
      }
    }
  }

  test(
    'the third stack starts a local district, a single manor stays quiet',
    () {
      row(0, 0, '11');
      expect(Details(town).layout.districts, isEmpty);
      row(0, 2, '1');
      row(18, 10, '222');
      row(18, 11, '222');
      final d = Details(town);
      expect(d.layout.districts, hasLength(3));
      expect(d.layout.districts.values, everyElement(District.residential));
      town.lower(0, 2);
      expect(Details(town).layout.districts, isEmpty);
    },
  );

  test('nearby homes follow a workshop as it becomes a bakery and back', () {
    row(6, 4, '131');
    row(7, 7, '1');
    row(7, 9, '1');
    final home = t.index(7, 7), far = t.index(7, 9);
    final before = Details(town);
    expect(before.layout.districts[home], District.craft);
    expect(before.layout.districts[far], isNull);
    town.lower(7, 4);
    final after = Details(town);
    expect(after.layout.districts[home], District.market);
    expect(after.paths, before.paths);
    expect(after.layout.doors, before.layout.doors);
    town.raise(7, 4);
    expect(Details(town).layout.districts, before.layout.districts);
  });

  test('each roof follows the closest landmark, ties use map order', () {
    Map<int, District> build(bool reverse) {
      reset();
      void west() => row(2, 5, '131');
      void east() => row(10, 5, '343');
      (reverse ? east : west)();
      row(6, 5, '111');
      (reverse ? west : east)();
      return Details(town).layout.districts;
    }

    final first = build(false);
    expect(build(true), first);
    expect(first[t.index(6, 5)], District.craft);
    expect(first[t.index(7, 5)], District.craft);
    expect(first[t.index(8, 5)], District.civic);
  });

  test('the whole wing faces one district and keeps its own shape', () {
    row(2, 5, '535');
    row(6, 5, '2222');
    row(6, 6, '2222');
    row(12, 5, '131');
    final layout = Details(town).layout;
    expect(layout.complexes, hasLength(8));
    expect(
      layout.complexes.keys.map((i) => layout.districts[i]),
      everyElement(District.castle),
    );
    expect(layout.landmarks[t.index(12, 5)], Landmark.blacksmith);
  });

  test(
    'local plants and shores influence low homes without touching the docks',
    () {
      row(4, 4, '111');
      for (var x = 4; x < 7; x++) {
        t.ground[t.index(x, 3)] = Ground.forest;
      }
      expect(
        Details(town).layout.districts.values,
        everyElement(District.garden),
      );
      for (var x = 4; x < 7; x++) {
        t.ground[t.index(x, 5)] = Ground.lake;
      }
      final d = Details(town);
      expect(d.layout.districts.values, everyElement(District.harbour));
      expect(d.docks, isNotEmpty);
      expect(d.jetties.keys.any(d.layout.districts.containsKey), isFalse);
    },
  );

  test('regional landmarks influence adjacent homes across a lane', () {
    for (final l in Landscape.values) {
      reset(l);
      row(4, 4, '1221');
      row(5, 7, '11');
      final d = Details(town);
      expect(d.layout.districts[t.index(5, 7)], switch (l) {
        Landscape.temperate ||
        Landscape.terracedHills ||
        Landscape.desert => District.garden,
        Landscape.mistyMarsh => District.harbour,
        Landscape.volcanicIsland => District.craft,
        Landscape.autumnWoodland || Landscape.tropicalCoast => District.market,
        _ => District.civic,
      }, reason: l.name);
    }
  });

  test('density distinguishes low streets from a tall town centre', () {
    row(3, 4, '11111');
    row(4, 6, '111');
    final home = t.index(5, 6);
    expect(Details(town).layout.districts[home], District.market);
    row(3, 4, '22222');
    row(4, 6, '222');
    expect(Details(town).layout.districts[home], District.civic);
  });

  test('doorstep goods leave streets and public fittings in place', () {
    for (var y = 1; y < 15; y += 4) {
      for (var x = 0; x < 22; x += 5) {
        row(x, y, '131');
      }
    }
    final d = Details(town);
    final goods = d.items.where((e) => e.kind == Kind.doorstep);
    expect(goods, isNotEmpty);
    for (final e in goods) {
      final i = t.index(e.x, e.y);
      expect(d.paths, contains(i));
      expect(d.spaces, isNot(contains(i)));
      expect(d.obstacles, isNot(contains(i)));
      expect(d.layout.doors, contains(i - t.width));
      expect(e.sprite, isIn(['works-logs', 'workshop-anvil']));
      expect(
        d.items.where((v) => v.x == e.x && v.y == e.y && !groundLayer(v.kind)),
        hasLength(1),
      );
    }
  });

  test(
    'editing a landmark restyles a separate roof and reverses in every region',
    () async {
      final atlas = await SpriteAtlas.load();
      addTearDown(atlas.image.dispose);
      Future<List<int>> roof() async {
        final scene = recordScene(town, atlas, Details(town), items: const []);
        final r = PictureRecorder();
        Canvas(r)
          ..translate(-7 * 12.0, -6 * 12.0)
          ..drawPicture(scene.rows[7]!);
        final p = r.endRecording();
        final image = await p.toImage(12, 12);
        final bytes = (await image.toByteData())!.buffer.asUint8List();
        image.dispose();
        p.dispose();
        scene.dispose();
        return bytes;
      }

      for (final land in Landscape.values) {
        reset(land);
        row(6, 4, '131');
        row(7, 7, '1');
        final before = await roof();
        town.lower(7, 4);
        expect(await roof(), isNot(equals(before)), reason: land.name);
        town.raise(7, 4);
        expect(await roof(), equals(before), reason: land.name);
      }
    },
  );
}
