part of 'weather.dart';

/// moments that belong to the three newest lands (27). The seed and the day
/// decide them all, so nothing is simulated or saved.
class LandMoments {
  LandMoments(this.seed, this.land);
  final int seed;
  final Landscape land;

  static double _span(double x, double from, double to, double fade) =>
      (math.min(x - from, to - x) / fade).clamp(0.0, 1.0);

  static double _dry(Weather sky) =>
      (1 - (sky.rain + sky.snow) * 1.6).clamp(0.0, 1.0);

  // a night runs from midday to midday, so it is not cut at midnight.
  static (int, double) _night(double day) {
    final n = (day - .5).floor();
    return (n, day - .5 - n);
  }

  final _rare = <int, int?>{};

  /// the one day of a year with the land's rare sight: dry, and not a
  /// festival. Null when the season has no such day.
  int? rareDay(int year) => _rare.putIfAbsent(year, () => _findRare(year));

  int? _findRare(int year) {
    final h = hash(seed, year, 1000);
    // cranes gather in autumn and pools glow in summer, unless it is too wet;
    // the mountain glows at any time of year.
    final seasons = switch (land) {
      Landscape.terracedHills => const [2, 0],
      Landscape.mistyMarsh => const [1, 0, 2],
      Landscape.temperate => const [1, 2],
      Landscape.tundra => const [3, 0, 2],
      Landscape.desert => const [0, 1],
      Landscape.mushroomForest => const [2, 1, 0],
      Landscape.crystalHighlands => const [3, 0, 2],
      Landscape.autumnWoodland => const [2],
      Landscape.tropicalCoast => const [1, 0, 2],
      _ => [h % 4, (h + 1) % 4],
    };
    for (final s in seasons) {
      final season = year * 4 + s;
      for (var k = 0; k < 5; k++) {
        final day = season * 5 + (h ~/ 7 + k * 2) % 5;
        if (day == 0 ||
            Moments.festivalDay(seed, season, land) == day ||
            season > 0 && Moments.festivalDay(seed, season - 1, land) == day ||
            Celebrations.localDay(seed, season, land) == day) {
          continue;
        }
        final sky = Weather(seed, day + .75, land);
        if (sky.rain + sky.snow + sky.fog < .3 && _suits(day, sky)) return day;
      }
    }
    return null;
  }

  // some sights need more than a dry evening.
  bool _suits(int day, Weather sky) {
    if (land == Landscape.temperate) return sky.cloud < .5;
    if (land != Landscape.desert && land != Landscape.tundra) return true;
    final morning = Weather(seed, day + .45, land);
    return morning.rain + morning.snow + morning.fog + morning.dust < .3 &&
        (land == Landscape.tundra || sky.dust < .3);
  }

  double _rareNight(double day, Weather sky) {
    if (day < 1) return 0;
    final (n, u) = _night(day);
    if (rareDay(n ~/ 20) != n) return 0;
    return _span(u, .29, .56, .05) * _dry(sky) * (1 - .7 * sky.fog);
  }

  /// pale lights over the marsh, about every other night.
  double wisps(double day, Weather sky) {
    if (land != Landscape.mistyMarsh || day < .5) return 0;
    final (n, u) = _night(day);
    if (hash(seed, n, 1001) % 2 != 0 || rareDay(n ~/ 20) == n) return 0;
    return _span(u, .25, .56, .05) * _dry(sky);
  }

  /// a bank of fog rolling over the marsh, about one morning in three: how
  /// far it has come, and how thick it is.
  (double, double)? bank(double day, Weather sky) {
    if (land != Landscape.mistyMarsh) return null;
    final whole = day.floor(), f = day - whole;
    if (f < .07 || f > .4 || hash(seed, whole, 1002) % 3 != 0) return null;
    final amount = _span(f, .07, .4, .05) * _dry(sky) * (1 - sky.fog);
    return amount <= 0 ? null : ((f - .07) / .33, amount);
  }

