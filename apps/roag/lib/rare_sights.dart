part of 'weather.dart';

/// the once-a-year sights of the seven older lands (29). Nothing is simulated
/// or saved: the clock and the seed decide them all.
extension RareSights on LandMoments {
  // how far through its hours a day's sight is, and how strongly it shows.
  (double, double)? _rareHours(
    double day,
    Weather sky,
    double from,
    double to,
  ) {
    final whole = day.floor(), f = day - whole;
    if (f < from || f > to || rareDay(whole ~/ 20) != whole) return null;
    final amount = LandMoments._dry(sky) * (1 - .6 * sky.fog) * (1 - sky.dust);
    return amount <= 0 ? null : ((f - from) / (to - from), amount);
  }

  /// flowers open over the desert for one spring day.
  double bloom(double day, Weather sky) {
    if (land != Landscape.desert) return 0;
    final hours = _rareHours(day, sky, .1, .74);
    return hours == null ? 0 : LandMoments._span(hours.$1, 0, 1, .14);
  }

  /// reindeer cross the tundra on a winter morning.
  (double, double)? herd(double day, Weather sky) =>
      land == Landscape.tundra ? _rareHours(day, sky, .16, .5) : null;

  /// a pod of whales passes the coast one afternoon.
  (double, double)? pod(double day, Weather sky) =>
      land == Landscape.tropicalCoast ? _rareHours(day, sky, .5, .76) : null;

  /// the woodland's leaves rise and turn together one autumn afternoon.
  (double, double)? swirl(double day, Weather sky) =>
      land == Landscape.autumnWoodland ? _rareHours(day, sky, .5, .74) : null;

  /// the whole mushroom forest glows for a night.
  double forestGlow(double day, Weather sky) =>
      land == Landscape.mushroomForest ? _rareNight(day, sky) : 0;

  /// crystals light one after another, outwards from the town.
  double chime(double day, Weather sky) =>
      land == Landscape.crystalHighlands ? _rareNight(day, sky) : 0;

  /// a night of falling stars.
  double shower(double day, Weather sky) => land == Landscape.temperate
      ? _rareNight(day, sky) * (1 - sky.cloud / .7).clamp(0.0, 1.0)
      : 0;
}

/// a clear stretch from west to east.
typedef Lane = ({double left, double right, double y});

/// the lane nearest [town] where [free] holds for [half] rows on either side.
Lane? openLane(
  Terrain t,
  Offset town,
  bool Function(int i) free, {
  required int half,
  required int least,
  int most = 46,
}) {
  final w = t.width, mx = town.dx ~/ 12, my = town.dy ~/ 12;
  final clear = List.filled(w, 0); // free rows in a column, ending here
  Lane? best;
  var score = double.infinity;
  for (var y = 0; y < t.height; y++) {
    var from = 0;
    for (var x = 0; x <= w; x++) {
      if (x < w) clear[x] = free(y * w + x) ? clear[x] + 1 : 0;
      if (x < w && clear[x] > half * 2) continue;
      if (x - from >= least) {
        // the part of a long stretch that passes closest to the town.
        final length = math.min(most, x - from);
        final left = (mx - length ~/ 2).clamp(from, x - length);
        final aside = (left + length / 2 - mx).abs() + (y - half - my).abs();
        if (aside < score) {
          score = aside;
          best = (
            left: left * 12.0,
            right: (left + length) * 12.0,
            y: (y - half) * 12.0 + 11,
          );
        }
      }
      from = x + 1;
    }
  }
  return best;
}

/// where the [k]th in a line [length] long is along a [lane], and how clearly
/// it shows: they come in at one end and go out at the other.
(double, double) along(Lane lane, double p, double behind, double length) {
  final x = lane.left + p * (lane.right - lane.left + length) - behind;
  final edge = math.min(x - lane.left, lane.right - x);
  return (x, (edge / 20).clamp(0.0, 1.0));
}

