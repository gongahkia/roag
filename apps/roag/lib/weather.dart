import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'celebrations.dart' show Celebrations;
import 'daylight.dart';
import 'details.dart';
import 'noise.dart';
import 'rng.dart';
import 'seasons.dart';
import 'snow.dart';
import 'sprites.dart';
import 'terrain.dart';
import 'terrain_image.dart' show cellPixels;

part 'atmosphere.dart';
part 'skies.dart';
part 'moments.dart';
part 'land_moments.dart';
part 'rare_sights.dart';

/// the sky for a half-day slot, picked by seed and season, blending in from
/// the previous slot over its first part. All drawn in code.
class Weather {
  factory Weather(
    int seed,
    double day, [
    Landscape landscape = Landscape.temperate,
  ]) {
    final slot = (day * 2).floor();
    final now = _pick(seed, slot, landscape);
    final into = day * 2 - slot, blend = (into / .16).clamp(0.0, 1.0);
    if (slot <= 0) return now;
    final before = _pick(seed, slot - 1, landscape);
    final bow = _bowAfter(before, now, slot, into);
    if (blend >= 1) return bow > 0 ? now._with(bow: bow) : now;
    double mix(double a, double b) => a + (b - a) * blend;
    return Weather._(
      mix(before.cloud, now.cloud),
      mix(before.rain, now.rain),
      mix(before.snow, now.snow),
      mix(before.fog, now.fog),
      blend < .5 ? before.name : now.name,
      dust: mix(before.dust, now.dust),
      spores: mix(before.spores, now.spores),
      glints: mix(before.glints, now.glints),
      storm: mix(before.storm, now.storm),
      wind: mix(before.wind, now.wind),
      bow: bow,
    );
  }

  Weather._(
    this.cloud,
    this.rain,
    this.snow,
    this.fog,
    this.name, {
    this.dust = 0,
    this.spores = 0,
    this.glints = 0,
    this.storm = 0,
    this.wind = 0,
    this.bow = 0,
  });

  Weather _with({double? storm, double? wind, double? bow}) => Weather._(
    cloud,
    rain,
    snow,
    fog,
    name,
    dust: dust,
    spores: spores,
    glints: glints,
    storm: storm ?? this.storm,
    wind: wind ?? this.wind,
    bow: bow ?? this.bow,
  );

  /// a fixed sky by name for dev previews.
  static Weather? named(String? name) => switch (name) {
    'clear' => Weather._(.15, 0, 0, 0, 'clear'),
    'cloudy' => Weather._(.7, 0, 0, 0, 'cloudy'),
    'rain' => Weather._(.85, 1, 0, 0, 'rain'),
    'snow' => Weather._(.7, 0, 1, 0, 'snow'),
    'dust' => Weather._(.25, 0, 0, 0, 'dust', dust: 1),
    'spores' => Weather._(.35, 0, 0, 0, 'spores', spores: 1),
    'glints' => Weather._(.1, 0, 0, 0, 'glints', glints: 1),
    'fog' => Weather._(.4, 0, 0, 1, 'fog'),
    'storm' => Weather._(1, 1, 0, 0, 'storm', storm: 1),
    'windy' => Weather._(.3, 0, 0, 0, 'windy', wind: 1),
    'rainbow' => Weather._(.3, 0, 0, 0, 'rainbow', bow: 1),
    _ => null,
  };

  final double cloud, rain, snow, fog, dust, spores, glints; // 0..1 each
  /// distant lightning, a windy day, and a rainbow after rain (23e).
  final double storm, wind, bow;
  final String name;

  // some rain brings a far-off storm, most of all in summer, and some dry
  // half-days are windy, most of all in autumn. Neither changes the sky that
  // was picked.
  static Weather _pick(int seed, int slot, Landscape landscape) {
    final sky = _pickSky(seed, slot, landscape);
    if (slot <= 1) return sky;
    final season = Seasons(slot / 2).index, r = hash01(seed, slot, 98);
    if (sky.rain > 0) {
      return r < (season == 1 ? .6 : .3) ? sky._with(storm: 1) : sky;
    }
    if (sky.fog + sky.snow + sky.dust + sky.spores > 0) return sky;
    return r < (season == 2 ? .4 : .22) ? sky._with(wind: 1) : sky;
  }