  /// one summer night a year the marsh's still water glows.
  double pools(double day, Weather sky) =>
      land == Landscape.mistyMarsh ? _rareNight(day, sky) : 0;

  /// one night a year the island's mountain glows, far off and slow.
  double mountain(double day, Weather sky) =>
      land == Landscape.volcanicIsland ? _rareNight(day, sky) : 0;

  /// fine ash turns about one sunset in three pink.
  double sunset(double day, Weather sky) {
    if (land != Landscape.volcanicIsland) return 0;
    final whole = day.floor(), f = day - whole;
    if (f < .56 || f > .8 || hash(seed, whole, 1003) % 3 != 0) return 0;
    return _span(f, .56, .8, .07) * _dry(sky) * (1 - sky.fog);
  }

  /// one autumn afternoon a year a great flock of cranes passes the hills.
  (double, double)? cranes(double day, Weather sky) {
    if (land != Landscape.terracedHills) return null;
    final whole = day.floor(), f = day - whole;
    if (f < .5 || f > .64 || rareDay(whole ~/ 20) != whole) return null;
    final amount = _dry(sky) * (1 - .6 * sky.fog);
    return amount <= 0 ? null : ((f - .5) / .14, amount);
  }
}

extension LandArt on WeatherArt {
  bool _wetAt(double x, double y) {
    final u = (x / 12).floor(), v = (y / 12).floor();
    if (!terrain.inside(u, v)) return false;
    final g = terrain.at(u, v);
    return g == Ground.lake || g == Ground.wetland;
  }

