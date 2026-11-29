import 'model.dart';

abstract final class WaterArt {
  static String crop(int r, int c) =>
      'water-r${r.toString().padLeft(2, '0')}-c${c.toString().padLeft(3, '0')}';
  static final sprites = {
    for (var c = 2; c <= 20; c++) crop(6, c),
    for (var c = 0; c < 3; c++) crop(7, c),
    for (var c = 0; c < 8; c++) crop(32, c),
  };
  static String trough(Landscape w, Cell p) {
    bool at(int x, int y) =>
        w.contains(Cell(x, y)) &&
        [Place.trough, Place.cistern].contains(w.at(Cell(x, y)).place);
    final u = at(p.x, p.y - 1),
        d = at(p.x, p.y + 1),
        l = at(p.x - 1, p.y),
        r = at(p.x + 1, p.y);
    return crop(
      32,
      u && d
          ? 1
          : l && r
          ? 4
          : u
          ? 2
          : d
          ? 0
          : l
          ? 5
          : r
          ? 3
          : 4,
    );
  }

  static String? surface(Landscape w, Cell p) {
    final lot = w.at(p), v = variation(w.seed, p, 9134), biome = w.biomeAt(p);
    if (lot.terrain == Terrain.water && !w.oceanWater.contains(p)) {
      return crop(6, 15 + v % 2);
    }
    if (lot.terrain == Terrain.marsh) return crop(6, 17 + v % 2);
    if (lot.terrain == Terrain.forest ||
        lot.terrain == Terrain.ground &&
            biome == EnvironmentPreset.deepForest) {
      return crop(6, 19 + v % 2);
    }
    if (lot.terrain == Terrain.ground &&
        [
          EnvironmentPreset.highlands,
          EnvironmentPreset.frontier,
        ].contains(biome)) {
      return crop(7, v % 3);
    }
    return null;
  }
}
