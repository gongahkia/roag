import 'dart:math' as math;
import 'dart:typed_data';

import 'noise.dart';
import 'rng.dart';

enum Landscape {
  temperate('Temperate'),
  tundra('Tundra'),
  desert('Desert'),
  mushroomForest('Mushroom forest'),
  crystalHighlands('Crystal highlands'),
  autumnWoodland('Autumn woodland'),
  tropicalCoast('Tropical coast'),
  mistyMarsh('Misty marsh'),
  terracedHills('Terraced hills'),
  volcanicIsland('Volcanic island');

  const Landscape(this.label);
  final String label;

  static Landscape forSeed(int seed) {
    // named towns occupy the upper half of the 32-bit range.
    if (seed < 0x80000000 || seed > 0xffffffff) return temperate;
    // one name in six is a woodland, one in six of the rest a coast, and three
    // in seven of what remains the newest lands (25c); all others keep theirs.
    if (hash(seed, 269) % 6 == 0) return autumnWoodland;
    if (hash(seed, 314) % 6 == 0) return tropicalCoast;
    switch (hash(seed, 388) % 7) {
      case 0:
        return mistyMarsh;
      case 1:
        return terracedHills;
      case 2:
        return volcanicIsland;
    }
    return switch (seed % 5) {
      0 => tundra,
      1 => desert,
      3 => mushroomForest,
      4 => crystalHighlands,
      _ => temperate,
    };
  }
}

enum Ground {
  deep,
  shallows,
  lake,
  river,
  beach,
  meadow,
  forest,
  wetland,
  rock,
}

extension GroundInfo on Ground {
  bool get water =>
      this == Ground.deep ||
      this == Ground.shallows ||
      this == Ground.lake ||
      this == Ground.river;

  /// still water a building can stand in: on stilts or a stone foundation.
  bool get afloat =>
      this == Ground.shallows || this == Ground.deep || this == Ground.lake;
}

/// A decorative sprite standing in a cell, offset in pixels from its centre.
class Prop {
  const Prop(this.x, this.y, this.sprite, this.dx, this.dy, {this.scale = 1});
  final int x, y;
  final String sprite;
  final double dx, dy, scale;
}

/// Seeded landscape: elevation, water and ground types for a bounded map.
class Terrain {
  /// 1 where a wild prop stands.
  late final propCells = () {
    final out = Uint8List(ground.length);
    for (final p in props) {
      out[index(p.x, p.y)] = 1;
    }
    return out;
  }();

  Terrain(this.seed, {this.width = 128, this.height = 96, Landscape? landscape})
    : landscape = landscape ?? Landscape.forSeed(seed) {
    _generate();
  }

  final int seed, width, height;
  final Landscape landscape;
  late final Float64List elevation; // 0..1 land height
  late final Float64List depth; // >0 water depth at the cell centre, <0 on land
  late final List<Ground> ground;
  late final Int32List flow; // river cells: number of upstream sources
  final props = <Prop>[];
  // each river as cell indices from its spring to the sea, a lake or the edge.
  final rivers = <List<int>>[];
  late final bool coastal;
  late final double seaLevel;

  int index(int x, int y) => y * width + x;
  bool inside(int x, int y) => x >= 0 && y >= 0 && x < width && y < height;
  Ground at(int x, int y) => ground[index(x, y)];
  int count(Ground g) => ground.where((c) => c == g).length;

