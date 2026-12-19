part of 'details.dart';

extension on Details {
  // three well-lined sides imply at least one pair of facing buildings.
  // try larger openings first, before a smaller square can claim a corner.
  void _commons(bool Function(int, int) open) {
    if (town.storeys.length < 6) return;
    final t = town.terrain, w = t.width;
    bool built(int x, int y) => town.heightAt(x, y) > 0;
    for (var n = 7; n >= 3; n--) {
      final starts = <int>{};
      for (final i in town.storeys.keys) {
        final x = i % w, y = i ~/ w;
        if (open(x + 1, y) && built(x + n + 1, y)) {
          for (var k = 0; k < n; k++) {
            if (y >= k && y - k + n <= t.height) starts.add(i + 1 - k * w);
          }
        }
        if (open(x, y + 1) && built(x, y + n + 1)) {
          for (var k = 0; k < n; k++) {
            if (x >= k && x - k + n <= w) starts.add(i + w - k);
          }
        }
      }
      final candidates = <int, int>{};
      for (final i in starts) {
        final x = i % w, y = i ~/ w;
        var north = 0, south = 0, west = 0, east = 0;
        for (var k = 0; k < n; k++) {
          if (built(x + k, y - 1)) north++;
          if (built(x + k, y + n)) south++;
          if (built(x - 1, y + k)) west++;
          if (built(x + n, y + k)) east++;
        }
        final sides = [north, south, west, east];
        if (sides.where((s) => 3 * s >= 2 * n).length >= 3) {
          candidates[i] = north + south + east + west;
        }
      }
      final order = candidates.keys.toList()
        ..sort((a, b) {
          final byWall = candidates[b]!.compareTo(candidates[a]!);
          return byWall != 0 ? byWall : a.compareTo(b);
        });
      next:
      for (final i in order) {
        final x = i % w, y = i ~/ w;
        for (var v = y; v < y + n; v++) {
          for (var u = x; u < x + n; u++) {
            if (!open(u, v) || spaces.containsKey(t.index(u, v))) continue next;
          }
        }
        final kind = n >= 5 ? Kind.park : Kind.square;
        for (var dy = 0; dy < n; dy++) {
          for (var dx = 0; dx < n; dx++) {
            final edge =
                (dx == 0 ? 1 : 0) |
                (dx == n - 1 ? 2 : 0) |
                (dy == 0 ? 4 : 0) |
                (dy == n - 1 ? 8 : 0);
            spaces[i + dy * w + dx] = kind;
            items.add(Detail(kind, x + dx, y + dy, mask: edge));
          }
        }
        if (kind == Kind.square) {
          final c = (n - 1) ~/ 2;
          obstacles.add(i + c * (w + 1));
          items.add(Detail(Kind.fountain, x + c, y + c));
        }
      }
    }
  }

  // a clear strip between a row of buildings and the sea or lake.
  void _promenades(bool Function(int, int) open) {
    final t = town.terrain, w = t.width;
    for (final d in const [0, 2, 4, 6]) {
      final (dx, dy) = dirs[d];
      final run = <int>{};
      for (final i in town.storeys.keys) {
        for (var distance = 1; distance <= 2; distance++) {
          final x = i % w + dx * distance, y = i ~/ w + dy * distance;
          if (!open(x, y) || !t.inside(x + dx, y + dy)) break;
          if (!_water(t.at(x + dx, y + dy))) continue;
          // a north-facing walk needs to clear the roofs in front.
          if (dy < 0 && distance <= town.storeys[i]!) break;
          final j = t.index(x, y);
          if (!spaces.containsKey(j) && !gardens.contains(j)) run.add(j);
          break;
        }
      }
      final stride = dx == 0 ? 1 : w;
      for (final i in run) {
        final x = i % w, y = i ~/ w;
        bool has(int k) =>
            t.inside(x + k * dy.abs(), y + k * dx.abs()) &&
            run.contains(i + stride * k);
        if (has(-1) || !has(1) || !has(2)) continue;
        for (var k = 0; has(k); k++) {
          final j = i + stride * k;
          spaces[j] = Kind.promenade;
          items.add(Detail(Kind.promenade, j % w, j ~/ w, variant: d));
          if (k % 5 == 0) {
            items.add(
              Detail(
                Kind.lamp,
                j % w,
                j ~/ w,
                sprite: 'streetlamp-a',
                dx: dx * 3.0,
                dy: dy * 3.0 - 4,
              ),
            );
          } else if (k % 5 == 2) {
            items.add(
              Detail(Kind.bench, j % w, j ~/ w, variant: dx < 0 ? 0 : 2),
            );
          }
        }
      }
    }
  }

