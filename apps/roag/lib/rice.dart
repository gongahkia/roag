import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'details.dart';
import 'land_life.dart';
import 'markets.dart' show inSight;
import 'residents.dart';
import 'rng.dart';
import 'seasonal_life.dart' show Visitor;
import 'seasons.dart';
import 'terrain_image.dart' show cellPixels;
import 'town.dart';
import 'weather.dart';

// the hills' rice through the year (27a). The terrain painter marks each
// pixel of a field: red for the rows planted first, blue for the rows that
// fill in later, green for the water between. One colour matrix turns those
// marks into the season's colours, so nothing is painted again.

typedef _Look = (double, int, int, double); // time, water, plants, fullness

/// from spring's start: flooded, planted, green, gold, cut, bare.
const _year = <_Look>[
  (0, 0xff9ac4cf, 0xff9ac4cf, 0),
  (.24, 0xff9ac4cf, 0xff9cc88c, 0),
  (.6, 0xff9ccfd0, 0xff7dbb57, 0),
  (1, 0xff94c9b4, 0xff6fb04c, .25),
  (1.5, 0xff80b474, 0xff5c9e40, .9),
  (2, 0xff94ab54, 0xff7da544, 1),
  (2.35, 0xffc09c40, 0xffe6be50, 1),
  (2.55, 0xffc09c40, 0xffe6be50, 1),
  (2.88, 0xff97805a, 0xffbf9f62, .1),
  (3.7, 0xff877354, 0xffa58c5e, 0),
  (4, 0xff9ac4cf, 0xff9ac4cf, 0),
];

/// the colours of the water and the plants, and how full the rows are.
({Color water, Color plants, double full}) riceLook(Seasons season) {
  final t = season.index + season.into / Seasons.length;
  var k = 0;
  while (k < _year.length - 2 && _year[k + 1].$1 <= t) {
    k++;
  }
  final a = _year[k], b = _year[k + 1];
  final f = ((t - a.$1) / (b.$1 - a.$1)).clamp(0.0, 1.0);
  return (
    water: Color.lerp(Color(a.$2), Color(b.$2), f)!,
    plants: Color.lerp(Color(a.$3), Color(b.$3), f)!,
    full: a.$4 + (b.$4 - a.$4) * f,
  );
}

/// how strong a mark is stored, leaving room for sunlit slopes.
const riceShade = 210;

ColorFilter riceFilter(Seasons season) {
  final look = riceLook(season);
  final late = Color.lerp(look.water, look.plants, look.full)!;
  const s = 255 / riceShade;
  List<double> row(double Function(Color) c) => [
    c(look.plants) * s,
    c(look.water) * s,
    c(late) * s,
    0,
    0,
  ];
  return ColorFilter.matrix([
    ...row((c) => c.r),
    ...row((c) => c.g),
    ...row((c) => c.b),
    0, 0, 0, 1, 0, //
  ]);
}

/// the fields: which cells are mostly rice, and where people work them.
class RiceFields {
  RiceFields(this.town, Uint8List marks) {
    final t = town.terrain, w = t.width, wide = w * cellPixels;
    for (var y = 0; y < t.height; y++) {
      for (var x = 0; x < w; x++) {
        var n = 0;
        for (var py = 1; py < cellPixels; py += 2) {
          final row = (y * cellPixels + py) * wide + x * cellPixels;
          for (var px = 1; px < cellPixels; px += 2) {
            if (marks[(row + px) * 4 + 3] > 0) n++;
          }
        }
        if (n >= 24) cells.add(y * w + x); // of 36
      }
    }
  }

  final Town town;
  final cells = <int>{};

  /// the middle cell of each field that is worked, near the homes.
  final plots = <int>[];

  void settle(Details details, LandSites land, Iterable<Detail> shown) {
    plots.clear();
    final t = town.terrain, w = t.width;
    final most = math.min(3, town.storeys.length ~/ 8);
    if (most == 0) return;
    final used = {for (final d in shown) t.index(d.x, d.y)};
    bool open(int i) =>
        cells.contains(i) &&
        !used.contains(i) &&
        t.propCells[i] == 0 &&
        !town.storeys.containsKey(i) &&
        !details.clears(i);
    final near = land.near;
    final fits = [
      for (final i in cells)
        if (near[i] >= 2 &&
            near[i] <= 6 &&
            open(i) &&
            open(i - 1) &&
            open(i + 1) &&
            [i - 1, i, i + 1].every((c) => inSight(details, c)))
          i,
    ];
    int by(int a, int b) =>
        hash(t.seed, a, 1010).compareTo(hash(t.seed, b, 1010));
    for (final i in fits..sort(by)) {
      if (plots.length >= most) break;
      if (plots.every(
        (o) => (o % w - i % w).abs() + (o ~/ w - i ~/ w).abs() >= 8,
      )) {
        plots.add(i);
      }
    }
  }

