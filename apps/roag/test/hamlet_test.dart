import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  final t = Terrain(36);
  setUp(() {
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    t.elevation.fillRange(0, t.elevation.length, 0);
    t.props.clear();
  });

  // the road networks, each as the set of its cells.
  List<Set<int>> networks(Details d) {
    final w = t.width, seen = <int>{}, out = <Set<int>>[];
    for (final s in d.paths.keys.toList()..sort()) {
      if (!seen.add(s)) continue;
      final net = {s}, todo = [s];
      while (todo.isNotEmpty) {
        final i = todo.removeLast();
        for (var k = 0; k < 8; k += 2) {
          if (d.paths[i]! & 1 << k == 0) continue;
          final (dx, dy) = dirs[k];
          final j = t.index(i % w + dx, i ~/ w + dy);
          if (d.paths.containsKey(j) && seen.add(j)) {
            net.add(j);
            todo.add(j);
          }
        }
      }
      out.add(net);
    }
    return out;
  }

  Town village(int homes) {
    final town = Town(t);
    for (var k = 0; k < homes; k++) {
      town
        ..raise(40 + k % 6 * 3, 40 + k ~/ 6 * 3)
        ..raise(40 + k % 6 * 3, 40 + k ~/ 6 * 3);
    }
    return town;
  }

  int doorstep(Town town, Details d, int x) => [
    for (final door in d.layout.doors)
      if (door % t.width == x) door + t.width,
  ].first;

  test('a nearby cottage joins the village by road', () {
    final town = village(4)..raise(62, 41);
    final d = Details(town);
    expect(networks(d), hasLength(1));
  });

  test('a far cottage keeps its own doorstep, not a long road', () {
    final town = village(4)..raise(80, 41);
    final d = Details(town);
    final far = doorstep(town, d, 80);
    final nets = networks(d);
    expect(nets.length, greaterThan(1));
    final mine = nets.firstWhere((n) => n.contains(far));
    expect(mine.length, lessThan(5));
  });

  test('a far hamlet has its own lanes between its doors', () {
    final town = village(4);
    for (final x in [84, 87, 90]) {
      town.raise(x, 44);
    }
    final d = Details(town);
    final nets = networks(d);
    final hamlet = nets.firstWhere((n) => n.contains(doorstep(town, d, 84)));
    expect(hamlet, contains(doorstep(town, d, 90)));
    expect(hamlet, isNot(contains(doorstep(town, d, 40))));
  });

  test('a bigger village builds a longer road', () {
    // 20 cells of meadow: too far for 4 homes, near enough for 25.
    final small = village(4)..raise(75, 41);
    expect(networks(Details(small)), hasLength(2));
    final big = village(25)..raise(75, 41);
    expect(networks(Details(big)), hasLength(1));
  });
}
