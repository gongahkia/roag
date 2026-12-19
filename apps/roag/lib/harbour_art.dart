import 'dart:math' show sin, cos;
import 'dart:ui';

import 'harbour.dart';
import 'sprites.dart';
import 'terrain.dart';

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

extension HarbourArt on Harbour {
  void draw(
    Canvas canvas,
    SpriteAtlas atlas,
    Rect view,
    Set<int> lit,
    double day,
    double clock,
    double night,
    double snow,
  ) {
    final w = terrain.width;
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

void _hull(Canvas c, SpriteAtlas atlas, Boat boat) {
  const cream = Color(0xffffe4af), red = Color(0xffca533e);
  if (boat == Boat.sail) {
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
