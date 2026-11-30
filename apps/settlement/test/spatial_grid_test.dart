import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/spatial_grid.dart';

void main() {
  test('spatial queries match original order and exact boundaries with negative/coincident positions', () {
    final grid = SpatialGrid<int>();
    final points = [
      for (var i = 0; i < 2000; i++)
        Offset(
          (i * 37 % 1800 - 800).toDouble(),
          (i * 29 % 1500 - 700).toDouble(),
        ),
      Offset.zero,
      Offset.zero,
    ];
    for (var i = 0; i < points.length; i++) {
      grid.add(i, points[i]);
    }
    for (final area in [
      const Rect.fromLTWH(-96, -96, 192, 192),
      const Rect.fromLTWH(0, 0, 96, 96),
      const Rect.fromLTWH(-1000, -1000, 3000, 3000),
      Rect.zero,
    ]) {
      expect(grid.query(area), [
        for (var i = 0; i < points.length; i++)
          if (area.contains(points[i])) i,
      ]);
    }
    grid.examined = 0;
    grid.query(const Rect.fromLTWH(0, 0, 48, 48)).toList();
    expect(grid.examined, lessThan(points.length ~/ 10));
    grid.clear();
    expect(grid.query(const Rect.fromLTWH(-1000, -1000, 3000, 3000)), isEmpty);
  });
}