  // the sun comes out after rain: by day, for about half a minute.
  static double _bowAfter(Weather before, Weather now, int slot, double into) {
    if (before.rain == 0 || now.rain + now.fog + now.snow > 0) return 0;
    final (from, to) = slot.isEven ? (.14, .52) : (.08, .36);
    final p = (into - from) / (to - from);
    return p <= 0 || p >= 1 ? 0 : math.min(1.0, math.min(p, 1 - p) * 5);
  }

  static Weather _pickSky(int seed, int slot, Landscape landscape) {
    if (slot <= 0) return named('clear')!; // a fair start
    final r = hash01(seed, slot, 97);
    final season = Seasons(slot / 2).index;
    if (landscape == Landscape.mushroomForest) {
      if (r < .30) return named('clear')!;
      if (r < .55) return named('rain')!;
      if (r < .72) return named('fog')!;
      return named('spores')!;
    }
    if (landscape == Landscape.crystalHighlands) {
      if (r < .44) return named('clear')!;
      if (r < .69) return named('glints')!;
      if (r < .82) return named('cloudy')!;
      return named(season == 3 ? 'snow' : 'rain')!;
    }
    if (landscape == Landscape.tropicalCoast) {
      // a dry summer, and warm rain at the turn of the year.
      if (r < .5) return named('clear')!;
      if (r < .7) return named('cloudy')!;
      return named(season == 1 && r < .88 ? 'clear' : 'rain')!;
    }
    if (landscape == Landscape.autumnWoodland) {
      if (r < .44) return named('clear')!;
      if (r < .62) return named('cloudy')!;
      if (r < .8) return named(season == 3 ? 'snow' : 'rain')!;
      return named('fog')!;
    }
    if (landscape == Landscape.mistyMarsh) {
      if (r < .34) return named('clear')!;
      if (r < .54) return named('cloudy')!;
      if (r < .7) return named(season == 3 ? 'snow' : 'rain')!;
      return named('fog')!;
    }
    if (landscape == Landscape.terracedHills) {
      // a rainy early summer, and mist in the valleys.
      if (r < .46) return named('clear')!;
      if (r < .66) return named('cloudy')!;
      if (r < .86) return named(season == 3 ? 'snow' : 'rain')!;
      return named('fog')!;
    }
    if (landscape == Landscape.volcanicIsland) {
      if (r < .5) return named('clear')!;
      if (r < .76) return named('cloudy')!;
      return named('rain')!;
    }
    if (landscape == Landscape.desert) {
      if (r < .68) return named('clear')!;
      if (r < .81) return named('cloudy')!;
      if (r > .95 && season != 1) return named('rain')!;
      return named('dust')!;
    }
    if (landscape == Landscape.tundra) {
      if (r < .32) return named('clear')!;
      if (r < .54) return named('cloudy')!;
      if (r > .85) return named('fog')!;
      return named(season == 1 ? 'rain' : 'snow')!;
    }
    if (r < .5) return named('clear')!;
    if (r < .75) return named('cloudy')!;
    if (r < .9) return named(season == 3 ? 'snow' : 'rain')!;
    return named('fog')!;
  }

  // fade the regional light with the sky, independently of its display name.
  double get clearLight =>
      ((.7 - cloud) / .55).clamp(0.0, 1.0) *
      (1 - rain - fog - snow - dust - spores - glints).clamp(0.0, 1.0);

  /// how much the sky dims the world.
  double get dim => 1 - .16 * cloud - .06 * rain - .04 * snow;
}

typedef _Tile = (int, int, double, double);

/// weather and ambient motion stay in world space as the camera moves.
class WeatherArt {
  WeatherArt(this.terrain);
  final Terrain terrain;
  final _paint = Paint();
  final _momentPaint = Paint()..filterQuality = FilterQuality.none;

  int _h(int a, int b, int c) => hash(terrain.seed, a, b, c);

