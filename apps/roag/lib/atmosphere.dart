part of 'weather.dart';

extension RegionalArt on WeatherArt {
  // only the ground effects have their own hours. The others fade with the lamps.
  double groundStrength(Daylight light, Seasons season) {
    double peak(double centre, double radius) =>
        (1 - (light.f - centre).abs() / radius).clamp(0.0, 1.0);
    return switch (terrain.landscape) {
      Landscape.temperate => peak(.09, .09) * (1 - season.snow),
      Landscape.autumnWoodland =>
        math.max(peak(.09, .1), peak(.6, .12)) * (1 - season.snow),
      Landscape.desert => peak(.38, .22),
      // mist lies on the marsh till mid-morning and comes back at dusk, and in
      // the hills' valleys at dawn.
      Landscape.mistyMarsh =>
        math.max(peak(.1, .16), peak(.68, .14)) * (1 - season.snow),
      Landscape.terracedHills => peak(.09, .1) * (1 - season.snow),
      _ => 0,
    };
  }

  // one gradient for every patch of mist; the paint's alpha sets its strength.
  static final _mistPaint = Paint()
    ..shader = Gradient.radial(Offset.zero, 1, const [
      Color(0xffe6fbff),
      Color(0x00e6fbff),
    ]);

  // draw against the terrain before paths, boats and buildings.
  /// [harbour] adds deep water near the town to the misty ground; with
  /// [only], the mist lies over those cells alone.
  void mist(
    Canvas canvas,
    Rect view,
    double t,
    double amount, [
    Set<int> harbour = const {},
    bool only = false,
  ]) {
    for (final (tx, ty, x, y) in _tiles(view.inflate(48), 24)) {
      final h = _h(tx, ty, 211);
      final u = tx * 2 + (h & 1), v = ty * 2 + ((h >> 1) & 1);
      if (!terrain.inside(u, v)) continue;
      final g = terrain.at(u, v);
      if (only && !harbour.contains(terrain.index(u, v))) continue;
      if (g != Ground.wetland &&
          g != Ground.lake &&
          g != Ground.river &&
          g != Ground.shallows &&
          !harbour.contains(terrain.index(u, v))) {
        continue;
      }
      final p = (t / 13 + (h >> 4) % 100 / 100) % 1;
      canvas.save();
      canvas.translate(x + 24 * p, y + (h >> 14) % 20 - p * 6);
      final r = 30 + h % 16.0;
      canvas.scale(r, r * .23);
      _mistPaint.color = Color.fromRGBO(
        255,
        255,
        255,
        .47 * amount * math.sin(p * math.pi),
      );
      canvas.drawCircle(Offset.zero, 1, _mistPaint);
      canvas.restore();
    }
  }

