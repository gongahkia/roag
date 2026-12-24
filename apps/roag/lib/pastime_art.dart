part of 'game.dart';

/// what people set out for each land's pastimes (30). The boats, pots, jars,
/// cups, prism, gems, fires and hawk are pack sprites; the rest is drawn in
/// code, as the pack has no kites, balls, punts or drums.
extension on RoagGame {
  static const _ink = 0xff2a221e;
  static const _bright = [0xffe0584a, 0xff3f8fc4, 0xffe9b23c, 0xff4fa38a];

  // things lying flat, or set down among the guests.
  void _drawPastime(ui.Canvas canvas, Table o, ui.Paint paint) {
    final x = o.x.roundToDouble(), y = o.y.roundToDouble(), a = o.alpha;
    final t = o.age;
    void bar(
      double dx,
      double dy,
      double w,
      double h,
      int rgb, [
      double k = 1,
    ]) => _bar(canvas, x + dx, y + dy, w, h, rgb, a * k);
    void tile(
      String name,
      double dx,
      double dy, [
      double size = 8,
      double k = 1,
    ]) => _drawSprite(canvas, name, x + dx, y + dy, 1, paint, a, size);
    // a few soft puffs, rising from a pot or warm ground.
    void puffs(double dx, double dy, int count) {
      for (var k = 0; k < count; k++) {
        final u = (clock * .3 + k / count + o.cell % 7 / 7) % 1;
        final wide = (2 + u * 4).roundToDouble();
        bar(
          (dx + math.sin(u * 5 + k * 2) * 2 - wide / 2).roundToDouble(),
          (dy - u * 13).roundToDouble(),
          wide,
          2,
          0xfff4f6f0,
          .5 * math.sin(u * math.pi),
        );
      }
    }

    void ball(double dx, double dy, int rgb) {
      bar(dx - 2, dy - 3, 4, 4, _ink);
      bar(dx - 1, dy - 3, 3, 3, rgb);
      bar(dx - 1, dy - 3, 1, 1, 0xffffffff, .7);
    }

    switch (o.kind) {
      case Share.bowls:
        // a mown strip, a white jack, and one bowl after another.
        bar(-14, -6, 34, 10, 0xffffffff, .1);
        final turn = t ~/ 3.2, game = turn ~/ 6, shot = turn % 6;
        final u = t / 3.2 - turn;
        (double, double) rest(int k) {
          final h = hash(o.cell, game, k);
          return (6.0 + h % 11, -5.0 + (h >> 5) % 8);
        }
        bar(12, -3, 2, 2, _ink);
        bar(12, -3, 2, 1, 0xfffffbea);
        for (var k = 0; k < 5; k++) {
          if (k > shot) continue;
          final (rx, ry) = rest(k);
          // it slows as it goes; after the last they are all rolled back.
          final go = shot == 5
              ? 1 - u
              : k < shot
              ? 1.0
              : u < .25
              ? 0.0
              : 1 - math.pow(1 - (u - .25) / .75, 2.4).toDouble();
          if (k == shot && go == 0) continue;
          ball(
            (-13 + (rx + 13) * go).roundToDouble(),
            (ry * go).roundToDouble(),
            _bright[k % 2 == 0 ? 0 : 1],
          );
        }
      case Share.boats:
        for (var k = 0; k < 2; k++) {
          final w = clock * (.22 + k * .05) + k * 3 + o.cell % 5;
          final bx = math.sin(w) * 10, by = -4 + k * 5 + math.sin(w * 1.7);
          bar(
            (bx - 4).roundToDouble(),
            by.roundToDouble() - 1,
            8,
            1,
            0xffffffff,
            .35,
          );
          _drawSprite(
            canvas,
            'village-sailboat',
            x + bx.roundToDouble(),
            y + by.roundToDouble(),
            math.cos(w) >= 0 ? 1 : -1,
            paint,
            a,
            7,
          );
        }
      case Share.iceFishing:
        // a hole each, a step out from where they stand.
        for (final p in o.guests) {
          final hx = (p.x + (o.x - p.x) * .85 - x).roundToDouble();
          final hy = (p.y + (o.y - p.y) * .85 - y).roundToDouble();
          bar(hx - 4, hy - 2, 8, 4, 0xfff4fbff);
          bar(hx - 3, hy - 1, 6, 2, 0xff1d3a52);
          if ((clock * .5 + p.home % 5) % 3 < .5) {
            bar(hx - 1, hy - 1, 2, 1, 0xff9fd0e6);
          }
        }
        tile('hamlet-bucket', 0, 0, 7);
      case Share.snowballs:
        for (final (dx, dy) in const [(-13.0, 4.0), (13.0, 5.0)]) {
          bar(dx - 4, dy - 2, 8, 3, 0xff9fb2c8);
          bar(dx - 3, dy - 3, 6, 3, 0xfffbfdff);
          bar(dx - 1, dy - 5, 3, 2, 0xfffbfdff);
        }
      case Share.hawk:
        // a perch, for when it is not on the wing.
        bar(6, -7, 1, 8, 0xff6b4a30);
        bar(4, -8, 5, 1, 0xff6b4a30);
      case Share.pebbles:
        // two rows of hollows in the sand, and stones moving round them.
        bar(-9, -5, 18, 8, 0xff7a5a34, .35);
        final step = (t * .9).floor();
        for (var k = 0; k < 10; k++) {
          final px = -8.0 + (k < 5 ? k : 9 - k) * 3.5, py = k < 5 ? 0.0 : -4.0;
          bar(px.roundToDouble(), py, 3, 2, 0xff5f4324, .8);
          final held = (hash(o.cell, k, step ~/ 10) + step - k) % 3;
          if (held > 0) bar(px.roundToDouble(), py, 1, 1, 0xfff4ecd8);
          if (held > 1) bar(px.roundToDouble() + 2, py, 1, 1, 0xffd8703a);
        }
      case Share.soup:
        tile('campfire', 0, 2, 10);
        // the pot hangs over it.
        bar(-6, -9, 12, 7, _ink);
        bar(-5, -8, 10, 5, 0xff5a5560);
        bar(-5, -8, 10, 2, 0xffc87a4a);
        bar(-4, -8, 2, 1, 0xfff0d0a0);
        bar(1 + (clock * 2).floor() % 3, -7, 1, 1, 0xfff0d0a0);
        bar(-5, -5, 1, 2, 0xff8a8592);
        puffs(0, -10, 3);
      case Share.jars:
        break; // they carry their own; the light is drawn after dark
      case Share.prism:
        // sunlight, split across the ground.
        const bow = [
          0xffe8504a,
          0xfff0923c,
          0xfff2d84a,
          0xff5cc070,
          0xff4a90e0,
          0xff9a60d8,
        ];
        final sun = .55 * _clearDay * (.85 + .15 * math.sin(clock * .7));
        for (final (k, c) in bow.indexed) {
          for (var s = 0; s < 6; s++) {
            bar(
              4 + s * 3,
              -4 + k * 1.0 + (s * (k - 2.2) * .35).roundToDouble(),
              3,
              1,
              c,
              sun * (1 - s * .1),
            );
          }
        }
        bar(-3, -2, 6, 3, _ink);
        bar(-2, -2, 4, 2, 0xff8a7aa8);
        tile('world-prism', 0, -2, 9);
      case Share.gems:
        for (var k = 0; k < 7; k++) {
          final h = hash(o.cell, k, 992);
          final dx = -9.0 + h % 19, dy = -5.0 + (h >> 5) % 9;
          bar(dx, dy, 3, 2, 0xff5a4f7a);
          bar(dx, dy, 2, 1, 0xff9a8ec0);
          final gleam = math.sin(clock * 1.4 + h % 17);
          if (gleam > .6) bar(dx + 1, dy - 1, 1, 1, 0xffe8fbff);
        }
        // every so often one turns up.
        final turn = t ~/ 7, u = t / 7 - turn;
        if (t > 0 && u > .55) {
          final h = hash(o.cell, turn, 993);
          final up = math.min(1.0, (u - .55) * 8);
          tile('world-gem', -7.0 + h % 15, -1 - up.roundToDouble() * 3, 7);
        }
      case Share.leaves:
        const colours = [0xffc8502c, 0xffe08a2c, 0xffe8b83c, 0xffa83a2c];
        // it is flattened a little by each jump, and springs back.
        final (_, u) = o.leap ?? (0, 0.0);
        final flat = u > .45 && u < .75 ? 2 : 0;
        const rows = [5.0, 8.0, 10.0, 11.0, 11.0];
        for (final (j, r) in rows.indexed) {
          if (j < flat) continue;
          final wide = r + flat;
          bar(-wide - 1, j - 5.0, wide * 2 + 2, 1, 0xff5a2a1c);
          for (var v = -wide; v < wide; v += 2) {
            final c = hash(o.cell, j, v.toInt() + 40) % 4;
            bar(v, j - 5.0, 2, 1, colours[c]);
          }
        }
      case Share.chestnuts:
        tile('campfire', 0, 2, 10);
        bar(-5, -6, 10, 3, _ink);
        bar(-4, -5, 8, 1, 0xff6a6570);
        bar(5, -5, 6, 1, _ink); // the pan's handle
        for (var k = 0; k < 3; k++) {
          final hop = math.max(0.0, math.sin(clock * 3 + k * 2.1) - .7) * 9;
          bar(-3.0 + k * 3, -7 - hop.roundToDouble(), 2, 2, 0xff8a4a26);
        }
        puffs(0, -8, 2);
      case Share.beachBall:
        // where the ball's shadow falls.
        if (o.toss case (final from, final to, final u)?) {
          final p = o.guests[from], q = o.guests[to];
          final sx = p.x + (q.x - p.x) * u - o.x;
          final sy = p.y + (q.y - p.y) * u - o.y;
          bar(
            sx.roundToDouble() - 2,
            sy.roundToDouble() - 1,
            5,
            2,
            0xff000000,
            .18,
          );
        } else {
          ball(0, 0, _bright[o.cell % 4]);
        }
      case Share.drums:
        tile('campfire', 0, 1, 10);
        // the first two have a drum each.
        for (final (k, p) in o.guests.take(2).indexed) {
          if (p.doing != Doing.share || p.child) continue;
          final dx = (p.x - o.x).roundToDouble() + p.facing * 6;
          final dy = (p.y - o.y).roundToDouble() + 1;
          bar(dx - 3, dy - 6, 6, 6, _ink);
          bar(dx - 2, dy - 4, 4, 3, _bright[k * 2]);
          bar(dx - 3, dy - 6, 6, 2, 0xfff0dcb4);
          final beat = (t * PastimeSound.beats + k * .5) % 1;
          if (t > 0 && beat < .3) {
            bar(dx - 4, dy - 8 - beat * 6, 1, 1, 0xfffff0c8, .8);
            bar(dx + 3, dy - 8 - beat * 6, 1, 1, 0xfffff0c8, .8);
          }
        }
      case Share.punt:
        final px = o.drift.roundToDouble();
        bar(px - 15, 1, 30, 2, 0xff0c2226, .3);
        bar(px - 14, -3, 28, 4, _ink);
        bar(px - 16, -4, 4, 3, _ink);
        bar(px + 12, -4, 4, 3, _ink);
        bar(px - 13, -2, 26, 2, 0xff8a5f38);
        bar(px - 13, -2, 26, 1, 0xffb98a54);
        // the pole, down into the water behind.
        if (o.ease == 1 && o.guests.isNotEmpty) {
          final p = o.guests.first;
          final hx = p.x + p.dx - x + p.facing * -4;
          final lean = math.sin(t * PastimeSound.stroke) * 2;
          for (var k = 0; k < 18; k++) {
            bar(
              (hx - p.facing * (lean * k / 18)).roundToDouble(),
              -15.0 + k,
              1,
              1,
              0xffd8b878,
            );
          }
        }
      case Share.frogRace:
        // two posts and a string at each end.
        for (final dx in const [-15.0, 15.0]) {
          bar(dx, -16, 1, 5, 0xff6b4a30);
          bar(dx, 3, 1, 5, 0xff6b4a30);
          for (var k = -12.0; k < 4; k += 2) {
            bar(dx, k, 1, 1, 0xfff4ecd8);
          }
        }
        final race = t ~/ 9, u = t - race * 9, there = race.isEven;
        for (var k = 0; k < 3; k++) {
          final pace = 1.02 + hash(o.cell, race, k) % 7 * .11;
          // hop, rest, hop: each covers a seventh of the way.
          final f = math.min(7.0, math.max(0.0, u - .6) * pace * 1.35);
          final at = (f.floor() + math.min(1.0, (f % 1) * 2.2)) / 7;
          final hop = f < 7 && f % 1 < .45
              ? math.sin(f % 1 / .45 * math.pi)
              : 0;
          final go = math.min(1.0, at);
          _drawWader(
            canvas,
            Visitor(
              0,
              0,
              sprite: 'frog',
              size: 6,
              tint: const [0xff5f9a48, 0xffa8b848, 0xff4a8a8a][k],
              facing: there ? 1 : -1,
              alpha: a,
            ),
            x + ((there ? go : 1 - go) * 26 - 13).roundToDouble(),
            y - 10 + k * 7 - (hop * 4).roundToDouble(),
          );
        }
      case Share.kites:
        break; // up above everyone, see _drawAloft
      case Share.tea:
        bar(-11, -7, 22, 11, _ink);
        bar(-10, -6, 20, 9, 0xffb8a860);
        for (var k = -10.0; k < 10; k += 4) {
          bar(k, -6, 1, 9, 0xffa08f4c);
        }
        bar(-6, -4, 12, 4, _ink);
        bar(-5, -4, 10, 2, 0xff9a5a34);
        tile('site-teapot', 0, -3, 8);
        tile('site-teacup', -8, 2, 5);
        tile('site-teacup', 8, 2, 5);
        puffs(3, -9, 2);
      case Share.spring:
        // rings spreading from whoever is in the water.
        for (final p in o.guests) {
          if (p.sink < 1) continue;
          final u = (clock * .35 + p.home % 7 / 7) % 1;
          final r = (5 + u * 5).roundToDouble();
          final px = (p.x + p.dx - x).roundToDouble();
          final py = (p.y + p.dy - y).roundToDouble();
          bar(px - r, py, r * 2, 1, 0xffffffff, .5 * (1 - u));
        }
        puffs(-6, -6, 3);
        puffs(7, -5, 3);
      case Share.warmGround:
        // hot stones, with the pot and the eggs cooking on them.
        bar(-9, -4, 18, 7, _ink);
        for (var k = 0; k < 6; k++) {
          bar(-8.0 + k % 3 * 6, -3.0 + k ~/ 3 * 3, 5, 2, 0xff5c5258);
        }
        final warm = .6 + .3 * math.sin(clock * 1.3);
        bar(-3, -3, 1, 5, 0xffff8a3c, warm);
        bar(3, -3, 1, 5, 0xffff8a3c, warm);
        bar(-8, -1, 16, 1, 0xffff8a3c, warm);
        tile('site-pot', -5, 0, 9);
        for (final (dx, dy) in const [(2.0, -2.0), (5.0, 0.0), (6.0, -3.0)]) {
          bar(dx, dy - 1, 3, 3, _ink);
          bar(dx, dy - 1, 2, 2, 0xfffff4dc);
        }
        puffs(-5, -8, 3);
        puffs(5, -4, 2);
      default:
    }
  }

