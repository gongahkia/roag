import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  final terrain = Terrain(36);
  final w = terrain.width;

  // the first cell (scanning rows) whose surroundings all satisfy [ok].
  (int, int) find(bool Function(int dx, int dy, Ground g) ok, int r) {
    for (var y = r + 1; y < terrain.height - r - 1; y++) {
      for (var x = r + 1; x < w - r - 1; x++) {
        var good = true;
        for (var dy = -r; dy <= r && good; dy++) {
          for (var dx = -r; dx <= r && good; dx++) {
            good = ok(dx, dy, terrain.at(x + dx, y + dy));
          }
        }
        if (good) return (x, y);
      }
    }
    throw StateError('no such place');
  }

  final (mx, my) = find((_, _, g) => g == Ground.meadow, 6);

  test('the same town always grows the same details', () {
    Town build() {
      final town = Town(terrain);
      for (var dx = -4; dx <= 4; dx += 2) {
        town.raise(mx + dx, my);
      }
      town
        ..raise(mx, my - 4)
        ..raise(mx + 1, my - 4);
      return town;
    }

    final a = Details(build()), b = Details(build());
    expect(a.byKey.keys.toList(), b.byKey.keys.toList());
    expect(a.paths, b.paths);
  });

  test('every doorstep joins one connected path network', () {
    final town = Town(terrain);
    for (final (dx, dy) in [(-5, -5), (4, -5), (-5, 3), (5, 4), (0, 0)]) {
      town.raise(mx + dx, my + dy);
    }
    final d = Details(town);
    final steps = d.layout.doors.map((i) => i + w).toList();
    expect(steps, hasLength(5));
    final seen = {steps.first}, queue = [steps.first];
    while (queue.isNotEmpty) {
      final i = queue.removeLast(), mask = d.paths[i]!;
      for (var k = 0; k < 8; k++) {
        if (mask & 1 << k == 0) continue;
        final (dx, dy) = dirs[k];
        final j = i + dy * w + dx;
        if (d.paths.containsKey(j) && seen.add(j)) queue.add(j);
      }
    }
    expect(seen.containsAll(steps), isTrue);
    for (final e in d.paths.entries) {
      expect(town.storeys.containsKey(e.key), isFalse);
      expect(e.value & 0xaa, 0, reason: 'road tiles join on edges only');
    }
  });

  test('courtyards, washing lines and belfries', () {
    final town = Town(terrain);
    for (final (dx, dy) in [(-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0)]) {
      town.raise(mx + dx, my + dy);
    }
    // a lone 5-storey stack.
    for (var k = 0; k < 5; k++) {
      town.raise(mx + 5, my - 4);
    }
    // pairs of houses with one cell between them, in several places.
    for (var dx = -5; dx <= 5; dx += 2) {
      town.raise(mx + dx, my + 4);
    }
    final d = Details(town);
    // the walled-in cell is either a garden or the doorstep of the house above.
    final court = terrain.index(mx, my);
    expect(d.gardens.contains(court) || d.paths.containsKey(court), isTrue);
    expect(d.items.where((e) => e.kind == Kind.belfry), hasLength(1));
    expect(d.items.where((e) => e.kind == Kind.line), isNotEmpty);
  });

  test('upper walkways leave lanes open and yield to courts and water', () {
    final t = Terrain(36, width: 12, height: 12);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    final town = Town(t)
      ..raise(3, 5)
      ..raise(3, 5)
      ..raise(5, 5);
    Iterable<Kind> kinds() => Details(town).items.map((d) => d.kind);
    expect(kinds(), isNot(contains(Kind.walkway)));
    town.raise(5, 5);
    final d = Details(town);
    final span = d.items.singleWhere((d) => d.kind == Kind.walkway);
    expect((span.x, span.y), (4, 5));
    expect(d.obstacles, isNot(contains(t.index(4, 5))));
    expect(kinds(), isNot(contains(Kind.line)));
    town.raise(4, 5);
    expect(kinds(), isNot(contains(Kind.walkway)));
    town.lower(4, 5);
    expect(Details(town).byKey, contains(span.key));
    town.raise(4, 4);
    expect(kinds(), contains(Kind.arch));
    expect(kinds(), isNot(contains(Kind.walkway)));
    town.lower(4, 4);
    t.ground[t.index(3, 5)] = Ground.shallows;
    expect(kinds(), isNot(contains(Kind.walkway)));
    t.ground[t.index(3, 5)] = Ground.meadow;
    t.ground[t.index(4, 5)] = Ground.river;
    town
      ..raise(3, 5)
      ..raise(5, 5);
    expect(kinds(), contains(Kind.aqueduct));
    expect(kinds(), isNot(contains(Kind.walkway)));
  });

  test('a house by the water gets a jetty', () {
    final (x, y) = find(
      (dx, dy, g) => dx > 0 ? g == Ground.lake : g == Ground.meadow,
      2,
    );
    final town = Town(terrain)..raise(x, y);
    final d = Details(town);
    expect(d.jetties, isNotEmpty);
  });

  test('every detail sprite is in the atlas', () {
    final frames = SpriteAtlas.parseFrames(
      File('assets/sprites/atlas.json').readAsStringSync(),
    );
    final town = Town(terrain);
    for (var dy = -6; dy <= 6; dy += 3) {
      for (var dx = -6; dx <= 6; dx += 2) {
        town.raise(mx + dx, my + dy);
      }
    }
    for (final e in Details(town).items) {
      if (e.sprite != null) expect(frames, contains(e.sprite));
    }
    for (final s in [
      'bridge-ew',
      'bridge-ns',
      'civic-bell',
      'streetlamp-a',
      'streetlamp-b',
      'signpost',
      'flower-pot',
      'garden-table',
      'court-well',
      'yard-fence',
      'vegetables',
      'yard-chicken',
      'yard-goat',
      'yard-dog',
      'ferry-barrel',
      'ferry-crate',
      'fishing-skiff',
      'season-flowers',
      'habitat-red-flower',
      'habitat-violet-flower',
      'habitat-rounded-shrub',
      'oak',
    ]) {
      expect(frames, contains(s));
    }
  });
}
