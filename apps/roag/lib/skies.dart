part of 'weather.dart';

// rainbows, distant lightning and windy days (23e). All drawn in
// code.

extension SkyArt on WeatherArt {
  /// a wide, faint bow over the town, fading towards its feet.
  void rainbow(Canvas canvas, Offset town, double amount) {
    if (amount <= 0) return;
    const bands = [
      0x00ff5a5a,
      0xffff5a5a,
      0xffffa04a,
      0xffffe66a,
      0xff6ade7a,
      0xff5ab4ff,
      0xff8a78f0,
      0x008a78f0,
    ];
    final c = town.translate(_h(0, 0, 230) % 81 - 40, 62);
    final points = <Offset>[], colours = <Color>[], indices = <int>[];
    const steps = 48;
    for (var i = 0; i <= steps; i++) {
      final a = math.pi * i / steps;
      final fade = math.min(1.0, math.sin(a) * 1.7);
      for (final (k, rgb) in bands.indexed) {
        final r = 190 - k * 3.2;
        points.add(c.translate(-math.cos(a) * r, -math.sin(a) * r * .78));
        colours.add(
          Color(rgb).withValues(alpha: (rgb >> 24) / 255 * .4 * fade * amount),
        );
      }
      if (i == 0) continue;
      final n = i * bands.length;
      for (var k = 0; k < bands.length - 1; k++) {
        final p = n - bands.length + k, q = n + k;
        indices.addAll([p, q, q + 1, p, q + 1, p + 1]);
      }
    }
    final mesh = Vertices(
      VertexMode.triangles,
      points,
      colors: colours,
      indices: indices,
    );
    canvas.drawVertices(mesh, BlendMode.dst, Paint());
    mesh.dispose();
  }

  /// far-off lightning: one soft glow at the edge of the view every so often,
  /// slow to fade and never a flicker.
  void lightning(Canvas canvas, Rect view, double t, double amount) {
    if (amount <= 0) return;
    const period = 13.0;
    final k = (t / period).floor(), h = _h(k, 0, 231);
    final u = t - k * period - h % 80 / 10;
    if (u <= 0 || u > 2.4) return;
    final a = (u < .2 ? u / .2 : math.exp(-(u - .2) * 2.2)) * amount;
    final angle = (h >> 8) % 628 / 100;
    final c = view.center.translate(
      math.cos(angle) * view.width * .55,
      math.sin(angle) * view.height * .55,
    );
    final r = view.longestSide * .6;
    canvas.drawRect(
      view,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = Gradient.radial(c, r, [
          Color.fromRGBO(188, 196, 255, .3 * a),
          const Color.fromRGBO(188, 196, 255, 0),
        ]),
    );
  }

  /// a windy day: whatever is loose blows east in gusts, with a pale curl of
  /// air here and there. [open] says whether a cell has nothing built on it.
  void wind(
    Canvas canvas,
    Rect view,
    double t,
    double amount,
    Seasons season,
    bool Function(int x, int y) open,
  ) {
    if (amount <= 0) return;
    final snowy = season.snow > .4;
    final colours = snowy
        ? const [0xffffffff, 0xffe4eefa, 0xffffffff]
        : switch (terrain.landscape) {
            Landscape.desert => const [0xffb9803e, 0xff9a6a34, 0xffd9b070],
            Landscape.tundra => const [0xffdfe9f2, 0xff8fa08c, 0xffffffff],
            Landscape.mushroomForest => const [
              0xffe8a35c,
              0xff8fd0a0,
              0xffd98ac0,
            ],
            Landscape.crystalHighlands => const [
              0xfff0b0ea,
              0xffa9e8ff,
              0xffd0b8ff,
            ],
            Landscape.tropicalCoast => const [
              0xffff8fa8,
              0xffffd870,
              0xff5fbf62,
            ],
            Landscape.mistyMarsh => const [0xffc8c890, 0xff8aa868, 0xffe8e4c8],
            Landscape.terracedHills => const [
              0xffffb8d8,
              0xffffe0ec,
              0xff9ac858,
            ],
            Landscape.volcanicIsland => const [
              0xffb8b0bc,
              0xff8a8290,
              0xff7aa85a,
            ],
            Landscape.autumnWoodland => const [
              0xffd8742c,
              0xffc23c28,
              0xffe2a83a,
            ],
            _ => switch (season.index) {
              0 => const [0xffffb5dc, 0xffffe0f0, 0xff8ccf5a],
              1 => const [0xff7cc24a, 0xff5da83c, 0xffa8d860],
              _ => const [0xffd8742c, 0xffc23c28, 0xffe2a83a],
            },
          };
    final leafy =
        !snowy &&
        terrain.landscape != Landscape.desert &&
        terrain.landscape != Landscape.tundra;
    const size = 72.0, reach = 190.0;
    final wide = Rect.fromLTRB(
      view.left - reach,
      view.top - 12,
      view.right,
      view.bottom,
    );
    for (final (tx, ty, x, y) in _tiles(wide, size)) {
      for (var k = 0; k < (leafy ? 5 : 4); k++) {
        final h = _h(tx, ty, 240 + k);
        final p = (t * (.3 + h % 5 * .03) + (h >> 4) % 100 / 100) % 1;
        // gusts sweep across the land.
        final gust = .5 + .5 * math.sin(t * .4 - tx * .5 + ty * .3);
        final a = math.sin(p * math.pi) * amount * (.35 + .65 * gust);
        if (a < .06) continue;
        final px = x + (h >> 8) % 72 + p * reach;
        final py =
            y +
            (h >> 16) % 72 +
            math.sin(p * 9 + h % 7) * 5 -
            math.sin(p * math.pi) * 8;
        final turn = (t * 7 + h % 11).floor() % 3;
        _paint.color = Color(colours[k % 3])
            .withValues(alpha: math.min(1, a * 1.5));
        final left = px.roundToDouble(), top = py.roundToDouble();
        final w = turn == 1 ? 1.0 : 2.0, tall = turn == 0 ? 1.0 : 2.0;
        canvas.drawRect(Rect.fromLTWH(left, top, w, tall), _paint);
        // leaves and petals have a second lobe; snow and sand are specks.
        if (leafy) {
          canvas.drawRect(
            Rect.fromLTWH(left + w - (turn == 2 ? 1 : 0), top + 1, 2, 1),
            _paint,
          );
        }
      }
    }
    for (final (tx, ty, x, y) in _tiles(wide, 150)) {
      final h = _h(tx, ty, 236);
      final p = (t * .16 + h % 100 / 100) % 1;
      if (p < .45) {
        _curl(canvas, x + (h >> 8) % 150, y + (h >> 16) % 150, p / .45, amount);
      }
      if (terrain.landscape == Landscape.desert) {
        _tumble(canvas, tx, ty, t, amount, open);
      }
    }
  }

