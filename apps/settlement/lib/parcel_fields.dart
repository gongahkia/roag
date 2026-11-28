import 'dart:typed_data';

import 'model.dart';

// derived seed data, shared by every biome and possible expansion order.
class ParcelFields {
  static const left = -LandParcel.maxWidth, top = -LandParcel.maxHeight;
  static const width = LandParcel.maxWidth * 2,
      height = LandParcel.maxHeight * 2;
  final int seed;
  final Uint8List _values;
  ParcelFields._(this.seed) : _values = Uint8List(width * height * 4);
  int get bytes => _values.lengthInBytes;
  bool contains(int x, int y) =>
      x >= left && x < left + width && y >= top && y < top + height;
  int at(int x, int y, EnvironmentPreset biome) =>
      _values[((y - top) * width + x - left) * 4 +
          LandParcel.biomes.indexOf(biome)];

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
    const size = 6;
    final gx = (x / size).floor(), gy = (y / size).floor();
    final fx = x - gx * size, fy = y - gy * size;
    int sample(int a, int b) => variation(seed, Cell(a, b), domain) % 100;
    return (sample(gx, gy) * (size - fx) * (size - fy) +
            sample(gx + 1, gy) * fx * (size - fy) +
            sample(gx, gy + 1) * (size - fx) * fy +
            sample(gx + 1, gy + 1) * fx * fy) ~/
        (size * size);
  }

  static Future<ParcelFields> prepare(
    int seed, {
    void Function(double)? progress,
  }) async {
    final result = ParcelFields._(seed);
    for (var y = top; y < top + height; y++) {
      for (var x = left; x < left + width; x++) {
        final i = ((y - top) * width + x - left) * 4;
        final elevation = field(seed, x, y, 9011),
            moisture = field(seed, x, y, 9029),
            temperature = field(seed, x, y, 9041);
        final cell = Cell(x, y);
        final decoration =
            ((variation(seed, cell, 9067) % 2) << 3) |
            ((variation(seed, cell, 9059) % 2) << 4);
        for (var biome = 0; biome < LandParcel.biomes.length; biome++) {
          result._values[i + biome] =
              terrain(
                LandParcel.biomes[biome],
                elevation,
                moisture,
                temperature,
              ).index |
              decoration;
        }
      }
      if ((y - top + 1) % 8 == 0 || y == top + height - 1) {
        progress?.call((y - top + 1) / height);
        await Future<void>.delayed(Duration.zero);
      }
    }
    return result;
  }
}
