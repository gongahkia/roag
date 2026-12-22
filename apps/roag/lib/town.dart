import 'dart:typed_data';

import 'terrain.dart';
import 'terrain_image.dart' show cellPixels;

/// The player's edits: storeys stacked on cells. Everything else is derived.
class Town {
  Town(this.terrain);

  final Terrain terrain;
  static const maxStoreys = 8;
  static const stiltLift = 5.0; // buildings in shallows stand on posts
  final storeys = <int, int>{}; // cell index -> 1..maxStoreys, insertion order
  // the same storeys as a grid: layouts read heights many thousand times.
  late final _heights = Uint8List(terrain.ground.length);
  final builtAt = <int, double>{}; // cell index -> game day it was first built
  double now = 0; // current game day, set by the game each frame
  int revision = 0;
  // trails people wore into lanes. Kept under buildings (and undo), but a
  // lane only shows on open land.
  final lanes = <int>{};

  /// a lane nobody walks grasses over (21e).
  bool removeLane(int i) {
    if (!lanes.remove(i)) return false;
    revision++;
    return true;
  }

  /// a worn trail becomes a lane. Returns whether anything changed.
  bool addLane(int i) {
    if (i < 0 || i >= terrain.ground.length || terrain.ground[i].water) {
      return false;
    }
    if (storeys.containsKey(i) || !lanes.add(i)) return false;
    revision++;
    return true;
  }

  /// game days since a cell was built (0 for open cells).
  double age(int i) => builtAt.containsKey(i) ? now - builtAt[i]! : 0;

  int heightAt(int x, int y) =>
      terrain.inside(x, y) ? _heights[terrain.index(x, y)] : 0;

  /// building is allowed on dry land and in still water: on stilts in the
  /// shallows, on stone in deep sea and lakes. Rivers and rock stay clear.
  bool buildable(int x, int y) {
    if (!terrain.inside(x, y)) return false;
    return switch (terrain.at(x, y)) {
      Ground.meadow ||
      Ground.forest ||
      Ground.beach ||
      Ground.wetland ||
      Ground.shallows ||
      Ground.deep ||
      Ground.lake => true,
      _ => false,
    };
  }

  double lift(int x, int y) => terrain.at(x, y).afloat ? stiltLift : 0;

  /// adds one storey (or a first block). Returns whether anything changed.
  bool raise(int x, int y) {
    if (!buildable(x, y)) return false;
    final i = terrain.index(x, y), h = storeys[i] ?? 0;
    if (h >= maxStoreys) return false;
    storeys[i] = _heights[i] = h + 1;
    if (h == 0) builtAt[i] = now;
    revision++;
    return true;
  }

  /// puts a cell back as it was: [h] storeys, first built on [built].
  void restore(int i, int h, double? built) {
    _heights[i] = h;
    if (h == 0) {
      storeys.remove(i);
      builtAt.remove(i);
    } else {
      storeys[i] = h;
      builtAt[i] = built!;
    }
    revision++;
  }

  /// removes the top storey. Returns whether anything changed.
  bool lower(int x, int y) {
    if (!terrain.inside(x, y)) return false;
    final i = terrain.index(x, y), h = storeys[i] ?? 0;
    if (h == 0) return false;
    _heights[i] = h - 1;
    if (h == 1) {
      storeys.remove(i);
      builtAt.remove(i);
    } else {
      storeys[i] = h - 1;
    }
    revision++;
    return true;
  }

  /// the frontmost thing drawn at a world point: a building (its roof level)
  /// or the ground (level 0). Null outside the map.
  ({int x, int y, int level})? pick(double wx, double wy) {
    final x = (wx / cellPixels).floor(), gy = (wy / cellPixels).floor();
    if (x < 0 || x >= terrain.width) return null;
    for (var y = gy + maxStoreys + 1; y >= gy; y--) {
      final h = heightAt(x, y);
      if (h == 0) continue;
      final l = lift(x, y);
      final top = (y - h) * cellPixels - l, bottom = (y + 1) * cellPixels - l;
      if (wy >= top && wy < bottom) return (x: x, y: y, level: h);
    }
    return terrain.inside(x, gy) ? (x: x, y: gy, level: 0) : null;
  }

  /// the cell whose roof (or ground, for level 0) lies under a world point.
  ({int x, int y})? cellOnPlane(double wx, double wy, int level) {
    final x = (wx / cellPixels).floor();
    final y = ((wy + level * cellPixels) / cellPixels).floor();
    return terrain.inside(x, y) ? (x: x, y: y) : null;
  }
}
