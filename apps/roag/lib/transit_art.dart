import 'dart:math' show pi, sin;
import 'dart:ui';

import 'sprites.dart';
import 'terrain.dart';
import 'transit.dart';

const _ink = Color(0xff29252a),
    _iron = Color(0xffa9adb8),
    _sleeper = Color(0xff6b4a35),
    _lamp = Color(0xffffd98a);

/// each land's own livery: body, trim and roof.
(Color, Color, Color) livery(Landscape land) => switch (land) {
  Landscape.temperate => (
    const Color(0xffb8443c),
    const Color(0xfff4e3bd),
    const Color(0xff6a3a34),
  ),
  Landscape.tundra => (
    const Color(0xff3f6d9c),
    const Color(0xfff3f6f8),
    const Color(0xffd7e4ec),
  ),
  Landscape.desert => (
    const Color(0xff2f8f86),
    const Color(0xffffe2a6),
    const Color(0xffe8b563),
  ),
  Landscape.mushroomForest => (
    const Color(0xff8a4a6b),
    const Color(0xffffcf80),
    const Color(0xffd8503f),
  ),
  Landscape.crystalHighlands => (
    const Color(0xff6a5fb0),
    const Color(0xffb8f6ff),
    const Color(0xff9d8fe0),
  ),
  Landscape.autumnWoodland => (
    const Color(0xffb8662c),
    const Color(0xffffe0a0),
    const Color(0xff5f4a30),
  ),
  Landscape.tropicalCoast => (
    const Color(0xff2fa7a4),
    const Color(0xfffff3d6),
    const Color(0xffff8a6c),
  ),
  Landscape.mistyMarsh => (
    const Color(0xff4f6e52),
    const Color(0xffe3d9a4),
    const Color(0xff7d6a45),
  ),
  Landscape.terracedHills => (
    const Color(0xffb53a30),
    const Color(0xffffd98a),
    const Color(0xff2f5f5a),
  ),
  Landscape.volcanicIsland => (
    const Color(0xff4a4350),
    const Color(0xffffa552),
    const Color(0xff2f2a35),
  ),
};

final _paint = Paint()..filterQuality = FilterQuality.none;

void _box(Canvas c, double x, double y, double w, double h, Color colour) {
  _paint
    ..colorFilter = null
    ..color = colour;
  c.drawRect(Rect.fromLTWH(x, y, w, h), _paint);
}

void _tile(Canvas c, SpriteAtlas atlas, String name, Rect at, [Color? tint]) {
  _paint
    ..color = _ink
    ..colorFilter = tint == null
        ? null
        : ColorFilter.mode(tint, BlendMode.srcIn);
  atlas.draw(c, name, at, paint: _paint);
  _paint.colorFilter = null;
}

/// one cell of track, from the pack's rails. [x], [y] is the cell's corner.
void drawRail(
  Canvas canvas,
  SpriteAtlas atlas,
  double x,
  double y,
  int mask,
  double snow,
) {
  final sides = mask & 15, level = sides == railEast | railWest;
  if (mask & railStreet != 0) {
    // tram rails lie flush with the paving.
    for (final dy in const [4.0, 8.0]) {
      _box(canvas, x, y + dy + 1, 12, 1, const Color(0x6629252a));
      _box(canvas, x, y + dy, 12, 1, const Color(0xffb9b2a8));
    }
    return;
  }
  if (mask & railBridge != 0) {
    // a plain timber bridge.
    if (level) {
      _box(canvas, x, y + 1, 12, 11, _ink);
      _box(canvas, x, y + 2, 12, 8, const Color(0xff8f6643));
    } else {
      _box(canvas, x + 1, y, 10, 12, _ink);
      _box(canvas, x + 2, y, 8, 12, const Color(0xff8f6643));
    }
  }
  final name = switch (sides) {
    const (railEast | railWest) => 'rail-ew',
    const (railNorth | railSouth) => 'rail-ns',
    const (railSouth | railWest) => 'rail-sw',
    const (railNorth | railWest) => 'rail-nw',
    const (railSouth | railEast) => 'rail-se',
    _ => 'rail-ne',
  };
  final at = Rect.fromLTWH(x, y, 12, 12);
  _tile(canvas, atlas, name, at.shift(const Offset(0, 1)), _sleeper);
  _tile(canvas, atlas, name, at, snow > .5 ? const Color(0xffdfe8f0) : _iron);
}

/// a halt: a platform and a little shelter. [x], [y] is the corner of its
/// first cell; it is two cells wide.
void drawStation(Canvas c, Landscape land, double x, double y, double snow) {
  final (body, trim, roof) = livery(land);
  _box(c, x - 1, y + 6, 26, 6, _ink);
  _box(c, x, y + 7, 24, 3, const Color(0xffb5aa9c));
  _box(c, x, y + 7, 24, 1, const Color(0xffd8cfc0));
  _box(c, x, y + 10, 24, 1, const Color(0xff7d746c));
  _box(c, x + 2, y - 5, 16, 13, _ink);
  _box(c, x + 3, y - 1, 14, 8, body);
  _box(c, x + 5, y + 1, 4, 6, const Color(0xff3a2c2c));
  _box(c, x + 11, y + 1, 4, 3, _lamp);
  _box(c, x + 3, y + 5, 2, 2, trim);
  _box(c, x, y - 8, 20, 6, _ink);
  _box(c, x + 1, y - 7, 18, 4, roof);
  _box(c, x + 1, y - 7, 18, 1, snow > .3 ? const Color(0xffeef3f6) : trim);
  // a lamp at the far end.
  _box(c, x + 21, y - 3, 1, 10, _ink);
  _box(c, x + 20, y - 5, 3, 3, _lamp);
}

