part of 'game.dart';

// stalls, strings of lanterns, floating lights and the centrepieces of the
// landscapes' own nights (25a, 25b). The goods, mushrooms, crystals, pumpkins,
// pearls, telescope and stars are pack sprites; the rest is drawn in code.

typedef _Booth = ({Stand stand, double x, double y, double alpha});

const _awnings = [0xffc8503c, 0xff3f78a8, 0xffd9a53c, 0xff5c8a4c, 0xff8a5a9c];

const _lanternHues = {
  Landscape.temperate: [0xffffd27a, 0xffff9a6a, 0xffffe9a8],
  Landscape.tundra: [0xffbfe8ff, 0xffffffff, 0xffffd27a],
  Landscape.desert: [0xffffb04a, 0xff6fc8e8, 0xffff7a5a],
  Landscape.mushroomForest: [0xffff9ad0, 0xffffb46a, 0xffa8f0a0],
  Landscape.crystalHighlands: [0xff7ae8ff, 0xffc09aff, 0xffff9ae0],
  Landscape.autumnWoodland: [0xffff9a3a, 0xffffc85a, 0xffe8604a],
  Landscape.tropicalCoast: [0xffff8f8f, 0xffffe07a, 0xff7af0dc],
  Landscape.mistyMarsh: [0xffd8f08a, 0xffffe6a0, 0xffa8e8c0],
  Landscape.terracedHills: [0xffff6a4a, 0xffffb060, 0xffff8a70],
  Landscape.volcanicIsland: [0xffff8a3a, 0xffffc060, 0xffff5a3a],
};

extension on RoagGame {
  void _bar(
    ui.Canvas canvas,
    double x,
    double y,
    double w,
    double h,
    int rgb,
    double a,
  ) => canvas.drawRect(
    ui.Rect.fromLTWH(x, y, w, h),
    _plain..color = ui.Color(rgb).withValues(alpha: a * (rgb >>> 24) / 255),
  );

  // the stalls standing now: a market's, or a festival's.
  Iterable<_Booth> _booths(Celebration? fest) sync* {
    final m = residents.markets, open = m?.at(day) ?? 0;
    final w = terrain.width;
    for (final (list, a) in [
      if (open > 0) (m!.stands, open),
      if (fest != null) (residents.celebrations!.stands, fest.strength),
    ]) {
      for (final s in list) {
        yield (
          stand: s,
          x: s.cell % w * 12.0 + 6,
          y: (s.cell ~/ w + 1) * 12.0,
          alpha: a,
        );
      }
    }
  }

  void _drawBooth(ui.Canvas canvas, _Booth b) {
    final x = b.x, y = b.y, a = b.alpha;
    final cloth = _awnings[b.stand.hue];
    const dark = 0xff2a201c, wood = 0xff9a6a42, pale = 0xffc99a62;
    void bar(double dx, double dy, double w, double h, int rgb) =>
        _bar(canvas, x + dx, y + dy, w, h, rgb, a);
    bar(-7, 0, 14, 2, 0x44000000);
    for (final dx in const [-7.0, 5.0]) {
      bar(dx, -17, 2, 17, dark);
    }
    // the counter, with its goods.
    bar(-8, -7, 16, 7, dark);
    bar(-7, -6, 14, 5, wood);
    bar(-7, -6, 14, 1, pale);
    bar(-3, -5, 1, 4, 0xff7c5232);
    bar(2, -5, 1, 4, 0xff7c5232);
    final paint = ui.Paint()
      ..filterQuality = ui.FilterQuality.none
      ..color = ui.Color.fromRGBO(0, 0, 0, a);
    for (final (k, name) in b.stand.goods.indexed) {
      // the pack's grapes are bright blue.
      final vine = name == 'works-grapes'
          ? _tinted(const ui.Color(0xffa06ad0), a, ui.BlendMode.srcIn)
          : paint;
      _drawSprite(canvas, name, x - 4 + k * 8, y - 5, 1, vine, a, 6);
    }
    // a striped awning with a scalloped edge.
    bar(-8, -21, 16, 1, dark);
    bar(-9, -20, 18, 5, dark);
    for (var k = 0; k < 4; k++) {
      final c = k.isEven ? cloth : 0xfff6ead0;
      bar(-8 + k * 4, -20, 4, 4, c);
      bar(-7 + k * 4, -16, 2, 1, c);
    }
  }

