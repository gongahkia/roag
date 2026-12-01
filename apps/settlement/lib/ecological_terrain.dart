import 'dart:math' as math;
import 'dart:typed_data';

import 'model.dart';

// Coarse scalar fields are derived, small enough to keep ready for every town.
class TerrainFields {
  final int seed;
  final _SampleGrid _uplands, _hills, _detail, _rain, _warmth, _valley;

  TerrainFields(this.seed)
    : _uplands = _SampleGrid(seed, 37, 15191),
      _hills = _SampleGrid(seed, 16, 27077),
      _detail = _SampleGrid(seed, 6, 30323),
      _rain = _SampleGrid(seed, 28, 41843),
      _warmth = _SampleGrid(seed, 51, 49253),
      _valley = _SampleGrid(seed, 24, 51263);

  int get bytes =>
      _uplands.bytes +
      _hills.bytes +
      _detail.bytes +
      _rain.bytes +
      _warmth.bytes +
      _valley.bytes;

  int elevation(int x, int y) =>
      (_uplands.at(x, y) * 4 + _hills.at(x, y) * 3 + _detail.at(x, y)) ~/ 8;

  // The main channel follows a seeded valley. Consecutive spans overlap
  // across rows and parcel cuts, including at negative world coordinates.
  int channel(int y) => 14 + _valley.at(0, y) ~/ 7;
  int channelWidth(int y) => 2 + _rain.at(0, y) ~/ 57;
  int channelDistance(Cell c) {
    final left = channel(c.y), right = left + channelWidth(c.y) - 1;
    return math.max(0, math.max(left - c.x, c.x - right));
  }

  bool hasChannel(EnvironmentPreset biome) =>
      biome == EnvironmentPreset.river ||
      biome == EnvironmentPreset.wetlands ||
      biome == EnvironmentPreset.frontier;

  int clearingRow(int x) => 14 + _valley.at(x, 31) ~/ 34;

  ({int elevation, int exposure, int moisture, int warmth}) sample(
    Cell c, {
    int waterDistance = 6,
  }) {
    final relief = elevation(c.x, c.y);
    final valley = math.max(0, 6 - waterDistance);
    final h = math.max(0, relief - valley * 2);
    final exposed = math.max(
      (elevation(c.x + 2, c.y) - elevation(c.x - 2, c.y)).abs(),
      (elevation(c.x, c.y + 2) - elevation(c.x, c.y - 2)).abs(),
    );
    final rainShadow = math.max(0, elevation(c.x - 6, c.y) - relief) ~/ 4;
    final moisture =
        (_rain.at(c.x, c.y) * 3 + _detail.at(c.x, c.y)) ~/ 4 +
        (50 - h) ~/ 2 +
        valley * 3 -
        rainShadow;
    final warmth = 58 + _warmth.at(c.x, c.y) ~/ 3 + c.y ~/ 5 - h ~/ 3;
    return (
      elevation: h,
      exposure: exposed,
      moisture: moisture.clamp(0, 100),
      warmth: warmth.clamp(0, 100),
    );
  }

  Terrain terrain(Cell c, EnvironmentPreset biome, {int waterDistance = 6}) {
    final s = sample(c, waterDistance: waterDistance);
    final (trees, wet, rock) = switch (biome) {
      EnvironmentPreset.woodlands => (46, 79, 82),
      EnvironmentPreset.deepForest => (32, 83, 88),
      EnvironmentPreset.pineUplands => (45, 84, 66),
      EnvironmentPreset.highlands || EnvironmentPreset.frontier => (57, 77, 61),
      EnvironmentPreset.river => (62, 68, 84),
      EnvironmentPreset.wetlands || EnvironmentPreset.saltCoast => (66, 57, 88),
      EnvironmentPreset.tundra => (79, 63, 70),
      _ => (68, 76, 85),
    };
    if (waterDistance == 0 ||
        biome == EnvironmentPreset.wetlands &&
            s.elevation < 43 &&
            s.moisture >= 63 &&
            s.exposure < 13) {
      return Terrain.water;
    }
    if (s.elevation + s.exposure ~/ 2 > rock) return Terrain.rock;
    if (s.moisture >= wet && s.elevation < 54 && s.exposure < 13) {
      return Terrain.marsh;
    }
    final treeline = biome == EnvironmentPreset.tundra ? 66 : 43;
    if (s.moisture >= trees &&
        s.warmth >= treeline &&
        s.exposure < 19 &&
        s.elevation < rock - 4) {
      return Terrain.forest;
    }
    return Terrain.ground;
  }
}

class _SampleGrid {
  // The legal expansion limit, plus room for slope samples beyond the edges.
  static const _extent = LandParcel.maxWidth + 8;
  final int span, _first, _size;
  final Uint8List _samples;
  final Uint16List _weights;
  int get bytes => _samples.lengthInBytes + _weights.lengthInBytes;