  /// pale lights that rise from the wet ground, wander and go out.
  void wisps(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0) return;
    for (final (tx, ty, x, y) in _tiles(view.inflate(30), 40)) {
      final h = _h(tx, ty, 1020), life = 15.0 + h % 9;
      final turn = t / life + (h >> 6) % 100 / 100, n = turn.floor();
      final p = turn - n, spot = _h(tx, ty, 1021 + n);
      if (spot % 3 == 0) continue; // dark this time
      final px = x + (spot >> 3) % 40, py = y + (spot >> 10) % 40;
      if (!_wetAt(px, py)) continue;
      final a =
          math.min(1.0, math.sin(p * math.pi) * 1.6) *
          (.75 + .25 * math.sin(t * 1.7 + h % 7)) *
          amount;
      final ox = px + math.sin(t * .31 + h % 13) * 12 + 16 * (p - .5);
      final oy = py - 7 + math.sin(t * .43 + h % 11) * 5;
      _orb(canvas, ox, oy + 7, 9, 3, 0xff6fd8c0, .3 * a); // on the ground
      _orb(canvas, ox, oy, 11, 11, 0xff7fe6d0, .42 * a);
      _momentPaint.color = Color.fromRGBO(228, 255, 244, .95 * a);
      canvas.drawRect(
        Rect.fromLTWH(ox.roundToDouble() - 1, oy.roundToDouble() - 1, 2, 2),
        _momentPaint,
      );
    }
  }

  /// a bank of fog crossing from the west, thick in the middle.
  void fogBank(
    Canvas canvas,
    Rect view,
    double t,
    Offset town,
    (double, double) bank,
  ) {
    const half = 190.0, size = 58.0;
    final middle = town.dx - 620 + 1240 * bank.$1;
    final band = Rect.fromLTRB(
      math.max(view.left - 80, middle - half),
      view.top - 40,
      math.min(view.right + 80, middle + half),
      view.bottom + 40,
    );
    if (band.width <= 0) return;
    for (final (tx, ty, x, y) in _tiles(band, size)) {
      final h = _h(tx, ty, 1030);
      final px = x + h % 58 + math.sin(t * .17 + h % 9) * 12;
      final py = y + (h >> 7) % 58;
      // its edge winds, so it never shows as a straight front.
      final off = (px - middle + math.sin(py / 70 + h % 3 * .3) * 46).abs();
      final a = (1 - off / half).clamp(0.0, 1.0);
      if (a <= 0) continue;
      final r = 52.0 + (h >> 14) % 26;
      _orb(
        canvas,
        px,
        py,
        r,
        r * .55,
        0xffe4ece8,
        .62 * a * bank.$2,
        BlendMode.srcOver,
      );
    }
  }

  /// still water glowing in slow waves.
  void glowingPools(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0) return;
    for (final (tx, ty, x, y) in _tiles(view.inflate(16), 24)) {
      final h = _h(tx, ty, 1040);
      final px = x + h % 24, py = y + (h >> 5) % 24;
      final u = (px / 12).floor(), v = (py / 12).floor();
      if (!terrain.inside(u, v) || terrain.at(u, v) != Ground.lake) continue;
      final wave = .55 + .45 * math.sin(t * .45 + px * .02 - py * .03);
      _orb(canvas, px, py, 24, 13, 0xff2fd0c8, .62 * wave * amount);
      for (var k = 0; k < 2; k++) {
        final blink = math.sin(t * .9 + (h >> (8 + k * 4)) % 19);
        if (blink < .3) continue;
        _momentPaint.color = Color.fromRGBO(
          190,
          255,
          236,
          (blink - .3) * amount,
        );
        canvas.drawRect(
          Rect.fromLTWH(
            (px - 8 + (h >> (10 + k * 3)) % 16).floorToDouble(),
            (py - 4 + (h >> (12 + k * 3)) % 8).floorToDouble(),
            2,
            1,
          ),
          _momentPaint,
        );
      }
    }
  }

  /// a warm light from the highest ground, seen from wherever you look.
  void mountainGlow(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0) return;
    var peak = 0;
    final e = terrain.elevation;
    for (var i = 0; i < e.length; i += 3) {
      if (e[i] > e[peak]) peak = i;
    }
    final w = terrain.width;
    final x = (peak % w * 12.0).clamp(view.left, view.right);
    final y = (peak ~/ w * 12.0).clamp(view.top, view.bottom);
    final breath = .8 + .2 * math.sin(t * .22);
    final r = view.longestSide * .62;
    _orb(canvas, x, y, r, r * .8, 0xffff5a2a, .34 * breath * amount);
    _orb(canvas, x, y, r * .4, r * .32, 0xffffb060, .26 * breath * amount);
  }

  /// warm rain steams off the island's dark ground.
  void rainSteam(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0) return;
    for (final (tx, ty, x, y) in _tiles(view.inflate(20), 34)) {
      final h = _h(tx, ty, 1050);
      final px = x + h % 34, py = y + (h >> 6) % 34;
      final u = (px / 12).floor(), v = (py / 12).floor();
      if (!terrain.inside(u, v) || terrain.at(u, v).water) continue;
      final p = (t * (.07 + h % 4 * .012) + (h >> 12) % 100 / 100) % 1;
      final r = 9.0 + 13 * p;
      _orb(
        canvas,
        px + math.sin(t * .4 + h % 7) * 4,
        py - 16 * p,
        r,
        r * .5,
        0xffeef6f4,
        .55 * math.sin(p * math.pi) * amount,
        BlendMode.srcOver,
      );
    }
  }

  /// the pink haze of an ashy sunset, with a few specks falling through it.
  void ashSunset(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0) return;
    canvas.drawRect(
      view,
      Paint()
        ..blendMode = BlendMode.screen
        ..shader = Gradient.linear(view.topLeft, view.bottomLeft, [
          Color.fromRGBO(176, 60, 104, .36 * amount),
          Color.fromRGBO(150, 62, 96, .14 * amount),
        ]),
    );
    final fall = t * 5;
    for (final (tx, ty, x, y) in _tiles(view.translate(0, -fall), 44)) {
      final h = _h(tx, ty, 1060);
      _momentPaint.color = Color.fromRGBO(255, 214, 218, .7 * amount);
      canvas.drawRect(
        Rect.fromLTWH(
          (x + h % 44 + math.sin(t * .6 + h % 9) * 5).roundToDouble(),
          (y + (h >> 7) % 44 + fall).roundToDouble(),
          1,
          1,
        ),
        _momentPaint,
      );
    }
  }

  // a crane in flight, wings up, level and down: the pack has none.
  static final _cranes = <int, Picture>{};
  static const _flying = [
    [
      '..........KKK......',
      '.........KBBK......',
      '........KBWWK......',
      '.......KWWWK.......',
      '......KWWWK........',
      '.KKKKKKWWWKKKK.....',
      'YRWWWWWWWWWWBBBB...',
      '.KKKKKKGGGKKKK.....',
      '.......KKK.........',
    ],
    [
      '',
      '',
      '',
      '',
      '.......KKKKKKK.....',
      '.KKKKKKWWWWWBBK....',
      'YRWWWWWWWWWWWBBB...',
      '.KKKKKKGGGKKKK.....',
      '.......KKK.........',
    ],
    [
      '',
      '',
      '',
      '',
      '',
      '.KKKKKKKKKKKKK.....',
      'YRWWWWWWWWWWBBBB...',
      '.KKKKKKWWWKKKK.....',
      '......KGWWWK.......',
      '.......KGWWWK......',
      '........KKBBBK.....',
      '..........KKKK.....',
    ],
  ];

  static Picture _crane(int frame) {
    const colours = {
      'K': 0xff3a3a48,
      'W': 0xfffdfbf4,
      'G': 0xffd2d6dc,
      'B': 0xff2a2833,
      'R': 0xffd8402c,
      'Y': 0xffe0a83c,
    };
    final recorder = PictureRecorder(), canvas = Canvas(recorder);
    for (final (y, row) in _flying[frame].indexed) {
      for (var x = 0; x < row.length; x++) {
        final rgb = colours[row[x]];
        if (rgb == null) continue;
        canvas.drawRect(
          Rect.fromLTWH(x * 1.0, y * 1.0, 1, 1),
          Paint()..color = Color(rgb),
        );
      }
    }
    return recorder.endRecording();
  }

  /// three long skeins of cranes, high enough to leave shadows behind them.
  void craneFlock(Canvas canvas, Rect view, Offset town, (double, double) m) {
    final (p, amount) = m;
    void bar(double x, double y, double w, double h, int rgb, double a) {
      _momentPaint.color = Color(rgb).withValues(alpha: a * amount);
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), _momentPaint);
    }

    if (amount < .3) return;
    final near = view.inflate(60);
    for (final shadow in [true, false]) {
      for (var s = 0; s < 3; s++) {
        final lead = town.translate(
          620 - 1240 * p + s * 95,
          (s - 1) * 88 + 40 - 90 * p + 14 * math.sin(p * 7 + s * 2),
        );
        for (var k = -6; k <= 6; k++) {
          if (s != 1 && k == 6) continue; // no two skeins quite alike
          final j = k + s * 13;
          final x = (lead.dx + k.abs() * 13 + math.sin(p * 40 + j) * 1.5)
              .roundToDouble();
          final y = (lead.dy + k * 8 + math.sin(p * 31 + j * 1.7) * 2)
              .roundToDouble();
          if (!near.contains(Offset(x, y))) continue;
          if (shadow) {
            bar(x - 4, y + 46, 9, 2, 0xff20302a, .16);
            continue;
          }
          // slow, deep wingbeats.
          final beat = math.sin(p * 150 + j * .9);
          final frame = beat > .35
              ? 0
              : beat < -.35
              ? 2
              : 1;
          canvas
            ..save()
            ..translate(x - 9, y - 6)
            ..drawPicture(_cranes[frame] ??= _crane(frame))
            ..restore();
        }
      }
    }
  }
}
