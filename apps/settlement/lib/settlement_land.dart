import 'dart:math';

import 'model.dart';
import 'region_geometry.dart';

Rectangle<int> landBounds(Landscape world, [Cell origin = const Cell(0, 0)]) =>
    Rectangle(
      origin.x + world.left,
      origin.y + world.top,
      world.width,
      world.height,
    );

/// Surveyed origins stay fixed as individual settlements expand.
class SettlementLand {
  SettlementLand(this.origins, Map<String, Landscape> worlds)
    : bounds = {
        for (final entry in worlds.entries)
          if (origins.containsKey(entry.key))
            entry.key: landBounds(entry.value, origins[entry.key]!),
      } {
    for (final a in bounds.keys) {
      neighbours[a] = {
        for (final b in bounds.keys)
          if (a != b && sharedEdge(bounds[a]!, bounds[b]!) != null) b,
      };
    }
  }

  final Map<String, Cell> origins;
  final Map<String, Rectangle<int>> bounds;
  final neighbours = <String, Set<String>>{};

  bool matchesBounds(String id, Landscape world) {
    final origin = origins[id], area = bounds[id];
    return origin != null &&
        area != null &&
        area.left == origin.x + world.left &&
        area.top == origin.y + world.top &&
        area.width == world.width &&
        area.height == world.height;
  }

  static bool spansOverlap(int a, int b, int c, int d) => a < d && c < b;

  static (double, double)? sharedEdge(Rectangle<int> a, Rectangle<int> b) {
    if ((a.right == b.left || b.right == a.left) &&
        spansOverlap(a.top, a.bottom, b.top, b.bottom)) {
      return (
        max(a.left, b.left).toDouble(),
        (max(a.top, b.top) + min(a.bottom, b.bottom)) / 2,
      );
    }
    if ((a.bottom == b.top || b.bottom == a.top) &&
        spansOverlap(a.left, a.right, b.left, b.right)) {
      return (
        (max(a.left, b.left) + min(a.right, b.right)) / 2,
        max(a.top, b.top).toDouble(),
      );
    }
    return null;
  }

  Set<String> group(String id) {
    final reached = {id};
    final frontier = [id];
    for (var i = 0; i < frontier.length; i++) {
      frontier.addAll((neighbours[frontier[i]] ?? {}).where(reached.add));
    }
    return reached;
  }

  List<(double, double)> crossings(String from, String to) {
    final previous = <String, String?>{from: null};
    final frontier = [from];
    for (var i = 0; i < frontier.length && !previous.containsKey(to); i++) {
      final here = frontier[i];
      for (final next in neighbours[here]!) {
        if (previous.containsKey(next)) continue;
        previous[next] = here;
        frontier.add(next);
      }
    }
    final result = <(double, double)>[];
    var at = to;
    while (true) {
      final before = previous[at];
      if (before == null) break;
      result.add(sharedEdge(bounds[before]!, bounds[at]!)!);
      at = before;
    }
    return result.reversed.toList();
  }

  bool canExtend(String id, Landscape world, LandDirection direction) {
    final origin = origins[id];
    if (origin == null) return true;
    final parcel = world.adjoining(direction, EnvironmentPreset.plains);
    final next = Rectangle(
      parcel.start + origin.x,
      parcel.top + origin.y,
      parcel.width,
      parcel.height,
    );
    return bounds.entries.every(
      (entry) => entry.key == id || !overlaps(next, entry.value),
    );
  }

  static bool overlaps(Rectangle<int> a, Rectangle<int> b) =>
      spansOverlap(a.left, a.right, b.left, b.right) &&
      spansOverlap(a.top, a.bottom, b.top, b.bottom);

  LandDirection? towards(String from, String to, Landscape world) {
    final a = bounds[from], b = bounds[to];
    if (a == null || b == null || from == to) return null;
    final candidates = [
      if (spansOverlap(a.top, a.bottom, b.top, b.bottom)) ...[
        (LandDirection.east, b.left - a.right),
        (LandDirection.west, a.left - b.right),
      ],
      if (spansOverlap(a.left, a.right, b.left, b.right)) ...[
        (LandDirection.south, b.top - a.bottom),
        (LandDirection.north, a.top - b.bottom),
      ],
    ];
    for (final (direction, gap) in candidates) {
      if (gap > 0 &&
          gap % LandParcel.span == 0 &&
          (direction.horizontal
              ? world.width + gap <= LandParcel.maxWidth
              : world.height + gap <= LandParcel.maxHeight) &&
          canExtend(from, world, direction)) {
        return direction;
      }
    }
    return null;
  }

  static Cell locate(
    RegionalGeography geography,
    String id,
    Landscape world,
    Map<String, Rectangle<int>> occupied,
  ) {
    if (occupied.isEmpty) return const Cell(0, 0);
    final site = geography.site(id);
    int distance(String other) {
      final neighbour = geography.site(other);
      final dx = site.x - neighbour.x, dy = site.y - neighbour.y;
      return dx * dx + dy * dy;
    }

    final parent = occupied.keys.reduce(
      (a, b) => distance(a) <= distance(b) ? a : b,
    );
    final other = geography.site(parent), anchor = occupied[parent]!;
    final dx = site.x - other.x, dy = site.y - other.y;
    final local = landBounds(world);
    final horizontal = dx.abs() >= dy.abs();
    final outward = horizontal ? dx >= 0 : dy >= 0;
    final gap = LandParcel.span;
    int left = horizontal
        ? (outward ? anchor.right + gap : anchor.left - gap - local.width)
        : (anchor.left + anchor.right - local.width) ~/ 2 +
              (dx.sign.toInt() * min<int>(8, anchor.width ~/ 4));
    int top = horizontal
        ? (anchor.top + anchor.bottom - local.height) ~/ 2 +
              (dy.sign.toInt() * min<int>(8, anchor.height ~/ 4))
        : (outward ? anchor.bottom + gap : anchor.top - gap - local.height);
    while (true) {
      final area = Rectangle(left, top, local.width, local.height);
      final blocked = occupied.values
          .where(
            (rect) => overlaps(
              area,
              Rectangle(
                rect.left - gap,
                rect.top - gap,
                rect.width + 2 * gap,
                rect.height + 2 * gap,
              ),
            ),
          )
          .firstOrNull;
      if (blocked == null) return Cell(left - local.left, top - local.top);
      if (horizontal) {
        left = outward ? blocked.right + gap : blocked.left - gap - local.width;
      } else {
        top = outward ? blocked.bottom + gap : blocked.top - gap - local.height;
      }
    }
  }
}
