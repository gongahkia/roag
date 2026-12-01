import 'dart:typed_data';

import 'model.dart';

// derived seed data, shared by every biome and possible expansion order.
class ParcelFields {
  static const left = -LandParcel.maxWidth, top = -LandParcel.maxHeight;
  static const width = LandParcel.maxWidth * 2,
      height = LandParcel.maxHeight * 2;
  static const _span = 6, _decorationShift = 12;
  final int seed;
  final Uint16List _values;
  ParcelFields._(this.seed) : _values = Uint16List(width * height);
  int get bytes => _values.lengthInBytes;
  bool contains(int x, int y) =>
      x >= left && x < left + width && y >= top && y < top + height;
  int at(int x, int y, EnvironmentPreset biome) {
    final index = LandParcel.biomes.indexOf(biome);
    assert(index >= 0 && contains(x, y));
    final packed = _values[(y - top) * width + x - left];
    return ((packed >> (3 * index)) & 7) | ((packed >> _decorationShift) << 3);
  }

  static Terrain terrain(
    EnvironmentPreset biome,
    int elevation,
    int moisture,
    int temperature,
  ) {
    var result = Terrain.ground;
    if (biome == EnvironmentPreset.wetlands) {
      result = elevation < 33
          ? Terrain.water
          : moisture < 65
          ? Terrain.marsh
          : Terrain.ground;
    } else if (biome == EnvironmentPreset.tundra) {
      result = elevation > 69 && temperature < 65
          ? Terrain.rock
          : moisture < 37
          ? Terrain.marsh
          : Terrain.ground;
    } else if (elevation > 77) {
      result = Terrain.rock;
    }
    final forest = biome == EnvironmentPreset.woodlands
        ? 66
        : biome == EnvironmentPreset.plains
        ? 20
        : 8;
    return result == Terrain.ground && moisture < forest
        ? Terrain.forest
        : result;
  }

  static int field(int seed, int x, int y, int domain) {
    final gx = (x / _span).floor(), gy = (y / _span).floor();
    int sample(int a, int b) => variation(seed, Cell(a, b), domain) % 100;
    return _blend(
      sample(gx, gy),
      sample(gx + 1, gy),
      sample(gx, gy + 1),
      sample(gx + 1, gy + 1),
      x - gx * _span,
      y - gy * _span,
    );
  }

  static int _blend(int a, int b, int c, int d, int x, int y) =>
      (a * (_span - x) * (_span - y) +
          b * x * (_span - y) +
          c * (_span - x) * y +
          d * x * y) ~/
      (_span * _span);

  static Future<ParcelFields> prepare(
    int seed, {
    void Function(double)? progress,
  }) async {
    assert(LandParcel.biomes.length == 4 && Terrain.values.length <= 8);
    final result = ParcelFields._(seed);
    final firstX = (left / _span).floor(), firstY = (top / _span).floor();
    final columns = ((left + width - 1) / _span).floor() - firstX + 2;
    final rows = ((top + height - 1) / _span).floor() - firstY + 2;
    Uint8List lattice(int domain) => Uint8List.fromList([
      for (var y = firstY; y < firstY + rows; y++)
        for (var x = firstX; x < firstX + columns; x++)
          variation(seed, Cell(x, y), domain) % 100,
    ]);
    final elevations = lattice(9011),
        moistures = lattice(9029),
        temperatures = lattice(9041);
    for (var y = top; y < top + height; y++) {
      final gy = (y / _span).floor(), fy = y - gy * _span;
      for (var x = left; x < left + width; x++) {
        final gx = (x / _span).floor(), fx = x - gx * _span;
        final i = (gy - firstY) * columns + gx - firstX;
        int sample(Uint8List values) => _blend(
          values[i],
          values[i + 1],
          values[i + columns],
          values[i + columns + 1],
          fx,
          fy,
        );
        final elevation = sample(elevations),
            moisture = sample(moistures),
            temperature = sample(temperatures);
        final cell = Cell(x, y);
        // Four terrain values occupy three bits each. Grass and seam flags
        // are shared by all four biomes.
        var packed =
            ((variation(seed, cell, 9067) % 2) |
                ((variation(seed, cell, 9059) % 2) << 1)) <<
            _decorationShift;
        for (var biome = 0; biome < LandParcel.biomes.length; biome++) {
          final type = terrain(
            LandParcel.biomes[biome],
            elevation,
            moisture,
            temperature,
          );
          packed |= type.index << (3 * biome);
        }
        result._values[(y - top) * width + x - left] = packed;
      }
      if ((y - top + 1) % 8 == 0 || y == top + height - 1) {
        progress?.call((y - top + 1) / height);
        await Future<void>.delayed(Duration.zero);
      }
    }
    return result;
  }
}
