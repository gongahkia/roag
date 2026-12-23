import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  final terrain = Terrain(36);
  final w = terrain.width;

  (int, int) meadow() {
    for (var y = 8; y < terrain.height - 8; y++) {
      for (var x = 8; x < w - 8; x++) {
        var ok = true;
        for (var dy = -6; dy <= 6 && ok; dy++) {
          for (var dx = -6; dx <= 6 && ok; dx++) {
            ok = terrain.at(x + dx, y + dy) == Ground.meadow;
          }
        }
        if (ok) return (x, y);
      }
    }
    throw StateError('no meadow');
  }

  final (mx, my) = meadow();

  // builds four houses (one 5 storeys tall) and lets [days] pass.
  (Town, Residents) settle(double days) {
    final town = Town(terrain);
    for (var dx = -4; dx <= 2; dx += 2) {
      town.raise(mx + dx, my);
    }
    for (var k = 0; k < 5; k++) {
      town.raise(mx + 4, my);
    }
    town.now = days;
    final people = Residents(town);
    final details = Details(town);
    people.sync(details, Growth(details, days).items, days);
    return (town, people);
  }

  test(
    'one resident per home, one more per two extra storeys, after a while',
    () {
      final (_, none) = settle(.2);
      expect(none.people, isEmpty);
      final (_, some) = settle(2);
      final adults = some.people.where((p) => !p.child);
      expect(adults, hasLength(4 + 1 + 2)); // the tall one houses three
    },
  );

  test('nobody walks through buildings or water', () {
    final (town, r) = settle(2);
    final details = Details(town);
    for (var k = 0; k < 3000; k++) {
      r.update(.05, .1);
      for (final p in r.people) {
        final x = (p.x / 12).floor(), y = ((p.y - 1) / 12).floor();
        expect(town.heightAt(x, y), 0, reason: 'inside a wall at $x,$y');
        expect(
          terrain.at(x, y).water &&
              !details.jetties.containsKey(terrain.index(x, y)) &&
              !details.paths.containsKey(terrain.index(x, y)),
          isFalse,
        );
      }
    }
    expect(r.people.where((p) => p.doing != Doing.linger), isNotEmpty);
  });

  test('residents leave when their homes are removed', () {
    final (town, r) = settle(2);
    while (town.storeys.isNotEmpty) {
      final i = town.storeys.keys.first;
      town.lower(i % w, i ~/ w);
    }
    final details = Details(town);
    r.sync(details, const [], 2);
    for (var k = 0; k < 4000 && r.people.isNotEmpty; k++) {
      r.update(.05, .1);
    }
    expect(r.people, isEmpty);
  });
}
