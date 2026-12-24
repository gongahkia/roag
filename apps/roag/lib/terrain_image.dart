import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'noise.dart';
import 'rice.dart' show riceShade;
import 'rng.dart';
import 'terrain.dart';

const cellPixels = 12;

const _foam = 0xffe6f0e8, _wetSand = 0xffbfac7e;

// 4x4 ordered dither thresholds in [0, 1).
const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

// colours are never negative, so cutting after adding a half rounds them.
int _channel(int a, int b, double t) => (a + (b - a) * t + .5).toInt();

int _lerp(int a, int b, double t) => a == b
    ? a
    : 0xff000000 |
          _channel((a >>> 16) & 255, (b >>> 16) & 255, t) << 16 |
          _channel((a >>> 8) & 255, (b >>> 8) & 255, t) << 8 |
          _channel(a & 255, b & 255, t);

int _shade(int c, double k) {
  if (k == 1) return c;
  final r = (((c >>> 16) & 255) * k + .5).toInt();
  final g = (((c >>> 8) & 255) * k + .5).toInt();
  final b = ((c & 255) * k + .5).toInt();
  return 0xff000000 |
      (r > 255 ? 255 : r) << 16 |
      (g > 255 ? 255 : g) << 8 |
      (b > 255 ? 255 : b);
}

/// 12x12 one-bit masks of Urizen ground textures, from atlas.json.
Map<String, Uint8List> parseMasks(String atlasJson) {
  final masks = (jsonDecode(atlasJson) as Map)['masks'] as Map;
  return {
    for (final e in masks.entries)
      e.key as String: Uint8List.fromList([
        for (final row in e.value as List)
          for (final c in (row as String).codeUnits) c == 49 ? 1 : 0,
      ]),
  };
}

// Urizen textures per ground (two variants each) and how much they darken.
const _textures = <Ground, (String, String, double)>{
  Ground.meadow: ('tex-grass-a', 'tex-grass-b', .9),
  Ground.forest: ('tex-leaves', 'tex-grass-b', .84),
  Ground.wetland: ('swamp-ground', 'tex-grass-a', .86),
  Ground.beach: ('tex-sand', 'tex-gravel', .92),
  Ground.rock: ('tex-stones', 'tex-grit', .84),
};

final _texturePair = {for (final (k, g) in _textures.keys.indexed) g: k};
final _wave = _textures.length, _wetSandTex = _textures.length + 1;

double _sample(Float64List f, int a, int b, int c, int d, double u, double v) {
  final top = f[a] + (f[b] - f[a]) * u, bottom = f[c] + (f[d] - f[c]) * u;
  return top + (bottom - top) * v;
}

int _blend(Uint32List f, int a, int b, int c, int d, double u, double v) {
  final x = f[a], y = f[b], z = f[c], w = f[d];
  if (x == y && x == z && x == w) return x;
  return _lerp(_lerp(x, y, u), _lerp(z, w, u), v);
}

/// RGBA pixels for the whole map, one 12x12 block per cell. With [masks], the
/// Urizen ground textures are stamped over the painted colours.
Uint8List paintTerrain(Terrain t, [Map<String, Uint8List> masks = const {}]) {
  final (out, paintRow) = terrainRows(t, masks);
  for (var py = 0; py < t.height * cellPixels; py++) {
    paintRow(py);
  }
  return out;
}