  /// people planting in spring and cutting in autumn, by day when it is dry,
  /// and the sheaves they leave until the snow (27b).
  List<Visitor> life({
    required List<Person> people,
    required Seasons season,
    required Weather sky,
    required double day,
    required double clock,
  }) {
    if (plots.isEmpty || season.index.isOdd) return const [];
    final adults = [
      for (final p in people)
        if (!p.child) p,
    ];
    if (adults.isEmpty) return const [];
    final out = <Visitor>[];
    final w = town.terrain.width, seed = town.terrain.seed;
    final f = day - day.floor(), into = season.into;
    double span(double x, double from, double to, double fade) =>
        (math.min(x - from, to - x) / fade).clamp(0.0, 1.0);
    final hours = span(f, .13, .52, .03) * (1 - sky.rain * 1.6).clamp(0, 1);
    final planting = season.index == 0 ? span(into, 1, 3, .05) : 0.0;
    final cutting = season.index == 2 ? span(into, 2, 4, .05) : 0.0;
    final cut = season.index == 2 ? ((into - 2.2) / 1.4).clamp(0.0, 1.0) : 0.0;
    for (final (n, i) in plots.indexed) {
      final x = (i % w + .5) * cellPixels, y = (i ~/ w + 1) * cellPixels - 2.0;
      final work = hours * math.max(planting, cutting);
      for (var k = 0; k < 3 && work > 0; k++) {
        final who = adults[hash(seed, i, k, 1011) % adults.length];
        // a slow line across the field and back, never quite in step.
        final t = clock / 26 + n * .4;
        final along = math.sin(t * math.pi) * 7;
        out.add(
          Visitor(
            x + (k - 1) * 11 + along,
            y + (k.isOdd ? 2 : 0),
            skater: who,
            facing: math.cos(t * math.pi) >= 0 ? 1 : -1,
            alpha: work,
            wings: (clock + k * .9 + n) % 2.6 < 1.7, // bent over the rows
            straw: true,
          ),
        );
      }
      final sheaves = (cut * 5).floor();
      for (var k = 0; k < sheaves; k++) {
        out.add(
          Visitor(
            x - 18 + k * 9 + hash(seed, i, k, 1012) % 3,
            y - 11 + hash(seed, i, k, 1014) % 3,
            sprite: 'village-wheat',
            tint: 0xfff0c95c,
            size: 9,
            facing: k.isOdd ? 1 : -1,
            alpha: 1 - season.snow,
            shadow: true,
          ),
        );
      }
    }
    return out;
  }

  final _paint = Paint();

  /// flooded fields catch the light in spring, before the rice is up.
  void glint(Canvas canvas, Rect view, Seasons season, double t, double sun) {
    if (season.index != 0 || sun <= 0) return;
    final amount = sun * (1 - season.into / Seasons.length);
    final terrain = town.terrain, w = terrain.width, seed = terrain.seed;
    final x0 = math.max(0, view.left ~/ cellPixels);
    final x1 = math.min(w - 1, view.right ~/ cellPixels);
    final y0 = math.max(0, view.top ~/ cellPixels);
    final y1 = math.min(terrain.height - 1, view.bottom ~/ cellPixels);
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final h = hash(seed, x, y, 1013);
        if (h % 3 > 0 || !cells.contains(y * w + x)) continue;
        final blink = math.sin(t * 1.3 + h % 29);
        if (blink < .5) continue;
        _paint.color = Color.fromRGBO(255, 255, 246, (blink - .5) * amount);
        final px = x * cellPixels + 1.0 + (h >> 5) % 7;
        canvas.drawRect(
          Rect.fromLTWH(px, y * cellPixels + 2.0 + (h >> 9) % 8, 3, 1),
          _paint,
        );
      }
    }
  }
}
