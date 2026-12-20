import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/scene.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  final terrain = Terrain(1);
  // a meadow cell with open meadow around it, for predictable tests.
  (int, int) openMeadow() {
    for (var y = 10; y < terrain.height - 10; y++) {
      for (var x = 10; x < terrain.width - 10; x++) {
        var ok = true;
        for (var dy = -8; dy <= 3 && ok; dy++) {
          for (var dx = -3; dx <= 3 && ok; dx++) {
            ok = terrain.at(x + dx, y + dy) == Ground.meadow;
          }
        }
        if (ok) return (x, y);
      }
    }
    throw StateError('no open meadow');
  }

  test('raise, lower and limits', () {
    final town = Town(terrain);
    final (x, y) = openMeadow();
    for (var k = 0; k < Town.maxStoreys + 2; k++) {
      town.raise(x, y);
    }
    expect(town.heightAt(x, y), Town.maxStoreys);
    expect(town.lower(x, y), isTrue);
    expect(town.heightAt(x, y), Town.maxStoreys - 1);
    while (town.lower(x, y)) {}
    expect(town.storeys, isEmpty);
    for (var i = 0; i < terrain.ground.length; i++) {
      final g = terrain.ground[i];
      final x = i % terrain.width, y = i ~/ terrain.width;
      if (g == Ground.rock || g == Ground.river) {
        expect(town.raise(x, y), isFalse, reason: '$g');
      }
      if (g == Ground.deep || g == Ground.lake) {
        expect(town.buildable(x, y), isTrue, reason: '$g');
        expect(town.lift(x, y), Town.stiltLift);
      }
    }
  });

  test('picking finds the frontmost building or the ground', () {
    final town = Town(terrain);
    final (x, y) = openMeadow();
    town
      ..raise(x, y)
      ..raise(x, y)
      ..raise(x, y);
    const c = 12.0;
    // the roof of a 3-storey block sits three cells above its footprint.
    expect(town.pick(x * c + 6, (y - 3) * c + 6), (x: x, y: y, level: 3));
    expect(town.pick(x * c + 6, (y - 1) * c + 6), (x: x, y: y, level: 3));
    expect(town.pick(x * c + 6, (y - 4) * c + 6), (x: x, y: y - 4, level: 0));
    expect(town.pick(x * c + 6, (y + 1) * c + 6), (x: x, y: y + 1, level: 0));
    expect(town.cellOnPlane(x * c + 6, (y - 3) * c + 6, 3), (x: x, y: y));
  });

  test('every structure facing open land gets a door', () {
    final town = Town(terrain);
    final (x, y) = openMeadow();
    for (var dx = -2; dx <= 2; dx++) {
      town.raise(x + dx, y);
    }
    town.raise(x, y - 6);
    final layout = TownLayout(town);
    expect(layout.anchor.values.toSet().length, 2);
    final doorRows = layout.doors.map((i) => i ~/ terrain.width).toSet();
    expect(doorRows, {y, y - 6});
  });

  test('every wall piece is in the atlas', () {
    final frames = SpriteAtlas.parseFrames(
      File('assets/sprites/atlas.json').readAsStringSync(),
    );
    for (final m in materials) {
      for (final name in [...m.walls, ...m.windows, ...m.doors]) {
        expect(frames, contains(name));
      }
    }
  });
}