  int _lanternHue(int k) {
    final hues = _lanternHues[landscape] ?? _lanternHues.values.first;
    return hues[k % hues.length];
  }

  // where each lantern on a string hangs, swaying a little.
  Iterable<(double, double, int)> _hung(({int y, int from, int to}) g) sync* {
    final x0 = g.from * 12.0 + 2, x1 = g.to * 12.0 + 10, y = g.y * 12.0 - 6;
    final n = (x1 - x0) ~/ 9;
    for (var k = 1; k < n; k++) {
      final u = k / n;
      yield (
        x0 + (x1 - x0) * u + math.sin(clock * 1.3 + k + g.y) * .6,
        y + 5 * math.sin(u * math.pi),
        k + g.from,
      );
    }
  }

  void _drawGarlands(ui.Canvas canvas, int y, double a) {
    for (final g in residents.celebrations!.garlands) {
      if (g.y != y) continue;
      final x0 = g.from * 12.0 + 2, x1 = g.to * 12.0 + 10;
      final top = y * 12.0 - 6;
      for (final x in [x0, x1]) {
        _bar(canvas, x - 1, top - 1, 1, 17, 0xff2a201c, a);
        _bar(canvas, x, top - 1, 1, 17, 0xff8a6242, a);
      }
      final line = ui.Paint()
        ..color = ui.Color.fromRGBO(42, 32, 28, .8 * a)
        ..strokeWidth = 1;
      ui.Offset at(double u) =>
          ui.Offset(x0 + (x1 - x0) * u, top + 5 * math.sin(u * math.pi));
      for (var k = 0; k < 8; k++) {
        canvas.drawLine(at(k / 8), at((k + 1) / 8), line);
      }
      for (final (x, ly, k) in _hung(g)) {
        final px = x.roundToDouble(), py = ly.roundToDouble();
        _bar(canvas, px - 2, py, 4, 5, 0xff2a201c, a);
        _bar(canvas, px - 1, py + 1, 2, 3, _lanternHue(k), a);
      }
    }
  }

  void _glow(ui.Canvas canvas, ui.Offset c, double r, int rgb, double a) {
    final hue = ui.Color(rgb);
    canvas.drawCircle(
      c,
      r,
      ui.Paint()
        ..blendMode = ui.BlendMode.plus
        ..shader = ui.Gradient.radial(c, r, [
          hue.withValues(alpha: a),
          hue.withValues(alpha: 0),
        ]),
    );
  }

  // light from the lanterns, the stalls and the centrepiece, after the dusk
  // has darkened everything.
  void _festivalLights(ui.Canvas canvas, ui.Rect view, Celebration fest) {
    final night = _daylightNight, a = fest.strength;
    final lit = a * (.25 + .75 * night), near = view.inflate(16);
    final fests = residents.celebrations!;
    for (final g in fests.garlands) {
      for (final (x, y, k) in _hung(g)) {
        final c = ui.Offset(x, y + 2.5);
        if (!near.contains(c)) continue;
        _glow(canvas, c, 11, _lanternHue(k), .34 * lit);
        _bar(
          canvas,
          x.roundToDouble() - 1,
          y.roundToDouble() + 1,
          2,
          3,
          _lanternHue(k),
          .7 * lit,
        );
      }
    }
    for (final b in _booths(fest)) {
      final c = ui.Offset(b.x, b.y - 10);
      if (near.contains(c)) _glow(canvas, c, 16, 0xffffc070, .3 * lit);
    }
    final heart = _heart(fest);
    final (hue, reach) = switch (fest.kind) {
      Festival.frostLights => (0xffa8dcff, 34.0),
      Festival.starNight => (0xffb8b0ff, 30.0),
      Festival.sporeNight => (0xffff9ad0, 34.0),
      Festival.singingStones => (0xff80f0ff, 38.0),
      Festival.pumpkinNight => (0xffff9a3a, 32.0),
      Festival.pearlNight => (0xffffe0c0, 28.0),
      Festival.fireflyNight => (0xffd8f08a, 34.0),
      Festival.lanternFeast => (0xffff8a60, 36.0),
      Festival.emberDance => (0xffff8a3a, 38.0),
      _ => (0xffffc070, 22.0),
    };
    if (fest.kind != Festival.bonfire) {
      final beat = 1 + .12 * math.sin(clock * 1.7);
      _glow(canvas, heart.translate(0, -5), reach * beat, hue, .34 * lit);
    }
    if (fest.kind == Festival.pearlNight ||
        fest.kind == Festival.fireflyNight ||
        fest.kind == Festival.harbourNight) {
      _drawFloats(canvas, near, fest, lit);
    }
  }