extension RareArt on WeatherArt {
  static const _petals = [
    0xffff7fb0,
    0xfffff1c4,
    0xffb48cff,
    0xffffb03a,
    0xffff5f6e,
  ];

  /// desert flowers in drifts, painted once at the ground's own scale.
  Image paintBloom(SpriteAtlas atlas) {
    const sprites = [
      'season-flowers',
      'habitat-red-flower',
      'habitat-flowering-sprig',
      'habitat-violet-flower',
    ];
    final recorder = PictureRecorder(), canvas = Canvas(recorder);
    final w = terrain.width, drift = ValueNoise(hash(terrain.seed, 1100));
    final flat = Paint();
    final inks = [
      for (final c in _petals)
        Paint()
          ..filterQuality = FilterQuality.none
          ..colorFilter = ColorFilter.mode(Color(c), BlendMode.srcIn),
    ];
    for (var i = 0; i < terrain.ground.length; i++) {
      final g = terrain.ground[i];
      if (g.water || g == Ground.rock || terrain.propCells[i] == 1) continue;
      final x = i % w, y = i ~/ w, h = _h(x, y, 1101);
      final thick = drift.fbm(x / 9, y / 9, octaves: 2);
      if (thick < .34) continue;
      // each drift is mostly one colour.
      final hue = (drift.fbm(x / 14 + 40, y / 14, octaves: 1) * 9).floor();
      final many = ((thick - .34) * 60).round().clamp(2, 12);
      for (var k = 0; k < many; k++) {
        final s = _h(x * 8 + k, y, 1102);
        final c = _petals[(s % 5 == 0 ? hue + 1 + s ~/ 5 % 4 : hue) % 5];
        final px = x * 12.0 + (s >> 4) % 11, py = y * 12.0 + (s >> 9) % 11;
        flat.color = const Color(0xff6f8f3e);
        canvas.drawRect(Rect.fromLTWH(px, py + 1, 1, 2), flat);
        flat.color = Color(c);
        if (s % 3 == 0) {
          canvas.drawRect(Rect.fromLTWH(px - 1, py, 3, 1), flat);
          canvas.drawRect(Rect.fromLTWH(px, py - 1, 1, 3), flat);
          flat.color = const Color(0xfffff6d8);
          canvas.drawRect(Rect.fromLTWH(px, py, 1, 1), flat);
        } else {
          canvas.drawRect(Rect.fromLTWH(px, py - 1, 2, 2), flat);
        }
      }
      if (h % 4 == 0) {
        atlas.draw(
          canvas,
          sprites[(h >> 5) % 4],
          Rect.fromLTWH(x * 12.0, y * 12.0, 12, 12),
          paint: inks[hue % 5],
        );
      }
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      w * cellPixels,
      terrain.height * cellPixels,
    );
    picture.dispose();
    return image;
  }

  /// leaves lifted into one great slow turn above the town.
  void leafSwirl(
    Canvas canvas,
    Rect view,
    Offset town,
    double t,
    (double, double) m,
  ) {
    final (p, clear) = m;
    final amount = LandMoments._span(p, 0, 1, .16) * clear;
    if (amount <= 0) return;
    const colours = [0xfff08a2c, 0xffe0482c, 0xffffcf4a, 0xffffe9a0];
    // it gathers, turns, and opens out as it goes.
    final open = .55 + .45 * math.sin(p * math.pi) + .5 * math.max(0, p - .7);
    final leaves = <(double, double, int)>[];
    for (var k = 0; k < 1000; k++) {
      final h = _h(k, 0, 1110), u = k / 1000;
      final r =
          (14 + 226 * math.pow(u, .7)) * open + math.sin(t * .8 + h % 9) * 4;
      // three arms, the inner leaves turning faster.
      final arm = k % 3 * math.pi * 2 / 3 - u * 4.2;
      final a = t * (.62 - .3 * u) + arm + (h % 100 - 50) / 170;
      final lift = 26 + 34 * (1 - u) + math.sin(t * 1.3 + h % 13) * 4;
      final x = (town.dx + math.cos(a) * r).roundToDouble();
      final y = (town.dy + math.sin(a) * r * .58 - lift).roundToDouble();
      if (!view.contains(Offset(x, y))) continue;
      // turning over as they fly, seen edge on for a moment.
      leaves.add((x, y, k % 4 + (math.sin(t * 5 + h % 17) > -.3 ? 4 : 0)));
    }
    // each has a dark edge, or it is lost against the autumn trees.
    for (final (x, y, look) in leaves) {
      _add(x - 1, y);
      _add(x + (look > 3 ? 4 : 2), y);
    }
    _drawBatch(
      canvas,
      PointMode.lines,
      4,
      Color.fromRGBO(74, 30, 20, .7 * amount),
    );
    for (final (c, rgb) in colours.indexed) {
      for (final (x, y, look) in leaves) {
        if (look % 4 != c) continue;
        _add(x, y);
        _add(x + (look > 3 ? 3 : 1), y);
      }
      _drawBatch(
        canvas,
        PointMode.lines,
        2,
        Color(rgb).withValues(alpha: amount),
      );
    }
  }