  void _generate() {
    final n = width * height;
    final rng = Rng(seed);
    final base = ValueNoise(hash(seed, 1)), warp = ValueNoise(hash(seed, 2));
    final broad = ValueNoise(hash(seed, 3)), wet = ValueNoise(hash(seed, 4));
    final rough = ValueNoise(hash(seed, 5));
    final aspect = width / height;

    final dry = landscape == Landscape.desert,
        cold = landscape == Landscape.tundra,
        forest = landscape == Landscape.mushroomForest,
        peaks = landscape == Landscape.crystalHighlands,
        wood = landscape == Landscape.autumnWoodland,
        fiery = landscape == Landscape.volcanicIsland,
        isle = landscape == Landscape.tropicalCoast || fiery,
        marsh = landscape == Landscape.mistyMarsh,
        hills = landscape == Landscape.terracedHills;
    final coastChance = switch (landscape) {
      Landscape.desert => .22,
      Landscape.mushroomForest => .38,
      Landscape.crystalHighlands => .32,
      Landscape.autumnWoodland => .3,
      Landscape.tropicalCoast || Landscape.volcanicIsland => 1.0,
      Landscape.mistyMarsh => .25,
      Landscape.terracedHills => .2,
      _ => .75,
    };
    coastal = rng.nextDouble() < coastChance;
    var dx = rng.nextDouble() * 2 - 1, dy = rng.nextDouble() * 2 - 1;
    final len = math.sqrt(dx * dx + dy * dy) + 1e-9;
    dx /= len;
    dy /= len;
    final coastAt = .12 + rng.nextDouble() * .18; // how far in the sea reaches

    elevation = Float64List(n);
    final moisture = Float64List(n);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final u = x / width, v = y / height;
        final wx = warp.fbm(u * 3, v * 3, octaves: 3) - .5;
        final wy = warp.fbm(u * 3 + 31, v * 3 + 7, octaves: 3) - .5;
        final px = (u + wx * .35) * 4 * aspect, py = (v + wy * .35) * 4;
        var e =
            base.fbm(px, py) * .6 +
            broad.fbm(u * 1.5, v * 1.5, octaves: 2) * .4;
        if (dry) {
          // wind bows the crests, with a long incline and a short slip face.
          final phase = (v * 10 + u * 2 + wx * 1.6 + wy * .7) % 1;
          final dune = math.min(phase / .72, (1 - phase) / .28);
          e = e * .75 + dune * .17;
        } else if (cold) {
          // glacial troughs run between long parallel spurs.
          final ridge = (rough.at(u * 9 + wy, v * 2 + wx) - .5).abs();
          e = e * .68 + ridge * .56;
        } else if (forest) {
          // round hollows catch water beneath the canopy.
          final hollow = rough.at(px * 1.5, py * 1.5);
          e = e * .7 - hollow * hollow * .21;
        } else if (marsh) {
          // low, level ground, dimpled with small still pools.
          final hollow = rough.fbm(px * 2.6 + wx, py * 2.6 + wy, octaves: 3);
          e = e * .5 - ((hollow - .55) / .16).clamp(0.0, 1.0) * .2;
          // firmer ground where the town opens.
          final ox = u - .5, oy = v - .5;
          final far = math.sqrt(ox * ox + oy * oy);
          e += .16 * (1 - far / .16).clamp(0.0, 1.0);
        } else if (hills) {
          // long rounded hills, whose terraces are painted on.
          final fold = (rough.at(px * .55 + wx, py * .7 + wy) - .5).abs();
          e = e * .7 + fold * .5;
        } else if (wood) {
          // long folds in the hills gather many small brooks.
          final fold = (rough.at(px * .8 + wx, py * .8 + wy) - .5).abs();
          e = e * .8 + fold * .34;
        } else if (peaks) {
          // compress slopes into shelves separated by steep faces.
          final level = e * 9, step = level.floor();
          final slope = ((level - step - .36) / .28).clamp(0.0, 1.0);
          e = e * .2 + (step + slope) * .8 / 9;
        }
        if (isle) {
          // an island set to one side, so a beach lies near the opening view,
          // with bays, spits and a few islets.
          final ox = (u - .5 + dx * .26) * 1.05 + wx * .22;
          final oy = (v - .5 + dy * .26) * 1.1 + wy * .22;
          final far = math.sqrt(ox * ox + oy * oy);
          final s = ((far - .2) / .32).clamp(0.0, 1.0);
          e = e * .8 + (rough.fbm(u * 7, v * 7, octaves: 3) - .5) * .16;
          e -= s * s * (3 - 2 * s) * .42;
          // one old mountain stands on the far side of the island.
          if (fiery) {
            final mx = ox + dx * .1, my = oy + dy * .1;
            e += .5 * (1 - math.sqrt(mx * mx + my * my) / .2).clamp(0.0, 1.0);
            // hot springs well up in small hollows.
            final hollow = rough.fbm(px * 2.8 + 9, py * 2.8, octaves: 3);
            e -= ((hollow - .6) / .1).clamp(0.0, 1.0) * .22;
          }
        } else if (coastal) {
          // signed distance towards the sea side, roughened by noise.
          final t = (u - .5) * dx + (v - .5) * dy;
          final edge =
              .5 - coastAt + (rough.fbm(u * 6, v * 6, octaves: 3) - .5) * .12;
          final s = ((t - edge + .25) / .35).clamp(0.0, 1.0);
          e -= s * s * (3 - 2 * s) * .55;
        }
        elevation[index(x, y)] = e;
        moisture[index(x, y)] = wet.fbm(u * 5 * aspect, v * 5, octaves: 4);
      }
    }
    _normalise(elevation);

    // sea level from a target share of ocean.
    final sorted = Float64List.fromList(elevation)..sort();
    seaLevel = coastal
        ? sorted[(n * ((isle ? .42 : .16) + rng.nextDouble() * .14)).floor()]
        : -1.0;
    // flatten the land so gentle meadows dominate.
    for (var i = 0; i < n; i++) {
      final e = elevation[i];
      if (e > seaLevel) {
        final t = (e - seaLevel) / (1 - seaLevel);
        elevation[i] =
            seaLevel +
            (1 - seaLevel) * t * math.sqrt(t); // t^1.5, exact on every platform
      }
    }

    // ocean: below sea level and connected to the map edge.
    final ocean = Uint8List(n);
    final queue = <int>[];
    void seedOcean(int x, int y) {
      final i = index(x, y);
      if (ocean[i] == 0 && elevation[i] < seaLevel) {
        ocean[i] = 1;
        queue.add(i);
      }
    }

    for (var x = 0; x < width; x++) {
      seedOcean(x, 0);
      seedOcean(x, height - 1);
    }
    for (var y = 0; y < height; y++) {
      seedOcean(0, y);
      seedOcean(width - 1, y);
    }
    for (var q = 0; q < queue.length; q++) {
      final i = queue[q], x = i % width, y = i ~/ width;
      for (final (nx, ny) in [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]) {
        if (inside(nx, ny)) seedOcean(nx, ny);
      }
    }

    // priority flood from the ocean and map edges: fills basins (lakes) and
    // records where each cell drains, which traces rivers.
    final filled = Float64List.fromList(elevation);
    final drain = Int32List(n)..fillRange(0, n, -1);
    final done = Uint8List(n);
    final heap = _Heap(filled);
    for (var i = 0; i < n; i++) {
      final x = i % width, y = i ~/ width;
      if (ocean[i] == 1 ||
          x == 0 ||
          y == 0 ||
          x == width - 1 ||
          y == height - 1) {
        done[i] = 1;
        heap.push(i);
      }
    }
    while (heap.isNotEmpty) {
      final i = heap.pop(), x = i % width, y = i ~/ width;
      for (final (nx, ny) in [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]) {
        if (!inside(nx, ny)) continue;
        final j = index(nx, ny);
        if (done[j] == 1) continue;
        done[j] = 1;
        drain[j] = i;
        filled[j] = math.max(filled[j], filled[i] + 1e-5);
        heap.push(j);
      }
    }

    // steepest descent over the filled surface (8 neighbours) so rivers bend
    // naturally; the flood parent is the fallback on flats.
    for (var i = 0; i < n; i++) {
      if (drain[i] < 0) continue;
      final x = i % width, y = i ~/ width;
      var best = drain[i], low = filled[best];
      for (var oy = -1; oy <= 1; oy++) {
        for (var ox = -1; ox <= 1; ox++) {
          if (ox == 0 && oy == 0 || !inside(x + ox, y + oy)) continue;
          final j = index(x + ox, y + oy);
          // diagonal steps cover more ground, so compare per unit of distance.
          final drop =
              (filled[i] - filled[j]) / (ox != 0 && oy != 0 ? 1.414 : 1);
          final bestDrop =
              (filled[i] - low) /
              ((best % width - x).abs() + (best ~/ width - y).abs() == 2
                  ? 1.414
                  : 1);
          if (filled[j] < filled[i] && drop > bestDrop) {
            best = j;
            low = filled[j];
          }
        }
      }
      drain[i] = best;
    }

    // lakes: basins at least a little deep and of a reasonable size.
    final lake = Uint8List(n);
    final basinDepth = switch (landscape) {
      Landscape.desert => .21,
      Landscape.tundra => .009,
      Landscape.mushroomForest => .007,
      Landscape.crystalHighlands => .055,
      Landscape.temperate => .012,
      Landscape.autumnWoodland => .014,
      Landscape.tropicalCoast => .012,
      Landscape.mistyMarsh => .006,
      Landscape.terracedHills => .02,
      Landscape.volcanicIsland => .008,
    };
    for (var i = 0; i < n; i++) {
      if (ocean[i] == 0 && filled[i] - elevation[i] > basinDepth) lake[i] = 1;
    }
    _dropSmall(lake, 6);

    // rivers: from well-spaced high springs, follow drains to an outlet.
    flow = Int32List(n);
    final springs = <int>[];
    final land = [
      for (var i = 0; i < n; i++)
        if (ocean[i] == 0 && lake[i] == 0) i,
    ]..sort((a, b) => elevation[b].compareTo(elevation[a]));
    final wanted = dry ? 1 : (wood ? 5 : (marsh ? 3 : 2)) + rng.nextInt(4);
    for (final i in land.take(land.length ~/ 3)) {
      if (springs.length == wanted) break;
      if (hash01(seed, i, 99) > .35) continue;
      final x = i % width, y = i ~/ width;
      if (x < 4 || y < 4 || x >= width - 4 || y >= height - 4) continue;
      final spaced = springs.every((s) {
        final sx = s % width - x, sy = s ~/ width - y;
        return sx * sx + sy * sy > (wood ? 17 * 17 : 24 * 24);
      });
      if (spaced) springs.add(i);
    }
    for (final s in springs) {
      var i = s, steps = 0;
      final path = <int>[];
      while (i >= 0 && steps++ < n) {
        path.add(i);
        if (ocean[i] == 1) break;
        if (lake[i] == 0) flow[i]++;
        i = drain[i];
      }
      rivers.add(path);
    }

    // water depth at cell centres, used for smooth shorelines when rendering.
    depth = Float64List(n);
    for (var i = 0; i < n; i++) {
      depth[i] = ocean[i] == 1
          ? (seaLevel - elevation[i]) * (isle ? 1.5 : 6) + .15
          : lake[i] == 1
          ? (filled[i] - elevation[i]) * 6 + .15
          : flow[i] > 0
          ? -.08 // the channel itself is drawn from the river paths
          : -.35 - (elevation[i] - seaLevel).clamp(0.0, 1.0) * 2;
    }

    // distance to the ocean, for beaches and shallows.
    final toSea = _distance((i) => ocean[i] == 1);
    final toLand = _distance((i) => ocean[i] == 0);
    final toFresh = _distance((i) => lake[i] == 1 || flow[i] > 0);

    final landRank = [for (final i in land) elevation[i]]..sort();
    final rockLine = switch (landscape) {
      Landscape.tundra => .84,
      Landscape.crystalHighlands => .78,
      Landscape.tropicalCoast => .965,
      Landscape.volcanicIsland => .86,
      Landscape.mistyMarsh => .985,
      Landscape.terracedHills => .95,
      _ => .9,
    };
    final high = landRank.isEmpty
        ? 1.0
        : landRank[(landRank.length * rockLine).floor()];
    ground = List.filled(n, Ground.meadow);
    for (var i = 0; i < n; i++) {
      final x = i % width, y = i ~/ width;
      final jitter = hash01(seed, x, y, 7);
      Ground g;
      if (ocean[i] == 1) {
        g = toLand[i] <= (isle ? 4 : 2) + (jitter < .4 ? 1 : 0)
            ? Ground.shallows
            : Ground.deep;
      } else if (lake[i] == 1) {
        g = Ground.lake;
      } else if (flow[i] > 0) {
        g = Ground.river;
      } else if (toSea[i] <= (isle ? 2 : 1) ||
          toSea[i] == (isle ? 3 : 2) && jitter < .45) {
        g = Ground.beach;
      } else if (elevation[i] >= high &&
          rough.fbm(x * .3, y * .3, octaves: 2) > (fiery ? .4 : .48)) {
        g = Ground.rock;
      } else if (dry) {
        g = toFresh[i] <= 1
            ? Ground.wetland
            : toFresh[i] <= 4 && moisture[i] > .42
            ? Ground.forest
            : Ground.meadow;
      } else if (forest) {
        g = toFresh[i] <= 2
            ? Ground.wetland
            : moisture[i] > .49
            ? Ground.forest
            : Ground.meadow;
      } else if (marsh) {
        g = toFresh[i] <= 1 || toFresh[i] <= 3 && moisture[i] > .5
            ? Ground.wetland
            : moisture[i] > .56 + (jitter - .5) * .05
            ? Ground.forest
            : Ground.meadow;
      } else if (wood) {
        g = toFresh[i] <= 1 && moisture[i] > .46
            ? Ground.wetland
            : moisture[i] > .475 + (jitter - .5) * .05
            ? Ground.forest
            : Ground.meadow;
      } else if (toFresh[i] <= 2 && moisture[i] > .5) {
        g = Ground.wetland;
      } else if (moisture[i] > (cold ? .62 : .56) + (jitter - .5) * .04) {
        g = Ground.forest;
      } else {
        g = Ground.meadow;
      }
      ground[i] = g;
    }
    _scatter();
  }

  void _normalise(Float64List v) {
    var lo = double.infinity, hi = -double.infinity;
    for (final e in v) {
      lo = math.min(lo, e);
      hi = math.max(hi, e);
    }
    for (var i = 0; i < v.length; i++) {
      v[i] = (v[i] - lo) / (hi - lo + 1e-12);
    }
  }

  // remove connected regions smaller than [minimum] cells.
  void _dropSmall(Uint8List mask, int minimum) {
    final seen = Uint8List(mask.length);
    for (var s = 0; s < mask.length; s++) {
      if (mask[s] == 0 || seen[s] == 1) continue;
      final region = [s];
      seen[s] = 1;
      for (var q = 0; q < region.length; q++) {
        final i = region[q], x = i % width, y = i ~/ width;
        for (final (nx, ny) in [
          (x + 1, y),
          (x - 1, y),
          (x, y + 1),
          (x, y - 1),
        ]) {
          if (!inside(nx, ny)) continue;
          final j = index(nx, ny);
          if (mask[j] == 1 && seen[j] == 0) {
            seen[j] = 1;
            region.add(j);
          }
        }
      }
      if (region.length < minimum) {
        for (final i in region) {
          mask[i] = 0;
        }
      }
    }
  }

  // 4-neighbour steps from the nearest cell matching [source]; large if none.
  Int32List _distance(bool Function(int) source) {
    final n = width * height, d = Int32List(n)..fillRange(0, n, 1 << 20);
    final queue = <int>[];
    for (var i = 0; i < n; i++) {
      if (source(i)) {
        d[i] = 0;
        queue.add(i);
      }
    }
    for (var q = 0; q < queue.length; q++) {
      final i = queue[q], x = i % width, y = i ~/ width;
      for (final (nx, ny) in [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]) {
        if (!inside(nx, ny)) continue;
        final j = index(nx, ny);
        if (d[j] > d[i] + 1) {
          d[j] = d[i] + 1;
          queue.add(j);
        }
      }
    }
    return d;
  }

  static const _meadowFlora = [
    'habitat-grass-a',
    'habitat-grass-b',
    'habitat-grass-c',
    'habitat-wild-grass',
    'habitat-red-flower',
    'habitat-violet-flower',
    'habitat-leafy-flower',
    'habitat-flowering-sprig',
  ];

  void _scatter() {
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final r = hash01(seed, x, y, 11), pick = hash(seed, x, y, 12);
        final ox = (hash01(seed, x, y, 13) - .5) * 9;
        final oy = (hash01(seed, x, y, 14) - .5) * 8;
        final e = elevation[index(x, y)];
        String? sprite;
        switch (at(x, y)) {
          case final ground when landscape == Landscape.mushroomForest:
            sprite = switch (ground) {
              Ground.forest when r < .23 => 'mushroom',
              Ground.forest when r < .49 => 'habitat-bent-tree',
              Ground.forest when r < .60 => 'wild-mushrooms',
              Ground.wetland when r < .2 => 'wild-mushrooms',
              Ground.wetland when r < .35 => 'shore-willow',
              Ground.meadow when r < .065 => 'mushroom',
              Ground.meadow when r < .17 => 'habitat-broad-leaf',
              Ground.lake when r < .1 => 'shore-waterlily',
              Ground.rock when r < .4 => 'boulder',
              _ => null,
            };
          case final ground when landscape == Landscape.crystalHighlands:
            sprite = switch (ground) {
              Ground.rock when r < .39 => 'wild-crystal',
              Ground.rock when r < .64 => 'boulder',
              Ground.forest when r < .3 => 'spruce',
              Ground.forest when r < .42 => 'wild-crystal',
              Ground.meadow when r < .045 => 'wild-crystal',
              Ground.meadow || Ground.wetland when r < .15 =>
                pick.isEven ? 'habitat-flowering-sprig' : 'habitat-grass-b',
              _ => null,
            };
          case final ground when landscape == Landscape.desert:
            sprite = switch (ground) {
              Ground.forest || Ground.wetland when r < .32 =>
                pick.isEven ? 'habitat-palm-a' : 'habitat-palm-b',
              Ground.meadow when r < .045 => 'wild-cactus',
              Ground.meadow when r < .09 => 'habitat-grass-c',
              Ground.rock when r < .42 => 'boulder',
              _ => null,
            };
          case final ground when landscape == Landscape.tundra:
            sprite = switch (ground) {
              Ground.forest when r < .52 =>
                pick.isEven ? 'spruce' : 'polar-pines',
              Ground.meadow when r < .035 => 'spruce',
              Ground.meadow || Ground.wetland when r < .14 =>
                pick.isEven ? 'habitat-rounded-shrub' : 'habitat-grass-a',
              Ground.rock || Ground.beach when r < .35 => 'boulder',
              _ => null,
            };
          case final ground when landscape == Landscape.tropicalCoast:
            sprite = switch (ground) {
              Ground.shallows when r < .07 => 'coast-coral',
              Ground.beach when r < .09 =>
                pick.isEven ? 'habitat-palm-a' : 'habitat-palm-b',
              Ground.beach when r < .1 => 'coast-pearl',
              Ground.forest when r < .5 => const [
                'habitat-palm-a',
                'habitat-palm-b',
                'habitat-tree',
                'habitat-palm-a',
                'oak',
              ][pick % 5],
              Ground.forest when r < .68 => 'habitat-broad-leaf',
              Ground.forest when r < .74 => 'habitat-leafy-flower',
              Ground.meadow when r < .055 =>
                pick.isEven ? 'habitat-palm-a' : 'habitat-palm-b',
              Ground.meadow when r < .1 => 'habitat-broad-leaf',
              Ground.meadow when r < .2 =>
                _meadowFlora[pick % _meadowFlora.length],
              Ground.wetland when r < .3 => 'shore-cane',
              Ground.lake when r < .1 => 'shore-waterlily',
              Ground.rock when r < .35 => 'boulder',
              _ => null,
            };
          case final ground when landscape == Landscape.mistyMarsh:
            sprite = switch (ground) {
              Ground.forest when r < .34 => 'shore-willow',
              Ground.forest when r < .42 => 'habitat-bent-tree',
              Ground.forest when r < .56 => 'habitat-broad-leaf',
              Ground.forest when r < .6 => 'wild-mushrooms',
              Ground.wetland when r < .46 => 'shore-cane',
              Ground.wetland when r < .52 => 'shore-willow',
              Ground.wetland when r < .62 => 'habitat-wild-grass',
              Ground.meadow when r < .03 => 'shore-willow',
              Ground.meadow when r < .1 => 'shore-cane',
              Ground.meadow when r < .19 =>
                _meadowFlora[pick % _meadowFlora.length],
              Ground.lake when r < .24 => 'shore-waterlily',
              Ground.lake when r < .3 => 'shore-cane',
              Ground.beach when r < .2 => 'shore-cane',
              Ground.rock when r < .3 => 'boulder',
              _ => null,
            };
          case final ground when landscape == Landscape.terracedHills:
            sprite = switch (ground) {
              // groves of bamboo, with other trees between them.
              Ground.forest when r < .5 => 'shore-cane',
              Ground.forest when r < .66 => 'habitat-tree',
              Ground.forest when r < .74 => 'spruce',
              Ground.meadow when r < .03 =>
                pick % 3 == 0 ? 'habitat-bent-tree' : 'habitat-tree',
              Ground.meadow when r < .045 => 'shore-cane',
              Ground.meadow when r < .1 =>
                _meadowFlora[pick % _meadowFlora.length],
              Ground.wetland when r < .2 => 'shore-cane',
              Ground.lake when r < .14 => 'shore-waterlily',
              Ground.rock when r < .4 => 'boulder',
              Ground.rock when r < .48 => 'spruce',
              _ => null,
            };
          case final ground when landscape == Landscape.volcanicIsland:
            sprite = switch (ground) {
              Ground.forest when r < .2 =>
                pick.isEven ? 'habitat-palm-a' : 'habitat-palm-b',
              Ground.forest when r < .34 => 'habitat-tree',
              Ground.forest when r < .58 => 'habitat-broad-leaf',
              Ground.meadow when r < .02 => 'habitat-palm-a',
              Ground.meadow when r < .06 => 'boulder',
              Ground.meadow when r < .13 => 'habitat-broad-leaf',
              Ground.meadow when r < .18 =>
                _meadowFlora[pick % _meadowFlora.length],
              Ground.beach when r < .05 => 'boulder',
              Ground.beach when r < .08 => 'habitat-palm-b',
              Ground.wetland when r < .25 => 'habitat-broad-leaf',
              Ground.rock when r < .3 => 'boulder',
              _ => null,
            };
          case final ground when landscape == Landscape.autumnWoodland:
            sprite = switch (ground) {
              Ground.forest when r < .6 => const [
                'oak',
                'habitat-tree',
                'wood-poplar',
                'oak',
                'spruce',
                'wood-poplar',
                'habitat-tree',
              ][pick % 7],
              Ground.forest when r < .64 => 'court-shrub', // a stump
              Ground.forest when r < .67 => 'wild-mushrooms',
              Ground.forest when r < .75 => 'habitat-broad-leaf',
              Ground.meadow when r < .06 => const [
                'oak',
                'habitat-tree',
                'wood-poplar',
              ][pick % 3],
              Ground.meadow when r < .1 => 'habitat-broad-leaf',
              Ground.meadow when r < .16 =>
                _meadowFlora[pick % _meadowFlora.length],
              Ground.wetland when r < .22 => 'shore-cane',
              Ground.wetland when r < .32 => 'shore-willow',
              Ground.lake when r < .06 => 'shore-waterlily',
              Ground.rock when r < .4 => 'boulder',
              _ => null,
            };
          case Ground.forest:
            if (r < .6) {
              sprite = e > .55
                  ? 'spruce'
                  : const ['oak', 'habitat-tree', 'oak', 'spruce'][pick % 4];
            } else if (r < .66) {
              sprite = pick % 5 == 0 ? 'mushroom' : 'habitat-rounded-shrub';
            }
          case Ground.meadow:
            if (r < .035) {
              sprite = const [
                'oak',
                'habitat-tree',
                'habitat-bent-tree',
              ][pick % 3];
            } else if (r < .16) {
              sprite = _meadowFlora[pick % _meadowFlora.length];
            }
          case Ground.wetland:
            if (r < .3) {
              sprite = const ['shore-cane', 'habitat-wild-grass'][pick % 2];
            } else if (r < .36) {
              sprite = 'shore-willow';
            }
          case Ground.rock:
            if (r < .5) sprite = 'boulder';
          case Ground.beach:
            if (r < .012) sprite = 'habitat-palm-a';
          case Ground.lake:
            if (r < .08) sprite = 'shore-waterlily';
          default:
        }
        if (sprite == null) continue;
        // some rocks near the mountain are large, and glow at night (25f).
        final vent =
            landscape == Landscape.volcanicIsland &&
            sprite == 'boulder' &&
            at(x, y) == Ground.rock &&
            pick % 3 == 0;
        final tall =
            vent ||
            (landscape == Landscape.mushroomForest && sprite == 'mushroom' ||
                    sprite == 'wild-crystal') &&
                pick % 6 == 0;
        props.add(Prop(x, y, sprite, ox, oy, scale: tall ? 2 : 1));
      }
    }
  }
}

/// binary min-heap of cell indices ordered by a shared value array.
class _Heap {
  _Heap(this.key);
  final Float64List key;
  final _items = <int>[];
  bool get isNotEmpty => _items.isNotEmpty;

  bool _less(int a, int b) =>
      key[a] < key[b] || key[a] == key[b] && a < b; // stable tie-break

  void push(int v) {
    _items.add(v);
    var i = _items.length - 1;
    while (i > 0) {
      final p = (i - 1) >> 1;
      if (!_less(_items[i], _items[p])) break;
      final t = _items[i];
      _items[i] = _items[p];
      _items[p] = t;
      i = p;
    }
  }

  int pop() {
    final top = _items.first, last = _items.removeLast();
    if (_items.isNotEmpty) {
      _items[0] = last;
      var i = 0;
      while (true) {
        final l = 2 * i + 1, r = l + 1;
        var m = i;
        if (l < _items.length && _less(_items[l], _items[m])) m = l;
        if (r < _items.length && _less(_items[r], _items[m])) m = r;
        if (m == i) break;
        final t = _items[i];
        _items[i] = _items[m];
        _items[m] = t;
        i = m;
      }
    }
    return top;
  }
}