/// the same pixels in plain cell colours, and a function that paints one row
/// of them properly, in any order: the town can open before all are done.
/// [rice], as large as the map, takes the marks of the hills' fields (27a).
(Uint8List, void Function(int)) terrainRows(
  Terrain t, [
  Map<String, Uint8List> masks = const {},
  Uint8List? rice,
]) {
  final w = t.width * cellPixels, h = t.height * cellPixels;
  final out = Uint8List(w * h * 4), pixels = Uint32List.sublistView(out);
  final marks = rice == null ? null : Uint32List.sublistView(rice);
  final jitter = ValueNoise(hash(t.seed, 21)),
      patch = ValueNoise(hash(t.seed, 22));
  final warpX = ValueNoise(hash(t.seed, 23)),
      warpY = ValueNoise(hash(t.seed, 24));

  // per-cell hillshade from the elevation gradient, light from the north-west.
  final light = Float64List(t.width * t.height);
  for (var y = 0; y < t.height; y++) {
    for (var x = 0; x < t.width; x++) {
      double e(int ax, int ay) =>
          t.elevation[t.index(
            ax.clamp(0, t.width - 1),
            ay.clamp(0, t.height - 1),
          )];
      final gx = e(x + 1, y) - e(x - 1, y), gy = e(x, y + 1) - e(x, y - 1);
      light[t.index(x, y)] = (1 - (gx + gy) * 2.2).clamp(.85, 1.12);
    }
  }

  final dry = t.landscape == Landscape.desert;
  final cold = t.landscape == Landscape.tundra;
  final palette = switch (t.landscape) {
    Landscape.mushroomForest => const {
      Ground.meadow: 0xff78a378,
      Ground.forest: 0xff396657,
      Ground.wetland: 0xff568985,
      Ground.beach: 0xffdeba92,
      Ground.rock: 0xff845972,
    },
    Landscape.crystalHighlands => const {
      Ground.meadow: 0xffaca2cc,
      Ground.forest: 0xff7778ad,
      Ground.wetland: 0xff7dbac1,
      Ground.beach: 0xffe6cfee,
      Ground.rock: 0xff665886,
    },
    Landscape.temperate => const {
      Ground.meadow: 0xff6b9a4f,
      Ground.forest: 0xff48743e,
      Ground.wetland: 0xff58855f,
      Ground.beach: 0xffd9c58f,
      Ground.rock: 0xff8e8d85,
    },
    Landscape.tropicalCoast => const {
      Ground.meadow: 0xff93bd5c,
      Ground.forest: 0xff3f8049,
      Ground.wetland: 0xff63a06a,
      Ground.beach: 0xfff8e6bd,
      Ground.rock: 0xffa8957f,
    },
    Landscape.mistyMarsh => const {
      Ground.meadow: 0xff84976a,
      Ground.forest: 0xff57755a,
      Ground.wetland: 0xff6c7f58,
      Ground.beach: 0xffb8ad84,
      Ground.rock: 0xff777a74,
    },
    Landscape.terracedHills => const {
      Ground.meadow: 0xff96bf5e,
      Ground.forest: 0xff5a8f4e,
      Ground.wetland: 0xff7fb487,
      Ground.beach: 0xffdccb98,
      Ground.rock: 0xff908c80,
    },
    Landscape.volcanicIsland => const {
      Ground.meadow: 0xff757a55,
      Ground.forest: 0xff41683f,
      Ground.wetland: 0xff6c8f78,
      Ground.beach: 0xff625c66,
      Ground.rock: 0xff4a4450,
    },
    Landscape.autumnWoodland => const {
      Ground.meadow: 0xffa59a54,
      Ground.forest: 0xffa0763f,
      Ground.wetland: 0xff878a4e,
      Ground.beach: 0xffdcc08a,
      Ground.rock: 0xff8a7f76,
    },
    Landscape.tundra => const {
      Ground.meadow: 0xffb5c8c7,
      Ground.forest: 0xff789b9c,
      Ground.wetland: 0xff89aba4,
      Ground.beach: 0xffd6dce1,
      Ground.rock: 0xff737d96,
    },
    Landscape.desert => const {
      Ground.meadow: 0xffe2ad69,
      Ground.forest: 0xffbdb66b,
      Ground.wetland: 0xff87aa6a,
      Ground.beach: 0xfff4cb88,
      Ground.rock: 0xffbd6949,
    },
  };
  // the open sea, from the beach outwards.
  final (near, middle, far) = switch (t.landscape) {
    Landscape.tropicalCoast => (0xff8ff0dc, 0xff3cbccb, 0xff1f7fb0),
    Landscape.volcanicIsland => (0xff6cc4bd, 0xff2f87a0, 0xff1f5784),
    Landscape.mistyMarsh => (0xff8fb8a8, 0xff557f86, 0xff375a6e),
    _ => (0xff74bcbc, 0xff3f7c98, 0xff28507a),
  };
  final (shallow, deep) = switch (t.landscape) {
    Landscape.mushroomForest => (0xff6cc5ba, 0xff265078),
    Landscape.crystalHighlands => (0xff91eaeb, 0xff4e75bf),
    Landscape.tundra => (0xff99d6e3, 0xff447596),
    Landscape.desert => (0xff6ed9bd, 0xff2b9293),
    Landscape.temperate => (0xff69aab3, 0xff3f7f96),
    Landscape.tropicalCoast => (0xff86f6de, 0xff1fa6cc),
    Landscape.autumnWoodland => (0xff74aaa0, 0xff3d6f7d),
    Landscape.mistyMarsh => (0xff86ab98, 0xff3f6a68),
    Landscape.terracedHills => (0xff8fd0c0, 0xff4590a0),
    // hot springs: milky and pale.
    Landscape.volcanicIsland => (0xffc4f0e4, 0xff5cc0c2),
  };
  // per-cell ground colour, blended between cells for soft borders.
  final cellColor = Uint32List(t.width * t.height);
  for (var i = 0; i < cellColor.length; i++) {
    final g = t.ground[i];
    final land = g.water ? (t.coastal ? Ground.beach : Ground.meadow) : g;
    final color = palette[land]!;
    cellColor[i] = cold && g == Ground.meadow
        ? _lerp(color, 0xfff1f6fa, ((t.elevation[i] - .35) * 2.4).clamp(0, 1))
        : color;
  }
  final rivers = _paintRivers(t, w, h);

  // per-cell texture hash, and masks resolved once: pair k -> [2k], [2k+1].
  final cellHash = Uint32List(t.width * t.height);
  final shiftX = Uint8List(cellHash.length),
      shiftY = Uint8List(cellHash.length);
  final cellDense = Float64List(t.width * t.height);
  for (var i = 0; i < cellDense.length; i++) {
    final x = i % t.width, y = i ~/ t.width;
    cellHash[i] = hash(t.seed, x, y, 41);
    shiftX[i] = (cellHash[i] >>> 4) % 12;
    shiftY[i] = (cellHash[i] >>> 8) % 12;
    cellDense[i] =
        patch.at(x * 12 / 23 + 40, y * 12 / 23) + (cellHash[i] >>> 12) % 8 / 20;
  }
  final textures = {
    ..._textures,
    if (t.landscape == Landscape.mushroomForest)
      Ground.meadow: ('tex-leaves', 'tex-grass-a', .9),
    if (t.landscape == Landscape.autumnWoodland)
      Ground.meadow: ('tex-grass-a', 'tex-leaves', .9),
    if (t.landscape == Landscape.crystalHighlands)
      Ground.meadow: ('tex-stones', 'tex-grit', .94),
    if (dry) Ground.meadow: ('tex-desert', 'tex-dune', .93),
    if (t.landscape == Landscape.mistyMarsh)
      Ground.meadow: ('tex-grass-a', 'swamp-ground', .9),
    if (t.landscape == Landscape.volcanicIsland)
      Ground.meadow: ('tex-grit', 'tex-grass-b', .88),
    if (cold) Ground.meadow: ('tex-grit', 'tex-gravel', .93),
  };
  final resolved = <Uint8List?>[
    for (final (a, b, _) in textures.values) ...[masks[a], masks[b]],
    masks['tex-wave-a'],
    masks['tex-wave-b'],
    masks['tex-sand'],
    masks['tex-sand'],
  ];

  final x14 = NoiseRows(warpX, w, 14), y14 = NoiseRows(warpY, w, 14);
  final x9 = NoiseRows(warpX, w, 9), y9 = NoiseRows(warpY, w, 9);
  final edge = NoiseRows(jitter, w, 5),
      sparkle = NoiseRows(patch, w, 7, yPeriod: 3);
  final broad = NoiseRows(patch, w, 40),
      medium = NoiseRows(patch, w, 40, octave: 1),
      fine = NoiseRows(patch, w, 40, octave: 2);
  final pairs = [for (final g in Ground.values) _texturePair[g] ?? -1];
  final shades = [for (final g in Ground.values) textures[g]?.$3 ?? 1.0];
  final depth = t.depth, width = t.width, height = t.height;
  final terraced = t.landscape == Landscape.terracedHills;
  final fiery = t.landscape == Landscape.volcanicIsland;
  final elevation = t.elevation;
  // red and blue swap places: pixels are stored little-endian.
  int swap(int c) =>
      0xff000000 | (c & 255) << 16 | c & 0xff00 | (c >>> 16) & 255;
  void paintRow(int py) {
    final dx = x14.row(py),
        dy = y14.row(py),
        tx9 = x9.row(py),
        ty9 = y9.row(py);
    final jitterRow = edge.row(py), sparkleRow = sparkle.row(py);
    final p0 = broad.row(py), p1 = medium.row(py), p2 = fine.row(py);
    final tileY = py % 12;
    for (var px = 0, tileX = 0; px < w; px++, tileX++) {
      if (tileX == 12) tileX = 0;
      // sample cell fields at a noise-warped spot so the 12px grid never shows.
      final cx = (px + .5) / cellPixels - .5 + (dx[px] - .5) * .9;
      final cy = (py + .5) / cellPixels - .5 + (dy[px] - .5) * .9;
      final river = rivers[py * w + px];
      // depth, hillshade and colour share the same four neighbours.
      final ix = cx.floor(), iy = cy.floor(), u = cx - ix, v = cy - iy;
      final x0 = ix < 0 ? 0 : ix, x1 = ix + 1 >= width ? width - 1 : ix + 1;
      final y0 = (iy < 0 ? 0 : iy) * width,
          y1 = (iy + 1 >= height ? height - 1 : iy + 1) * width;
      final a = y0 + x0, b = y0 + x1, c = y1 + x0, e = y1 + x1;
      final d = math.max(
        _sample(depth, a, b, c, e, u, v) + (jitterRow[px] - .5) * .16,
        river,
      );
      // ground type from a gently warped nearest cell, for organic borders.
      final gx = ((px + (tx9[px] - .5) * 9) / cellPixels).floor();
      final gy = ((py + (ty9[px] - .5) * 9) / cellPixels).floor();
      final wx = gx < 0
          ? 0
          : gx >= width
          ? width - 1
          : gx;
      final wy = gy < 0
          ? 0
          : gy >= height
          ? height - 1
          : gy;
      final cell = wy * width + wx, g = t.ground[cell];
      // texture pixel of the warped cell's tile: variant and mirror by hash.
      final th = cellHash[cell];
      // shift the tile within the cell so marks never line up in rows.
      var tx = tileX + shiftX[cell], ty = tileY + shiftY[cell];
      if (tx >= 12) tx -= 12;
      if (ty >= 12) ty -= 12;
      final lx = (th & 2) != 0 ? 11 - tx : tx;
      final pixel = ty * 12 + lx, variant = th & 1;
      final dither = _bayer[(py & 3) * 4 + (px & 3)] / 16;
      int color;
      if (d > 0) {
        final fresh = river > 0 || g == Ground.lake || g == Ground.river;
        if (d < .07) {
          color = _foam;
        } else if (fresh) {
          color = _lerp(shallow, deep, ((d - .07) * 2.5).clamp(0, 1));
        } else {
          final k = ((d - .07) * 1.3).clamp(0.0, 1.0);
          color = k < .5
              ? _lerp(near, middle, k * 2)
              : _lerp(middle, far, (k - .5) * 2);
        }
        // the sheet's ripple marks, faintly, on some open water cells.
        if (d > .14 && !(river > 0) && g.water && th % 5 == 0) {
          if (resolved[_wave * 2 + variant]?[pixel] == 1) {
            color = _shade(color, 1.1);
          }
        }
        // faint dithered sparkle on water.
        if (sparkleRow[px] > .78 && dither < .25) {
          color = _shade(color, 1.08);
        }
      } else {
        if (g == Ground.beach && d > -.1) {
          color = cold ? 0xff92acbb : (fiery ? 0xff4c4852 : _wetSand);
          if (resolved[_wetSandTex * 2 + variant]?[pixel] == 1) {
            color = _shade(color, .92);
          }
        } else {
          // three tones from slow patches, dithered at their edges.
          final p =
              (p0[px] + .5 * p1[px] + .25 * p2[px]) / 1.75 +
              (dither - .5) * .12;
          color = _shade(
            _blend(cellColor, a, b, c, e, u, v),
            p > .56
                ? 1.07
                : p > .44
                ? 1.0
                : .93,
          );
          final pair = pairs[g.index];
          // patchy: some cells bare, so the pattern never tiles evenly.
          final dense = cellDense[cell];
          if (pair >= 0 &&
              dense > .42 &&
              resolved[pair * 2 + variant]?[pixel] == 1) {
            color = _shade(color, shades[g.index]);
          }
        }
        if (terraced && (g == Ground.meadow || g == Ground.forest)) {
          // steps cut into the hill, with flooded rice on the wider ones (25e).
          double step(double du, double dv) =>
              _sample(elevation, a, b, c, e, u + du, v + dv) * 13;
          final here = step(0, 0), level = here.floor();
          if (step(0, .17).floor() != level || step(.09, 0).floor() != level) {
            color = _shade(color, .7);
          } else if (step(0, -.1).floor() != level) {
            color = _shade(color, 1.14);
          } else if (g == Ground.meadow) {
            final wet = p0[px] + (level.isEven ? .07 : -.07);
            if (wet > .56) {
              color = wet < .575
                  ? _shade(color, .82) // the bank round the field
                  : px % 4 == 0 && py % 3 != 0
                  ? 0xff6fa84e // rice in rows
                  : _lerp(color, 0xff9cd0c4, .72);
              if (wet >= .575) {
                marks?[py * w + px] = swap(
                  _shade(
                    px % 4 == 0 && py % 3 != 0
                        ? 0xff000000 | riceShade << 16
                        : px.isEven
                        ? 0xff000000 | riceShade
                        : 0xff000000 | riceShade << 8,
                    _sample(light, a, b, c, e, u, v),
                  ),
                );
              }
            }
          }
        } else if (fiery && g == Ground.rock) {
          // cooled rock, split by thin warm cracks (25f).
          final crack = (p1[px] + .3 * p2[px] - .65).abs();
          if (crack < .012) {
            color = 0xffd8602c;
          } else if (crack < .04) {
            color = 0xff352f3a;
          }
        }
        color = _shade(color, _sample(light, a, b, c, e, u, v));
      }
      pixels[py * w + px] = swap(color);
    }
  }

  for (var py = 0; py < h; py++) {
    final row = py ~/ cellPixels * width;
    for (var x = 0; x < width; x++) {
      final i = row + x, at = py * w + x * cellPixels;
      final color = t.ground[i].water ? shallow : cellColor[i];
      pixels.fillRange(at, at + cellPixels, swap(color));
    }
  }
  return (out, paintRow);
}

