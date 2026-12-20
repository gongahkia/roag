import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  test('feet wear trails off the lanes, and unused ones grass over', () {
    final t = Terrain(36);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    t.elevation.fillRange(0, t.elevation.length, 0);
    t.props.clear();
    final town = Town(t)..now = 0;
    for (var y = 30; y < 50; y += 4) {
      for (var x = 30; x < 60; x += 5) {
        town
          ..raise(x, y)
          ..raise(x, y);
      }
    }
    town.now = 2.3;
    final d = Details(town);
    final r = Residents(town)..sync(d, Growth(d, 2.3).items, 2.3);
    expect(r.people, isNotEmpty);
    for (var k = 0; k < 9000; k++) {
      r.update(.1, .2, 2.3 + k * .1 / 150);
    }
    final trails = r.trails.toList();
    expect(trails, isNotEmpty);
    for (final (i, level) in trails) {
      expect(level, inInclusiveRange(1, 3));
      expect(d.paths.containsKey(i), isFalse);
      expect(town.storeys.containsKey(i), isFalse);
      expect(t.ground[i].water, isFalse);
    }
    // everyone indoors for half an hour: the trails grass over.
    r.people.clear();
    for (var k = 0; k < 18000; k++) {
      r.update(.1, .2, 2.5);
    }
    expect(r.trails, isEmpty);
  });
}