  /// caps and forest floor glowing in slow, wandering patches of colour.
  void forestGlow(
    Canvas canvas,
    Rect view,
    double t,
    double amount,
    Map<int, List<Offset>> caps,
  ) {
    if (amount <= 0) return;
    const colours = [0xff38e0c0, 0xff6a8cff, 0xffc070ff];
    // soft patches, baked once, drawn for the whole forest in one call.
    final at = <double>[], src = <double>[], tints = <int>[];
    for (final (tx, ty, x, y) in _tiles(view.inflate(36), 60)) {
      final h = _h(tx, ty, 1120), px = x + h % 60, py = y + (h >> 6) % 60;
      final u = (px / 12).floor(), v = (py / 12).floor();
      if (!terrain.inside(u, v)) continue;
      final g = terrain.at(u, v);
      if (g.water || g == Ground.rock) continue;
      final deep = g == Ground.forest ? 1.0 : .55;
      final wave = .5 + .5 * math.sin(t * .35 + px * .012 - py * .017);
      final c = colours[((px + py * .6) / 170 + h % 3 * .3).floor() % 3];
      final alpha = (.14 + .32 * wave) * deep * amount;
      at.addAll([1, 0, px - 45, py - 28]);
      src.addAll(const [0, 0, 90, 56]);
      tints.add((alpha * 255).round() << 24 | c & 0xffffff);
    }
    for (final row in caps.values) {
      for (final c in row) {
        if (!view.inflate(20).contains(c)) continue;
        final h = _h(c.dx.round(), c.dy.round(), 1121);
        final wave = .6 + .4 * math.sin(t * .7 + h % 13);
        final alpha = .42 * wave * amount;
        at.addAll([1, 0, c.dx - 22, c.dy - 22]);
        src.addAll(const [92, 0, 136, 44]);
        tints.add((alpha * 255).round() << 24 | colours[h % 3] & 0xffffff);
      }
    }
    if (tints.isNotEmpty) {
      canvas.drawRawAtlas(
        _patch,
        Float32List.fromList(at),
        Float32List.fromList(src),
        Int32List.fromList(tints),
        BlendMode.modulate,
        null,
        _patchPaint,
      );
    }
    // specks of light drifting up between the stems.
    for (final (tx, ty, x, y) in _tiles(view.inflate(12), 26)) {
      final h = _h(tx, ty, 1122), life = (t * .09 + h % 100 / 100) % 1;
      final px = x + (h >> 7) % 26, py = y + (h >> 12) % 26;
      final u = (px / 12).floor(), v = (py / 12).floor();
      if (!terrain.inside(u, v) || terrain.at(u, v) != Ground.forest) continue;
      if ((life - .5).abs() > .42) continue;
      _add(
        (px + math.sin(t * .6 + h % 7) * 4).roundToDouble() + .5,
        (py - life * 22).roundToDouble() + .5,
      );
    }
    _drawBatch(
      canvas,
      PointMode.points,
      1,
      Color.fromRGBO(214, 255, 240, .85 * amount),
    );
  }