  // paper lanterns drifting on the water nearby, and their reflections.
  void _drawFloats(
    ui.Canvas canvas,
    ui.Rect near,
    Celebration fest,
    double lit,
  ) {
    final w = terrain.width;
    for (final (k, i) in residents.celebrations!.floats.indexed) {
      // they are set down one by one.
      final a = ((fest.phase - .06 - k * .02) * 12).clamp(0.0, 1.0) * lit;
      final x = (i % w * 12.0 + 6 + math.sin(clock * .3 + k) * 3)
          .roundToDouble();
      final y = (i ~/ w * 12.0 + 6 + math.sin(clock * .9 + k * 2) * .8)
          .roundToDouble();
      if (a <= 0 || !near.contains(ui.Offset(x, y))) continue;
      final hue = _lanternHue(k);
      _glow(canvas, ui.Offset(x, y - 2), 12, hue, .4 * a);
      _bar(canvas, x - 2, y - 4, 4, 4, hue, .9 * a);
      _bar(canvas, x - 3, y, 6, 1, 0xff8a6242, a);
      for (var j = 0; j < 3; j++) {
        final dx = math.sin(clock * 2.2 + j * 1.8 + k).roundToDouble();
        _bar(canvas, x - 2 + dx, y + 2.0 + j * 2, 4.0 - j, 1, hue, .4 * a);
      }
    }
  }