  // kites, balls in the air, flying leaves and the hawk: above everyone.
  void _drawAloft(ui.Canvas canvas, ui.Rect view) {
    for (final o in residents.tables) {
      if (o.alpha <= 0 || !o.local) continue;
      if (!view.inflate(70).contains(ui.Offset(o.x, o.y))) continue;
      final a = o.alpha, t = o.age;
      void bar(
        double x,
        double y,
        double w,
        double h,
        int rgb, [
        double k = 1,
      ]) =>
          _bar(canvas, x.roundToDouble(), y.roundToDouble(), w, h, rgb, a * k);
      switch (o.kind) {
        case Share.kites:
          final up = o.ease, wind = .6 + _sky.wind * .6;
          for (final (k, p) in o.guests.indexed) {
            if (k > 2 || p.doing != Doing.share || up == 0) continue;
            final hx = p.x + p.facing * 3, hy = p.y - (p.child ? 5 : 9);
            final sway = clock * (.7 + k * .13) + k * 2.1;
            final kx = hx + (12 + k * 9 + math.sin(sway) * 7 * wind) * up;
            final ky = hy - (30 + k * 9 + math.sin(sway * 1.7) * 4) * up;
            // the line sags a little.
            for (var s = 0; s <= 24; s++) {
              final u = s / 24;
              bar(
                hx + (kx - hx) * u,
                hy + (ky - hy) * u + math.sin(u * math.pi) * 4 * up,
                1,
                1,
                0xfffaf4e4,
                .6,
              );
            }
            final c = _bright[(o.cell + k) % 4];
            const rows = [0, 1, 2, 3, 3, 2, 2, 1, 1, 0];
            for (final (j, r) in rows.indexed) {
              bar(kx - r - 1, ky - 5 + j, r * 2 + 3, 1, 0xff2a221e);
            }
            for (final (j, r) in rows.indexed) {
              if (j == 0 || j == 9) continue;
              bar(kx - r, ky - 5 + j, r + 1, 1, c);
              bar(kx + 1, ky - 5 + j, r.toDouble(), 1, 0xfffff0cc);
            }
            for (var s = 1; s < 5; s++) {
              bar(
                kx - s * 1.5 + math.sin(clock * 4 + s) * 1.5,
                ky + 4 + s * 2.5,
                2,
                1,
                s.isEven ? c : 0xfffff0cc,
              );
            }
          }
        case Share.hawk:
          final up = o.ease, turn = t * .8 + o.cell % 6;
          final hx = o.x + 6 + (math.cos(turn) * 30 - 6) * up;
          final hy = o.y - 8 - (30 - math.sin(turn) * 10) * up;
          if (up > .2) {
            _shadow.color = ui.Color.fromRGBO(0, 0, 0, .16 * a);
            canvas.drawOval(ui.Rect.fromLTWH(hx - 3, o.y, 6, 2), _shadow);
          }
          final beat = up > 0 && (clock * 3).floor() % 5 < 2;
          _drawSprite(
            canvas,
            'wild-hawk',
            hx.roundToDouble(),
            hy.roundToDouble() - (beat ? 1 : 0),
            math.sin(turn) > 0 ? -1 : 1,
            _tinted(const ui.Color(0xffa8703c), a, ui.BlendMode.srcIn),
            a,
            10,
          );
        case Share.beachBall:
          if (o.toss case (final from, final to, final u)?) {
            final p = o.guests[from], q = o.guests[to];
            final bx = p.x + (q.x - p.x) * u, by = p.y + (q.y - p.y) * u;
            final h = 9 + math.sin(u * math.pi) * 16;
            final c = _bright[o.cell % 4];
            bar(bx - 3, by - h - 2, 6, 4, 0xff2a221e);
            bar(bx - 2, by - h - 3, 4, 6, 0xff2a221e);
            bar(bx - 2, by - h - 2, 4, 4, 0xfffff8ea);
            final spin = (t * 6).floor() % 4;
            bar(bx - 2 + spin, by - h - 2, 1, 4, c);
            bar(bx - 2 + (spin + 2) % 4, by - h - 2, 1, 4, c);
          }
        case Share.snowballs:
          if (t == 0) continue;
          for (final (k, p) in o.guests.indexed) {
            if (p.doing != Doing.share) continue;
            final u = (t / 1.9 + k * .37) % 1;
            // thrown at someone across from them.
            final others = [
              for (final q in o.guests)
                if ((q.x - o.x) * (p.x - o.x) < 0) q,
            ];
            if (others.isEmpty) continue;
            final n = (t / 1.9 + k * .37).floor();
            final q = others[hash(o.cell, n, k) % others.length];
            final go = ((u - .15) / .4).clamp(0.0, 1.0);
            final bx = p.x + (q.x - p.x) * go;
            final by = p.y - 7 + (q.y - p.y) * go - math.sin(go * math.pi) * 9;
            if (go > 0 && go < 1) {
              bar(bx - 1, by - 1, 3, 3, 0xff8fa3bb);
              bar(bx - 1, by - 1, 2, 2, 0xffffffff);
            } else if (go == 1 && u < .8) {
              // it bursts.
              final v = (u - .55) / .25;
              for (var s = 0; s < 5; s++) {
                final w = s * 1.26;
                bar(
                  bx + math.cos(w) * 6 * v,
                  by + math.sin(w) * 4 * v + v * v * 4,
                  1,
                  1,
                  0xffffffff,
                  1 - v,
                );
              }
            }
          }
        case Share.leaves:
          final (turn, u) = o.leap ?? (0, 0.0);
          if (u <= .42) continue;
          const colours = [0xffc8502c, 0xffe08a2c, 0xffe8b83c, 0xffa83a2c];
          final v = (u - .42) / .58;
          for (var s = 0; s < 12; s++) {
            final h = hash(o.cell, s, t ~/ 2.6);
            final side = (h % 100 - 50) / 50;
            bar(
              o.x + side * 20 * v + math.sin(v * 9 + s) * 2,
              o.y - 6 - math.sin(v * math.pi * .9) * (8 + h % 12) + v * 5,
              2,
              1,
              colours[(s + turn) % 4],
              math.min(1, (1 - v) * 3),
            );
          }
        default:
      }
    }
  }

