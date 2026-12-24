import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

// big towns keep some people in, and small ones never do (26).
void main() {
  Residents village(int step) {
    final t = Terrain(36), town = Town(t)..now = 0;
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    for (var y = 30; y < 62; y += 4) {
      for (var x = 40; x < 88; x += step) {
        for (var k = 0; k < 4; k++) {
          town.raise(x, y);
        }
      }
    }
    town.now = 6;
    final d = Details(town);
    return Residents(town)..sync(d, Growth(d, 6).items, 6);
  }

  bool out(Person p) => p.doing != Doing.inside && p.alpha > .5;

  test('a big town shares its streets, and everyone gets a turn', () {
    final r = village(3);
    expect(r.people.length, greaterThan(r.room * 1.5));
    final been = <Person>{};
    var sum = 0, looks = 0, standing = 0, shared = 0;
    for (var k = 0; k < 2400; k++) {
      final day = 6.15 + k * .2 / 1200;
      r.update(.2, .2, day);
      if (k < 200 || k % 10 != 0) continue;
      final seen = r.people.where(out).toList();
      been.addAll(seen);
      sum += seen.length;
      looks++;
      final cells = <int>{};
      for (final p in seen) {
        if (p.doing != Doing.linger || p.child || p.strolling) continue;
        standing++;
        if (!cells.add((p.y - 1) ~/ 12 * 1000 + p.x ~/ 12)) shared++;
      }
    }
    // some are always on their way in, so a few more than the limit.
    expect(sum / looks, inInclusiveRange(r.room * .7, r.room * 1.35));
    expect(been.length, greaterThan(r.people.length * .8));
    expect(shared, lessThan(standing * .15));
  });

  test('a small town stays as lively as before', () {
    final r = village(24);
    expect(r.people.length, lessThan(r.room * 2));
    var sum = 0, looks = 0;
    for (var k = 0; k < 1200; k++) {
      r.update(.2, .2, 6.15 + k * .2 / 1200);
      if (k < 200) continue;
      sum += r.people.where(out).length;
      looks++;
    }
    expect(sum / looks, greaterThan(20));
  });
}
