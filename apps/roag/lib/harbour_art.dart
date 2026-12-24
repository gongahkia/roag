import 'dart:math' show sin, cos, min, pi;
import 'dart:ui';

import 'harbour.dart';
import 'rng.dart';
import 'sprites.dart';
import 'terrain.dart';
import 'weather.dart' show Lane, along;

Paint _ink(int colour) => Paint()
  ..filterQuality = FilterQuality.none
  ..colorFilter = ColorFilter.mode(Color(colour), BlendMode.srcIn);

final _wood = _ink(0xff6f3b26), _canvas = _ink(0xffffe4af);
final _paint = Paint();

void _pixel(
  Canvas canvas,
  double x,
  double y,
  double width,
  double height,
  Color colour,
) {
  canvas.drawRect(
    Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), width, height),
    _paint..color = colour,
  );
}

final _scales = _ink(0xffd3e4ea);

extension HarbourArt on Harbour {
  // deep sea stays open, but ice rings the foundations in a hard winter.
  void _collars(Canvas canvas, Rect view, double snow) {
    final start = terrain.landscape == Landscape.tundra ? .35 : .5;
    if (snow < start || collars.isEmpty) return;
    final a = ((snow - start) / .25).clamp(0.0, 1.0);
    final ice = Color.fromRGBO(207, 226, 234, .8 * a);
    final rim = Color.fromRGBO(240, 248, 250, .7 * a);
    final w = terrain.width;
    for (final b in collars) {
      final x = b % w, y = b ~/ w, left = x * 12.0, top = y * 12.0;
      if (!view.overlaps(Rect.fromLTWH(left - 4, top - 4, 20, 22))) continue;
      bool deep(int u, int v) =>
          terrain.inside(u, v) && terrain.at(u, v) == Ground.deep;
      if (deep(x, y + 1)) {
        _pixel(canvas, left - 1, top + 12, 14, 3, ice);
        _pixel(canvas, left, top + 15, 12, 1, rim);
      }
      if (deep(x - 1, y)) _pixel(canvas, left - 3, top + 4, 3, 9, ice);
      if (deep(x + 1, y)) _pixel(canvas, left + 12, top + 4, 3, 9, ice);
    }
  }

  /// boardwalks darken in the rain and dry slowly: [wet] is 0..1.
  void wet(Canvas canvas, Rect view, double wet) {
    if (wet <= 0 || decks.isEmpty) return;
    final w = terrain.width;
    final dark = Color.fromRGBO(30, 22, 18, .28 * wet);
    final sheen = Color.fromRGBO(200, 225, 235, .35 * wet);
    for (final i in decks) {
      final left = i % w * 12.0, top = i ~/ w * 12.0;
      if (!view.overlaps(Rect.fromLTWH(left, top, 12, 12))) continue;
      _pixel(canvas, left + 2, top + 2, 8, 8, dark);
      _pixel(canvas, left + 2, top + 2, 8, 1, sheen);
      _pixel(canvas, left + 2, top + 9, 8, 1, sheen);
    }
  }