  _SampleGrid(int seed, this.span, int domain)
    : _first = (-_extent / span).floor(),
      _size = 2 * (_extent / span).ceil() + 2,
      _weights = Uint16List.fromList([
        for (var i = 0; i < span; i++)
          i * i * (3 * span - 2 * i) * 256 ~/ (span * span * span),
      ]),
      _samples = Uint8List.fromList([
        for (
          var y = (-_extent / span).floor();
          y <= (_extent / span).ceil() + 1;
          y++
        )
          for (
            var x = (-_extent / span).floor();
            x <= (_extent / span).ceil() + 1;
            x++
          )
            _sample(seed, x, y, domain),
      ]);

  static int _sample(int seed, int x, int y, int domain) {
    var n = (seed + x * 89513 + y * 151121 + domain * 109) % 2147483647;
    n = n * 48271 % 2147483647;
    n ^= n >> 13;
    return n * 32749 % 2147483647 % 101;
  }

  static int _mix(int a, int b, int t) => (a * (256 - t) + b * t + 128) >> 8;

  int at(int x, int y) {
    final gx = (x / span).floor(), gy = (y / span).floor();
    final i = (gy - _first) * _size + gx - _first;
    final tx = _weights[x - gx * span], ty = _weights[y - gy * span];
    return _mix(
      _mix(_samples[i], _samples[i + 1], tx),
      _mix(_samples[i + _size], _samples[i + _size + 1], tx),
      ty,
    );
  }
}

abstract final class EcologicalTerrain {
  static Landscape starting(Landscape legacy) {
    final info = legacy.generation!, biome = info.preset;
    final fields = TerrainFields(legacy.seed);
    return Landscape(
      legacy.seed,
      legacy.width,
      legacy.height,
      [for (final c in legacy.cells) _startLot(legacy, fields, biome, c)],
      nextCottageId: legacy.nextCottageId,
      villageRoots: legacy.villageRoots,
      generation: GenerationInfo(
        info.seedText,
        biome,
        info.environmentVariant,
        version: GenerationInfo.ecologicalVersion,
      ),
    );
  }

  static Lot _startLot(
    Landscape legacy,
    TerrainFields fields,
    EnvironmentPreset biome,
    Cell c,
  ) {
    final old = legacy.at(c);
    if (biome.newFrontier ||
        biome == EnvironmentPreset.caverns ||
        c.x <= 10 && c.y >= 11 && c.y <= 19) {
      return old;
    }
    if (biome.hasLandscapeVariant) {
      return _refineLandmark(legacy, fields, biome, c, old);
    }
    final coast = biome == EnvironmentPreset.saltCoast;
    if (coast && old.terrain == Terrain.water) return old;
    final river = fields.hasChannel(biome);
    final distance = river ? fields.channelDistance(c) : 6;
    final alongLane = (c.y - fields.clearingRow(c.x)).abs() <= 1;
    final bridgehead = river && (c.y - 15).abs() <= 1 && distance <= 4;
    final terrain = distance == 0
        ? Terrain.water
        : alongLane || bridgehead
        ? Terrain.ground
        : coast && old.terrain == Terrain.marsh
        ? Terrain.marsh
        : fields.terrain(c, biome, waterDistance: distance);
    return _lot(legacy.seed, c, terrain);
  }

  static Lot _refineLandmark(
    Landscape world,
    TerrainFields fields,
    EnvironmentPreset biome,
    Cell c,
    Lot old,
  ) {
    if (old.terrain == Terrain.forest &&
        biome == EnvironmentPreset.honeywoodGlades) {
      if (c.y != 15 && fields.sample(c).moisture < 34) {
        return _lot(world.seed, c, Terrain.ground);
      }
    }
    if (old.terrain != Terrain.ground || (c.y - 15).abs() <= 2) return old;
    if (biome == EnvironmentPreset.chalkHollows ||
        biome == EnvironmentPreset.braidedRiver ||
        biome == EnvironmentPreset.paintedBadlands) {
      final besideWater = c.neighbours.any(
        (n) => world.contains(n) && world.at(n).terrain == Terrain.water,
      );
      if (besideWater && fields.sample(c, waterDistance: 1).moisture >= 63) {
        return _lot(world.seed, c, Terrain.marsh);
      }
    }
    if (biome == EnvironmentPreset.graniteFjord && c.y >= 25 ||
        biome == EnvironmentPreset.honeywoodGlades && c.x >= 11 && c.x < 32) {
      return old;
    }
    final s = fields.sample(c);
    if (s.moisture > 70 && s.warmth > 53 && s.exposure < 11) {
      return _lot(world.seed, c, Terrain.forest);
    }
    return old;
  }