  /// the shallows glimmer blue where small waves break on warm nights (23f).
  void seaGlow(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0) return;
    for (final (tx, ty, x, y) in _tiles(view, 16)) {
      final h = _h(tx, ty, 247);
      if (h % 3 == 0) continue;
      final px = x + h % 14, py = y + (h >> 5) % 14;
      final u = (px / 12).floor(), v = (py / 12).floor();
      if (!terrain.inside(u, v) || terrain.at(u, v) != Ground.shallows) {
        continue;
      }
      final a =
          math.max(0.0, math.sin(t * .5 + tx * .5 - ty * .8 + h % 3)) * amount;
      if (a <= .05) continue;
      final wide = 2.0 + (h >> 9) % 4;
      _momentPaint.color = Color.fromRGBO(70, 190, 255, .28 * a);
      canvas.drawRect(Rect.fromLTWH(px - 1, py - 1, wide + 2, 3), _momentPaint);
      _momentPaint.color = Color.fromRGBO(150, 240, 255, .8 * a);
      canvas.drawRect(Rect.fromLTWH(px, py, wide, 1), _momentPaint);
    }
  }

  /// steam rising from the island's hot springs (25f).
  void steam(Canvas canvas, Rect view, double t, double amount) {
    for (final (tx, ty, x, y) in _tiles(view.inflate(24), 20)) {
      final h = _h(tx, ty, 248);
      final px = x + h % 18, py = y + (h >> 5) % 18;
      final u = (px / 12).floor(), v = (py / 12).floor();
      if (!terrain.inside(u, v) || terrain.at(u, v) != Ground.lake) continue;
      final p = (t * (.1 + h % 4 * .02) + (h >> 9) % 100 / 100) % 1;
      final a = math.sin(p * math.pi) * amount;
      final wide = 4.0 + 7 * p;
      _momentPaint.color = Color.fromRGBO(240, 250, 248, .2 * a);
      for (final (dx, dy, k) in const [
        (0, 0, 1.0),
        (3, -3, .7),
        (-2, -5, .5),
      ]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(
              px + dx + 3 * math.sin(t * .5 + h % 7 + p * 3),
              py + dy - 20 * p,
            ),
            width: wide * k,
            height: wide * k * .7,
          ),
          _momentPaint,
        );
      }
    }
  }

  /// low sun slanting between the trees, morning and late afternoon (23f).
  void sunbeams(Canvas canvas, Rect view, double t, double amount) {
    const size = 54.0;
    for (final (tx, ty, x, y) in _tiles(view.inflate(60), size)) {
      final h = _h(tx, ty, 246);
      final px = x + h % 54, py = y + (h >> 8) % 54;
      final u = (px / 12).floor(), v = (py / 12).floor();
      if (!terrain.inside(u, v) || terrain.at(u, v) != Ground.forest) continue;
      final a = amount * (.6 + .4 * math.sin(t * .35 + h % 9));
      final wide = 7.0 + h % 6;
      final top = Offset(px + 22, py - 46), foot = Offset(px - 14, py + 14);
      final beam = Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(top.dx + wide * .6, top.dy)
        ..lineTo(foot.dx + wide * 1.5, foot.dy)
        ..lineTo(foot.dx, foot.dy)
        ..close();
      canvas.drawPath(
        beam,
        Paint()
          ..shader = Gradient.linear(
            top,
            foot,
            [
              const Color(0x00ffdf9a),
              Color.fromRGBO(255, 223, 154, .26 * a),
              const Color(0x00ffdf9a),
            ],
            const [0, .55, 1],
          ),
      );
    }
  }

  void nightLights(
    Canvas canvas,
    SpriteAtlas atlas,
    Rect view,
    double t,
    double amount,
    Map<int, List<Offset>> sources, [
    double show = 0,
  ]) {
    if (amount <= 0 || view.isEmpty) return;
    if (terrain.landscape == Landscape.tundra) {
      _aurora(canvas, view, t, amount, show);
    } else if (sources.isNotEmpty) {
      final near = view.inflate(48);
      for (final row in sources.values) {
        for (final c in row) {
          if (near.contains(c)) _wildLight(canvas, atlas, c, t, amount);
        }
      }
    }
  }

  // a curtain of light across the snow, with a bright folded lower edge.
  // On the great nights ([show]) it is brighter and taller, in rays, with a
  // rose fringe (23e).
  void _aurora(Canvas canvas, Rect view, double t, double amount, double show) {
    const gap = 210.0;
    final paint = Paint();
    // including folds and colour falloff, each band extends from -14 to 159.
    for (
      var band = ((view.top - 160) / gap).ceil();
      band * gap < view.bottom + 16;
      band++
    ) {
      final h = _h(band, 0, 212);
      final base = band * gap + 80 + h % 44;
      final points = <Offset>[], colours = <Color>[], indices = <int>[];
      for (var i = (view.left / 4).floor(); i <= (view.right / 4).ceil(); i++) {
        final x = i * 4.0, phase = x / 49 + t * .14 + h % 19;
        final y =
            base + 20 * math.sin(phase) + 7 * math.sin(phase * 3 - t * .25);
        final a = amount * (.65 + .35 * math.sin(phase * 2 + t * .37));
        final ray =
            show * (.5 + .5 * math.sin(i * .9 + t * .5 + 3 * math.sin(phase)));
        final height =
            42 +
            15 * math.cos(phase * 2) +
            _h(i, band, 213) % 11 +
            show * (22 + 26 * ray);
        final n = points.length;
        points.addAll([
          Offset(x, y - height),
          Offset(x, y - 18),
          Offset(x, y),
          Offset(x, y + 9),
        ]);
        colours.addAll([
          const Color(0x00000000),
          Color.fromRGBO(
            158 + (70 * show).round(),
            103,
            255 - (45 * show).round(),
            a * (.08 + .04 * math.sin(i + phase) + show * (.10 + .16 * ray)),
          ),
          Color.fromRGBO(68, 255, 173, a * (.29 + show * (.16 + .14 * ray))),
          const Color(0x00000000),
        ]);
        if (n == 0) continue;
        for (var j = n; j < n + 3; j++) {
          indices.addAll([j - 4, j, j + 1, j - 4, j + 1, j - 3]);
        }
      }
      final mesh = Vertices(
        VertexMode.triangles,
        points,
        colors: colours,
        indices: indices,
      );
      canvas.drawVertices(mesh, BlendMode.dst, paint);
      mesh.dispose();
    }
  }

  // refract thin strips of the original sand texture, leaving silhouettes still.
  void heat(
    Canvas canvas,
    Rect view,
    double t,
    double amount,
    Image ground,
    Paint groundPaint,
  ) {
    final paint = Paint()
      ..filterQuality = FilterQuality.none
      ..colorFilter = groundPaint.colorFilter;
    for (final (tx, ty, _, _) in _tiles(view.inflate(12), 36)) {
      final h = _h(tx, ty, 214);
      final u = tx * 3 + h % 3, v = ty * 3 + (h >> 6) % 3;
      if (!terrain.inside(u, v)) continue;
      final g = terrain.at(u, v);
      if (g != Ground.meadow && g != Ground.beach) continue;
      final p = (t * .42 + (h >> 10) % 100 / 100) % 1;
      final a = amount * math.sin(p * math.pi);
      final x = u * 12 + 6.0, y = v * 12 + 9 - (p * 8).floorToDouble();
      final r = Rect.fromCenter(center: Offset(x, y), width: 12, height: 2);
      paint.color = Color.fromRGBO(255, 255, 255, a);
      canvas.drawImageRect(ground, r.shift(const Offset(0, 2)), r, paint);
      _momentPaint.color = Color.fromRGBO(255, 242, 185, .34 * a);
      canvas.drawRect(Rect.fromLTWH(x - 4, y, 8, 1), _momentPaint);
    }
  }

  // use the same visible caps and geodes as the night light pass.
  void _wildLight(
    Canvas canvas,
    SpriteAtlas atlas,
    Offset c,
    double t,
    double amount,
  ) {
    final h = _h(c.dx.floor(), c.dy.floor(), 215);
    final phase = t / (8 + h % 5) + (h >> 8) % 100 / 100;
    if (terrain.landscape == Landscape.mushroomForest) {
      for (var k = 0; k < 3; k++) {
        final p = (phase + k / 3) % 1;
        final a = math.sin(p * math.pi) * amount;
        final o = c.translate(
          math.sin(12 * p + h % 7) * (5 + 6 * p),
          -4 - 24 * p,
        );
        _glow(canvas, o, 5, 0xffffb055, .4 * a);
        _momentPaint.color = Color.fromRGBO(255, 209, 129, a * .86);
        canvas.drawRect(
          Rect.fromLTWH(o.dx.roundToDouble(), o.dy.roundToDouble(), 1, 1),
          _momentPaint,
        );
      }
    } else if (terrain.landscape == Landscape.volcanicIsland) {
      // sparks climb slowly from the warm cracks.
      _glow(canvas, c, 9, 0xffff6a30, amount * (.3 + .1 * math.sin(t + h % 9)));
      for (var k = 0; k < 2; k++) {
        final p = (phase + k / 2) % 1;
        final o = c.translate(math.sin(9 * p + h % 7) * 4, -2 - 20 * p);
        _momentPaint.color = Color.fromRGBO(
          255,
          170,
          80,
          math.sin(p * math.pi) * amount * .9,
        );
        canvas.drawRect(
          Rect.fromLTWH(o.dx.roundToDouble(), o.dy.roundToDouble(), 1, 1),
          _momentPaint,
        );
      }
    } else if (terrain.landscape == Landscape.crystalHighlands) {
      final p = phase % 1;
      if (p > .52) return;
      final a = math.sin(p * math.pi / .52) * amount;
      final tip = c.translate(0, -6);
      final tilt = 10 * math.sin((p - .26) * math.pi);
      for (final (i, rgb) in const [
        0xff36efff,
        0xff90aaff,
        0xffed67ff,
      ].indexed) {
        final end = tip.translate(tilt + (i - 1) * 11, i == 1 ? -38 : -26);
        final ray = Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(end.dx - 3, end.dy)
          ..lineTo(end.dx + 3, end.dy)
          ..close();
        final paint = Paint()
          ..shader = Gradient.linear(tip, end, [
            Color(rgb).withValues(alpha: .49 * a),
            Color(rgb).withValues(alpha: 0),
          ]);
        canvas.drawPath(ray, paint);
      }
      _tile(
        canvas,
        atlas,
        'winter-sparkles',
        Rect.fromCenter(center: tip, width: 9, height: 9),
        0xffecffff,
        a,
      );
    }
  }
}