// river channels as smoothed, meandering lines; values are water depth (<0 dry).
Float32List _paintRivers(Terrain t, int w, int h) {
  final field = Float32List(w * h)..fillRange(0, w * h, -1);
  final wobble = ValueNoise(hash(t.seed, 25));
  for (final path in t.rivers) {
    if (path.length < 2) continue;
    var pts = <(double, double, double)>[]; // x, y, radius
    for (var k = 0; k < path.length; k++) {
      final i = path[k], x = i % t.width, y = i ~/ t.width;
      final cx = x * cellPixels + 6.0, cy = y * cellPixels + 6.0;
      // nudge sideways so the channel meanders inside its cells.
      final ox = (wobble.at(cx / 30, cy / 30) - .5) * 8;
      final oy = (wobble.at(cy / 30 + 50, cx / 30) - .5) * 8;
      final f = math.min(t.flow[i], 5);
      pts.add((cx + ox, cy + oy, 1.8 + f * .7 + k / path.length * 1.2));
    }
    for (var pass = 0; pass < 3; pass++) {
      // Chaikin corner cutting keeps the ends and rounds the bends.
      final next = <(double, double, double)>[pts.first];
      for (var k = 0; k < pts.length - 1; k++) {
        final (ax, ay, ar) = pts[k];
        final (bx, by, br) = pts[k + 1];
        next.add((
          ax * .75 + bx * .25,
          ay * .75 + by * .25,
          ar * .75 + br * .25,
        ));
        next.add((
          ax * .25 + bx * .75,
          ay * .25 + by * .75,
          ar * .25 + br * .75,
        ));
      }
      next.add(pts.last);
      pts = next;
    }
    for (var k = 0; k < pts.length - 1; k++) {
      final (ax, ay, ar) = pts[k];
      final (bx, by, br) = pts[k + 1];
      final len = math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
      final steps = math.max(1, len.ceil());
      for (var st = 0; st <= steps; st++) {
        final f = st / steps;
        final x = ax + (bx - ax) * f, y = ay + (by - ay) * f;
        final r = ar + (br - ar) * f;
        for (var py = (y - r - 1).floor(); py <= (y + r + 1).ceil(); py++) {
          for (var px = (x - r - 1).floor(); px <= (x + r + 1).ceil(); px++) {
            if (px < 0 || py < 0 || px >= w || py >= h) continue;
            final dx = px + .5 - x, dy = py + .5 - y;
            final v = (1 - math.sqrt(dx * dx + dy * dy) / r) * .35 + .02;
            final o = py * w + px;
            if (v > field[o]) field[o] = v;
          }
        }
      }
    }
  }
  return field;
}

/// pixel size of the painted map.
math.Point<int> terrainPixels(Terrain t) =>
    math.Point(t.width * cellPixels, t.height * cellPixels);
