import 'dart:ui';

import 'model.dart';
import 'rules.dart';
import 'spatial_grid.dart';

class RoadTravel {
  final _wear = <Cell, int>{};
  final _worn = SpatialGrid<Cell>();
  final _lanterns = SpatialGrid<Cell>();
  final _lit = <Cell>{};
  Landscape? _lightWorld;
  int wearRevision = 0;

  static bool _dirt(Landscape world, Cell cell) {
    if (!world.contains(cell)) return false;
    final lot = world.at(cell);
    return lot.path && lot.bridge == null && lot.road == RoadKind.dirt;
  }

  bool get hasWear => _wear.isNotEmpty;
  bool worn(Cell cell) => _wear[cell] == Rules.wornRoadTrips;
  Iterable<Cell> wornIn(Rect area) => _worn.query(area);

  void traverse(Landscape world, Cell cell) {
    if (worn(cell) || !_dirt(world, cell)) return;
    final trips = (_wear[cell] ?? 0) + 1;
    _wear[cell] = trips;
    if (trips == Rules.wornRoadTrips) {
      _worn.add(cell, _center(cell));
      wearRevision++;
    }
  }

  void reconcile(Landscape world, {required bool reset}) {
    if (reset) _wear.clear();
    final previous = _wear.length;
    _wear.removeWhere((cell, _) => !_dirt(world, cell));
    if (reset || previous != _wear.length) _indexWear();
  }

  void _indexWear() {
    _worn.clear();
    for (final cell in _wear.keys.where(worn)) {
      _worn.add(cell, _center(cell));
    }
    wearRevision++;
  }

  static Offset _center(Cell cell) =>
      Offset(cell.x * 12.0 + 6, cell.y * 12.0 + 6);

  void _indexLights(Landscape world) {
    if (identical(_lightWorld, world)) return;
    _lightWorld = world;
    _lanterns.clear();
    _lit.clear();
    const radius = Rules.roadLanternRadius;
    for (final entry in world.placesByKind[Place.roadLantern] ?? const []) {
      final cell = entry.value;
      _lanterns.add(cell, _center(cell));
      for (var dx = -radius; dx <= radius; dx++) {
        final reach = radius - dx.abs();
        for (var dy = -reach; dy <= reach; dy++) {
          _lit.add(Cell(cell.x + dx, cell.y + dy));
        }
      }
    }
  }

  bool lit(Landscape world, Cell cell) {
    _indexLights(world);
    return _lit.contains(cell);
  }

  Iterable<Cell> lanternsIn(Landscape world, Rect area) {
    _indexLights(world);
    return _lanterns.query(area);
  }

  List<List<int>> toJson() => [
    for (final entry in _wear.entries) [entry.key.x, entry.key.y, entry.value],
  ];

  void restore(Landscape world, Object? value) {
    if (value == null) return;
    const error = FormatException('Invalid road wear.');
    if (value is! List || value.length > world.lots.length) throw error;
    for (final row in value) {
      if (row is! List ||
          row.length != 3 ||
          row[0] is! int ||
          row[1] is! int ||
          row[2] is! int) {
        throw error;
      }
      final cell = Cell(row[0] as int, row[1] as int);
      final trips = row[2] as int;
      if (!_dirt(world, cell) ||
          _wear.containsKey(cell) ||
          trips < 1 ||
          trips > Rules.wornRoadTrips) {
        throw error;
      }
      _wear[cell] = trips;
    }
    _indexWear();
  }
}
