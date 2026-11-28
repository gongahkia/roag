import 'model.dart';

abstract final class MineArt {
  static String crop(int row, int col) =>
      'mine-r${row.toString().padLeft(2, '0')}-c${col.toString().padLeft(3, '0')}';
  static final sprites = {
    for (var c = 52; c <= 69; c++) crop(2, c),
    for (var c = 0; c < 4; c++) crop(13, c),
    for (var c = 11; c <= 15; c++) crop(0, c),
    for (final c in [4, 5, 6, 7, 10, 11]) crop(5, c),
    crop(1, 54),
  };
  static int mask(Landscape world, Cell cell) {
    var mask = 0;
    for (final (dx, dy, bit) in [
      (0, -1, 1),
      (1, 0, 2),
      (0, 1, 4),
      (-1, 0, 8),
    ]) {
      final n = Cell(cell.x + dx, cell.y + dy);
      if (world.contains(n) &&
          world.at(n).path &&
          world.at(n).road == RoadKind.mineTrack) {
        mask |= bit;
      }
    }
    return mask;
  }

  static String track(Landscape world, Cell cell) {
    return crop(
      2,
      const {
        0: 53,
        1: 56,
        2: 55,
        3: 61,
        4: 54,
        5: 53,
        6: 60,
        7: 65,
        8: 57,
        9: 59,
        10: 52,
        11: 66,
        12: 58,
        13: 64,
        14: 63,
        15: 62,
      }[mask(world, cell)]!,
    );
  }

  static String floor(Cell c) =>
      crop(5, const [4, 5, 6, 7, 10, 11][(c.x + c.y * 3) % 6]);
  static String wall(Cell c) => crop(0, 11 + (c.x + c.y) % 5);
}