/// one car of the train at [p] on the track: 0 is the engine.
void drawCoach(
  Canvas canvas,
  SpriteAtlas atlas,
  Landscape land,
  int car,
  ({double x, double y, double dx, double dy}) p,
) {
  final (body, trim, roof) = livery(land);
  final x = p.x.roundToDouble(), y = p.y.roundToDouble();
  if (p.dx.abs() >= p.dy.abs()) {
    // side on: the pack's engine and carriages, facing the way it was built.
    final right = p.dx > 0;
    _box(canvas, x - 6, y + 2, 12, 2, const Color(0x44000000));
    final name = switch (car) {
      0 => 'rail-engine',
      1 => 'rail-engine-back',
      2 => 'rail-tender',
      _ => 'rail-coach',
    };
    final at = Rect.fromLTWH(x - 6, y - 9, 12, 12);
    canvas.save();
    if (!right) {
      canvas
        ..translate(x * 2, 0)
        ..scale(-1, 1);
    }
    final (sheet, src) = atlas.outline(name);
    canvas.drawImageRect(sheet, src, at.inflate(1), _paint..color = _ink);
    _tile(canvas, atlas, name, at, car > 2 ? body : null);
    if (car > 2) _box(canvas, x - 5, y - 8, 10, 1, trim);
    canvas.restore();
    return;
  }
  // end on, drawn in code, as the pack only has side views.
  _box(canvas, x - 5, y - 10, 10, 13, _ink);
  if (car < 2) {
    _box(canvas, x - 4, y - 9, 8, 10, const Color(0xffd8552c));
    _box(canvas, x - 2, y - 7, 4, 5, const Color(0xff4a3a38));
    if (car == 0) _box(canvas, x - 1, y - 9, 2, 2, _ink);
    if (car == 0 && p.dy > 0) _box(canvas, x - 1, y - 1, 2, 2, _lamp);
  } else {
    final top = car == 2 ? const Color(0xff4c4a52) : roof;
    _box(canvas, x - 4, y - 9, 8, 7, top);
    _box(canvas, x - 4, y - 9, 8, 1, trim);
    _box(canvas, x - 4, y - 2, 8, 4, body);
    if (car > 2) {
      _box(canvas, x - 3, y - 1, 2, 2, _lamp);
      _box(canvas, x + 1, y - 1, 2, 2, _lamp);
    }
  }
}

/// soft puffs behind the engine's chimney while it moves.
void drawSteam(Canvas canvas, double x, double y, double t) {
  for (var i = 0; i < 4; i++) {
    final u = (t * .7 + i / 4) % 1;
    _paint
      ..colorFilter = null
      ..color = Color.fromRGBO(240, 240, 245, .5 * (1 - u));
    canvas.drawCircle(
      Offset(x + sin(i * 2.1 + t) * 2, y - 11 - u * 13),
      1.2 + u * 2.6,
      _paint,
    );
  }
}

/// a small two-ended tram whose west end is at [x], on the street at [y].
void drawTram(Canvas c, Landscape land, double x, double y, bool moving) {
  final (body, trim, roof) = livery(land);
  x = x.roundToDouble();
  _box(c, x, y + 2, 24, 2, const Color(0x44000000));
  _box(c, x, y - 12, 24, 15, _ink);
  _box(c, x + 1, y - 11, 22, 2, roof);
  _box(c, x + 1, y - 9, 22, 5, trim);
  _box(c, x + 1, y - 4, 22, 5, body);
  _box(c, x + 1, y - 2, 22, 1, trim);
  for (final dx in const [2.0, 6.0, 14.0, 18.0]) {
    _box(c, x + dx, y - 8, 3, 3, const Color(0xff33465a));
    _box(c, x + dx, y - 8, 1, 1, const Color(0xff9fc3d6));
  }
  _box(c, x + 10, y - 8, 3, 9, moving ? const Color(0xff33465a) : _lamp);
  _box(c, x + 4, y + 1, 3, 2, const Color(0xff77727c));
  _box(c, x + 17, y + 1, 3, 2, const Color(0xff77727c));
}