  static List<Lot> parcel(
    Landscape world,
    LandParcel area,
    TerrainFields fields,
  ) {
    final horizontal = area.direction.horizontal;
    final length = horizontal ? area.height : area.width;
    final start = horizontal ? area.top : area.start;
    final edge = switch (area.direction) {
      LandDirection.east => world.right - 1,
      LandDirection.west => world.left,
      LandDirection.south => world.bottom - 1,
      LandDirection.north => world.top,
    };
    Cell onEdge(int n) => horizontal ? Cell(edge, n) : Cell(n, edge);
    final startingBiome = world.generation!.preset;
    final channel = !horizontal && fields.hasChannel(startingBiome);
    final seaLanes =
        area.direction == LandDirection.north &&
            (startingBiome == EnvironmentPreset.saltCoast ||
                startingBiome == EnvironmentPreset.graniteFjord ||
                startingBiome == EnvironmentPreset.tidalIsles)
        ? _seaLanes(world, start, length, onEdge)
        : const <int>{};
    final centre = start + length ~/ 2;
    var approach = centre;
    // Keep an approach on existing dry land, including beside a channel.
    for (var offset = 0; offset < length; offset++) {
      final left = centre - offset, right = centre + offset;
      if (left >= start && world.at(onEdge(left)).terrain.roadAllowed) {
        approach = left;
        break;
      }
      if (right < start + length &&
          world.at(onEdge(right)).terrain.roadAllowed) {
        approach = right;
        break;
      }
    }
    return [
      for (var y = area.top; y < area.bottom; y++)
        for (var x = area.start; x < area.right; x++)
          _parcelLot(
            world,
            area,
            fields,
            Cell(x, y),
            onEdge(horizontal ? y : x),
            channel,
            seaLanes,
            approach,
          ),
    ];
  }

  static Set<int> _seaLanes(
    Landscape world,
    int start,
    int length,
    Cell Function(int) onEdge,
  ) {
    final result = <int>{};
    var runStart = start;
    for (var i = start; i <= start + length; i++) {
      if (i < start + length && world.oceanWater.contains(onEdge(i))) continue;
      final width = i - runStart;
      // A broad coast opens into water and headlands. A narrow mouth stays open.
      final shore = width > 12 ? width ~/ 4 : 0;
      for (var x = runStart + shore; x < i - shore; x++) {
        result.add(x);
      }
      runStart = i + 1;
    }
    return result;
  }

  static Lot _parcelLot(
    Landscape world,
    LandParcel area,
    TerrainFields fields,
    Cell c,
    Cell boundary,
    bool channel,
    Set<int> seaLanes,
    int approach,
  ) {
    final horizontal = area.direction.horizontal;
    final along = horizontal ? c.y : c.x;
    if (seaLanes.contains(along)) return _lot(world.seed, c, Terrain.water);
    final depth = (c.x - boundary.x).abs() + (c.y - boundary.y).abs() - 1;
    final old = world.at(boundary).terrain;
    final distance = channel
        ? fields.channelDistance(c)
        : old == Terrain.water
        ? depth + 1
        : 6;
    if (channel && distance == 0) return _lot(world.seed, c, Terrain.water);
    if (depth == 0) return _lot(world.seed, c, old);
    if ((along - approach).abs() <= 1) {
      return _lot(world.seed, c, Terrain.ground);
    }

    final next = fields.terrain(c, area.biome, waterDistance: distance);
    final previous = world.biomeAt(boundary);
    if (previous == area.biome || depth >= 5) return _lot(world.seed, c, next);

    final s = fields.sample(c, waterDistance: distance);
    final roll = (variation(world.seed, c, 50321) >> 10) % 100;
    final keepEdge = roll < (5 - depth) * 17;
    final terrain = switch (old) {
      Terrain.water when depth <= 2 && s.elevation < 48 =>
        depth == 1 && s.moisture >= 67 ? Terrain.water : Terrain.marsh,
      Terrain.marsh
          when keepEdge && s.elevation < 57 && next == Terrain.ground =>
        Terrain.marsh,
      Terrain.forest
          when keepEdge && next == Terrain.ground && s.moisture > 48 =>
        Terrain.forest,
      Terrain.rock when keepEdge && next == Terrain.ground && s.exposure > 11 =>
        Terrain.rock,
      _ => next,
    };
    return _lot(world.seed, c, terrain);
  }

  static Lot _lot(int seed, Cell c, Terrain terrain) => Lot(
    grass: (variation(seed, c, 9067) >> 8) & 1,
    terrain: terrain,
    scenery: terrain == Terrain.forest ? Scenery.oak : Scenery.none,
  );
}
