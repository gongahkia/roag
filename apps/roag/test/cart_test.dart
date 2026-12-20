import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  test('horse carts travel the land paths of a larger town', () {
    final t = Terrain(36);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    t.props.clear();
    final town = Town(t)..now = 2;
    for (var y = 20; y < 70; y += 5) {
      for (var x = 20; x < 100; x += 4) {
        town.raise(x, y);
      }
    }
    final d = Details(town);
    final r = Residents(town)..sync(d, Growth(d, 2).items, 2);
    final carts = r.animals.where((a) => a.kind == Critter.cart).toList();
    expect(carts, isNotEmpty);
    expect(carts.length, lessThanOrEqualTo(3));
    final start = {for (final c in carts) c: c.cell};
    final seen = <int>{};
    for (var k = 0; k < 3000; k++) {
      r.update(.1, .1, 2);
      for (final c in carts) {
        seen.add(c.cell);
        expect(d.paths.containsKey(c.cell), isTrue);
        expect(t.ground[c.cell].water, isFalse);
      }
    }
    // they get somewhere, rather than pacing one tile.
    expect(seen.length, greaterThan(10));
    expect(carts.any((c) => c.cell != start[c]), isTrue);
  });

  test('a small village has no carts', () {
    final t = Terrain(36);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    final town = Town(t)..now = 2;
    for (var x = 20; x < 40; x += 4) {
      town.raise(x, 20);
    }
    final d = Details(town);
    final r = Residents(town)..sync(d, const [], 2);
    expect(r.animals.where((a) => a.kind == Critter.cart), isEmpty);
  });
}
