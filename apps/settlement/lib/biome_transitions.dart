import 'package:flutter/foundation.dart' show listEquals;

import 'model.dart';
import 'parcel_fields.dart';

typedef BiomeTransition = ({
  EnvironmentPreset source,
  EnvironmentPreset neighbour,
  int strength,
});

// presentation data follows parcel geometry and can be shared across brush edits.
class BiomeTransitions {
  static const maxDepth = 5;
  (int, int, int, EnvironmentPreset)? _layout;
  List<LandParcel>? _parcels;
  final _fringe = <Cell, BiomeTransition>{};

  BiomeTransition? at(Cell cell, Terrain terrain) =>
      terrain == Terrain.ground || terrain == Terrain.forest
      ? _fringe[cell]
      : null;

  void clear() {
    _layout = null;
    _parcels = null;
    _fringe.clear();
  }

  void prepare(Landscape world) {
    final base = world.generation?.preset ?? EnvironmentPreset.plains;
    final layout = (world.seed, world.width, world.height, base);
    if (_layout == layout && listEquals(_parcels, world.parcels)) return;
    _layout = layout;
    _parcels = world.parcels;
    _fringe.clear();

    for (final parcel in world.parcels) {
      final (dx, dy) = switch (parcel.direction) {
        LandDirection.east => (1, 0),
        LandDirection.west => (-1, 0),
        LandDirection.south => (0, 1),
        LandDirection.north => (0, -1),
      };
      final x = dx < 0 ? parcel.right - 1 : parcel.start;
      final y = dy < 0 ? parcel.bottom - 1 : parcel.top;
      final length = dx == 0 ? parcel.width : parcel.height;
      for (var i = 0; i < length; i++) {
        final added = Cell(x + (dx == 0 ? i : 0), y + (dy == 0 ? i : 0));
        final previous = Cell(added.x - dx, added.y - dy);
        if (!world.contains(previous)) continue;
        final neighbour = world.biomeAt(previous) ?? base;
        if (neighbour == parcel.biome) continue;
        final noise = ParcelFields.field(world.seed, added.x, added.y, 24533);
        final reach = maxDepth - 2 + noise ~/ 34;
        _fade(world, added, dx, dy, parcel.biome, neighbour, reach, base);
        _fade(world, previous, -dx, -dy, neighbour, parcel.biome, reach, base);
      }
    }
  }

  void _fade(
    Landscape world,
    Cell start,
    int dx,
    int dy,
    EnvironmentPreset source,
    EnvironmentPreset neighbour,
    int reach,
    EnvironmentPreset base,
  ) {
    for (var depth = 0; depth < reach; depth++) {
      final cell = Cell(start.x + dx * depth, start.y + dy * depth);
      if (!world.contains(cell) || (world.biomeAt(cell) ?? base) != source) {
        break;
      }
      final strength = (reach - depth) * 48 ~/ reach;
      final current = _fringe[cell];
      if (current == null || strength > current.strength) {
        _fringe[cell] = (
          source: source,
          neighbour: neighbour,
          strength: strength,
        );
      }
    }
  }
}
