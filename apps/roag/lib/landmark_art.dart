import 'dart:math' show pi;
import 'dart:ui';

import 'landmarks.dart';
import 'sprites.dart';

const _ink = Color(0xff29252a),
    _wood = Color(0xff693d2b),
    _timber = Color(0xffb07b45),
    _cream = Color(0xfff0d7a1),
    _gold = Color(0xffffbf54),
    _red = Color(0xffb74b37),
    _slate = Color(0xff4f5d72),
    _stone = Color(0xff99969a),
    _ice = Color(0xffe5edf2);

/// Local coordinates start at the roof. The front of the first floor ends
/// at the base, including on stilts. Aqueduct arches have no building below.
void drawLandmark(
  Canvas canvas,
  SpriteAtlas atlas,
  Landmark kind,
  Rect roof,
  int height,
  Color colour,
  double snow, {
  bool span = false,
}) {
  final base = 12.0 * (height + 1);
  final paint = Paint()..filterQuality = FilterQuality.none;
  void box(double x, double y, double w, double h, Color c) {
    paint.color = c;
    canvas.drawRect(Rect.fromLTWH(roof.left + x, roof.top + y, w, h), paint);
  }

  void tile(String name, double x, double y, double size, [Color? tint]) {
    paint.color = _ink;
    paint.colorFilter = tint == null
        ? null
        : ColorFilter.mode(tint, BlendMode.srcIn);
    atlas.draw(
      canvas,
      name,
      Rect.fromLTWH(roof.left + x, roof.top + y, size, size),
      paint: paint,
    );
    paint.colorFilter = null;
  }

  void peak(double y, Color c) {
    for (var j = 0; j < 6; j++) {
      box(5.0 - j, y + 2 * j, 2.0 + j * 2, 2, c);
      box(6, y + 2 * j, 1.0 + j, 2, const Color(0x550e1a22));
      if (snow > .5) box(5.0 - j, y + 2 * j, 1, 2, _ice);
    }
    box(0, y + 11, 12, 1, _ink);
  }

  void flag() {
    box(5, -7, 1, 9, _ink);
    box(6, -7, 6, 3, _red);
    box(6, -7, 4, 1, _gold);
  }

  switch (kind) {
    case Landmark.shop || Landmark.market:
      final market = kind == Landmark.market;
      final y = base - 13;
      if (market) {
        box(0, 10, 12, 1, _wood);
        for (var x = 0.0; x < 12; x += 6) {
          box(x + 1, 11, 4, 2, _gold);
          box(x + 2, 13, 2, 1, _gold);
        }
        box(0, y + 1, 12, 12, _ink);
        tile('village-awning', 0, y + 1, 12, _timber);
        box(1, y + 9, 10, 2, _cream);
        box(2, y + 8, 3, 2, _red);
        box(7, y + 7, 2, 3, _gold);
      } else {
        tile('craft-hanging-sign', 7, y - 6, 7, _cream);
      }
      final cloth = market ? _red : colour;
      box(0, y, 12, 5, _wood);
      for (var x = 0.0; x < 12; x += 2) {
        box(x, y, 2, 4, x % 4 == 0 ? cloth : _cream);
        box(x, y + 3, 2, 1, const Color(0x440e1a22));
      }
    case Landmark.farmhouse:
      box(0, 12, 12, 12, _cream);
      for (final x in [0.0, 5.0, 10.0]) {
        box(x, 12, 2, 12, _wood);
      }
      for (var j = 0; j < 4; j++) {
        box(1.0 + j, 15.0 + j * 2, 1, 2, _wood);
        box(10.0 - j, 15.0 + j * 2, 1, 2, _wood);
      }
      box(0, 22, 12, 2, _wood);
      tile('village-wheat', -4, base - 9, 10, _gold);
    case Landmark.windmill:
      peak(0, _red);
      box(0, 12, 12, 24, _cream);
      box(0, 12, 2, 24, _timber);
      box(10, 12, 2, 24, _timber);
      box(0, 34, 12, 2, _wood);
      box(5, 27, 2, 4, _ink);
      canvas.save();
      canvas.translate(roof.center.dx, roof.top + 15);
      for (var i = 0; i < 4; i++) {
        canvas.rotate(pi / 2);
        for (var r = 0; r < 11; r++) {
          paint.color = _wood;
          canvas.drawRect(
            Rect.fromLTWH(r.toDouble(), r.toDouble(), 2, 2),
            paint,
          );
          if (r < 4) continue;
          paint.color = r % 3 == 0 ? _timber : _cream;
          canvas.drawRect(Rect.fromLTWH(r + 2.0, r - 2.0, 2, 4), paint);
        }
      }
      canvas.restore();
      box(4, 13, 4, 4, _ink);
      box(5, 14, 2, 2, _gold);
    case Landmark.lighthouse:
      peak(-6, _red);
      box(0, 6, 12, 8, _ink);
      box(2, 7, 8, 5, _gold);
      box(4, 7, 4, 5, _cream);
      box(-1, 13, 14, 2, _ink);
      for (var y = 15.0; y < base - 12; y += 6) {
        final h = (base - 12 - y).clamp(0.0, 6.0);
        box(0, y, 12, h, y % 12 == 3 ? _ice : _red);
        box(9, y, 3, h, const Color(0x440e1a22));
        if (y % 12 == 3) box(5, y + 1, 2, 3, _ink);
      }
    case Landmark.boathouse:
      box(1, base - 12, 10, 13, _ink);
      tile('wall-r01-c001', 0, base - 12, 12, _timber);
      box(2, base - 2, 8, 4, const Color(0xff3d7774));
      tile('fishing-skiff', 0, base - 7, 12);
      tile('village-wheel', 3, base - 15, 6, _cream);
    case Landmark.warehouse:
      box(0, 10, 12, 2, _timber);
      box(1, base - 12, 10, 12, _wood);
      for (var r = 0; r < 5; r++) {
        box(2, base - 10 + 2 * r, 8, 1, _timber);
      }
      box(5, base - 10, 2, 10, _wood);
      tile('ferry-crate', 0, base - 7, 8, _cream);
      tile('ferry-barrel', 6, base - 6, 7, _timber);
    case Landmark.clock:
      peak(0, _slate);
      box(0, 12, 12, 12, _ink);
      box(1, 13, 10, 10, _cream);
      tile('village-clock', 0, 12, 12, _ink);
      box(0, 24, 12, 1, _gold);
    case Landmark.bell:
      peak(-12, _slate);
      box(0, 0, 12, 10, _ink);
      box(0, 0, 2, 10, _stone);
      box(10, 0, 2, 10, _stone);
      box(0, 10, 12, 2, _stone);
    case Landmark.castle:
      box(0, 2, 12, 10, _slate);
      tile('village-tower', 0, 0, 12, snow > .5 ? _ice : _stone);
      if (height >= 5) flag();
    case Landmark.church:
      if (height == 4) {
        peak(0, _slate);
        tile('village-cross', 0, -8, 12, _gold);
        box(2, 12, 8, 12, _ink);
        tile('wall-r01-c001', 0, 12, 12, _stone);
        box(4, 16, 4, 7, const Color(0xff65849e));
        box(5, 15, 2, 8, _gold);
        box(4, 18, 4, 1, _cream);
      } else {
        peak(0, _slate);
      }
    case Landmark.watchtower:
      box(0, 3, 12, 14, _ink);
      tile('village-watch', -1, 2, 14, _timber);
      box(-1, 2, 14, 2, snow > .5 ? _ice : _wood);
      box(-1, 15, 14, 2, _wood);
      flag();
    case Landmark.aqueduct:
      if (span) {
        for (final x in [0.0, 10.0]) {
          box(x, 12, 2, base - 12, _slate);
          for (var y = 15.0; y < base; y += 4) {
            box(x, y, 2, 1, _stone);
          }
        }
        box(0, 12, 12, 3, _slate);
        box(1, 15, 3, 2, _slate);
        box(8, 15, 3, 2, _slate);
        tile('wall-r01-c001', 0, 13, 12, _stone);
        box(0, 21, 3, 2, _stone);
        box(9, 21, 3, 2, _stone);
      }
      box(0, 0, 12, 13, _slate);
      tile('wall-r02-c005', 0, 2, 12, _stone);
      box(0, 1, 12, 4, const Color(0xff3d7774));
      box(0, 2, 12, 1, const Color(0xff99cdd6));
      box(0, 5, 12, 2, snow > .5 ? _ice : _cream);
  }
}
