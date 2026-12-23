import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  test('children, pairs, painters, players and riders share the streets', () {
    final t = Terrain(36), town = Town(t)..now = 0;
    for (var y = 24; y < 70; y += 4) {
      for (var x = 36; x < 92; x += 4) {
        if (t.at(x, y) == Ground.meadow) town.raise(x, y);
      }
    }
    town.now = 5;
    final d = Details(town);
    final r = Residents(town)..sync(d, Growth(d, 5).items, 5);
    final kids = r.people.where((p) => p.child);
    expect(kids, isNotEmpty);
    expect(kids.length, lessThan(r.people.length / 3));
    expect(r.animals.where((a) => a.kind == Critter.rider), isNotEmpty);

    final seen = <Doing>{};
    var pairs = 0, furthest = 0.0;
    // three days, as a market morning can take one over.
    for (var k = 0; k < 1500 * 3; k++) {
      final day = 5 + k / 1500;
      town.now = day;
      r.update(.1, .1, day);
      for (final p in r.people) {
        seen.add(p.doing);
        if (p.strolling) pairs++;
        if (p.strolling) {
          final i = t.index(p.x ~/ 12, (p.y - 1) ~/ 12);
          expect(town.storeys.containsKey(i), isFalse);
          expect(d.obstacles.contains(i), isFalse);
        }
        if (p.child && p.doing != Doing.inside) {
          final far = (p.x ~/ 12 - p.home % t.width).abs() * 1.0;
          if (far > furthest) furthest = far;
        }
      }
    }
    expect(seen, containsAll([Doing.paint, Doing.play, Doing.listen]));
    expect(pairs, greaterThan(0));
    expect(furthest, lessThan(20)); // children stay near home

    // everyone is indoors deep in the night, children included.
    for (var k = 0; k < 540; k++) {
      r.update(.1, .1, 8.6 + k / 1500);
    }
    expect(r.people.where((p) => p.child && p.doing != Doing.inside), isEmpty);
    expect(r.people.where((p) => p.strolling), isEmpty);
  });

  test('a pair parts when their homes go', () {
    final t = Terrain(36), town = Town(t)..now = 0;
    for (var y = 24; y < 70; y += 4) {
      for (var x = 36; x < 92; x += 4) {
        if (t.at(x, y) == Ground.meadow) town.raise(x, y);
      }
    }
    town.now = 5;
    final d = Details(town);
    final r = Residents(town)..sync(d, Growth(d, 5).items, 5);
    for (var k = 0; k < 3000 && !r.people.any((p) => p.strolling); k++) {
      r.update(.1, .1, 5.2 + k / 15000);
    }
    expect(r.people.any((p) => p.strolling), isTrue);
    for (final b in town.storeys.keys.toList()) {
      town.lower(b % t.width, b ~/ t.width);
    }
    final empty = Details(town);
    r.sync(empty, Growth(empty, 5.4).items, 5.4);
    for (var k = 0; k < 3000 && r.people.isNotEmpty; k++) {
      r.update(.1, .1, 5.4);
    }
    expect(r.people, isEmpty);
  });
}