  /// each wave of light starts at the town, and crystals answer as it passes.
  void crystalChime(
    Canvas canvas,
    Rect view,
    Offset town,
    double t,
    double amount,
    Map<int, List<Offset>> crystals,
  ) {
    if (amount <= 0) return;
    const colours = [0xff70e8ff, 0xffb99cff, 0xffff9ce0];
    for (final row in crystals.values) {
      for (final c in row) {
        if (!view.inflate(40).contains(c)) continue;
        final h = _h(c.dx.round(), c.dy.round(), 1130);
        // seconds since the last wave went by, a little ragged.
        final since = (t - (c - town).distance / 46 + h % 10 * .04) % 8;
        final lit = since < .35 ? since / .35 : math.exp((.35 - since) * .8);
        final a = (.12 + .88 * lit) * amount, rgb = colours[h % 3];
        _orb(canvas, c.dx, c.dy, 14 + 14 * lit, 12 + 12 * lit, rgb, .8 * a);
        if (lit < .08) continue;
        _orb(canvas, c.dx, c.dy - 14, 3.5, 34, rgb, .9 * lit * amount);
        _orb(canvas, c.dx, c.dy, 5, 5, 0xffffffff, lit * amount);
      }
    }
  }

  /// dozens of falling stars, all from the same part of the sky.
  void starShower(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0) return;
    const steps = 5, tail = 46;
    final heads = <(double, double, double)>[];
    for (final (tx, ty, x, y) in _tiles(view.inflate(60), 72)) {
      final h = _h(tx, ty, 1140), every = 4.0 + h % 4;
      final turn = t / every + (h >> 5) % 100 / 100, n = turn.floor();
      final p = (turn - n) * every / 1.5; // how far this one has fallen
      final spot = _h(tx, ty, 1141 + n);
      if (p >= 1 || spot % 4 == 0) continue;
      heads.add((
        x + (spot >> 4) % 72 + 150 * p,
        y + (spot >> 11) % 72 + 58 * p,
        math.sin(p * math.pi),
      ));
    }
    // tails fade in steps, one call for each.
    for (var k = 0; k < steps; k++) {
      for (final (x, y, a) in heads) {
        final from = tail * k / steps * a, to = tail * (k + 1) / steps * a;
        _add(x - from, y - from * .387);
        _add(x - to, y - to * .387);
      }
      _drawBatch(
        canvas,
        PointMode.lines,
        k == 0 ? 1.5 : 1,
        Color.fromRGBO(200, 228, 255, amount * (1 - k / steps) * .9),
      );
    }
    for (final (x, y, a) in heads) {
      _orb(canvas, x, y, 8, 8, 0xff99d9ff, .8 * a * amount);
      _orb(canvas, x, y, 2, 2, 0xffffffff, a * amount);
    }
  }
}

// a white oval and a round fading to nothing, tinted as they are drawn.
final _patchPaint = Paint()
  ..blendMode = BlendMode.plus
  ..filterQuality = FilterQuality.low;
final _patch = () {
  final recorder = PictureRecorder(), canvas = Canvas(recorder);
  final white = Paint()
    ..shader = Gradient.radial(Offset.zero, 1, const [
      Color(0xffffffff),
      Color(0x00ffffff),
    ]);
  for (final (x, y, rx, ry) in const [
    (45.0, 28.0, 45.0, 28.0),
    (114.0, 22.0, 22.0, 22.0),
  ]) {
    canvas
      ..save()
      ..translate(x, y)
      ..scale(rx, ry)
      ..drawCircle(Offset.zero, 1, white)
      ..restore();
  }
  final picture = recorder.endRecording();
  final image = picture.toImageSync(136, 56);
  picture.dispose();
  return image;
}();
