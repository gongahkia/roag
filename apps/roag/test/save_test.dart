import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/save.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  final terrain = Terrain(1);
  final cell = terrain.ground.indexOf(Ground.meadow);
  test('world JSON restores heights, ages, clock and path wear', () {
    final world = WorldSave(6.5, 3, true, {cell: (4, 2.0)}, {42: 3.1}, {
      43: (Detail(Kind.path, 43, 0, mask: 85, variant: 1), 6.2, .8),
    });
    final town = Town(terrain);
    final restored = WorldSave.decode(world.encode(), town, 4);
    restored.restore(town);
    expect(town.storeys, {cell: 4});
    expect(town.age(cell), 4.5);
    expect(restored.name, isNull);
    expect(restored.speed, 3);
    expect(restored.paused, isTrue);
    expect(restored.paths, {42: 3.1});
    expect(restored.fading[43]!.$1.mask, 85);
    expect(restored.encode(), world.encode());
  });
  test('lanes round trip; saves from before lanes load with none', () {
    final world = WorldSave(2, 1, false, {}, {}, {}, lanes: {cell, cell + 1});
    final town = Town(terrain);
    final restored = WorldSave.decode(world.encode(), town, 4);
    restored.restore(town);
    expect(town.lanes, {cell, cell + 1});
    expect(restored.encode(), world.encode());
    final old = WorldSave(2, 1, false, {}, {}, {}).encode();
    expect(old.contains('lanes'), isFalse);
    expect(WorldSave.decode(old, Town(terrain), 4).lanes, isEmpty);
    final water = terrain.ground.indexWhere((g) => g.water);
    expect(
      () => WorldSave.decode(
        WorldSave(2, 1, false, {}, {}, {}, lanes: {water}).encode(),
        Town(terrain),
        4,
      ),
      throwsFormatException,
    );
  });
  test('a named town preserves the original spelling', () {
    final world = WorldSave(1, 0, false, {}, {}, {}, name: 'Willow Brook');
    final restored = WorldSave.decode(world.encode(), Town(terrain), 4);
    expect(restored.name, 'Willow Brook');
  });
  test('old and new tower heights round trip in the same format', () {
    for (final height in [6, 7, 8]) {
      final town = Town(terrain);
      final raw = WorldSave(
        3,
        1,
        false,
        {cell: (height, 1.0)},
        {},
        {},
      ).encode();
      WorldSave.decode(raw, town, 4).restore(town);
      expect(town.storeys, {cell: height});
      expect(town.age(cell), 2);
    }
  });
  test('invalid saves cannot partially restore a town', () {
    final town = Town(terrain);
    for (final bad in [
      {-1: (1, 0.0)},
      {cell: (9, 0.0)},
      {cell: (1, 4.0)},
    ]) {
      final raw = WorldSave(3, 1, false, bad, {}, {}).encode();
      expect(() => WorldSave.decode(raw, town, 4), throwsFormatException);
      expect(town.storeys, isEmpty);
    }
  });
  test('recent seeds are unique and ordered by last use', () {
    final recent = List.generate(8, (i) => i);
    expect(recentWorlds(3, recent), [3, 0, 1, 2, 4, 5, 6, 7]);
    expect(recentWorlds(8, recent), [8, 0, 1, 2, 3, 4, 5, 6]);
  });
}
