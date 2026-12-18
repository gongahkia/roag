import 'dart:typed_data';

import 'noise.dart';
import 'rng.dart';
import 'terrain.dart';

/// sub-pixels per cell in the snow layer: each is 3 world pixels, chunky
/// like the sprites.
const snowRes = 4;

/// RGBA snow and ice for a snow level (0..1): patchy white on land that fills
/// in as the level rises, and ice on lakes and shallows. Deep sea and rivers
/// stay open.
Uint8List paintSnow(Terrain t, double snow) {
  final w = t.width * snowRes, h = t.height * snowRes;
  final out = Uint8List(w * h * 4);
  if (snow <= 0) return out;
  final drift = ValueNoise(hash(t.seed, 120));
  // the terrain painter's warp, so ice edges follow the painted shores.
  final warpX = ValueNoise(hash(t.seed, 23)),
      warpY = ValueNoise(hash(t.seed, 24));
  const px = 12 / snowRes;
  for (var sy = 0; sy < h; sy++) {
    for (var sx = 0; sx < w; sx++) {
      final wx = sx * px + px / 2, wy = sy * px + px / 2;
      final cx = ((wx + (warpX.at(wx / 9, wy / 9) - .5) * 9) / 12)
          .floor()
          .clamp(0, t.width - 1);
      final cy = ((wy + (warpY.at(wx / 9, wy / 9) - .5) * 9) / 12)
          .floor()
          .clamp(0, t.height - 1);
      final g = t.at(cx, cy);
      final n =
          drift.fbm(sx / 14, sy / 14, octaves: 3) +
          (hash(t.seed, sx, sy, 121) % 100) / 100 * .12;
      int r, gr, b, a;
      if (g == Ground.lake || g == Ground.shallows) {
        if (n > snow * 1.3) continue;
        (r, gr, b, a) = (207, 226, 234, 200);
      } else if (g == Ground.deep || g == Ground.river) {
        continue;
      } else {
        // patchy: some ground shows through even at full snow.
        if (n > snow * .5 + .12) continue;
        (r, gr, b, a) = (238, 243, 246, 240);
      }
      final o = (sy * w + sx) * 4;
      out[o] = r;
      out[o + 1] = gr;
      out[o + 2] = b;
      out[o + 3] = a;
    }
  }
  return out;
}
