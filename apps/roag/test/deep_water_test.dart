import 'package:flutter_test/flutter_test.dart';
import 'package:roag/boardwalks.dart';
import 'package:roag/details.dart';
import 'package:roag/harbour.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  // a dry cell with open still water to the south: 20 rows, nine cells
  // either side, so no other shore is nearer than the one it stands on.
  (Terrain, int, int) coast() {
    for (var seed = 1; seed < 400; seed++) {
      final t = Terrain(seed);
      for (var y = 4; y < t.height - 22; y++) {
        for (var x = 10; x < t.width - 10; x++) {
          if (t.at(x, y).water || t.at(x, y) == Ground.rock) continue;
          if (t.at(x - 1, y).water || t.at(x + 1, y).water) continue;
          var ok = true;
          for (var dy = 1; dy <= 20 && ok; dy++) {
            for (var dx = -9; dx <= 9 && ok; dx++) {
              ok = t.at(x + dx, y + dy).afloat;
            }
          }
          if (ok) return (t, x, y);
        }
      }
    }
    throw StateError('no open coast');
  }

  final (terrain, x, y) = coast();
  int at(int u, int v) => terrain.index(u, v);

  test('deep sea and lakes take buildings on stone, at stilt height', () {
    final town = Town(terrain);
    for (final g in [Ground.deep, Ground.lake]) {
      final i = terrain.ground.indexOf(g);
      final u = i % terrain.width, v = i ~/ terrain.width;
      expect(town.raise(u, v), isTrue, reason: '$g');
      expect(town.lift(u, v), Town.stiltLift);
    }
  });

  test('boardwalks reach eight cells out; further out is an island', () {
    final town = Town(terrain);
    town.raise(x, y); // a house on the shore, to walk to
    town.raise(x, y + 3); // a house three cells out
    town.raise(x, y + 16); // one sixteen cells out
    final reach = waterReach(town);
    // eight cells on from the near house, and no further.
    expect(reach[at(x, y + 11)], 1);
    expect(reach[at(x, y + 12)], 0);
    expect(reach[at(x, y + 16)], 0);
    final d = Details(town);
    expect(d.layout.doors, contains(at(x, y + 3)));
    expect(d.layout.doors, isNot(contains(at(x, y + 16))));
    // the near house walks home over a boardwalk.
    final walk = [
      for (final item in d.items)
        if (item.kind == Kind.bridge && item.variant == 2) item,
    ];
    expect(walk.map((b) => at(b.x, b.y)), contains(at(x, y + 4)));
    for (final b in walk) {
      expect(terrain.at(b.x, b.y).afloat, isTrue);
      expect(reach[at(b.x, b.y)], 1);
    }
    // the island has a jetty all the same, never on the boardwalk.
    final docked = [
      for (final e in d.jetties.keys)
        if ((e % terrain.width - x).abs() <= 3 &&
            (e ~/ terrain.width - (y + 16)).abs() <= 3)
          e,
    ];
    expect(docked, isNotEmpty);
    for (final j in d.jetties.keys) {
      expect(d.paths.containsKey(j), isFalse);
    }
    // boats keep off buildings and boardwalks.
    for (final trip in Harbour(d).trips) {
      for (final i in trip.cells) {
        expect(town.storeys.containsKey(i), isFalse);
        expect(d.paths.containsKey(i), isFalse);
      }
    }
  });

  test('a house between reaches the island', () {
    final town = Town(terrain);
    town.raise(x, y);
    town.raise(x, y + 11);
    expect(Details(town).layout.doors, isNot(contains(at(x, y + 11))));
    town.raise(x, y + 6); // within eight of the shore and of the island
    final d = Details(town);
    expect(d.layout.doors, contains(at(x, y + 11)));
    expect(d.paths.containsKey(at(x, y + 12)), isTrue);
  });
}