  // world-anchored tiles, so particles do not slide as the camera moves.
  // Kept while the view stays over the same tiles, as most frames ask again.
  final _tileLists = <(int, int, int, int, double), List<_Tile>>{};
  List<_Tile> _tiles(Rect view, double size) {
    final x0 = (view.left / size).floor(), x1 = (view.right / size).ceil();
    final y0 = (view.top / size).floor() - 1, y1 = (view.bottom / size).ceil();
    if (_tileLists.length > 40) _tileLists.clear();
    return _tileLists[(x0, x1, y0, y1, size)] ??= [
      for (var ty = y0; ty <= y1; ty++)
        for (var tx = x0; tx <= x1; tx++) (tx, ty, tx * size, ty * size),
    ];
  }

  // drops and flakes of one colour go to the canvas in a single call (28).
  var _batch = Float32List(1024);
  int _batched = 0;
  void _add(double x, double y) {
    if (_batched + 2 > _batch.length) {
      _batch = Float32List(_batch.length * 2)..setAll(0, _batch);
    }
    _batch[_batched++] = x;
    _batch[_batched++] = y;
  }

  void _drawBatch(Canvas canvas, PointMode mode, double width, Color color) {
    if (_batched > 0) {
      canvas.drawRawPoints(
        mode,
        Float32List.sublistView(_batch, 0, _batched),
        _pointPaint
          ..strokeWidth = width
          ..color = color,
      );
    }
    _batched = 0;
  }

  final _pointPaint = Paint()..style = PaintingStyle.stroke;