  void _furnish() {
    final t = town.terrain;
    final fittings = <Detail>[];
    for (final tile in items) {
      if (tile.kind != Kind.square && tile.kind != Kind.park) continue;
      final x = tile.x, y = tile.y, edge = tile.mask, i = t.index(x, y);
      final h = hash(t.seed, i, 111);
      final park = tile.kind == Kind.park;
      final tree = edge == 6 || (edge == 2 && paths.containsKey(i - t.width));
      if (edge == 5 || edge == 10) {
        fittings.add(
          Detail(
            Kind.lamp,
            x,
            y,
            sprite: edge == 5 ? 'streetlamp-a' : 'streetlamp-b',
            dy: -4,
          ),
        );
      } else if (edge == 9 ||
          (park && edge == 2 && y.isEven && !paths.containsKey(i))) {
        fittings.add(Detail(Kind.bench, x, y, variant: edge == 9 ? 0 : 2));
      } else if (!paths.containsKey(i) && (tree || park)) {
        final sprite = tree || (edge != 0 && h % 3 == 0)
            ? 'oak'
            : h.isEven
            ? 'habitat-rounded-shrub'
            : 'season-flowers';
        if (edge != 0 || h % 3 == 0) {
          fittings.add(
            Detail(
              Kind.planting,
              x,
              y,
              sprite: sprite,
              dy: sprite == 'oak' ? -2 : 0,
            ),
          );
        }
      }
    }
    items.addAll(fittings);
  }

  void _frontages(bool Function(int, int) open) {
    final t = town.terrain, w = t.width;
    final markets = <int>{};
    for (final i in layout.landmarks.keys.toList()..sort()) {
      final x = i % w, y = i ~/ w, kind = layout.landmarks[i];
      if (kind == Landmark.market || kind == Landmark.shop) {
        final market = kind == Landmark.market;
        if (market && markets.contains(i - 1) && x > 0) continue;
        for (final (dx, dy) in const [
          (-1, 1),
          (1, 1),
          (0, 2),
          (-1, 0),
          (1, 0),
        ]) {
          final u = x + dx, v = y + dy;
          if (!open(u, v) || clears(t.index(u, v))) continue;
          final j = t.index(u, v);
          final fitting = market ? Kind.stall : Kind.seating;
          spaces[j] = fitting;
          obstacles.add(j);
          items.add(Detail(fitting, u, v));
          if (market) markets.add(i);
          break;
        }
      } else if (kind == Landmark.windmill || kind == Landmark.farmhouse) {
        final side = hash(t.seed, i, 112).isEven ? -1 : 1;
        for (final dx in [-2, -1, 1, 2]) {
          for (var dy = 0; dy <= 2; dy++) {
            final u = x + dx, v = y + dy;
            if (!t.inside(u, v) || t.at(u, v) != Ground.meadow) continue;
            final j = t.index(u, v);
            if (town.storeys.containsKey(j) || clears(j)) continue;
            final orchard = kind == Landmark.farmhouse && dx.sign == side;
            final plot = orchard ? Kind.orchard : Kind.field;
            spaces[j] = plot;
            items.add(
              Detail(
                plot,
                u,
                v,
                sprite: orchard
                    ? 'oak'
                    : dx.sign == side
                    ? 'farm-corn'
                    : 'village-wheat',
              ),
            );
          }
        }
      }
    }
  }
}