  // now and then a fish jumps near the town, by day, in open water.
  void _leap(
    Canvas canvas,
    SpriteAtlas atlas,
    Rect view,
    double clock,
    double night,
    double snow,
    double fog,
  ) {
    if (leaps.isEmpty || night > .5 || fog > .5) return;
    final w = terrain.width;
    final chance = terrain.landscape == Landscape.tundra ? 12 : 25;
    const every = 7.0, length = 1.4;
    final slot = (clock / every).floor();
    for (final s in [slot - 1, slot]) {
      final h = hash(terrain.seed, s, 140);
      if (h % 100 >= chance) continue;
      final p = (clock - s * every - (h >> 8) % 40 / 10) / length;
      if (p < 0 || p > 1.6) continue;
      final seen = [
        for (final i in leaps)
          if (view.contains(Offset(i % w * 12.0 + 6, i ~/ w * 12.0 + 6))) i,
      ];
      if (seen.isEmpty) return;
      final cell = seen[(h >> 14) % seen.length];
      if (terrain.ground[cell] == Ground.lake && snow >= .5) continue; // ice
      final x = cell % w * 12.0 + 6, y = cell ~/ w * 12.0 + 8;
      final dir = h & 1 == 0 ? 1.0 : -1.0;
      void ring(double cx, double q) {
        _paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = .6
          ..color = Color.fromRGBO(225, 240, 245, .8 * (1 - q));
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, y + 2),
            width: 3 + q * 7,
            height: 1 + q * 3,
          ),
          _paint,
        );
        _paint.style = PaintingStyle.fill;
      }

      if (p < .6) ring(x - dir * 5, p / .6);
      if (p >= 1) {
        ring(x + dir * 5, (p - 1) / .6);
        continue;
      }
      canvas.save();
      canvas.translate(
        (x + dir * (p - .5) * 10).roundToDouble(),
        (y - sin(p * pi) * 9).roundToDouble(),
      );
      canvas.scale(dir, 1);
      atlas.draw(
        canvas,
        'habitat-dolphin-fish',
        const Rect.fromLTWH(-4, -4, 8, 8),
        paint: _scales,
      );
      canvas.restore();
    }
  }

  // every so often a whale comes up far from shore, blows twice and dives
  // (24b). The whale is a pack sprite; the spray and ripples are code-drawn.
  void _whales(
    Canvas canvas,
    SpriteAtlas atlas,
    Rect view,
    double clock,
    double clear,
  ) {
    if (clear <= 0) return;
    const every = 70.0, length = 16.0;
    final w = terrain.width;
    for (final i in whales) {
      final x0 = i % w * 12.0 + 6, y = i ~/ w * 12.0 + 8;
      if (!view.inflate(24).contains(Offset(x0, y))) continue;
      final t = clock + hash(terrain.seed, i, 982) % 70;
      final turn = (t / every).floor(), h = hash(terrain.seed, i, turn);
      if (h % 3 != 0) continue;
      final p = (t - turn * every) / length;
      if (p >= 1) continue;
      final dir = h & 8 == 0 ? 1.0 : -1.0;
      final x = (x0 + dir * (p - .5) * 14).roundToDouble();
      // how much of it is out of the water, easing up and then under.
      final up = min(1.0, min(p / .14, (1 - p) / .16));
      _whale(canvas, atlas, x, y, dir, up, clock, clear, [
        for (final from in const [.2, .52]) (p - from) / .13,
      ]);
    }
  }

  /// a pod passing along a [lane] of deep sea (29), each up in its turn.
  void pod(
    Canvas canvas,
    SpriteAtlas atlas,
    Rect view,
    Lane lane,
    double clock,
    (double, double) m,
  ) {
    const count = 7, gap = 30.0;
    for (var k = 0; k < count; k++) {
      final (x, edge) = along(lane, m.$1, k * gap, gap * (count - 1));
      final h = hash(terrain.seed, k, 984);
      final y = lane.y + (k.isEven ? -10 : 12) + h % 7;
      if (edge <= 0 || !view.inflate(24).contains(Offset(x, y))) continue;
      // up for most of nine seconds, then under for the rest.
      final q = (clock / 9 + k * .37) % 1 / .72;
      if (q >= 1) continue;
      final up = min(1.0, min(q / .14, (1 - q) / .16));
      final clear = m.$2 * edge;
      _whale(canvas, atlas, x.roundToDouble(), y, 1, up, clock, clear, [
        (q - .24) / .2,
      ]);
    }
  }

  void _whale(
    Canvas canvas,
    SpriteAtlas atlas,
    double x,
    double y,
    double dir,
    double up,
    double clock,
    double clear,
    List<double> blows,
  ) {
    final sunk =
        ((1 - up) * 20).roundToDouble() + (sin(clock * 1.3) > 0 ? 1 : 0);
    final foam = Color.fromRGBO(222, 242, 246, .75 * clear * up);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(x - 16, y - 34, x + 16, y));
    canvas.translate(x, y + 3 + sunk);
    if (dir > 0) canvas.scale(-1, 1); // it looks left on the sheet
    // just its back and tail: the sheet's own drops can't rise and fall.
    canvas.clipRect(const Rect.fromLTWH(-12, -14, 24, 14));
    const body = Rect.fromLTWH(-12, -24, 24, 24);
    for (final (dy, tone) in const [(0.0, 0xff27445f), (1.0, 0xff4f7ea0)]) {
      atlas.draw(
        canvas,
        'sea-whale',
        body.translate(0, dy),
        paint: _ink(Color(tone).withValues(alpha: clear).toARGB32()),
      );
    }
    canvas.restore();
    for (var k = 0; k < 3; k++) {
      final sway = (sin(clock * 1.8 + k * 2) * 2).roundToDouble();
      _pixel(canvas, x - 12 + k * 7 + sway, y + (k.isEven ? 0 : 2), 9, 1, foam);
    }
    for (final q in blows) {
      if (q <= 0 || q >= 1) continue;
      final mist = Color.fromRGBO(236, 248, 250, .9 * clear * (1 - q * q));
      final top = 13 + 12 * sin(min(1.0, q * 1.6) * pi / 2);
      final hx = x + dir * 5;
      for (var j = 0; j < 7; j++) {
        final rise = 10 + (top - 10) * j / 6;
        final wide = (j * .7 * (.4 + q)).roundToDouble();
        if (j < 4) _pixel(canvas, hx, y - rise, 1, 2, mist);
        _pixel(canvas, hx - wide, y - rise, 1, 2, mist);
        _pixel(canvas, hx + wide, y - rise, 1, 2, mist);
      }
    }
  }

  // on warm, fine days a few people swim off the beach (24b): the top of a
  // pack figure, with code-drawn arms and ripples.
  void _swimmers(
    Canvas canvas,
    SpriteAtlas atlas,
    Rect view,
    double clock,
    double beach,
  ) {
    if (beach <= 0) return;
    final w = terrain.width;
    for (final (k, i) in swims.indexed) {
      final x0 = i % w * 12.0 + 6, y0 = i ~/ w * 12.0 + 7;
      if (!view.inflate(20).contains(Offset(x0, y0))) continue;
      final h = hash(terrain.seed, i, 983);
      // the last few wait for the best of the day.
      final a = (beach * 2 - k * .12).clamp(0.0, 1.0);
      if (a <= 0) continue;
      // swim a slow length, then float a while at the end of it.
      final t = clock / 9 + h % 100 / 50, leg = t % 2;
      final go = ((leg % 1) * 1.6).clamp(0.0, 1.0);
      final right = leg < 1, moving = go < 1;
      final x = (x0 + (right ? go * 16 - 8 : 8 - go * 16)).roundToDouble();
      final y = y0 + (sin(clock * 2 + i) > .3 ? 1 : 0);
      final ring = Color.fromRGBO(226, 246, 246, .6 * a);
      _pixel(canvas, x - 5, y + 1, 10, 1, ring);
      _pixel(canvas, x - 3, y + 2, 6, 1, ring);
      if (moving) {
        // a wake behind, and one arm over at a time.
        _pixel(canvas, x + (right ? -10 : 6), y + 1, 4, 1, ring);
        if ((clock * 1.6 + h % 7).floor().isEven) {
          final skin = Color.fromRGBO(226, 176, 138, a);
          _pixel(canvas, x + (right ? 4 : -6), y - 2, 2, 1, skin);
          _pixel(canvas, x + (right ? 6 : -7), y - 1, 1, 1, skin);
        }
      }
      final src = atlas['folk-r0${h % 2}-c104'];
      final dst = Rect.fromLTWH(x - 6, y - 6, 12, 7);
      const suits = [0xffe0705a, 0xff4a8fc0, 0xffe6b450, 0xffeee6d4];
      final paint = Paint()
        ..filterQuality = FilterQuality.none
        ..colorFilter = ColorFilter.mode(
          Color(suits[(h >> 4) % 4]).withValues(alpha: a),
          BlendMode.modulate,
        );
      canvas.save();
      if (!right) {
        canvas.translate(x * 2, 0);
        canvas.scale(-1, 1);
      }
      final top = Rect.fromLTWH(src.left, src.top, 12, 7);
      atlas.drawOutline(canvas, top, dst, SpriteAtlas.outlinePaint(a));
      canvas.drawImageRect(atlas.image, top, dst, paint);
      canvas.restore();
    }
  }

  void draw(
    Canvas canvas,
    SpriteAtlas atlas,
    Rect view,
    Set<int> lit,
    double day,
    double clock,
    double night,
    double snow, {
    double fog = 0,
    double beach = 0,
  }) {
    final w = terrain.width;
    _whales(canvas, atlas, view, clock, (1 - fog) * (1 - night / .7));
    _swimmers(canvas, atlas, view, clock, beach);
    _leap(canvas, atlas, view, clock, night, snow, fog);
    _lanternBoats(canvas, atlas, view, clock, night, snow);
    _collars(canvas, view, snow);
    if (night > 0) {
      for (final e in reflections.entries) {
        if (!lit.contains(e.key)) continue;
        final i = e.value, x = i % w * 12.0, y = i ~/ w * 12.0;
        if (!view.contains(Offset(x + 6, y + 6))) continue;
        final strength =
            night * (terrain.ground[i] == Ground.deep ? 1 : 1 - snow);
        for (var j = 0; j < 5; j++) {
          final pulse = sin(clock * 2.2 + i + j * 2.5);
          final width = 5 - j * .6 + pulse;
          _pixel(
            canvas,
            x + 6 - width / 2 + pulse,
            y + 1 + j * 2,
            width.roundToDouble(),
            1,
            Color.fromRGBO(255, 205, 109, strength * (.55 - j * .07)),
          );
        }
      }
    }

    final bounds = view.inflate(20);
    for (final trip in trips) {
      final frozen = trip.freezes && snow >= .5;
      final step = frozen ? 0.0 : trip.progress(day);
      final p = trip.position(w, step);
      if (!bounds.contains(p)) continue;
      final phase = clock + trip.cells.first;
      final previous = frozen ? step : trip.progress(day - .001);
      if (step != previous) {
        // sample the actual route behind the stern, even around tight bends.
        for (var j = 1; j <= 6; j++) {
          final behind = trip.progress(day - j * .003);
          final a = trip.position(w, behind);
          final b = trip.position(w, trip.progress(day - j * .003 + .001));
          if (a == b) continue;
          final spread = (j + 2) * .48;
          final offset =
              Offset((b.dy - a.dy).sign, (a.dx - b.dx).sign) * spread;
          for (final point in [a + offset, a - offset]) {
            _pixel(
              canvas,
              point.dx - 1,
              point.dy,
              2,
              1,
              Color.fromRGBO(210, 248, 242, .58 - j * .075),
            );
          }
        }
      }
      if (!frozen) {
        _pixel(canvas, p.dx - 5, p.dy + 2, 10, 1, const Color(0x80a4e6df));
        _pixel(
          canvas,
          p.dx - 3 + sin(phase * 2),
          p.dy + 4,
          5,
          1,
          const Color(0x66cbece0),
        );
      }
      canvas.save();
      canvas.translate(
        p.dx.roundToDouble(),
        (p.dy + (frozen ? 0 : .65 * sin(phase * 2))).roundToDouble(),
      );
      if (trip.position(w, previous).dx > p.dx) canvas.scale(-1, 1);
      _hull(canvas, atlas, trip.boat);
      canvas.restore();
      if (!frozen && trip.boat == Boat.skiff && step > 1 && night < 1) {
        final angle = phase * .93;
        final wing = _ink(
          Color.fromRGBO(
            252,
            245,
            220,
            (1 - night) * (step - 1).clamp(0, 1),
          ).toARGB32(),
        );
        canvas.save();
        canvas.translate(
          (p.dx + 12 * cos(angle)).roundToDouble(),
          (p.dy - 14 + 5 * sin(angle)).roundToDouble(),
        );
        if (sin(angle) > 0) canvas.scale(-1, 1);
        atlas.draw(
          canvas,
          'wild-hawk',
          const Rect.fromLTWH(-4, -3, 8, 6),
          paint: wing,
        );
        canvas.restore();
      }
    }
  }
}