  void _drawLocalFeast(ui.Canvas canvas, Celebration fest) {
    final c = _heart(fest), a = fest.strength;
    final paint = ui.Paint()
      ..filterQuality = ui.FilterQuality.none
      ..color = ui.Color.fromRGBO(0, 0, 0, a);
    void put(String name, double dx, double dy, [double size = 10]) =>
        _drawSprite(canvas, name, c.dx + dx, c.dy + dy, 1, paint, a, size);
    void bar(double dx, double dy, double w, double h, int rgb) =>
        _bar(canvas, c.dx + dx, c.dy + dy, w, h, rgb, a);
    switch (fest.kind) {
      case Festival.maypole:
        // a tall pole; its ribbons swing round and back.
        bar(-5, -1, 10, 2, 0x44000000);
        bar(-2, -31, 4, 31, 0xff2a201c);
        for (var k = 0; k < 10; k++) {
          bar(-1, -30.0 + k * 3, 2, 3, k.isEven ? 0xfff6ead0 : 0xffc8503c);
        }
        for (var k = 0; k < 6; k++) {
          final turn = clock * .5 + k * math.pi / 3;
          final x = math.cos(turn) * 17, y = math.sin(turn) * 5;
          final path = ui.Path()
            ..moveTo(c.dx, c.dy - 30)
            ..quadraticBezierTo(
              c.dx + x * .7,
              c.dy - 24 + y,
              c.dx + x,
              c.dy - 8 + y,
            );
          canvas.drawPath(
            path,
            ui.Paint()
              ..style = ui.PaintingStyle.stroke
              ..strokeWidth = 1.4
              ..color = ui.Color(_awnings[k % 5]).withValues(alpha: a),
          );
        }
        for (final dx in const [-3.0, 3.0]) {
          put('season-flowers', dx, -29, 6);
        }
      case Festival.frostLights:
        // blocks of ice with a flame inside.
        for (final (dx, h) in const [(-9.0, 7.0), (0.0, 11.0), (9.0, 8.0)]) {
          bar(dx - 4, -h, 8, h, 0xff3f6a86);
          bar(dx - 3, -h + 1, 6, h - 2, 0xffb9e4f6);
          bar(dx - 3, -h + 1, 2, h - 2, 0xffeafaff);
          final f = math.sin(clock * 9 + dx) > 0 ? 1.0 : 0.0;
          bar(dx - 1, -4 - f, 2, 3 + f, 0xffffb84a);
          bar(dx, -4, 1, 2, 0xfffff2b0);
        }
      case Festival.starNight:
        // a rug, a telescope and a chart of the stars.
        bar(-13, -5, 26, 8, 0xff2a201c);
        bar(-12, -4, 24, 6, 0xff8a3040);
        for (var k = -10.0; k < 11; k += 4) {
          bar(k, -2, 2, 2, 0xffe8c048);
        }
        put('world-telescope', -4, 0, 12);
        put('world-stars', 8, 0, 8);
      case Festival.sporeNight:
        put('wild-mushrooms', -9, 0);
        put('wild-mushrooms', 9, 0);
        put('wild-mushrooms', 0, 1, 14);
      case Festival.singingStones:
        put('wild-crystal', -10, 0);
        put('wild-crystal', 10, 0);
        put('wild-crystal', 0, 1, 15);
      case Festival.pumpkinNight:
        for (final (dx, size) in const [(-9.0, 9.0), (9.0, 9.0), (0.0, 13.0)]) {
          put('land-pumpkin', dx, 0, size);
          final u = size > 10 ? 2.0 : 1.5;
          bar(dx - 1 - u, -size * .5, u, u, 0xffffe88a);
          bar(dx + 1, -size * .5, u, u, 0xffffe88a);
          bar(dx - u, -size * .28, u * 2, 1, 0xffffe88a);
        }
      case Festival.pearlNight:
        bar(-12, -1, 24, 2, 0x44000000);
        put('coast-pearl', 0, 0, 13);
        for (final dx in const [-10.0, 10.0]) {
          put('season-flowers', dx, 0, 8);
        }
      case Festival.fireflyNight:
        // jars that the fireflies drift in and out of.
        for (final (k, dx) in const [-9.0, 0.0, 9.0].indexed) {
          bar(dx - 3, -9, 6, 9, 0xff2a3a34);
          bar(dx - 2, -8, 4, 7, 0xffa8c8b0);
          bar(dx - 2, -10, 4, 1, 0xff9a6a42);
          for (var j = 0; j < 3; j++) {
            final t = clock * (.5 + j * .13) + k * 2 + j * 2.1;
            bar(
              dx - .5 + math.sin(t) * (2 + j * 3),
              -5 - j * 4 + math.cos(t * 1.4) * 2,
              1,
              1,
              0xfff4ffa0,
            );
          }
        }
      case Festival.lanternFeast:
        // a red gate hung with round paper lanterns.
        put('hills-gate', 0, 0, 24);
        for (final (dx, dy) in const [(-16.0, 0.0), (16.0, 0.0), (0.0, -6.0)]) {
          final sway = math.sin(clock * 1.2 + dx) * .6;
          bar(dx - 3 + sway, dy - 8, 6, 6, 0xff2a201c);
          bar(dx - 2 + sway, dy - 8, 4, 6, 0xffd8402c);
          bar(dx - 1 + sway, dy - 7, 2, 4, 0xffffc860);
        }
      case Festival.emberDance:
        // three braziers, and sparks that rise from them.
        for (final (k, dx) in const [-12.0, 0.0, 12.0].indexed) {
          put('ember-brazier', dx, 0, k == 1 ? 14 : 11);
          for (var j = 0; j < 3; j++) {
            final p = (clock * .4 + j / 3 + k * .21) % 1;
            bar(
              dx + math.sin(p * 7 + j) * 3,
              -10 - p * 18,
              1,
              1,
              p < .6 ? 0xffffc860 : 0xffd8602c,
            );
          }
        }
      default:
        break;
    }
  }
}
