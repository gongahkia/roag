import 'dart:math' as math;

import 'details.dart';
import 'rng.dart';
import 'terrain.dart';

/// what has grown by game day [day]. Everything follows from the seed, the
/// blocks, when each was built, and the day, so nothing is simulated.
class Growth {
  Growth(Details details, this.day) {
    final town = details.town, t = town.terrain, seed = t.seed, w = t.width;
    final layout = details.layout;
    final props = {for (final p in t.props) t.index(p.x, p.y)};
    final taken = <int>{};
    bool open(int x, int y) {
      if (!t.inside(x, y)) return false;
      final i = t.index(x, y);
      return town.heightAt(x, y) == 0 &&
          town.buildable(x, y) &&
          t.at(x, y) != Ground.shallows &&
          !details.clears(i) &&
          !props.contains(i) &&
          !taken.contains(i);
    }

    // where a stage begins: past ones count, the next one is remembered.
    bool reached(double at) {
      if (day >= at) return true;
      next = math.min(next, at);
      return false;
    }

    const flowers = [
      'season-flowers',
      'habitat-red-flower',
      'habitat-violet-flower',
    ];

    // flowers either side of each doorstep, half a day to a day after.
    for (final door in layout.doors) {
      final x = door % w, y = door ~/ w + 1, age = town.age(door);
      for (final side in const [-1, 1]) {
        if (!open(x + side, y)) continue;
        final i = t.index(x + side, y);
        taken.add(i);
        if (!_after(age, .5 + hash01(seed, i, 51) * .5, reached)) continue;
        items.add(
          Detail(
            Kind.growth,
            x + side,
            y,
            variant: 0,
            sprite: flowers[hash(seed, i, 52) % 3],
            dx: side * -2.0,
            dy: -1,
          ),
        );
      }
    }

    // more flowers in gardens; vegetable plots beside small houses.
    double oldestNear(int x, int y) {
      var a = 0.0;
      for (final (dx, dy) in dirs) {
        if (town.heightAt(x + dx, y + dy) > 0) {
          a = math.max(a, town.age(t.index(x + dx, y + dy)));
        }
      }
      return a;
    }

    for (final i in details.gardens) {
      final x = i % w, y = i ~/ w;
      if (!_after(oldestNear(x, y), .5 + hash01(seed, i, 53) * .5, reached)) {
        continue;
      }
      items.add(
        Detail(
          Kind.growth,
          x,
          y,
          variant: 1,
          sprite: flowers[hash(seed, i, 54) % 3],
          dx: 4,
          dy: 3,
        ),
      );
    }
    for (final e in town.storeys.entries) {
      if (e.value > 2) continue;
      final x = e.key % w, y = e.key ~/ w;
      if (layout.hasBalcony(e.key)) {
        final age = town.age(e.key), delay = hash01(seed, e.key, 64);
        if (_after(age, 1 + delay, reached)) {
          final blooming = _after(age, 3 + 2 * delay, reached);
          items.add(Detail(Kind.balcony, x, y, variant: blooming ? 2 : 1));
        }
      }
      for (final side in const [-1, 1]) {
        if (!open(x + side, y)) continue;
        final i = t.index(x + side, y);
        if (hash(seed, i, 56) % 4 != 0) continue;
        taken.add(i);
        if (!_after(town.age(e.key), 1 + hash01(seed, i, 57) * 2, reached)) {
          continue;
        }
        items.add(
          Detail(Kind.growth, x + side, y, variant: 3, sprite: 'vegetables'),
        );
      }
    }

    // trees seed themselves 2-4 cells from homes: shoot, shrub, then tree.
    final near = <int, (int, double)>{}; // cell -> (distance, oldest age)
    for (final b in town.storeys.keys) {
      final bx = b % w, by = b ~/ w, age = town.age(b);
      for (var dy = -4; dy <= 4; dy++) {
        for (var dx = -4; dx <= 4; dx++) {
          if (!t.inside(bx + dx, by + dy)) continue;
          final c = t.index(bx + dx, by + dy);
          final d = math.max(dx.abs(), dy.abs());
          final prev = near[c];
          near[c] = prev == null
              ? (d, age)
              : (math.min(prev.$1, d), math.max(prev.$2, age));
        }
      }
    }
    const chance = [0.0, 0.0, .14, .1, .06];
    for (final c in (near.keys.toList()..sort())) {
      final (d, age) = near[c]!;
      final x = c % w, y = c ~/ w, g = t.at(x, y);
      if (d < 2 || hash01(seed, c, 58) >= chance[d]) continue;
      if (g != Ground.meadow && g != Ground.forest && g != Ground.wetland) {
        continue;
      }
      if (!open(x, y)) continue;
      var byPath = false;
      for (final (dx, dy) in dirs) {
        if (t.inside(x + dx, y + dy) &&
            details.paths.containsKey(t.index(x + dx, y + dy))) {
          byPath = true;
        }
      }
      if (byPath) continue;
      taken.add(c);
      final h = hash01(seed, c, 59);
      final stage = _after(age, 5 + 3 * h, reached)
          ? 2
          : _after(age, 3 + h, reached)
          ? 1
          : _after(age, 1 + h, reached)
          ? 0
          : -1;
      if (stage < 0) continue;
      items.add(
        Detail(
          Kind.growth,
          x,
          y,
          variant: 8 + stage,
          sprite: switch (stage) {
            0 => 'habitat-leafy-shoot',
            1 => 'habitat-rounded-shrub',
            _ => hash(seed, c, 60).isEven ? 'oak' : 'habitat-tree',
          },
          dx: (hash(seed, c, 61) % 5 - 2).toDouble(),
          dy: stage == 2 ? -2 : 0,
        ),
      );
    }

    // ivy creeps up the ground floor of some older houses.
    for (final b in town.storeys.keys) {
      final x = b % w, y = b ~/ w;
      if (t.at(x, y) == Ground.shallows || hash(seed, b, 62) % 3 != 0) {
        continue;
      }
      final start = 5 + 3 * hash01(seed, b, 63), age = town.age(b);
      final stage = _after(age, start + 5, reached)
          ? 2
          : _after(age, start, reached)
          ? 1
          : 0;
      if (stage > 0) items.add(Detail(Kind.ivy, x, y, variant: stage));
    }
  }

  final double day;
  final items = <Detail>[];
  double next = double.infinity; // the next day on which something changes

  // whether [age] days have passed [delay], noting when it will if not.
  bool _after(double age, double delay, bool Function(double) reached) =>
      reached(day - age + delay);
}