extension on Harbour {
  // where a lantern boat is: drifting slowly round its mooring.
  (double, double, bool)? _boat(int i, double clock, double snow) {
    if (terrain.ground[i] != Ground.deep && snow >= .5) return null; // ice
    final w = terrain.width, turn = clock * .06 + i;
    return (
      (i % w * 12.0 + 6 + 7 * cos(turn)).roundToDouble(),
      (i ~/ w * 12.0 + 6 + 3 * sin(turn)).roundToDouble(),
      cos(turn) < 0,
    );
  }

  // after dark a rowing boat with a lantern on a pole drifts on its water
  // (21d). Frozen lakes keep them in. The light itself is in lanternLights.
  void _lanternBoats(
    Canvas canvas,
    SpriteAtlas atlas,
    Rect view,
    double clock,
    double night,
    double snow,
  ) {
    final a = ((night - .3) / .3).clamp(0.0, 1.0);
    if (a <= 0) return;
    for (final i in nightBoats) {
      final at = _boat(i, clock, snow);
      if (at == null) continue;
      final (x, y, back) = at;
      if (!view.inflate(20).contains(Offset(x, y))) continue;
      canvas.save();
      canvas.translate(x, y + (.6 * sin(clock * 1.7 + i)).roundToDouble());
      if (back) canvas.scale(-1, 1);
      _hull(canvas, atlas, Boat.row);
      canvas.restore();
      final lx = x + (back ? 4 : -4), ly = y - 9;
      _pixel(canvas, lx, ly + 2, 1, 4, Color.fromRGBO(70, 40, 28, a));
    }
  }
}