  // one gradient for each colour of light, moved and scaled into place.
  static final _orbs = <int, Paint>{};
  void _orb(
    Canvas canvas,
    double x,
    double y,
    double rx,
    double ry,
    int rgb,
    double alpha, [
    BlendMode mode = BlendMode.plus,
  ]) {
    final paint = _orbs[rgb] ??= Paint()
      ..shader = Gradient.radial(Offset.zero, 1, [
        Color(rgb),
        Color(rgb & 0x00ffffff),
      ]);
    paint
      ..blendMode = mode
      ..color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0));
    canvas
      ..save()
      ..translate(x, y)
      ..scale(rx, ry)
      ..drawCircle(Offset.zero, 1, paint)
      ..restore();
  }

  // small reflections below ice, jetties and boats.
  /// bright sun glitter on open water around noon and in the afternoon.
  void glitter(
    Canvas canvas,
    Rect view,
    double t,
    double amount, {
    bool frozen = false,
  }) {
    if (amount <= 0) return;
    final land = terrain.landscape;
    final bright = land == Landscape.desert || land == Landscape.tropicalCoast;
    final count = bright ? 3 : 2;
    final (r, g, b) = land == Landscape.crystalHighlands
        ? (225, 215, 255)
        : (255, 252, 230);
    for (final (tx, ty, x, y) in _tiles(view, 24)) {
      for (var k = 0; k < count; k++) {
        final h = _h(tx, ty, 220 + k);
        final px = x + h % 24, py = y + (h >> 8) % 24;
        final cx = (px / 12).floor(), cy = (py / 12).floor();
        if (!terrain.inside(cx, cy)) continue;
        final ground = terrain.at(cx, cy);
        if (ground != Ground.deep && (ground != Ground.lake || frozen)) {
          continue;
        }
        final blink = math.sin(t * 3.1 + h % 23);
        if (blink < .8) continue;
        final a = (blink - .8) / .2 * amount;
        _paint.color = Color.fromRGBO(r, g, b, .9 * a);
        canvas.drawRect(
          Rect.fromLTWH(px.floorToDouble(), py.floorToDouble(), 1, 1),
          _paint,
        );
        _paint.color = Color.fromRGBO(r, g, b, .45 * a);
        canvas.drawRect(
          Rect.fromLTWH(px.floorToDouble() - 1, py.floorToDouble(), 3, 1),
          _paint,
        );
      }
    }
  }

  void shimmer(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0) return;
    for (final (tx, ty, _, _) in _tiles(view, 24)) {
      final h = _h(tx, ty, 200);
      final phase = (t / (2.4 + h % 9 * .25) + (h >> 8) % 100 / 100) % 1;
      if (phase > .38) continue;
      final cx = tx * 2 + (h & 1), cy = ty * 2 + ((h >> 1) & 1);
      if (!terrain.inside(cx, cy) ||
          terrain.depth[terrain.index(cx, cy)] < .15) {
        continue;
      }
      final k = math.sin(phase * math.pi / .38);
      _paint.color = Color.fromRGBO(211, 247, 239, .38 * k * amount);
      canvas.drawRect(
        Rect.fromLTWH(
          cx * 12 + 5 + (phase * 5).floorToDouble(),
          cy * 12 + 5.0 + (h >> 16) % 3,
          (1 + 3 * k).roundToDouble(),
          1,
        ),
        _paint,
      );
    }
  }

  void smoke(
    Canvas canvas,
    Offset tip,
    double t,
    Color color, [
    double wind = 0,
  ]) {
    final phase = t * .27 + tip.dx * .23 + tip.dy * .11;
    for (var i = 0; i < 3; i++) {
      final p = (phase + i / 3) % 1;
      final size = 1 + (p * 4).floorToDouble();
      final x =
          tip.dx + p * (6 + 14 * wind + math.sin(t * 2 + p * 5) * 2) - size / 2;
      _paint.color = color.withValues(alpha: color.a * (1 - p));
      canvas.drawRect(
        Rect.fromLTWH(
          x.roundToDouble(),
          (tip.dy - p * (19 - 8 * wind) - size).roundToDouble(),
          size,
          size,
        ),
        _paint,
      );
    }
  }

  // a pair of Urizen hawks glides west, with a long gap between passes.
  void hawks(
    Canvas canvas,
    SpriteAtlas atlas,
    Rect view,
    double t,
    double amount,
  ) {
    if (amount <= 0) return;
    const period = 53.0;
    final pass = (t / period).floor(), width = terrain.width * 12.0;
    final x = width + 20 - (t % period) * (width + 60) / 32;
    if (x < view.left - 24 || x > view.right + 12) return;
    final y =
        terrain.height * 6 +
        (_h(pass, 0, 201) % 181 - 90) +
        math.sin(t * .5) * 15;
    for (var i = 0; i < 2; i++) {
      final px = x + 18 * i, py = y + 9 * i + math.sin(t * 1.5 + i) * 2;
      atlas.draw(
        canvas,
        'wild-hawk',
        Rect.fromLTWH(px.roundToDouble(), py.roundToDouble(), 10, 10),
        tint: Color.fromRGBO(52, 54, 62, .85 * amount),
      );
    }
  }

  /// soft cloud shadows drifting east across the land.
  void clouds(Canvas canvas, Rect view, double t, double cover) {
    if (cover <= 0) return;
    const size = 220.0;
    final drift = t * 5;
    final shifted = view.translate(-drift, 0);
    for (final (tx, ty, x, y) in _tiles(shifted, size)) {
      final h = _h(tx, ty, 1);
      if (h % 100 > 20 + cover * 70) continue;
      final r = 50 + h % 70 + cover * 30;
      final c = Offset(x + (h >> 7) % 200 + drift, y + (h >> 15) % 200);
      _paint.shader = Gradient.radial(c, r, [
        Color.fromRGBO(10, 20, 40, .16 * cover + .04),
        const Color.fromRGBO(10, 20, 40, 0),
      ]);
      canvas.drawCircle(c, r, _paint);
    }
    _paint.shader = null;
  }

  /// rain streaks, and rings where drops land on water.
  void rain(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0) return;
    const size = 48.0;
    final count = (amount * 9).round();
    final tiles = _tiles(view, size);
    for (final (tx, ty, x, y) in tiles) {
      for (var k = 0; k < count; k++) {
        final h = _h(tx, ty, 10 + k);
        final fall = (t * 90 + (h >> 8) % 1000) % size;
        final px = x + h % 48 - fall * .3 + .5, py = y + fall;
        _add(px, py);
        _add(px, py + 4);
      }
    }
    _drawBatch(
      canvas,
      PointMode.lines,
      1,
      const Color.fromRGBO(200, 220, 240, .55),
    );
    _paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = .6;
    for (final (tx, ty, x, y) in tiles) {
      // ripples on water.
      for (var k = 0; k < 2; k++) {
        final phase = t * 1.3 + _h(tx, ty, 30 + k) % 100 / 100;
        final bucket = phase.floor(), p = phase - bucket;
        final h = _h(tx * 31 + bucket, ty, 40 + k);
        final px = x + h % 48, py = y + (h >> 8) % 48;
        final cx = (px / 12).floor(), cy = (py / 12).floor();
        if (!terrain.inside(cx, cy) || !terrain.at(cx, cy).water) continue;
        _paint.color = Color.fromRGBO(220, 235, 245, .7 * (1 - p) * amount);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(px, py),
            width: 2 + p * 6,
            height: 1 + p * 3,
          ),
          _paint,
        );
      }
    }
    // cloud shadows take their strength from the colour left here.
    _paint
      ..style = PaintingStyle.fill
      ..color = const Color.fromRGBO(200, 220, 240, .55);
  }

  /// falling snowflakes that sway as they drop.
  void snowfall(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0) return;
    const size = 48.0;
    final count = (amount * 7).round();
    for (final s in const [1.0, 2.0]) {
      for (final (tx, ty, x, y) in _tiles(view, size)) {
        for (var k = 0; k < count; k++) {
          final h = _h(tx, ty, 50 + k);
          if ((h % 5 == 0) != (s == 2)) continue;
          final fall = (t * 14 + (h >> 8) % 1000) % size;
          final sway = math.sin(t * 1.5 + h % 7) * 2.5;
          final top = y + fall, left = x + h % 48 + sway + s / 2;
          _add(left, top);
          _add(left, top + s);
        }
      }
      _drawBatch(canvas, PointMode.lines, s, const Color(0xeef6f9fc));
    }
    _paint.color = const Color(0xeef6f9fc); // as in rain, for the clouds.
  }

  // low, wind-blown ribbons of sand, fading into the next half-day.
  void dust(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0) return;
    _paint.color = Color.fromRGBO(246, 182, 95, .16 * amount);
    canvas.drawRect(view, _paint);
    const size = 52.0;
    for (final (tx, ty, x, y) in _tiles(view, size)) {
      final h = _h(tx, ty, 119);
      final p = (t * (.34 + h % 4 * .06) + (h >> 4) % 100 / 100) % 1;
      final px = x + p * size, py = y + (h >> 12) % 48;
      final a = math.sin(p * math.pi) * amount;
      _paint.color = Color.fromRGBO(255, 229, 167, .67 * a);
      canvas.drawRect(Rect.fromLTWH(px, py, 4 + h % 8.0, 1), _paint);
      canvas.drawRect(Rect.fromLTWH(px - 4, py + 2, 3, 1), _paint);
    }
  }

  // spores rise on a slow draft. Highland light flashes in place.
  void motes(
    Canvas canvas,
    SpriteAtlas atlas,
    Rect view,
    double t,
    Weather sky,
  ) {
    if (sky.spores <= 0 && sky.glints <= 0) return;
    const size = 42.0;
    for (final (tx, ty, x, y) in _tiles(view.inflate(size), size)) {
      final h = _h(tx, ty, 123);
      final phase = (t * (.10 + h % 4 * .02) + (h >> 8) % 100 / 100) % 1;
      final origin = Offset(x + h % 42, y + (h >> 16) % 42);
      if (sky.spores > 0) {
        final alpha = sky.spores * math.sin(phase * math.pi);
        final c = origin.translate(
          math.sin(phase * 6 + h % 7) * 6,
          -phase * size,
        );
        _glow(canvas, c, 6, 0xffffcf63, .45 * alpha);
        _paint.color = Color.fromRGBO(255, 250, 172, alpha);
        canvas.drawRect(Rect.fromLTWH(c.dx, c.dy, h.isEven ? 2 : 1, 2), _paint);
      }
      if (sky.glints > 0 && phase < .24) {
        final alpha = sky.glints * math.sin(phase * math.pi / .24);
        final width = (alpha * 10).ceilToDouble();
        _glow(canvas, origin, 8, 0xff72f5ff, alpha * .6);
        _tile(
          canvas,
          atlas,
          'winter-sparkles',
          Rect.fromCenter(center: origin, width: width, height: width),
          0xfff3ffff,
          alpha,
        );
      }
    }
  }

  /// leaves drifting down in autumn, and all year in the woodland.
  void leaves(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0 ||
        terrain.landscape != Landscape.temperate &&
            terrain.landscape != Landscape.autumnWoodland) {
      return;
    }
    const size = 64.0;
    for (final (tx, ty, x, y) in _tiles(view, size)) {
      final h = _h(tx, ty, 60);
      if (h % 100 > amount * 60) continue;
      final fall = (t * 8 + (h >> 8) % 1000) % size;
      final sway = math.sin(t * 1.1 + h % 9) * 4;
      _paint.color = h.isEven
          ? const Color(0xffd8742c)
          : const Color(0xffc23c28);
      canvas.drawRect(Rect.fromLTWH(x + h % 64 + sway, y + fall, 2, 1), _paint);
    }
  }

  /// slow banks of fog and a pale wash.
  void fog(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0) return;
    const size = 160.0;
    final drift = t * 3;
    for (final (tx, ty, x, y) in _tiles(view.translate(-drift, 0), size)) {
      final h = _h(tx, ty, 70);
      final c = Offset(x + h % 160 + drift, y + (h >> 8) % 160);
      final r = 70 + (h >> 16) % 60.0;
      _paint.shader = Gradient.radial(c, r, [
        Color.fromRGBO(225, 232, 236, .5 * amount),
        const Color.fromRGBO(225, 232, 236, 0),
      ]);
      canvas.drawCircle(c, r, _paint);
    }
    _paint
      ..shader = null
      ..color = Color.fromRGBO(220, 228, 232, .2 * amount);
    canvas.drawRect(view, _paint);
  }

  /// fireflies blinking over grass on summer nights.
  void fireflies(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0) return;
    const size = 40.0;
    for (final (tx, ty, x, y) in _tiles(view, size)) {
      final h = _h(tx, ty, 80);
      final px = x + h % 40 + math.sin(t * .7 + h % 11) * 3;
      final py = y + (h >> 8) % 40 + math.cos(t * .5 + h % 13) * 2;
      final cx = (px / 12).floor(), cy = (py / 12).floor();
      if (!terrain.inside(cx, cy)) continue;
      final g = terrain.at(cx, cy);
      // over still water only near the shore, where reeds grow.
      final shore =
          (g == Ground.lake || g == Ground.shallows) &&
          [(1, 0), (-1, 0), (0, 1), (0, -1)].any(
            (d) =>
                terrain.inside(cx + d.$1, cy + d.$2) &&
                !terrain.at(cx + d.$1, cy + d.$2).water,
          );
      if (g != Ground.meadow &&
          g != Ground.forest &&
          g != Ground.wetland &&
          !shore) {
        continue;
      }
      final blink = math.sin(t * 2.2 + h % 17);
      if (blink < .55) continue;
      final a = (blink - .55) / .45 * amount;
      // mushroom forests glow towards the colour of their spores.
      final (r, gr, b) = terrain.landscape == Landscape.mushroomForest
          ? (215, 170, 255)
          : (220, 255, 120);
      final rgb = 0xff000000 | r << 16 | gr << 8 | b;
      // each glow is softened by the strength of the spark before it.
      final glow = .35 * a * _paint.color.a;
      _orb(canvas, px, py, 4, 4, rgb, glow, BlendMode.srcOver);
      _paint.color = Color.fromRGBO(r, gr, b, a);
      canvas.drawRect(
        Rect.fromLTWH(px.floorToDouble(), py.floorToDouble(), 1, 1),
        _paint,
      );
      if (shore) {
        // a faint dot reflected in the water below.
        _paint.color = Color.fromRGBO(r, gr, b, .35 * a);
        canvas.drawRect(
          Rect.fromLTWH(px.floorToDouble(), py.floorToDouble() + 4, 1, 1),
          _paint,
        );
      }
    }
  }
}