  // a stroke of air that runs along and rolls over at its end.
  void _curl(Canvas canvas, double x, double y, double p, double amount) {
    const length = 46;
    final head = p * (length + 26);
    for (var i = 0; i < length; i++) {
      final behind = head - i;
      if (behind < 0 || behind > 26) continue;
      double dx, dy;
      if (i < 30) {
        dx = i * 1.0;
        dy = math.sin(i / 8) * 1.5;
      } else {
        final a = (i - 30) / 16 * 4.6;
        dx = 30 + math.sin(a) * 5;
        dy = -5 + math.cos(a) * 5;
      }
      _paint.color = Color.fromRGBO(
        255,
        255,
        255,
        .5 * amount * math.sin(behind / 26 * math.pi),
      );
      canvas.drawRect(
        Rect.fromLTWH((x + dx).roundToDouble(), (y + dy).roundToDouble(), 1, 1),
        _paint,
      );
    }
  }

  // a dry bush bowls across open sand, well clear of the houses.
  void _tumble(
    Canvas canvas,
    int tx,
    int ty,
    double t,
    double amount,
    bool Function(int x, int y) open,
  ) {
    const run = 170.0;
    final pass = t / 7 + _h(tx, ty, 237) % 100 / 100, p = pass % 1;
    final h = _h(tx * 37 + pass.floor(), ty, 238);
    if (h % 5 > 1) return; // most passes stay empty
    final x0 = tx * 150.0 + (h >> 4) % 60;
    bool clear(double y) {
      final row = (y / 12).floor();
      for (var x = (x0 / 12).floor() - 1; x <= ((x0 + run) / 12).ceil(); x++) {
        for (var dy = -1; dy <= 1; dy++) {
          if (!open(x, row + dy)) return false;
        }
      }
      return true;
    }

    // the first of a few lanes with nothing in the way.
    final y = [
      for (var k = 0; k < 4; k++) ty * 150.0 + ((h >> 8) + k * 37) % 150,
    ].where(clear).firstOrNull;
    if (y == null) return;
    final x = x0 + p * run, hop = (math.sin(p * 40).abs() * 5).roundToDouble();
    final a = amount * math.min(1.0, math.min(p, 1 - p) * 8);
    _paint.color = Color.fromRGBO(60, 30, 10, .25 * a);
    canvas.drawOval(Rect.fromLTWH(x - 3, y - 1, 7, 2), _paint);
    canvas.save();
    canvas.translate(x.roundToDouble(), y - 4 - hop);
    canvas.rotate((p * 24).floor() * math.pi / 4);
    for (final (y, row) in const [
      '..###..',
      '.#.#.#.',
      '#.#.#.#',
      '##.#.##',
      '#.#.#.#',
      '.#.#.#.',
      '..###..',
    ].indexed) {
      for (var x = 0; x < 7; x++) {
        if (row[x] == '.') continue;
        _paint.color = Color((x + y).isEven ? 0xff7a4e26 : 0xffa8743c)
            .withValues(alpha: a);
        canvas.drawRect(Rect.fromLTWH(x - 3.5, y - 3.5, 1, 1), _paint);
      }
    }
    canvas.restore();
  }
}