extension LanternLights on Harbour {
  /// the boat lanterns and their light on the water, for the additive night
  /// pass, so they glow instead of being darkened.
  void lanternLights(Canvas canvas, Rect view, double clock, double snow) {
    for (final i in nightBoats) {
      final at = _boat(i, clock, snow);
      if (at == null) continue;
      final (x, y, back) = at;
      if (!view.inflate(20).contains(Offset(x, y))) continue;
      final lx = x + (back ? 4 : -4), ly = y - 9;
      _pixel(
        canvas,
        lx - 3,
        ly - 3,
        7,
        7,
        const Color.fromRGBO(255, 170, 70, .16),
      );
      _pixel(
        canvas,
        lx - 1,
        ly - 1,
        3,
        3,
        const Color.fromRGBO(255, 190, 100, .45),
      );
      _pixel(canvas, lx, ly, 1, 2, const Color.fromRGBO(255, 240, 180, 1));
      // broken by the ripples, under the boat.
      for (var j = 0; j < 4; j++) {
        final wobble = sin(clock * 2.4 + j * 1.9 + i);
        _pixel(
          canvas,
          x - 1 - (3 - j) / 2 + wobble,
          y + 4 + j * 2,
          (4 - j).toDouble() + 1,
          1,
          Color.fromRGBO(255, 190, 100, .5 - j * .1),
        );
      }
    }
  }
}

