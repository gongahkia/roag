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

  test('a trail worn deep for two days beside a road becomes a lane', () {
    final t = Terrain(36);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    t.elevation.fillRange(0, t.elevation.length, 0);
    t.props.clear();
    final town = Town(t)..now = 0;
    for (final x in [30, 34]) {
      town
        ..raise(x, 30)
        ..raise(x, 30);
    }
    town.now = 2.3;
    var d = Details(town);
    final r = Residents(town)..sync(d, Growth(d, 2.3).items, 2.3);
    r.people.clear(); // wear the cells by hand
    final w = t.width;
    final road = d.paths.keys.firstWhere(
      (i) => !d.paths.containsKey(i + w) && !town.storeys.containsKey(i + w),
    );
    final trail = road + w, far = road + 3 * w; // beside the road, and not
    final revision = town.revision;
    // two game days of steady walking keep them worn: not yet a lane.
    void walk(double seconds) {
      for (var k = 0; k < seconds * 10; k++) {
        if (k % 50 == 0) {
          for (var n = 0; n < 20; n++) {
            r
              ..tread(trail)
              ..tread(far);
          }
        }
        r.update(.1, .2, 2.3);
      }
    }

    walk(300);
    expect(town.lanes, isEmpty);
    walk(160);
    expect(town.lanes, {trail}); // the far cell touches no road
    expect(town.revision, greaterThan(revision));
    d = Details(town);
    expect(d.paths[trail], isNot(0)); // joined to the road
    expect(d.paths[road]! & 1 << 2, isNot(0)); // the road links south to it
    // a building over a lane hides it; taking the building away brings it back.
    town.raise(trail % w, trail ~/ w);
    expect(Details(town).paths.containsKey(trail), isFalse);
    town.lower(trail % w, trail ~/ w);
    expect(Details(town).paths.containsKey(trail), isTrue);
    // walked now and then, it stays; left alone for over a week, it grasses
    // over (21e).
    r.sync(Details(town), const [], 2.3);
    r.tread(trail);
    r.update(.1, .2, 9);
    expect(town.lanes, {trail});
    r.tread(trail);
    r.update(.1, .2, 16);
    expect(town.lanes, {trail});
    r.update(.1, .2, 24.5);
    expect(town.lanes, isEmpty);
  });

  test('lanes stay narrow, but still close a gap', () {
    final t = Terrain(36);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    t.elevation.fillRange(0, t.elevation.length, 0);
    t.props.clear();
    final w = t.width;
    // wears two cells side by side along a road, with [lanes] there already.
    Set<int> worn(Set<int> Function(int trail) lanes) {
      final town = Town(t)..now = 0;
      for (final x in [30, 34]) {
        town
          ..raise(x, 30)
          ..raise(x, 30);
      }
      town.now = 2.3;
      final d = Details(town);
      bool open(int i) =>
          !d.paths.containsKey(i) && !town.storeys.containsKey(i);
      final trail =
          w +
          d.paths.keys.firstWhere(
            (i) => d.paths.containsKey(i + 1) && open(i + w) && open(i + 1 + w),
          );
      final r = Residents(town)..sync(d, const [], 2.3);
      r.people.clear();
      town.lanes.addAll(lanes(trail));
      for (var k = 0; k < 4600; k++) {
        if (k % 50 == 0) {
          for (var n = 0; n < 20; n++) {
            r
              ..tread(trail)
              ..tread(trail + 1);
          }
        }
        r.update(.1, .2, 2.3);
      }
      return {for (final i in town.lanes) i - trail};
    }

    // beside the road, both would make a slab: neither or one, never both.
    expect(worn((_) => {}).length, lessThan(2));
    // a lane waiting below is joined to the road.
    expect(worn((trail) => {trail + 1 + w}), contains(1));
  });
}