  // specks of light drifting about the jars (30), brighter as it gets dark.
  void _jarLight(ui.Canvas canvas, Table o, double night) {
    final glow = o.alpha * (.35 + .65 * night);
    final p = ui.Paint()..blendMode = ui.BlendMode.plus;
    void dot(double x, double y, double size, double k) => canvas.drawRect(
      ui.Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), size, size),
      p..color = ui.Color.fromRGBO(150, 255, 190, (k * glow).clamp(0, 1)),
    );
    for (var k = 0; k < 14; k++) {
      final h = hash(o.cell, k, 994), s = clock * (.3 + h % 5 * .06) + k * 1.7;
      final x = o.x + math.sin(s) * (8 + h % 14);
      final y = o.y - 7 + math.cos(s * 1.3 + k) * (5 + (h >> 4) % 8);
      final blink = .5 + .5 * math.sin(clock * 1.8 + k * 2.3);
      dot(x - 1, y - 1, 3, .25 * blink);
      dot(x, y, 1, .9 * blink);
    }
    for (final q in o.guests) {
      if (q.child || q.doing != Doing.share) continue;
      final x = q.x + q.dx + q.facing * 4, y = q.y + q.dy - 6;
      dot(x - 3, y - 3, 7, .2);
      dot(x - 1, y - 1, 3, .55);
    }
  }
}
