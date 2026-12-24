import 'dart:math' as math;

import 'details.dart';
import 'rng.dart';
import 'seasonal_life.dart' show Visitor;
import 'seasons.dart';
import 'terrain.dart';
import 'terrain_image.dart' show cellPixels;
import 'town.dart';
import 'weather.dart';

/// where seasonal life on land can show (23b). Each cell is picked by its own
/// hash, so building somewhere else never moves what is already there.
class LandSites {
  LandSites(Town town, Details details, List<Detail> grown) {
    final t = town.terrain, w = t.width, h = t.height, seed = t.seed;
    const far = 99;
    if (town.storeys.isEmpty) return;

    // steps to the nearest home, diagonals included, in two sweeps.
    near = List.filled(w * h, far);
    for (final b in town.storeys.keys) {
      near[b] = 0;
    }
    void pull(int i, int x, int y) {
      if (t.inside(x, y)) near[i] = math.min(near[i], near[y * w + x] + 1);
    }

    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        pull(i, x - 1, y);
        for (var dx = -1; dx <= 1; dx++) {
          pull(i, x + dx, y - 1);
        }
      }
    }
    for (var y = h - 1; y >= 0; y--) {
      for (var x = w - 1; x >= 0; x--) {
        final i = y * w + x;
        pull(i, x + 1, y);
        for (var dx = -1; dx <= 1; dx++) {
          pull(i, x + dx, y + 1);
        }
      }
    }

    final used = <int>{for (final d in grown) t.index(d.x, d.y)};
    for (final d in details.items.followedBy(grown)) {
      final i = t.index(d.x, d.y);
      final flower =
          d.kind == Kind.orchard ||
          (d.kind == Kind.growth && d.variant <= 1) ||
          (d.kind == Kind.planting && d.sprite == 'season-flowers');
      if (flower && hash(seed, i, 940) % 3 == 0) bees.add(i);
      final tree =
          d.kind == Kind.orchard || (d.kind == Kind.growth && d.variant == 10);
      if (tree && hash(seed, i, 941) % 2 == 0) fruit.add(i);
    }
    for (final p in t.props) {
      final i = t.index(p.x, p.y);
      final palm =
          (t.landscape == Landscape.tropicalCoast ||
              t.landscape == Landscape.volcanicIsland) &&
          p.sprite.startsWith('habitat-palm');
      if ((palm || _trees.contains(p.sprite)) &&
          near[i] > 0 &&
          near[i] <= 5 &&
          !details.clears(i) &&
          hash(seed, i, 941) % 2 == 0) {
        fruit.add(i);
      }
    }
    final damp =
        t.landscape == Landscape.temperate ||
        t.landscape == Landscape.autumnWoodland ||
        t.landscape == Landscape.mistyMarsh ||
        t.landscape == Landscape.terracedHills ||
        t.landscape == Landscape.mushroomForest;
    final marsh = t.landscape == Landscape.mistyMarsh;
    for (var i = 0; i < near.length; i++) {
      final d = near[i];
      if (d == 0 || d > 8 || d > 2 && d < 5) continue;
      final g = t.ground[i];
      if (marsh && g == Ground.wetland && !details.clears(i)) {
        if (t.propCells[i] == 1 || used.contains(i)) continue;
        if (hash(seed, i, 956) % 14 == 0) frogs.add(i);
        if (d >= 5 && hash(seed, i, 944) % 24 == 0) edge.add(i);
        continue;
      }
      if (g != Ground.meadow && g != Ground.forest) continue;
      if (t.propCells[i] == 1 || used.contains(i) || details.clears(i)) {
        continue;
      }
      if (d <= 2) {
        if (hash(seed, i, 943) % 90 == 0) snowmen.add(i);
        if (damp && hash(seed, i, 942) % 40 == 0) snails.add(i);
      } else if (hash(seed, i, 944) % 40 == 0) {
        edge.add(i);
      }
    }
  }

  static const _trees = {
    'oak',
    'habitat-tree',
    'habitat-bent-tree',
    'wood-poplar',
  };

  List<int> near = const []; // steps from each cell to the nearest home
  final bees = <int>{}, fruit = <int>{};
  final frogs = <int>[];
  final snails = <int>[], snowmen = <int>[], edge = <int>[];
}

