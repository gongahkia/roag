import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'noise.dart';
import 'rng.dart';
import 'terrain.dart';

const cellPixels = 12;

// three shades per ground, darkest last.
const _palette = <Ground, List<int>>{
  Ground.meadow: [0xff77a656, 0xff6b9a4f, 0xff5f8d48],
  Ground.forest: [0xff4f7f44, 0xff48743e, 0xff3f6837],
  Ground.wetland: [0xff62906a, 0xff58855f, 0xff4d7855],
  Ground.beach: [0xffe3d19c, 0xffd9c58f, 0xffcdb882],
  Ground.rock: [0xff9c9b92, 0xff8e8d85, 0xff7f7e77],
};
const _foam = 0xffe6f0e8, _wetSand = 0xffbfac7e;

// 4x4 ordered dither thresholds in [0, 1).
const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

int _lerp(int a, int b, double t) {
  int ch(int s) =>
      (((a >> s) & 255) + ((((b >> s) & 255) - ((a >> s) & 255)) * t))
          .round()
          .clamp(0, 255);
  return 0xff000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

int _shade(int c, double k) {
  int ch(int s) => (((c >> s) & 255) * k).round().clamp(0, 255);
  return 0xff000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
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

/// RGBA pixels for the whole map, one 12x12 block per cell. With [masks], the
/// Urizen ground textures are stamped over the painted colours.
Uint8List paintTerrain(Terrain t, [Map<String, Uint8List> masks = const {}]) {
  final w = t.width * cellPixels, h = t.height * cellPixels;
  final out = Uint8List(w * h * 4);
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

  // per-cell ground colour, blended between cells for soft borders.
  final cellColor = Int32List(t.width * t.height);
  for (var i = 0; i < cellColor.length; i++) {
    final g = t.ground[i];
    final land = g.water ? (t.coastal ? Ground.beach : Ground.meadow) : g;
    cellColor[i] = _palette[land]![1];
  }
  final rivers = _paintRivers(t, w, h);

  int blend(double cx, double cy) {
    final x0 = cx.floorToDouble(), y0 = cy.floorToDouble();
    final u = cx - x0, v = cy - y0;
    int ix(double a) => a.toInt().clamp(0, t.width - 1);
    int iy(double a) => a.toInt().clamp(0, t.height - 1);
    final a = cellColor[t.index(ix(x0), iy(y0))];
    final b = cellColor[t.index(ix(x0 + 1), iy(y0))];
    final c = cellColor[t.index(ix(x0), iy(y0 + 1))];
    final d = cellColor[t.index(ix(x0 + 1), iy(y0 + 1))];
    return _lerp(_lerp(a, b, u), _lerp(c, d, u), v);
  }

  double sample(Float64List f, double cx, double cy) {
    final x0 = cx.floorToDouble(), y0 = cy.floorToDouble();
    final u = cx - x0, v = cy - y0;
    int ix(double a) => a.toInt().clamp(0, t.width - 1);
    int iy(double a) => a.toInt().clamp(0, t.height - 1);
    final a = f[t.index(ix(x0), iy(y0))], b = f[t.index(ix(x0 + 1), iy(y0))];
    final c = f[t.index(ix(x0), iy(y0 + 1))];
    final d = f[t.index(ix(x0 + 1), iy(y0 + 1))];
    final top = a + (b - a) * u, bottom = c + (d - c) * u;
    return top + (bottom - top) * v;
  }

  // per-cell texture hash, and masks resolved once: pair k -> [2k], [2k+1].
  final cellHash = Uint32List(t.width * t.height);
  for (var i = 0; i < cellHash.length; i++) {
    cellHash[i] = hash(t.seed, i % t.width, i ~/ t.width, 41);
  }
  final cellDense = Float64List(t.width * t.height);
  for (var i = 0; i < cellDense.length; i++) {
    final x = i % t.width, y = i ~/ t.width;
    cellDense[i] =
        patch.at(x * 12 / 23 + 40, y * 12 / 23) + (cellHash[i] >> 12) % 8 / 20;
  }
  final resolved = <Uint8List?>[
    for (final (a, b, _) in _textures.values) ...[masks[a], masks[b]],
    masks['tex-wave-a'],
    masks['tex-wave-b'],
    masks['tex-sand'],
    masks['tex-sand'],
  ];

  for (var py = 0; py < h; py++) {
    for (var px = 0; px < w; px++) {
      // sample cell fields at a noise-warped spot so the 12px grid never shows.
      final cx =
          (px + .5) / cellPixels - .5 + (warpX.at(px / 14, py / 14) - .5) * .9;
      final cy =
          (py + .5) / cellPixels - .5 + (warpY.at(px / 14, py / 14) - .5) * .9;
      final river = rivers[py * w + px];
      final d = math.max(
        sample(t.depth, cx, cy) + (jitter.at(px / 5, py / 5) - .5) * .16,
        river,
      );
      // ground type from a gently warped nearest cell, for organic borders.
      final wx = ((px + (warpX.at(px / 9, py / 9) - .5) * 9) / cellPixels)
          .floor()
          .clamp(0, t.width - 1);
      final wy = ((py + (warpY.at(px / 9, py / 9) - .5) * 9) / cellPixels)
          .floor()
          .clamp(0, t.height - 1);
      final g = t.at(wx, wy);
      // texture pixel of the warped cell's tile: variant and mirror by hash.
      final th = cellHash[t.index(wx, wy)];
      // shift the tile within the cell so marks never line up in rows.
      final tx = (px + (th >> 4) % 12) % 12, ty = (py + (th >> 8) % 12) % 12;
      final lx = (th & 2) != 0 ? 11 - tx : tx;
      int texel(int pair) {
        final m = resolved[pair * 2 + (th & 1)];
        return m == null ? 0 : m[ty * 12 + lx];
      }

      final dither = _bayer[(py & 3) * 4 + (px & 3)] / 16;
      int color;
      if (d > 0) {
        final fresh = river > 0 || g == Ground.lake || g == Ground.river;
        if (d < .07) {
          color = _foam;
        } else if (fresh) {
          color = _lerp(0xff69aab3, 0xff3f7f96, ((d - .07) * 2.5).clamp(0, 1));
        } else {
          final k = ((d - .07) * 1.3).clamp(0.0, 1.0);
          color = k < .5
              ? _lerp(0xff74bcbc, 0xff3f7c98, k * 2)
              : _lerp(0xff3f7c98, 0xff28507a, (k - .5) * 2);
        }
        // the sheet's ripple marks, faintly, on some open water cells.
        if (d > .14 && !(river > 0) && g.water && th % 5 == 0) {
          if (texel(_wave) == 1) {
            color = _shade(color, 1.1);
          }
        }
        // faint dithered sparkle on water.
        if (patch.at(px / 7, py / 3) > .78 && dither < .25) {
          color = _shade(color, 1.08);
        }
      } else {
        if (g == Ground.beach && d > -.1) {
          color = _wetSand;
          if (texel(_wetSandTex) == 1) color = _shade(color, .92);
        } else {
          // three tones from slow patches, dithered at their edges.
          final p =
              patch.fbm(px / 40, py / 40, octaves: 3) + (dither - .5) * .12;
          color = _shade(
            blend(cx, cy),
            p > .56
                ? 1.07
                : p > .44
                ? 1.0
                : .93,
          );
          final tex = _textures[g];
          final pair = tex == null ? -1 : _texturePair[g]!;
          // patchy: some cells bare, so the pattern never tiles evenly.
          final dense = cellDense[t.index(wx, wy)];
          if (tex != null && dense > .42 && texel(pair) == 1) {
            color = _shade(color, tex.$3);
          }
        }
        color = _shade(color, sample(light, cx, cy));
      }
      final o = (py * w + px) * 4;
      out[o] = (color >> 16) & 255;
      out[o + 1] = (color >> 8) & 255;
      out[o + 2] = color & 255;
      out[o + 3] = 255;
    }
  }
  return out;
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
