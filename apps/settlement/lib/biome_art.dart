import 'model.dart';

// presentation only: concrete terrain, seed streams and traversal stay authoritative.
abstract final class BiomeArt {
  static String crop(int row, int column) =>
      'region-r${row.toString().padLeft(2, '0')}-c${column.toString().padLeft(3, '0')}';
  static final sprites = {
    for (final c in [2, 9, 14, 17, 18, 19, 20]) crop(5, c),
    for (final c in [0, 1, 2, 3, 4, 5, 6, 7, 10, 14, 15, 17, 19]) crop(34, c),
    for (final c in [0, 2, 3, 4, 5]) crop(12, c),
  };
  static String? ground(Landscape world, Cell cell) {
    final lot = world.at(cell), biome = world.biomeAt(cell);
    final v = variation(world.seed, cell, 8621);
    if (lot.terrain == Terrain.rock) {
      if (biome == EnvironmentPreset.tundra) return crop(5, 18 + v % 2);
      return crop(5, [9, 14, 20][v % 3]);
    }
    if (lot.terrain == Terrain.ground && !lot.path) {
      if ([
        EnvironmentPreset.saltCoast,
        EnvironmentPreset.sunlands,
        EnvironmentPreset.tidalIsles,
      ].contains(biome)) {
        return crop(5, 2);
      }
      if (biome == EnvironmentPreset.highlands ||
          biome == EnvironmentPreset.frontier ||
          biome == EnvironmentPreset.emberlands) {
        return crop(5, 17);
      }
    }
    return null;
  }

  static (String, int)? river(Landscape world, Cell cell) {
    if (world.at(cell).terrain != Terrain.water ||
        world.oceanWater.contains(cell)) {
      return null;
    }
    var mask = 0;
    for (final (dx, dy, bit) in [
      (0, -1, 1),
      (1, 0, 2),
      (0, 1, 4),
      (-1, 0, 8),
    ]) {
      final n = Cell(cell.x + dx, cell.y + dy);
      if (world.contains(n) && world.at(n).terrain == Terrain.water) {
        mask |= bit;
      }
    }
    return switch (mask) {
      5 => (crop(12, 0), 0),
      10 => (crop(12, 0), 1),
      12 => (crop(12, 2), 0),
      9 => (crop(12, 3), 0),
      6 => (crop(12, 4), 0),
      3 => (crop(12, 5), 0),
      _ => null,
    };
  }

  static String overview(EnvironmentPreset biome, int variant) {
    final columns = switch (biome) {
      EnvironmentPreset.woodlands => const [0, 1],
      EnvironmentPreset.deepForest => const [4, 0],
      EnvironmentPreset.pineUplands || EnvironmentPreset.tundra => const [2, 3],
      EnvironmentPreset.highlands => const [14, 15, 17],
      EnvironmentPreset.caverns => const [17, 15],
      EnvironmentPreset.frontier => const [10, 7],
      EnvironmentPreset.saltCoast => const [19, 7],
      _ => const [5, 6, 7],
    };
    return crop(34, columns[variant % columns.length]);
  }
}
