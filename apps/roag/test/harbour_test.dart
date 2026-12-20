import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/harbour.dart';
import 'package:roag/harbour_art.dart';
import 'package:roag/landmarks.dart';
import 'package:roag/save.dart';
import 'package:roag/scene.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t = Terrain(1), w = t.width;
  late Town town;
  setUp(() {
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    town = Town(t);
  });

  void bay(Ground water) {
    for (var y = 10; y <= 21; y++) {
      t.ground.fillRange(t.index(10, y), t.index(36, y), water);
    }
    town
      ..raise(12, 9)
      ..raise(32, 9);
  }

  void checkWater(Details d, Harbour h) {
    final occupied = <int>{};
    for (final trip in h.trips) {
      int? prev;
      for (final i in trip.cells) {
        expect(t.ground[i].water, isTrue);
        expect(occupied.add(i), isTrue);
        expect(
          d.jetties.containsKey(i) ||
              d.paths.containsKey(i) ||
              d.town.storeys.containsKey(i) ||
              d.layout.landmarks.containsKey(i),
          isFalse,
        );
        if (prev != null) {
          expect((i % w - prev % w).abs() + (i ~/ w - prev ~/ w).abs(), 1);
        }
        prev = i;
      }
    }
  }

  test('ferries round headlands, skiffs return, sails stay offshore', () {
    bay(Ground.deep);
    for (var y = 10; y <= 15; y++) {
      t.ground[t.index(21, y)] = Ground.beach;
    }
    final d = Details(town), h = Harbour(d);
    checkWater(d, h);
    expect(h.trips.map((route) => route.boat).toSet(), {
      Boat.ferry,
      Boat.skiff,
      Boat.sail,
    }); // no islands here
    final ferry = h.trips.singleWhere((r) => r.boat == Boat.ferry);
    expect(ferry.cells.any((i) => i ~/ w >= 16), isTrue);
    for (final trip in h.trips.where((v) => v.boat != Boat.sail)) {
      final (rest, speed) = trip.boat == Boat.skiff ? (7, .58) : (4, .85);
      final last = trip.cells.length - 1, leg = rest + last / speed;
      expect(last, greaterThan(0));
      expect(trip.progress(0), 0);
      expect(trip.progress((leg + 1) / 150), last);
      expect(trip.progress((leg * 2 + 1) / 150), 0);
      expect(trip.progress((rest + 1) / 150), closeTo(speed, 1e-8));
    }
  });

  test(
    'a stilt block closes the last channel and removing it restores the route',
    () {
      bay(Ground.lake);
      for (var y = 10; y <= 21; y++) {
        t.ground[t.index(21, y)] = Ground.meadow;
      }
      final gap = t.index(21, 19);
      t.ground[gap] = Ground.shallows;
      List<int> crossing() =>
          Harbour(Details(town)).trips
              .singleWhere((v) => v.boat == Boat.ferry)
              .cells;
      final before = crossing();
      expect(before, contains(gap));
      town.raise(21, 19);
      final closed = Details(town), h = Harbour(closed);
      checkWater(closed, h);
      for (final route in h.trips) {
        expect(
          route.cells.every((i) => i % w < 21) ||
              route.cells.every((i) => i % w > 21),
          isTrue,
        );
      }
      town.lower(21, 19);
      expect(crossing(), before);
    },
  );

  test(
    'piers widen at warehouses and navigation respects aqueducts and bridges',
    () {
      bay(Ground.lake);
      town
        ..raise(13, 9)
        ..raise(20, 7)
        ..raise(22, 7);
      for (var y = 0; y < t.height; y++) {
        t.ground[t.index(21, y)] = Ground.river;
      }
      for (final x in [19, 23]) {
        t.ground[t.index(x, 15)] = Ground.meadow;
        for (var k = 0; k < 3; k++) {
          town.raise(x, 15);
        }
      }
      final d = Details(town), h = Harbour(d);
      expect(d.items.where((e) => e.kind == Kind.pier), hasLength(5));
      expect(d.layout.landmarks[t.index(20, 15)], Landmark.aqueduct);
      checkWater(d, h);
      expect(d.items.any((e) => e.kind == Kind.bridge), isTrue);
      // the aqueduct banks themselves have docks, one in each basin.
      final ferries = h.trips.where((route) => route.boat == Boat.ferry);
      expect(ferries, hasLength(2));
      for (final ferry in ferries) {
        expect(
          ferry.cells.every((i) => i % w < 21) ||
              ferry.cells.every((i) => i % w > 21),
          isTrue,
        );
      }
    },
  );

  test('separate lakes have fishing trips but no ferry', () {
    bay(Ground.lake);
    for (var y = 10; y <= 21; y++) {
      t.ground[t.index(21, y)] = Ground.meadow;
    }
    final d = Details(town), harbour = Harbour(d);
    expect(harbour.trips.map((v) => v.boat), [Boat.skiff, Boat.skiff]);
    checkWater(d, harbour);
  });

  test('an exposed riverbank gets one wheel and loses it on an edit', () {
    t.ground[t.index(11, 10)] = Ground.river;
    for (final x in [10, 12]) {
      town
        ..raise(x, 10)
        ..raise(x, 10);
    }
    final d = Details(town);
    expect(d.layout.wheelSide, {t.index(10, 10): 1});
    town.raise(10, 10);
    expect(
      Details(town).layout.wheelSide.containsKey(t.index(10, 10)),
      isFalse,
    );
  });

  test('save restoration preserves boat positions without trip data', () {
    bay(Ground.deep);
    final before = Harbour(Details(town));
    final raw = WorldSave(
      .44,
      1,
      true,
      {for (final e in town.storeys.entries) e.key: (e.value, 0.0)},
      {},
      {},
    ).encode();
    final restored = Town(t);
    WorldSave.decode(raw, restored, 4).restore(restored);
    final after = Harbour(Details(restored));
    List<Offset> positions(Harbour h) => [
      for (final v in h.trips) v.position(w, v.progress(.44)),
    ];
    expect(positions(after), positions(before));
  });

  test(
    'ice holds boats at their berths and only lit buildings reflect',
    () async {
      bay(Ground.lake);
      town
        ..raise(13, 9)
        ..raise(13, 9);
      final d = Details(town), h = Harbour(d);
      final atlas = await SpriteAtlas.load();
      addTearDown(atlas.image.dispose);
      final scene = recordScene(town, atlas, d);
      addTearDown(scene.dispose);
      recordLights(scene, atlas, t, .82).dispose();
      expect(
        h.reflections.values.every(
          (i) => t.ground[i] == Ground.lake && !d.jetties.containsKey(i),
        ),
        isTrue,
      );
      expect(h.reflections.keys.any(scene.lit.contains), isTrue);
      Future<List<int>> pixels(double day, double snow, Set<int> lit) async {
        final r = PictureRecorder();
        final c = Canvas(r)..translate(-108, -96);
        h.draw(
          c,
          atlas,
          const Rect.fromLTWH(108, 96, 336, 180),
          lit,
          day,
          0,
          1,
          snow,
        );
        final p = r.endRecording(), image = await p.toImage(336, 180);
        final rgba = await image.toByteData();
        image.dispose();
        p.dispose();
        return rgba!.buffer.asUint8List();
      }

      expect(await pixels(.4, 1, {}), await pixels(.6, 1, {}));
      expect(await pixels(.4, 0, {}), isNot(await pixels(.6, 0, {})));
      expect(await pixels(.4, 0, scene.lit), isNot(await pixels(.4, 0, {})));
    },
  );
}
