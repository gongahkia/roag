import 'model.dart';

abstract final class BoundaryArt {
  static String crop(int r, int c) =>
      'boundary-r${r.toString().padLeft(2, '0')}-c${c.toString().padLeft(3, '0')}';
  static final sprites = {
    crop(0, 26),
    crop(0, 27),
    crop(0, 28),
    crop(0, 29),
    crop(0, 30),
    crop(0, 31),
    crop(0, 32),
    crop(0, 33),
    crop(0, 34),
    crop(0, 35),
    crop(1, 2),
    crop(1, 3),
    crop(1, 6),
    crop(1, 7),
    crop(1, 9),
    crop(1, 10),
    crop(1, 11),
    crop(1, 12),
    crop(2, 19),
    crop(2, 20),
    crop(2, 26),
    crop(2, 27),
    crop(5, 26),
    crop(5, 28),
    crop(5, 29),
    crop(40, 6),
    crop(40, 7),
    crop(40, 9),
  };
  static String frame(Landscape w, Cell c) {
    final n = variation(w.seed, c, 14771), p = w.at(c).place;
    final closed = w.closures.contains(Cell(c.x + 1, c.y));
    return switch (p) {
      Place.boundaryPanel => crop(0, 26 + n % 10),
      Place.stockade => crop(5, [26, 28, 29][n % 3]),
      Place.barFence => crop(40, [6, 7, 9][n % 3]),
      Place.boundaryTower => crop(2, [19, 20, 26, 27][n % 4]),
      Place.frontierGate => crop(1, closed ? [10, 12][n % 2] : [9, 11][n % 2]),
      Place.wideFrontierGate => crop(1, closed ? 6 : 2),
      _ => throw StateError('Not a boundary'),
    };
  }
}
