import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/wilderness_motion.dart';

void main() {
  test('river ripples follow the channel and wilderness trails stay on their terrain', () {
    final world = Landscape(202, 30, 30, [
      for (var y = 0; y < 30; y++)
        for (var x = 0; x < 30; x++)
          Lot(
            terrain: x == 15 || x == 16 ? Terrain.water : Terrain.ground,
            path: y == 15 && x < 8,
          ),
    ]);
    const bounds = Rect.fromLTWH(0, 0, 360, 360);
    final motion = WildernessMotion()..update(world, bounds);
    expect(motion.visibleWater, isNotEmpty);
    expect(
      motion.visibleWater.every(
        (ripple) =>
            ripple.direction == const Cell(0, 1) ||
            ripple.direction == const Cell(1, 0) ||
            ripple.direction == const Cell(-1, 0),
      ),
      isTrue,
    );
    expect(motion.visibleAnimals, isNotEmpty);
    final repeated = WildernessMotion()..update(world, bounds);
    expect(repeated.visibleWater, motion.visibleWater);
    expect(
      repeated.visibleAnimals.map((a) => a.trail),
      motion.visibleAnimals.map((a) => a.trail),
    );
    for (final animal in motion.visibleAnimals) {
      expect(
        animal.trail.every(
          (cell) => !world.at(cell).path && !world.occupied(cell),
        ),
        isTrue,
      );
      final wet = world.at(animal.trail.first).terrain == Terrain.water;
      expect(
        animal.trail.every(
          (cell) => (world.at(cell).terrain == Terrain.water) == wet,
        ),
        isTrue,
      );
      expect(
        animal.pose(0, still: true).feet,
        animal.pose(12, still: true).feet,
      );
    }
    expect(
      motion.visibleAnimals.any(
        (route) => route.pose(.5).feet != route.pose(3.5).feet,
      ),
      isTrue,
    );
  });
}
