import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  final terrain = Terrain(36);
  final w = terrain.width;

  // a block of open meadow to build a small town in.
  (int, int) meadow() {
    for (var y = 8; y < terrain.height - 8; y++) {
      for (var x = 8; x < w - 8; x++) {
        var ok = true;
        for (var dy = -7; dy <= 7 && ok; dy++) {
          for (var dx = -7; dx <= 7 && ok; dx++) {
            ok = terrain.at(x + dx, y + dy) == Ground.meadow;
          }
        }
        if (ok) return (x, y);
      }
    }
    throw StateError('no meadow');
  }

  final (mx, my) = meadow();
  Town town(double now) {
    final t = Town(terrain);
    for (var dx = -3; dx <= 3; dx += 2) {
      t.raise(mx + dx, my);
    }
    t.now = now;
    return t;
  }

  Growth at(double day) => Growth(Details(town(day)), day);

  test('build days are kept per cell and cleared on removal', () {
    final t = Town(terrain)..now = 2.5;
    t.raise(mx, my);
    t.now = 4;
    t.raise(mx, my); // a second storey keeps the first build day
    expect(t.age(terrain.index(mx, my)), 1.5);
    t
      ..lower(mx, my)
      ..lower(mx, my);
    expect(t.builtAt, isEmpty);
  });

  test('nothing grows on day zero, and growth follows the days', () {
    final g0 = Growth(Details(town(0)), 0);
    expect(g0.items, isEmpty);
    expect(g0.next, greaterThan(0));
    final counts = [
      for (final d in [0.0, 1.0, 3.0, 9.0, 20.0]) at(d).items.length,
    ];
    for (var k = 1; k < counts.length; k++) {
      expect(counts[k], greaterThanOrEqualTo(counts[k - 1]));
    }
    final late = at(20).items;
    expect(
      late.where((d) => d.sprite == 'oak' || d.sprite == 'habitat-tree'),
      isNotEmpty,
    );
    expect(late.where((d) => d.kind == Kind.ivy), isNotEmpty);
  });

  test('the next change is exactly when something new appears', () {
    var day = 0.0;
    for (var k = 0; k < 6; k++) {
      final g = at(day);
      if (g.next.isInfinite) break;
      final keys = g.items.map((d) => d.key).toSet();
      final just = at(g.next - 1e-9).items.map((d) => d.key).toSet();
      expect(just, keys, reason: 'nothing changes before the next day');
      final after = at(g.next + 1e-9).items.map((d) => d.key).toSet();
      expect(after, isNot(keys));
      day = g.next + 1e-9;
    }
  });

  test('balcony shoots bloom with age and leave with the rail', () {
    final t = Town(terrain)..now = 2;
    for (final x in [mx, mx + 1]) {
      t
        ..raise(x, my)
        ..raise(x, my);
    }
    Iterable<int> plants(double day) {
      t.now = day;
      return Growth(
        Details(t),
        day,
      ).items.where((d) => d.kind == Kind.balcony).map((d) => d.variant);
    }

    expect(plants(2), isEmpty);
    expect(plants(4), [1, 1]);
    expect(plants(7), [2, 2]);
    t.raise(mx, my);
    expect(plants(7), isEmpty);
    t.lower(mx, my);
    expect(plants(7), [2, 2]);
  });

  test('growth keeps off buildings, paths and doorsteps, and repeats', () {
    final a = at(20), b = at(20);
    expect(a.items.map((d) => d.key), b.items.map((d) => d.key));
    final t = town(20), details = Details(t);
    for (final d in a.items.where((d) => d.kind == Kind.growth)) {
      final i = terrain.index(d.x, d.y);
      expect(t.storeys.containsKey(i), isFalse);
      expect(details.paths.containsKey(i), isFalse);
    }
  });
}
