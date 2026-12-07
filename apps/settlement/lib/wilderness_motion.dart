import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui';

import 'model.dart';
import 'outdoor_animals.dart';
import 'spatial_grid.dart';

typedef WaterRipple = ({
  Cell cell,
  Cell? direction,
  int phase,
  int lane,
  bool sea,
});

class WildlifeRoute {
  final OutdoorAnimal species;
  final List<Cell> trail;
  final int phase;
  const WildlifeRoute(this.species, this.trail, this.phase);

  OutdoorAnimalPose pose(double time, {bool still = false}) {
    final steps = trail.length - 1, duration = steps * 2 + 4;
    final t = still ? 0.0 : (time * .6 + phase) % duration;
    final offset = t < steps
        ? t
        : t < steps + 2
        ? steps.toDouble()
        : math.max(0.0, 2 * steps + 2 - t);
    final index = math.min(steps - 1, offset.floor());
    final a = trail[index], b = trail[index + 1];
    final blend = offset - index;
    final facing = (b.x - a.x) * (t < steps + 2 ? 1.0 : -1.0);
    return OutdoorAnimalPose(
      species,
      Offset(
        ((a.x + (b.x - a.x) * blend) * 12).round() + 6,
        ((a.y + (b.y - a.y) * blend) * 12).round() + 10,
      ),
      facing == 0 ? 1 : facing.sign,
    );
  }
}

class WildernessMotion {
  Landscape? _world;
  Rect? _view;
  final _water = SpatialGrid<WaterRipple>();
  final _animals = SpatialGrid<WildlifeRoute>();
  List<WaterRipple> visibleWater = const [];
  List<WildlifeRoute> visibleAnimals = const [];

  void update(Landscape world, Rect visible) {
    if (!identical(_world, world)) {
      _world = world;
      _view = null;
      _water.clear();
      _animals.clear();
      _prepareWater(world);
      _prepareWildlife(world);
    }
    if (_view == visible) return;
    _view = visible;
    visibleWater = _water.query(visible).toList();
    visibleAnimals = _animals.query(visible.inflate(72)).toList();
  }

  Offset _anchor(Cell cell) => Offset(cell.x * 12 + 6, cell.y * 12 + 6);

  void _prepareWater(Landscape world) {
    final inland = <Cell>{};
    final ocean = world.oceanWater;
    for (final cell in world.cells) {
      if (world.at(cell).terrain == Terrain.water && !ocean.contains(cell)) {
        inland.add(cell);
      }
    }
    if (inland.isEmpty && ocean.isEmpty) return;
    // Paths through the channel point toward the coast or the south/east outflow.
    final distance = <Cell, int>{};
    final direction = <Cell, Cell>{};
    final pending = ListQueue<Cell>();
    for (final cell in inland) {
      final coast = cell.neighbours.where(ocean.contains).firstOrNull;
      if (coast == null &&
          cell.y != world.bottom - 1 &&
          cell.x != world.right - 1) {
        continue;
      }
      distance[cell] = 0;
      pending.add(cell);
      direction[cell] = coast == null
          ? Cell(
              cell.y == world.bottom - 1 ? 0 : 1,
              cell.y == world.bottom - 1 ? 1 : 0,
            )
          : Cell(coast.x - cell.x, coast.y - cell.y);
    }
    while (pending.isNotEmpty) {
      final cell = pending.removeFirst();
      for (final next in cell.neighbours) {
        if (!inland.contains(next) || distance.containsKey(next)) continue;
        distance[next] = distance[cell]! + 1;
        direction[next] = Cell(cell.x - next.x, cell.y - next.y);
        pending.add(next);
      }
    }
    for (final cell in inland.followedBy(ocean)) {
      final salt = variation(world.seed, cell, 8362);
      final sea = ocean.contains(cell);
      if (world.at(cell).bridge != null || salt % (sea ? 4 : 3) != 0) continue;
      final coast = sea
          ? cell.neighbours
                .where(
                  (n) =>
                      world.contains(n) && world.at(n).terrain != Terrain.water,
                )
                .firstOrNull
          : null;
      _water.add((
        cell: cell,
        direction: sea
            ? coast == null
                  ? const Cell(-1, 0)
                  : Cell(coast.x - cell.x, coast.y - cell.y)
            : direction[cell],
        phase: (distance[cell] ?? salt % 17) * 7 + salt % 4,
        lane: 3 + salt % 6,
        sea: sea,
      ), _anchor(cell));
    }
  }

  void _prepareWildlife(Landscape world) {
    const spacing = 9;
    for (
      var y = (world.top / spacing).floor() * spacing;
      y < world.bottom;
      y += spacing
    ) {
      for (
        var x = (world.left / spacing).floor() * spacing;
        x < world.right;
        x += spacing
      ) {
        final seed = variation(
          world.seed,
          Cell(x ~/ spacing, y ~/ spacing),
          9431,
        );
        final wet = seed.isOdd;
        bool available(Cell cell) {
          if (!world.contains(cell)) return false;
          final lot = world.at(cell);
          if (lot.path || lot.bridge != null || world.occupied(cell)) {
            return false;
          }
          if (wet) {
            return lot.terrain == Terrain.water &&
                !world.oceanWater.contains(cell);
          }
          return (lot.terrain.roadAllowed || lot.terrain == Terrain.forest) &&
              lot.scenery != Scenery.oak &&
              !cell.neighbours.any(
                (n) => world.contains(n) && world.occupied(n),
              );
        }

        for (var i = 0; i < spacing * spacing; i++) {
          final n = (seed + i * 31) % (spacing * spacing);
          final cell = Cell(x + n % spacing, y + n ~/ spacing);
          if (!available(cell) ||
              world.biomeAt(cell) == EnvironmentPreset.caverns) {
            continue;
          }
          final trail = [cell];
          for (var step = 0; step < 5; step++) {
            final candidates = trail.last.neighbours
                .where((n) => available(n) && !trail.contains(n))
                .toList();
            if (candidates.isEmpty) break;
            trail.add(candidates[(seed + step * 11) % candidates.length]);
          }
          if (trail.length < 3) continue;
          final terrain = world.biomeAt(cell);
          final animal = wet
              ? seed % 3 == 0
                    ? OutdoorAnimal.blueAquatic
                    : OutdoorAnimal.duck
              : switch (terrain) {
                  EnvironmentPreset.sunlands ||
                  EnvironmentPreset.paintedBadlands => OutdoorAnimal.lizard,
                  EnvironmentPreset.pineUplands ||
                  EnvironmentPreset.highlands ||
                  EnvironmentPreset.tundra => OutdoorAnimal.hawk,
                  _ => const [
                    OutdoorAnimal.youngRabbit,
                    OutdoorAnimal.mouse,
                    OutdoorAnimal.butterfly,
                  ][seed % 3],
                };
          _animals.add(
            WildlifeRoute(animal, List.unmodifiable(trail), seed % 19),
            _anchor(cell),
          );
          break;
        }
      }
    }
  }
}
