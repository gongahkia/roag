import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/harbour.dart';
import 'package:roag/residents.dart';
import 'package:roag/scene.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // meadow to the north, open sea from row 20 down.
  final t = Terrain(36);
  late Town town;
  setUp(() {
    for (var i = 0; i < t.ground.length; i++) {
      t.ground[i] = i ~/ t.width >= 20 ? Ground.deep : Ground.meadow;
    }
    t.elevation.fillRange(0, t.elevation.length, 0);
    town = Town(t);
    for (final x in [18, 20, 22, 24, 26]) {
      town.raise(x, 16);
    }
    town
      ..raise(22, 27) // out on a long boardwalk
      ..raise(23, 27)
      ..raise(22, 40); // an island
    town.now = 2.3;
  });

  test('an island rows to the boardwalk; fish leap near the town', () {
    final d = Details(town);
    final harbour = Harbour(d);
    final rows = [
      for (final trip in harbour.trips)
        if (trip.boat == Boat.row) trip,
    ];
    expect(rows, hasLength(1));
    final route = rows.single.cells;
    int far(int i) => (i % t.width - 22).abs() + (i ~/ t.width - 40).abs();
    expect(far(route.first), lessThanOrEqualTo(5)); // by the island's jetty
    final end = route.last, x = end % t.width, y = end ~/ t.width;
    final beside = [
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)])
        t.index(x + dx, y + dy),
    ];
    expect(
      beside.any(
        (j) =>
            d.paths.containsKey(j) ||
            !t.ground[j].water ||
            d.docks.containsKey(j),
      ),
      isTrue,
    );
    for (final i in route) {
      expect(town.storeys.containsKey(i), isFalse);
      expect(d.paths.containsKey(i), isFalse);
    }
    expect(harbour.leaps, isNotEmpty);
    for (final i in harbour.leaps) {
      expect(t.ground[i], Ground.deep);
      expect(town.storeys.containsKey(i), isFalse);
      expect(d.paths.containsKey(i), isFalse);
    }
  });

  test('people fish from boardwalks and have a drink on the decks', () {
    final d = Details(town);
    final residents = Residents(town)
      ..sync(d, Growth(d, town.now).items, town.now);
    bool deck(int i) =>
        t.ground[i].water &&
        (d.paths.containsKey(i) || d.jetties.containsKey(i));
    int cell(double x, double y) => t.index(x ~/ 12, (y - 1) ~/ 12);
    final fished = <int>{}, drank = <int>{};
    for (final (from, to) in [(2.2, 2.5), (2.58, 2.74)]) {
      for (var k = 0; k < 6000; k++) {
        final day = from + (to - from) * k / 6000;
        residents.update(.1, .2, day);
        for (final p in residents.people) {
          final i = cell(p.x, p.y);
          if (p.doing == Doing.fish && deck(i)) fished.add(i);
          if (p.doing == Doing.meet && deck(i)) drank.add(i);
        }
      }
    }
    expect(fished.where((i) => d.paths.containsKey(i)), isNotEmpty);
    expect(drank, isNotEmpty);
  });

  test('ducks paddle in deep water only beside buildings', () {
    final d = Details(town);
    final residents = Residents(town)
      ..sync(d, Growth(d, town.now).items, town.now);
    final ducks = [
      for (final a in residents.animals)
        if (a.kind == Critter.duck) a,
    ];
    expect(ducks, isNotEmpty);
    for (var k = 0; k < 2000; k++) {
      residents.update(.1, .2, 2.3);
      for (final a in ducks) {
        final x = a.cell % t.width, y = a.cell ~/ t.width;
        var close = false;
        for (var v = y - 2; v <= y + 2; v++) {
          for (var u = x - 2; u <= x + 2; u++) {
            if (y >= 20 && town.heightAt(u, v) > 0 && v >= 20) close = true;
          }
        }
        expect(close, isTrue);
        expect(d.paths.containsKey(a.cell), isFalse);
      }
    }
  });

  test('reflections, ice collars and wet decks follow the water', () async {
    final d = Details(town);
    final h = Harbour(d);
    // the buildings in deep water get collars; land houses do not.
    expect(h.collars.toSet(), {
      t.index(22, 27),
      t.index(23, 27),
      t.index(22, 40),
    });
    expect(h.decks, isNotEmpty);
    for (final i in h.decks) {
      expect(t.ground[i].afloat, isTrue);
      expect(d.paths.containsKey(i), isTrue);
    }
    // rowboats wait out the ice like skiffs.
    for (final trip in h.trips) {
      if (trip.boat == Boat.row) expect(trip.freezes, isTrue);
    }
    final atlas = await SpriteAtlas.load();
    addTearDown(atlas.image.dispose);
    final scene = recordScene(town, atlas, d);
    addTearDown(scene.dispose);
    expect(scene.mirror, isNotNull);
    // only water below a building reflects, two cells at most.
    final cells = {
      for (final r in scene.mirrored) t.index(r.left ~/ 12, r.top ~/ 12),
    };
    for (final i in cells) {
      expect(t.ground[i].water, isTrue);
      expect(town.storeys.containsKey(i), isFalse);
      // never under a boardwalk or a jetty, where it would show through.
      expect(d.paths.containsKey(i), isFalse);
      expect(d.jetties.containsKey(i), isFalse);
    }
    expect(cells, isNotEmpty);
    // the island's jetty runs south from it, so no reflection there.
    expect(d.jetties.containsKey(t.index(22, 41)), isTrue);
    expect(cells, isNot(contains(t.index(22, 41))));
    expect(cells, isNot(contains(t.index(20, 17)))); // land houses: none
    // a frozen lake shows no reflection.
    for (var i = 0; i < t.ground.length; i++) {
      if (t.ground[i] == Ground.deep) t.ground[i] = Ground.lake;
    }
    final frozen = recordScene(town, atlas, Details(town), snow: .8);
    addTearDown(frozen.dispose);
    expect(frozen.mirror, isNull);
    expect(frozen.mirrored, isEmpty);
  });
}
