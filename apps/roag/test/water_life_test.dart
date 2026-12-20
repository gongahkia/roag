import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/harbour.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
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
}