/// a cable, its two pylon heads and its cabins, over the roofs.
void drawCable(
  Canvas canvas,
  Landscape land,
  Cable c,
  (double, double) cabins,
  double t,
  double snow,
) {
  final (body, trim, roof) = livery(land);
  Offset on(double u) =>
      Offset(c.x0 + (c.x1 - c.x0) * u, c.y0 + (c.y1 - c.y0) * u + sag(c, u));
  // a bracket and a wheel on each wall.
  for (final (x, y, side) in [(c.x0, c.y0, -1), (c.x1, c.y1, 1)]) {
    final wall = side < 0 ? x - 5 : x + 1;
    _box(canvas, wall, y + 1, 5, 4, _ink);
    _box(canvas, wall + (side < 0 ? 0 : 1), y + 2, 4, 2, roof);
    _box(canvas, x - 2, y - 2, 5, 5, _ink);
    _box(
      canvas,
      x - 1,
      y - 1,
      3,
      3,
      snow > .3 ? const Color(0xffeef3f6) : trim,
    );
  }
  final line = Path()..moveTo(c.x0, c.y0);
  for (var k = 1; k <= 12; k++) {
    final p = on(k / 12);
    line.lineTo(p.dx, p.dy);
  }
  canvas.drawPath(line, _wire);
  for (final (i, u) in [cabins.$1, cabins.$2].indexed) {
    final p = on(u);
    // it swings a little.
    final x = (p.dx + sin(t * .9 + i * pi) * .8).roundToDouble();
    final y = p.dy.roundToDouble();
    _box(canvas, x, y, 1, 4, _ink);
    _cabin(canvas, land, x, y + 3, body, trim, roof, snow);
  }
}

final _wire = Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = 1
  ..color = const Color(0xcc3a3640);

void _cabin(
  Canvas c,
  Landscape land,
  double x,
  double y,
  Color body,
  Color trim,
  Color roof,
  double snow,
) {
  final cap = snow > .3 ? const Color(0xffeef3f6) : roof;
  switch (land) {
    case Landscape.mushroomForest:
      // under a spotted cap.
      _box(c, x - 6, y - 1, 13, 5, _ink);
      _box(c, x - 4, y - 1, 9, 1, cap);
      _box(c, x - 5, y, 11, 3, cap);
      _box(c, x - 3, y + 1, 2, 1, trim);
      _box(c, x + 2, y, 2, 1, trim);
      _box(c, x - 4, y + 4, 9, 6, _ink);
      _box(c, x - 3, y + 4, 7, 5, const Color(0xfff0dcb8));
      _box(c, x - 1, y + 5, 3, 3, _lamp);
    case Landscape.crystalHighlands:
      // a cut gem.
      for (var k = 0; k < 10; k++) {
        final h = k < 4 ? k + 2.0 : (10 - k) * .9;
        _box(c, x - h - 1, y + k, h * 2 + 3, 1, _ink);
        _box(c, x - h, y + k, h, 1, k < 4 ? trim : body);
        _box(c, x, y + k, h + 1, 1, k < 4 ? body : roof);
      }
    case Landscape.mistyMarsh || Landscape.autumnWoodland:
      // an open wicker basket.
      _box(c, x - 4, y, 1, 6, _ink);
      _box(c, x + 4, y, 1, 6, _ink);
      _box(c, x - 5, y - 1, 11, 2, _ink);
      _box(c, x - 4, y - 1, 9, 1, cap);
      _box(c, x - 5, y + 4, 11, 6, _ink);
      _box(c, x - 4, y + 5, 9, 4, const Color(0xffb98a4e));
      _box(c, x - 4, y + 5, 9, 1, trim);
      _box(c, x - 3, y + 7, 7, 1, const Color(0xff8a6236));
    case Landscape.terracedHills:
      // a paper lantern.
      _box(c, x - 4, y, 9, 10, _ink);
      _box(c, x - 5, y + 2, 11, 6, _ink);
      _box(c, x - 3, y + 1, 7, 8, body);
      _box(c, x - 4, y + 3, 9, 4, body);
      _box(c, x - 1, y + 3, 3, 4, _lamp);
      _box(c, x - 2, y, 5, 1, trim);
      _box(c, x - 2, y + 9, 5, 1, trim);
    default:
      _box(c, x - 5, y, 11, 10, _ink);
      _box(c, x - 4, y, 9, 2, cap);
      _box(c, x - 4, y + 2, 9, 3, const Color(0xff33465a));
      _box(c, x - 3, y + 2, 2, 3, const Color(0xff9fc3d6));
      _box(c, x, y + 2, 1, 3, trim);
      _box(c, x - 4, y + 5, 9, 4, body);
      _box(c, x - 4, y + 6, 9, 1, trim);
  }
}

/// the warm lights of a train, tram or cabin after dark.
void drawTransitGlow(Canvas canvas, double x, double y, double night) {
  if (night <= .1) return;
  canvas
    ..save()
    ..translate(x, y)
    ..drawCircle(
      Offset.zero,
      14,
      _glow..color = Color.fromRGBO(0, 0, 0, night.clamp(0, 1)),
    )
    ..restore();
}

final _glow = Paint()
  ..shader = Gradient.radial(
    Offset.zero,
    14,
    const [Color(0x59ffcd78), Color(0x26ffcd78), Color(0x00ffcd78)],
    const [0, .45, 1],
  );