void _hull(Canvas c, SpriteAtlas atlas, Boat boat) {
  const cream = Color(0xffffe4af), red = Color(0xffca533e);
  if (boat == Boat.row) {
    atlas.draw(
      c,
      'initiative-pilot-boat',
      const Rect.fromLTWH(-6, -8, 12, 12),
      paint: _wood,
    );
  } else if (boat == Boat.sail) {
    final src = atlas['village-sailboat'].topLeft;
    c.drawImageRect(
      atlas.image,
      const Rect.fromLTWH(0, 0, 12, 8).shift(src),
      const Rect.fromLTWH(-6, -9, 12, 8),
      _canvas,
    );
    c.drawImageRect(
      atlas.image,
      const Rect.fromLTWH(0, 8, 12, 4).shift(src),
      const Rect.fromLTWH(-6, -1, 12, 4),
      _wood,
    );
    _pixel(c, -1, -9, 3, 1, red);
  } else {
    _pixel(c, -4, -3, 8, 4, const Color(0xffc38d55));
    atlas.draw(
      c,
      'fishing-skiff',
      const Rect.fromLTWH(-6, -8, 12, 12),
      paint: _wood,
    );
    if (boat == Boat.ferry) {
      _pixel(c, -4, -6, 8, 5, cream);
      _pixel(c, -5, -7, 10, 2, red);
      for (var x = -3.0; x <= 3; x += 3) {
        _pixel(c, x, -5, 1, 2, const Color(0xff254653));
      }
    } else {
      _pixel(c, -3, -5, 1, 5, cream);
      _pixel(c, -3, -5, 3, 1, red);
      _pixel(c, 1, -2, 2, 2, cream);
    }
  }
}
