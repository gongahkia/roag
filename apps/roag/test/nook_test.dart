import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  test('a corner nook grows a garden over the days', () {
    final t = Terrain(36);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    t.props.clear();
    final town = Town(t)..now = 1;
    // L-shaped pairs: each leaves a nook at (x + 1, y + 1)'s corner.
    final nooks = <int>[];
    for (var x = 10; x < 110; x += 6) {
      for (final y in [20, 40, 60]) {
        town
          ..raise(x, y)
          ..raise(x + 1, y)
          ..raise(x, y + 1);
        nooks.add(t.index(x + 1, y + 1));
      }
    }
    final d = Details(town);
    List<Detail> at(double day) => [
      for (final g in Growth(d, (town..now = day).now).items)
        if (g.kind == Kind.growth &&
            nooks.contains(t.index(g.x, g.y)) &&
            g.variant != 3) // vegetable plots belong to the houses
          g,
    ];
    expect(at(1.5).where((g) => g.variant > 1), isEmpty);
    final young = at(3.5);
    expect(young.where((g) => g.variant == 1), isNotEmpty); // flower beds
    final old = at(12);
    final kinds = old.map((g) => g.sprite).toSet();
    expect(kinds, containsAll(['oak', 'court-well']));
    expect(
      kinds.intersection({'flower-pot', 'habitat-rounded-shrub'}),
      isNotEmpty,
    );
    // never in an alley between two facing walls.
    town
      ..raise(5, 80)
      ..raise(7, 80);
    final alley = t.index(6, 80);
    final grown = Growth(Details(town), (town..now = 20).now).items;
    expect(
      grown.where(
        (g) => t.index(g.x, g.y) == alley && g.variant >= 23 && g.variant <= 26,
      ),
      isEmpty,
    );
  });
}
