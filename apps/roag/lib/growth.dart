import 'dart:math' as math;
import 'dart:typed_data';

import 'details.dart';
import 'high_life.dart';
import 'rng.dart';
import 'terrain.dart';

/// what has grown by game day [day]. Everything follows from the seed, the
/// blocks, when each was built, and the day, so nothing is simulated.
class Growth {
  Growth(Details details, this.day) {
    final town = details.town, t = town.terrain, seed = t.seed, w = t.width;
    final layout = details.layout;
    final props = t.propCells;
    final taken = <int>{};
    bool open(int x, int y) {
      if (!t.inside(x, y)) return false;
      final i = t.index(x, y);
      return town.heightAt(x, y) == 0 &&
          town.buildable(x, y) &&
          !t.at(x, y).afloat &&
          !details.clears(i) &&
          props[i] == 0 &&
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

    // a hamlet apart from the town takes on a trade from the land around it:
    // fishing by the water, woodcutting in the forest, otherwise a farmstead.
    // Its doors gather the tools of that trade over the first days.
    const trades = [
      ['hamlet-net', 'ferry-barrel', 'hamlet-rope'], // fishing
      ['works-logs', 'hamlet-saw', 'hamlet-axe'], // woodcutting
      ['farm-hay', 'hamlet-bucket', 'hamlet-sack'], // farmstead
    ];
    for (final door in layout.doors.toList()..sort()) {
      final step = door + w;
      final h = details.hamlets[step] ?? step;
      if (h == details.mainHamlet) continue;
      final kind = details.trades[h];
      if (kind == null) continue;
      final x = door % w, y = door ~/ w, age = town.age(door);
      var placed = 0;
      for (final (dx, dy) in const [(1, 0), (-1, 0), (2, 1), (-2, 1)]) {
        if (placed == 2) break;
        if (!open(x + dx, y + dy)) continue;
        final i = t.index(x + dx, y + dy);
        taken.add(i);
        placed++;
        if (!_after(age, 1 + placed + hash01(seed, i, 84) * 2, reached)) {
          continue;
        }
        final pieces = trades[kind];
        items.add(
          Detail(
            Kind.growth,
            x + dx,
            y + dy,
            variant: 30 + kind,
            sprite: pieces[hash(seed, i, 85) % pieces.length],
            dx: dx.sign * -2.0,
            dy: 1,
          ),
        );
      }
    }

    // a nook where two walls meet at a corner grows a little garden, tucked
    // into the corner: a flower bed after a day or two, then a shrub or pots,
    // and in some, after a week, a young tree or a well.
    bool built(int x, int y) => town.heightAt(x, y) > 0;
    // only cells beside a building can be nooks.
    final beside = <int>{
      for (final b in town.storeys.keys)
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)])
          if (t.inside(b % w + dx, b ~/ w + dy)) b + dy * w + dx,
    };
    for (final i in beside.toList()..sort()) {
      final x = i % w, y = i ~/ w;
      {
        if (!open(x, y)) continue;
        final n = built(x, y - 1), s = built(x, y + 1);
        final wst = built(x - 1, y), e = built(x + 1, y);
        if ([n, s, wst, e].where((b) => b).length != 2) continue;
        if (n == s || wst == e) continue; // an alley, not a corner
        final side = wst ? -1 : 1, back = n ? -1 : 1;
        final age = math.min(
          town.age(t.index(x + side, y)),
          town.age(t.index(x, y + back)),
        );
        final h = hash01(seed, i, 80);
        if (!_after(age, 1 + h, reached)) continue;
        taken.add(i);
        Detail piece(int v, String sprite, double dx, double dy) => Detail(
          Kind.growth,
          x,
          y,
          variant: v,
          sprite: sprite,
          dx: dx,
          dy: dy,
        );
        items.add(
          piece(1, flowers[hash(seed, i, 81) % 3], side * 3.0, back * 2.0 + 1),
        );
        if (!_after(age, 3 + 2 * h, reached)) continue;
        final tall = hash(seed, i, 82) % 3;
        if (tall == 0 && _after(age, 6 + 3 * h, reached)) {
          items.add(piece(25, 'oak', side * 2.0, -3));
        } else if (tall == 1 && _after(age, 6 + 3 * h, reached)) {
          items.add(piece(26, 'court-well', side * 1.0, back * 1.0));
        } else {
          items.add(
            tall == 2
                ? piece(24, 'flower-pot', side * 3.0, back * 2.0)
                : piece(23, 'habitat-rounded-shrub', side * 2.0, back * 1.0),
          );
        }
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

    // how far each cell is from the nearest home, and the oldest home near.
    const far = 255;
    final near = Uint8List(t.ground.length)..fillRange(0, w * t.height, far);
    final oldest = Float64List(near.length);
    for (final b in town.storeys.keys) {
      final bx = b % w, by = b ~/ w, age = town.age(b);
      for (var dy = -4; dy <= 4; dy++) {
        for (var dx = -4; dx <= 4; dx++) {
          if (!t.inside(bx + dx, by + dy)) continue;
          final c = t.index(bx + dx, by + dy);
          final d = math.max(dx.abs(), dy.abs());
          if (near[c] == far || age > oldest[c]) oldest[c] = age;
          if (d < near[c]) near[c] = d;
        }
      }
    }
    bool byPath(int x, int y) {
      for (final (dx, dy) in dirs) {
        if (t.inside(x + dx, y + dy) &&
            details.paths.containsKey(t.index(x + dx, y + dy))) {
          return true;
        }
      }
      return false;
    }

    // farmland spreads from the town's quiet edge over meadow: 3x3 blocks
    // 2-3 cells from homes are tilled, sprout, then ripen, with a marker (a
    // scarecrow, a drying rack, sacks) and later hay; some become paddocks
    // with a fence along the front, a trough and a few animals; in the desert
    // some become date-palm groves. Each landscape farms its own way. The busy
    // middle stays open.
    {
      final farm = _farms[t.landscape]!;
      final crops = farm.crops, herds = farm.herds;
      // homes within 3 cells, from a summed-area table of built cells.
      final sums = Int32List((w + 1) * (t.height + 1));
      for (var y = 0; y < t.height; y++) {
        var row = 0;
        for (var x = 0; x < w; x++) {
          if (town.heightAt(x, y) > 0) row++;
          sums[(y + 1) * (w + 1) + x + 1] = sums[y * (w + 1) + x + 1] + row;
        }
      }
      int homes(int x, int y) {
        final l = math.max(0, x - 3), r = math.min(w, x + 4);
        final top = math.max(0, y - 3), bottom = math.min(t.height, y + 4);
        return sums[bottom * (w + 1) + r] -
            sums[top * (w + 1) + r] -
            sums[bottom * (w + 1) + l] +
            sums[top * (w + 1) + l];
      }

      final blocks = <int, List<int>>{};
      for (var c = 0; c < near.length; c++) {
        final d = near[c];
        if (d < 2 || d > 3) continue;
        final x = c % w, y = c ~/ w;
        if (t.at(x, y) != Ground.meadow) continue;
        if (!open(x, y) || byPath(x, y)) continue;
        if (homes(x, y) > 8) continue;
        blocks.putIfAbsent((y ~/ 3) * w + x ~/ 3, () => []).add(c);
      }
      for (final b in blocks.keys.toList()..sort()) {
        final cells = blocks[b]!..sort();
        if (cells.length < 4) continue; // a scrap of land stays meadow
        final pick = hash(seed, b, 70) % 10;
        if (pick >= 7) continue;
        final grove = farm.groves && pick >= 3 && pick < 5;
        final age = cells.map((c) => oldest[c]).reduce(math.max);
        final start = 2 + 2 * hash01(seed, b, 71);
        if (!_after(age, start, reached)) continue;
        taken.addAll(cells);
        Detail at(
          int c,
          Kind kind,
          int variant,
          String sprite, [
          double dy = 0,
        ]) => Detail(
          kind,
          c % w,
          c ~/ w,
          variant: variant,
          sprite: sprite,
          dy: dy,
        );
        final spot = cells[hash(seed, b, 74) % cells.length];
        if (grove) {
          // palms on every other cell, one more each day after the first.
          var k = 0;
          for (final c in cells) {
            if ((c % w + c ~/ w).isOdd) continue;
            if (!_after(age, start + k++ * .7, reached)) break;
            final palm = hash(seed, c, 79).isEven
                ? 'habitat-palm-a'
                : 'habitat-palm-b';
            items.add(at(c, Kind.growth, 27, palm, -2));
          }
        } else if (pick < 5) {
          final crop = crops[hash(seed, b, 72) % crops.length];
          final stage = _after(age, start + 2 + hash01(seed, b, 73), reached)
              ? 2
              : _after(age, start + 1, reached)
              ? 1
              : 0;
          for (final c in cells) {
            items.add(at(c, Kind.field, 10 + stage, crop));
          }
          if (stage == 2) {
            items.add(at(spot, Kind.growth, 20, farm.marker, -2));
            if (_after(age, start + 5 + hash01(seed, b, 76), reached)) {
              final hay = cells[(cells.indexOf(spot) + 1) % cells.length];
              items.add(at(hay, Kind.growth, 21, 'farm-hay'));
            }
          }
        } else {
          final herd = herds[hash(seed, b, 75) % herds.length];
          final front = cells.map((c) => c ~/ w).reduce(math.max);
          var animals = 1 + hash(seed, b, 77) % 3;
          for (final c in cells) {
            if (c ~/ w == front) {
              items.add(at(c, Kind.yard, 0, 'yard-fence', 3));
            }
            if (c == spot) {
              items.add(at(c, Kind.growth, 22, 'farm-trough', 1));
            } else if (animals > 0 && hash(seed, c, 78) % 3 == 0) {
              animals--;
              items.add(at(c, Kind.yard, 1, herd, -2));
            }
          }
        }
      }
    }

    // trees seed themselves 2-4 cells from homes: shoot, shrub, then tree.
    const chance = [0.0, 0.0, .14, .1, .06];
    for (var c = 0; c < near.length; c++) {
      final d = near[c], age = oldest[c];
      if (d == far) continue;
      final x = c % w, y = c ~/ w, g = t.at(x, y);
      if (d < 2 || hash01(seed, c, 58) >= chance[d]) continue;
      if (g != Ground.meadow && g != Ground.forest && g != Ground.wetland) {
        continue;
      }
      if (!open(x, y) || byPath(x, y)) continue;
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
      if (t.at(x, y).afloat || hash(seed, b, 62) % 3 != 0) {
        continue;
      }
      final start = 5 + 3 * hash01(seed, b, 63), age = town.age(b);
      // on a house of two storeys or more it reaches the upper floor (21a).
      final stage = town.storeys[b]! >= 2 && _after(age, start + 14, reached)
          ? 3
          : _after(age, start + 5, reached)
          ? 2
          : _after(age, start, reached)
          ? 1
          : 0;
      if (stage > 0) items.add(Detail(Kind.ivy, x, y, variant: stage));
    }

    // about half the old houses show their age: moss in damp lands (21a), sun
    // and sand, lichen and icicles, or crystals elsewhere (23a).
    for (final MapEntry(key: b, value: h) in town.storeys.entries) {
      final x = b % w, y = b ~/ w;
      if (t.at(x, y).afloat || hash(seed, b, 65) % 2 != 0) continue;
      if (town.heightAt(x, y - 1) >= h || layout.complexes.containsKey(b)) {
        continue; // the roof is hidden, or not a house's
      }
      final start = 14 + 8 * hash01(seed, b, 66), age = town.age(b);
      final stage = _after(age, start + 10, reached)
          ? 2
          : _after(age, start, reached)
          ? 1
          : 0;
      if (stage > 0) items.add(Detail(Kind.patina, x, y, variant: stage));
    }
    growRooftops(
      details,
      items.add,
      (age, delay) => _after(age, delay, reached),
    );
  }

  final double day;
  final items = <Detail>[];
  double next = double.infinity; // the next day on which something changes

  // whether [age] days have passed [delay], noting when it will if not.
  bool _after(double age, double delay, bool Function(double) reached) =>
      reached(day - age + delay);
}

