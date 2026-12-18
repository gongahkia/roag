import 'dart:ui';

/// Placeholder meadow for milestone 0; milestone 1 replaces it with seeded terrain.
class Meadow {
  Meadow(this.seed, {this.width = 64, this.height = 48}) {
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final h = hash(x, y);
        if (h % 23 == 0) {
          props[(x, y)] = trees[h ~/ 23 % trees.length];
        } else if (h % 11 == 0) {
          props[(x, y)] = flowers[h ~/ 11 % flowers.length];
        }
      }
    }
  }

  final int seed, width, height;
  final props = <(int, int), String>{};

  static const trees = ['oak', 'spruce', 'habitat-tree', 'habitat-bent-tree'];
  static const flowers = [
    'habitat-red-flower',
    'habitat-violet-flower',
    'habitat-leafy-flower',
    'habitat-grass-a',
    'habitat-grass-b',
    'habitat-wild-grass',
  ];

  /// stable 31-bit hash of a cell for this seed.
  int hash(int x, int y) {
    var h = seed * 374761393 + x * 668265263 + y * 2246822519;
    h = (h ^ (h >> 13)) * 1274126177;
    return (h ^ (h >> 16)) & 0x7fffffff;
  }

  /// gentle per-cell shade of meadow green.
  Color ground(int x, int y) {
    final v = hash(x, y) % 5;
    return Color.fromARGB(255, 0x5d + v * 2, 0x8a + v * 3, 0x4c + v);
  }
}