/// bees and snails in spring, fallen fruit in autumn, snowmen in the snow, and
/// shy animals beyond the last houses. All of it follows from the clock.
List<Visitor> landLife({
  required Terrain terrain,
  required LandSites sites,
  required Seasons season,
  required Weather sky,
  required double night,
  required double clock,
  required double day,
  bool Function(double x, double y)? visible,
}) {
  final out = <Visitor>[];
  final seed = terrain.seed, w = terrain.width, land = terrain.landscape;
  final light = (1 - night / .6).clamp(0.0, 1.0);
  void each(Iterable<int> cells, void Function(int i, double x, double y) f) {
    for (final i in cells) {
      final x = (i % w + .5) * cellPixels, y = (i ~/ w + 1) * cellPixels - 1.0;
      if (visible == null || visible(x, y)) f(i, x, y);
    }
  }

  final spring = ((season.spring - .4) / .6).clamp(0.0, 1.0);
  if (spring > 0 && light > 0 && sky.rain < .2) {
    each(sites.bees, (i, x, y) {
      final t = clock + hash(seed, i, 945) % 97;
      out.add(
        Visitor(
          x + math.sin(t * 1.1) * 6 + math.sin(t * 5) * .8,
          y - 6 + math.sin(t * 1.7) * 3,
          bee: true,
          wings: (t * 14).floor().isEven,
          facing: math.cos(t * 1.1) >= 0 ? 1 : -1,
          alpha: spring * light,
        ),
      );
    });
  }
  if (spring > 0) {
    each(sites.snails, (i, x, y) {
      // half of them wait for rain.
      final shy = hash(seed, i, 946).isEven;
      final alpha = spring * (shy ? (sky.rain * 2).clamp(0.0, 1.0) : 1.0);
      if (alpha <= 0) return;
      // eight pixels over, eight pixels back, two minutes in all.
      final t = (clock + hash(seed, i, 947) % 120) % 120;
      out.add(
        Visitor(
          x - 4 + (t < 60 ? t : 120 - t) / 7.5,
          y,
          sprite: 'land-snail',
          tint: 0xffe0aa6e,
          size: 6,
          facing: t < 60 ? -1 : 1,
          alpha: alpha,
        ),
      );
    });
  }
  if (season.winter < .5) {
    // frogs sit in the wet ground by day and night, and hop now and then.
    each(sites.frogs, (i, x, y) {
      final t = (clock + hash(seed, i, 957) % 60) / 6, n = t.floor();
      double spot(int k) => hash(seed, i, k) % 9 - 4.0;
      final go = ((t - n) * 10).clamp(0.0, 1.0);
      final from = spot(958 + n), to = spot(959 + n);
      out.add(
        Visitor(
          x + from + (to - from) * go,
          y - math.sin(go * math.pi) * 4,
          sprite: 'frog',
          size: 6,
          tint: hash(seed, i, 958) % 3 == 0 ? 0xffa8b848 : 0xff5f9a48,
          facing: to >= from ? 1 : -1,
          alpha: 1 - season.winter * 2,
          wings: (clock + i % 7) % 5 < .6, // puffs up its throat
        ),
      );
    });
  }
  final autumn = ((season.autumn - .3) / .7).clamp(0.0, 1.0);
  if (autumn > 0) {
    final (sprite, tint) = switch (land) {
      Landscape.temperate => ('land-apple', 0xffd8433a),
      Landscape.tundra ||
      Landscape.autumnWoodland => ('land-acorn', 0xffa8683e),
      Landscape.desert => ('land-orange', 0xfff08c2c),
      Landscape.tropicalCoast ||
      Landscape.volcanicIsland => ('coast-coconut', 0xff8f5f3a),
      Landscape.mistyMarsh => ('marsh-cranberry', 0xffc8384a),
      Landscape.terracedHills => ('land-orange', 0xfff08c2c),
      Landscape.mushroomForest => ('land-pumpkin', 0xffee8236),
      Landscape.crystalHighlands => ('works-grapes', 0xffb77cf0),
    };
    final pumpkins = land == Landscape.mushroomForest;
    each(sites.fruit, (i, x, y) {
      if (pumpkins && hash(seed, i, 948) % 4 > 0) return;
      for (var k = 0; k < (pumpkins ? 1 : 2 + hash(seed, i, 948) % 2); k++) {
        final h = hash(seed, i, 949 + k);
        final acorn = land == Landscape.temperate && hash(seed, i, 947).isEven;
        out.add(
          Visitor(
            x - 5 + k * 4 + h % 3,
            y + (h >> 4) % 3,
            sprite: acorn ? 'land-acorn' : sprite,
            tint: acorn ? 0xffa8683e : tint,
            size: pumpkins ? 6 : 4,
            facing: h.isEven ? 1 : -1,
            alpha: autumn,
            shadow: true,
          ),
        );
      }
    });
  }
  final snow = ((season.snow - .5) * 4).clamp(0.0, 1.0);
  if (snow > 0) {
    each(sites.snowmen, (i, x, y) {
      out.add(
        Visitor(
          x,
          y,
          snowman: hash(seed, i, 950),
          facing: hash(seed, i, 951).isEven ? 1 : -1,
          alpha: snow,
        ),
      );
    });
  }
  if (light > 0) {
    // each spot is visited about one third of the day at a time.
    final (sprite, tint) = switch (land) {
      Landscape.temperate => ('yard-llama', 0xffa9713f),
      Landscape.mushroomForest => ('yard-llama', 0xffd9b98c),
      Landscape.autumnWoodland => ('wood-boar', 0xff6b4a38),
      Landscape.tropicalCoast => ('coast-elephant', 0xff8d8c9c),
      // these three are drawn in code: the pack has none of them (25c-25f).
      Landscape.mistyMarsh => ('heron', 0xff8fa4b8),
      Landscape.terracedHills => ('crane', 0xfff6f2ea),
      Landscape.volcanicIsland => ('salamander', 0xffe8762c),
      Landscape.tundra => ('land-bear', 0xfff3f1e6),
      Landscape.desert => ('land-tortoise', 0xff7d8a4a),
      Landscape.crystalHighlands => ('land-unicorn', 0xfff3d9ff),
    };
    final antlers = sprite == 'yard-llama';
    each(sites.edge, (i, x, y) {
      final slot = day * 3 + hash01(seed, i, 952), n = slot.floor();
      if (hash(seed, i, 953 + n) % 3 != 0) return;
      final into = slot - n;
      final alpha = (math.min(into, 1 - into) * 12).clamp(0.0, 1.0) * light;
      if (alpha <= 0) return;
      // a few slow steps, then a long pause to graze. The bear just sits.
      final still = land == Landscape.tundra;
      final t = (still ? 0 : clock / 9) + hash01(seed, i, 954);
      final step = t.floor();
      double spot(int k) => hash(seed, i, k) % 9 - 4.0;
      final from = spot(step), to = spot(step + 1);
      final go = still ? 0.0 : ((t - step) * 4).clamp(0.0, 1.0);
      out.add(
        Visitor(
          x + from + (to - from) * go,
          y,
          sprite: sprite,
          tint: tint,
          facing: to >= from ? -1 : 1, // these look left on the sheet
          alpha: alpha,
          antlers: antlers && hash(seed, i, 955).isEven,
          shadow: true,
        ),
      );
    });
  }
  return out;
}