/// how a landscape farms: what grows in its fields, what grazes its
/// paddocks, what stands in a ripe field, and whether it plants groves.
class _Farm {
  const _Farm(this.crops, this.herds, this.marker, {this.groves = false});
  final List<String> crops, herds;
  final String marker;
  final bool groves;
}

/// what a landscape grows, for its market stalls (25b).
List<String> cropsOf(Landscape land) => _farms[land]!.crops;

const _farms = {
  Landscape.temperate: _Farm(
    ['village-wheat', 'farm-corn', 'farm-cabbage', 'vegetables'],
    ['yard-cow', 'yard-pig', 'yard-hen', 'yard-horse'],
    'farm-scarecrow',
  ),
  // vines and date palms; goats and llamas.
  Landscape.desert: _Farm(
    ['works-grapes', 'farm-carrot'],
    ['yard-goat', 'yard-llama'],
    'hamlet-bucket',
    groves: true,
  ),
  // hardy roots and greens, fish drying on racks; goats and ponies.
  Landscape.tundra: _Farm(
    ['farm-cabbage', 'farm-carrot'],
    ['yard-goat', 'yard-horse'],
    'hamlet-net',
  ),
  // cranberries and cress in the wet ground; goats and hens.
  Landscape.mistyMarsh: _Farm(
    ['marsh-cranberry', 'marsh-cress'],
    ['yard-goat', 'yard-hen'],
    'hamlet-net',
  ),
  // rice and radishes on the terraces; cows and hens.
  Landscape.terracedHills: _Farm(
    ['village-wheat', 'hills-radish'],
    ['yard-cow', 'yard-hen'],
    'farm-scarecrow',
  ),
  // berries and peppers do well on old ash; goats and pigs.
  Landscape.volcanicIsland: _Farm(
    ['ember-berries', 'ember-pepper'],
    ['yard-goat', 'yard-pig'],
    'hamlet-bucket',
  ),
  // mushroom beds; pigs and hens.
  Landscape.mushroomForest: _Farm(
    ['mushroom', 'wild-mushrooms'],
    ['yard-pig', 'yard-hen'],
    'hamlet-sack',
  ),
  // bananas, rice and palm groves; pigs and hens.
  Landscape.tropicalCoast: _Farm(
    ['coast-banana', 'village-wheat'],
    ['yard-pig', 'yard-hen'],
    'hamlet-net',
    groves: true,
  ),
  // pumpkins and corn; pigs and goats.
  Landscape.autumnWoodland: _Farm(
    ['land-pumpkin', 'farm-corn'],
    ['yard-pig', 'yard-goat'],
    'farm-scarecrow',
  ),
  // terraced roots and greens; llamas and goats.
  Landscape.crystalHighlands: _Farm(
    ['farm-carrot', 'farm-cabbage', 'vegetables'],
    ['yard-llama', 'yard-goat'],
    'farm-scarecrow',
  ),
};
