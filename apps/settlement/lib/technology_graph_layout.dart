import 'dart:math' as math;
import 'dart:ui';

import 'technology.dart';

class TechnologyGraphLayout {
  static const ringSpacing = 128.0;

  TechnologyGraphLayout() {
    final children = {
      for (final node in Technology.values)
        node: [
          for (final candidate in Technology.values)
            if (candidate.requires.firstOrNull == node) candidate,
        ]..sort((a, b) => a.row.compareTo(b.row)),
    };
    final weights = <Technology, int>{};
    int weight(Technology node) => weights[node] ??= math.max(
      1,
      children[node]!.fold(0, (total, child) => total + weight(child)),
    );

    final angles = <Technology, double>{};
    final sectors = <Technology, (double, double)>{};
    void branch(Technology node, Technology root, double start, double end) {
      roots[node] = root;
      angles[node] = (start + end) / 2;
      var next = start;
      for (final child in children[node]!) {
        final limit = next + (end - start) * weight(child) / weight(node);
        branch(child, root, next, limit);
        next = limit;
      }
    }

    final branches = children[Technology.founding]!;
    for (final (index, root) in branches.indexed) {
      final angle = -math.pi / 2 + index * math.pi * 2 / branches.length;
      final half = math.pi / branches.length - .025;
      final start = angle - half, end = angle + half;
      sectors[root] = (start, end);
      branch(root, root, start, end);
    }

    const card = Size(144, 52);
    final nodes = <Technology, Rect>{
      Technology.founding: Rect.fromCenter(
        center: Offset.zero,
        width: 152,
        height: 58,
      ),
    };
    for (final tier
        in Technology.values
            .where((node) => node.column > 0)
            .map((node) => node.column)
            .toSet()
            .toList()
          ..sort()) {
      final ring = angles.keys.where((node) => node.column == tier).toList()
        ..sort((a, b) => angles[a]!.compareTo(angles[b]!));
      for (final node in ring) {
        final angle = angles[node]!;
        final (start, end) = sectors[roots[node]]!;
        final parentRadius = node.requires.fold<double>(
          0,
          (radius, parent) => math.max(radius, nodes[parent]!.center.distance),
        );
        Rect at(double angle, double radius) => Rect.fromCenter(
          center: Offset.fromDirection(angle, radius),
          width: card.width,
          height: card.height,
        );
        bool fits(Rect rect) =>
            !nodes.values.any((other) => other.inflate(7).overlaps(rect));
        final candidateAngles = [
          angle,
          for (var step = 1; step <= 14; step++) ...[
            (angle + step * .02).clamp(start, end),
            (angle - step * .02).clamp(start, end),
          ],
        ];
        Rect? position;
        var distance = math.max(tier * ringSpacing, parentRadius + 34);
        while (position == null) {
          position = candidateAngles
              .map((candidate) => at(candidate, distance))
              .where(fits)
              .firstOrNull;
          distance += 12;
        }
        nodes[node] = position;
      }
    }
    final halfWidth = nodes.values.fold<double>(
      0,
      (extent, rect) => math.max(extent, math.max(rect.left.abs(), rect.right)),
    );
    final halfHeight = nodes.values.fold<double>(
      0,
      (extent, rect) => math.max(extent, math.max(rect.top.abs(), rect.bottom)),
    );
    size = Size((halfWidth + 40) * 2, (halfHeight + 40) * 2);
    hub = size.center(Offset.zero);
    rects = {
      for (final entry in nodes.entries) entry.key: entry.value.shift(hub),
    };
  }

  final roots = <Technology, Technology>{};
  late final Map<Technology, Rect> rects;
  late final Size size;
  late final Offset hub;
}
