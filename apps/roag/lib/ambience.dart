import 'dart:math' as math;

import 'daylight.dart';
import 'seasons.dart';
import 'terrain.dart';
import 'weather.dart';

/// how loud each ambience bed should be for what is on screen, the time of
/// day, the season and the sky. 'shore' and 'jungle' drive spaced one-shots.
Map<String, double> ambientMix(
  Terrain t, {
  required int left,
  required int top,
  required int right,
  required int bottom,
  required double day,
  required Weather weather,
  double zoom = 3,
}) {
  final l = left.clamp(0, t.width - 1), r = right.clamp(0, t.width - 1);
  final tp = top.clamp(0, t.height - 1), b = bottom.clamp(0, t.height - 1);
  final w = r - l + 1, h = b - tp + 1;
  final stride = math.max(1, math.sqrt(w * h / 400).floor()); // ~400 samples
  var n = 0, coast = 0, river = 0, lake = 0, trees = 0, land = 0;
  for (var y = tp; y <= b; y += stride) {
    for (var x = l; x <= r; x += stride) {
      n++;
      switch (t.at(x, y)) {
        case Ground.beach || Ground.shallows:
          coast++;
        case Ground.river:
          river++;
        case Ground.lake:
          lake++;
        case Ground.forest:
          trees++;
          land++;
        case Ground.meadow || Ground.wetland:
          land++;
        case Ground.deep || Ground.rock:
          break;
      }
    }
  }
  if (n == 0) return const {};
  final light = Daylight(day), season = Seasons(day);
  final night = light.night, winter = season.winter;
  final dry = 1 - math.max(weather.rain, weather.snow);
  // zoomed in, the near sounds come forward a little.
  final near = 1 + .25 * ((zoom - 3) / 5).clamp(0.0, 1.0);
  double frac(int c, double k) => math.min(1.0, c / n * k);
  return {
    'shore': math.min(1.0, frac(coast, 4) * near),
    'river': math.min(.5, (frac(river, 6) + frac(lake, 1.5) * .3) * .45 * near),
    'birds': math.min(
      .35,
      (1 - night) *
          (frac(trees, 3) + frac(land, 1) * .3) *
          dry *
          (1 - .7 * winter) *
          .4 *
          near,
    ),
    // jungle birds call among the coast's trees (24a).
    'jungle': t.landscape == Landscape.tropicalCoast
        ? math.min(1.0, (1 - night) * frac(trees, 4) * dry * near)
        : 0,
    'night': math.min(.35, night * (1 - winter) * frac(land, 1.5) * dry * .35),
    'rain': weather.rain * .5,
    'wind': math.min(
      .45,
      .06 +
          .2 * weather.cloud +
          .2 * weather.wind +
          .15 * weather.fog +
          .12 * winter +
          .1 * weather.snow,
    ),
  };
}
