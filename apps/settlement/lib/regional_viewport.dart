import 'dart:math' as math;
import 'dart:ui';

import 'model.dart';
import 'settlement_land.dart';

const regionalTileSize = 12.0;

Rect _pixels(math.Rectangle<int> area) => Rect.fromLTWH(
  area.left * regionalTileSize,
  area.top * regionalTileSize,
  area.width * regionalTileSize,
  area.height * regionalTileSize,
);

Rect landscapeBounds(Landscape world) => _pixels(landBounds(world));

/// Only settlements with a shared edge, directly or by way of other towns,
/// are part of this camera's playable area.
class RegionalViewport {
  RegionalViewport(this.land, Set<String> group)
    : origins = {
        for (final id in group)
          id: Offset(
            land.origins[id]!.x * regionalTileSize,
            land.origins[id]!.y * regionalTileSize,
          ),
      },
      bounds = {for (final id in group) id: _pixels(land.bounds[id]!)};

  final SettlementLand land;
  final Map<String, Offset> origins;
  final Map<String, Rect> bounds;
  late final Rect extent = bounds.values.reduce((a, b) => a.expandToInclude(b));

  String? townAt(Offset position) =>
      bounds.entries.where((e) => e.value.contains(position)).firstOrNull?.key;

  Offset nearestLand(Offset position) {
    if (townAt(position) != null) return position;
    return bounds.values
        .map(
          (area) => Offset(
            position.dx.clamp(area.left, area.right - .001),
            position.dy.clamp(area.top, area.bottom - .001),
          ),
        )
        .reduce(
          (a, b) =>
              (a - position).distanceSquared <= (b - position).distanceSquared
              ? a
              : b,
        );
  }

  List<Offset> crossings(String from, String to) => [
    for (final (x, y) in land.crossings(from, to))
      Offset(x * regionalTileSize, y * regionalTileSize),
  ];
}
