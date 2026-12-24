import 'dart:math' show max, min, pi, sin;
import 'dart:ui';

import 'rng.dart';
import 'sprites.dart';
import 'terrain_image.dart' show cellPixels;
import 'wild_places.dart';

const _ink = Color(0xff29252a), _snow = Color(0xfff2f6fb);

// a stone's lit edge, face, shade and deepest shadow.
typedef _Rock = (Color, Color, Color, Color);
const _grey = (
      Color(0xffb9b7b4),
      Color(0xff8b8a8d),
      Color(0xff67666d),
      Color(0xff47464e),
    ),
    _sandstone = (
      Color(0xfff0cf94),
      Color(0xffd2a566),
      Color(0xffa87748),
      Color(0xff7a5236),
    ),
    _ice = (
      Color(0xfff4fbff),
      Color(0xffbfe0ef),
      Color(0xff8bb9d6),
      Color(0xff5d86ad),
    ),
    _violet = (
      Color(0xffa99be0),
      Color(0xff7565b4),
      Color(0xff524685),
      Color(0xff393160),
    ),
    _basalt = (
      Color(0xff7b7580),
      Color(0xff544e5a),
      Color(0xff3b3641),
      Color(0xff27232c),
    ),
    _bark = (
      Color(0xffb58553),
      Color(0xff8a5c38),
      Color(0xff65402a),
      Color(0xff462c20),
    ),
    _turf = (
      Color(0xff9dc05f),
      Color(0xff74984a),
      Color(0xff557a3d),
      Color(0xff3f5d33),
    ),
    _bone = (
      Color(0xfffff6df),
      Color(0xffe6d9b8),
      Color(0xffbfae8b),
      Color(0xff8a7a60),
    );

/// draws one wild place, all in one still picture (32). The origin is the
/// bottom left of its base, so heights are negative.
class _Pen {
  _Pen(this.canvas, this.atlas, this.place, this.snow);
  final Canvas canvas;
  final SpriteAtlas atlas;
  final WildPlace place;
  final double snow;
  final _paint = Paint()..filterQuality = FilterQuality.none;

  int get w => place.kind.wide * 12;
  double luck(int a, [int b = 0]) => hash01(place.look, a, b);

  void box(num x, num y, num w, num h, Color c) {
    _paint.color = c;
    canvas.drawRect(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      _paint,
    );
  }

  /// a pack sprite with its feet at [y], in its own colours or in [tint].
  void tile(String name, num x, num y, [Color? tint, double size = 12]) {
    final at = Rect.fromLTWH(x.toDouble(), y - size, size, size);
    if (size == 12) {
      final (sheet, src) = atlas.outline(name);
      canvas.drawImageRect(sheet, src, at.inflate(1), _paint..color = _ink);
    } else {
      atlas.drawOutline(canvas, atlas[name], at, SpriteAtlas.outlinePaint(1));
    }
    _paint
      ..color = _ink
      ..colorFilter = tint == null
          ? null
          : ColorFilter.mode(tint, BlendMode.srcIn);
    atlas.draw(canvas, name, at, paint: _paint);
    _paint.colorFilter = null;
  }

  void shade(num x, num y, num w, num h) {
    _paint.color = const Color(0x44000000);
    canvas.drawOval(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      _paint,
    );
  }

  /// a solid lump: one height per pixel column, lit from the upper left, with
  /// cracks and an inked edge. It is [cap]ped by snow in winter.
  void mass(
    num x,
    num base,
    List<int> tops,
    _Rock c, {
    Color? cap,
    double rough = .1,
    bool snowy = true,
  }) {
    final n = tops.length;
    int top(int i) => i < 0 || i >= n ? 0 : tops[i];
    for (var i = 0; i < n; i++) {
      final h = tops[i];
      if (h <= 0) continue;
      final l = top(i - 1), r = top(i + 1);
      box(x + i, base - h - 1, 1, h + 1, _ink); // the edge above
      if (l < h) box(x + i - 1, base - h, 1, h - l, _ink);
      if (r < h) box(x + i + 1, base - h, 1, h - r, _ink);
      final right = i > n * .68;
      box(x + i, base - h, 1, h, right ? c.$3 : c.$2);
      for (var k = 1; k < h; k++) {
        final v = luck((x * 7).round() + i, (base * 13).round() - k);
        if (v < rough) {
          box(x + i, base - k, 1, 1, right ? c.$4 : c.$3);
        } else if (v > 1 - rough * .5 && !right) {
          box(x + i, base - k, 1, 1, c.$1);
        }
      }
      box(x + i, base - 1, 1, 1, c.$4);
      if (r < h - 1) box(x + i, base - h + 1, 1, h - r - 1, c.$4);
    }
    for (var i = 0; i < n; i++) {
      final h = tops[i];
      if (h <= 0) continue;
      final lit = cap ?? (i > n * .75 ? c.$2 : c.$1);
      box(x + i, base - h, 1, cap == null ? 1 : min(h, 2), lit);
      if (snowy && snow > .15 && h > 1) {
        box(x + i, base - h, 1, snow > .6 && luck(i, 77) < .7 ? 2 : 1, _snow);
      }
    }
  }

  /// a rounded hill of column heights, [h] high at its crown.
  List<int> dome(int n, int h, {double skew = .5, int bumps = 1}) => [
    for (var i = 0; i < n; i++)
      () {
        final u = (i + .5) / n;
        final v = u < skew ? u / skew * .5 : .5 + (u - skew) / (1 - skew) * .5;
        final b = ((luck(i ~/ 3, h) - .5) * 2 * bumps).round();
        return max(1, (sin(v * pi) * h * 1.15).clamp(0, h).round() + b);
      }(),
  ];

  /// the dark mouth of a cave, arched at the top.
  void mouth(num x, num base, int w, int h, Color c, [Color? lip]) {
    for (var i = 0; i < w; i++) {
      final u = ((i + .5) / w * 2 - 1).abs();
      final d = (u * u * u * h * .55).round();
      if (lip != null) box(x + i, base - h + d - 1, 1, 1, lip);
      box(x + i, base - h + d, 1, h - d, c);
    }
  }

  void moss(num x, num y, int w, [Color c = const Color(0xff6f9447)]) {
    for (var i = 0; i < w; i++) {
      final v = luck((x * 3).round() + i, (y * 5).round());
      if (v < .75) box(x + i, y, 1, v < .3 ? 2 : 1, c);
    }
  }

  /// blocks laid in courses, from the ground up to [tops] courses per block.
  void masonry(num x, num base, List<int> courses, _Rock c) {
    const bw = 5, bh = 4;
    for (var i = 0; i < courses.length; i++) {
      final h = courses[i] * bh;
      if (h == 0) continue;
      box(x + i * bw - 1, base - h - 1, bw + 2, h + 1, _ink);
    }
    for (var i = 0; i < courses.length; i++) {
      for (var k = 0; k < courses[i]; k++) {
        final left = x + i * bw, y = base - (k + 1) * bh;
        final v = luck(i * 7 + (x * 3).round(), k);
        box(left, y, bw, bh, c.$4);
        box(left, y, bw - 1, bh - 1, v < .25 ? c.$3 : c.$2);
        box(left, y, bw - 1, 1, v < .25 ? c.$2 : c.$1);
      }
      final h = courses[i] * bh;
      if (h == 0) continue;
      if (snow > .15) box(x + i * bw, base - h, bw, 1, _snow);
      if (snow <= .15 && luck(i, 55) < .6) moss(x + i * bw, base - h, bw);
    }
  }

  /// a still pool with a stone rim.
  void pool(num x, num y, num w, num h, Color water, Color lit, Color rim) {
    void oval(num x, num y, num w, num h, Color c) {
      for (var j = 0; j < h; j++) {
        final v = ((j + .5) / h * 2 - 1).abs();
        final inset = ((1 - _root(1 - v * v)) * w / 2).round();
        box(x + inset, y + j, max(1, w - inset * 2), 1, c);
      }
    }

    oval(x - 1, y - 1, w + 2, h + 2, rim);
    oval(x, y, w, h, water);
    box(x + w * .25, y + h * .3, (w * .3).round(), 1, lit);
    if (h > 6) box(x + w * .5, y + (h * .6).round(), (w * .2).round(), 1, lit);
  }
}

double _root(double v) {
  // a few steps of Newton's method are plenty for a pixel edge.
  if (v <= 0) return 0;
  var r = v > .3 ? v : .55;
  for (var i = 0; i < 6; i++) {
    r = (r + v / r) / 2;
  }
  return r;
}

const _side = 8.0, _over = 56.0, _under = 4.0;

/// the part of the map its picture can touch.
Rect wildBounds(WildPlace p) => Rect.fromLTRB(
  p.x * cellPixels - _side,
  (p.y + 1) * cellPixels - _over,
  (p.x + p.kind.wide) * cellPixels + _side,
  (p.y + 1) * cellPixels + _under,
);

/// where one glows after dark, for the lands whose wild things already do.
Offset? wildGlow(WildPlace p) {
  final at = switch (p.kind) {
    WildKind.hollowStump => const Offset(18, -12),
    WildKind.mushroomRing => const Offset(24, -14),
    WildKind.geodeCave => const Offset(24, -8),
    WildKind.crystalSpire => const Offset(18, -34),
    WildKind.lavaTube => const Offset(24, -5),
    _ => null,
  };
  if (at == null) return null;
  final w = p.kind.wide * 12.0;
  final x = p.look.isOdd ? w - at.dx : at.dx;
  return Offset(p.x * cellPixels + x, (p.y + 1) * cellPixels + at.dy);
}

final _flow = Paint();

/// the little that moves: falling water, and foam around rocks at sea.
void drawWildMotion(Canvas canvas, WildPlace p, double t) {
  final x = p.x * cellPixels, y = (p.y + 1) * cellPixels;
  void box(double dx, double dy, double w, double h, Color c) {
    _flow.color = c;
    canvas.drawRect(Rect.fromLTWH(x + dx, y + dy, w, h), _flow);
  }

  switch (p.kind) {
    case WildKind.waterfall:
      for (var i = 0; i < 6; i++) {
        final v = hash01(p.look, i, 71);
        final fall = ((t * (15 + 6 * v) + v * 34) % 34).floorToDouble();
        final long = fall > 29 ? 34 - fall : 5.0;
        box(18.0 + i * 2, -43 + fall, 1, long, const Color(0xccf4fcff));
      }
      for (var i = 0; i < 4; i++) {
        final u = (t * .5 + i / 4) % 1;
        box(
          (24 + (i.isEven ? -1 : 1) * (4 + u * 9)).roundToDouble(),
          -7.0 + i % 3,
          2,
          1,
          Color.fromRGBO(241, 251, 255, .8 * (1 - u)),
        );
      }
    case WildKind.seaArch || WildKind.wreck:
      for (var i = 0; i < 6; i++) {
        final a = .5 + .5 * sin(t * .8 + i * 2.1);
        final left = p.kind == WildKind.wreck ? 2.0 + i * 7 : i * 8.0;
        if (p.kind == WildKind.seaArch && (i == 2 || i == 3)) continue;
        box(left, i % 2 + 0.0, 5, 1, Color.fromRGBO(232, 250, 251, .7 * a));
      }
    default:
  }
}

final _stills = Expando<(double, Image)>();

/// the picture is made once for each depth of snow, so the many small parts
/// cost nothing when the view moves.
void drawWildPlace(
  Canvas canvas,
  SpriteAtlas atlas,
  WildPlace place,
  double snow,
) {
  final depth = snow <= .15 ? 0.0 : (snow <= .6 ? .4 : 1.0);
  var still = _stills[place];
  if (still == null || still.$1 != depth) {
    final recorder = PictureRecorder(), c = Canvas(recorder);
    c.translate(_side, _over);
    _draw(c, atlas, place, depth);
    final picture = recorder.endRecording();
    still = (
      depth,
      picture.toImageSync(
        (place.kind.wide * 12 + _side * 2).round(),
        (_over + _under).round(),
      ),
    );
    picture.dispose();
    _stills[place] = still;
  }
  canvas.drawImage(
    still.$2,
    Offset(place.x * cellPixels - _side, (place.y + 1) * cellPixels - _over),
    Paint()..filterQuality = FilterQuality.none,
  );
}

void _draw(Canvas canvas, SpriteAtlas atlas, WildPlace place, double snow) {
  final p = _Pen(canvas, atlas, place, snow), w = p.w;
  final flip = place.look.isOdd;
  if (flip && !_faces.contains(place.kind)) {
    canvas
      ..translate(w.toDouble(), 0)
      ..scale(-1, 1);
  }
  switch (place.kind) {
    case WildKind.mossyRuin:
      p.shade(1, -5, 46, 6);
      p.masonry(3, -12, [5, 6, 6, 3, 2, 3, 5, 4], _grey);
      p.mouth(14, -12, 8, 13, const Color(0xff2b3329), _grey.$4);
      p.masonry(3, -2, [4, 2, 1], _grey);
      p.masonry(33, -2, [1, 3], _grey);
      p.tile('wild-vine-a', 1, -14);
      p.mass(21, -1, [2, 3, 4, 4, 3], _grey);
      p.mass(28, -4, [1, 2, 2, 1], _grey);
      p.moss(18, -2, 14);
    case WildKind.standingStones:
      p.shade(2, -4, 44, 5);
      p.shade(4, -14, 40, 5);
      final tall = [11, 14, 12];
      for (var i = 0; i < 3; i++) {
        p.mass(7 + i * 13, -13, [
          tall[i] - 2,
          tall[i],
          tall[i],
          tall[i] - 1,
          tall[i] - 3,
          3,
        ], _grey);
      }
      p.mass(1, -5, [9, 13, 15, 15, 14, 12], _grey);
      p.mass(40, -5, [8, 11, 12, 12, 9], _grey);
      p.mass(14, -1, [3, 4, 5, 5, 5, 5, 4, 3, 2], _grey); // one has fallen
      p.mass(29, -1, [13, 17, 18, 18, 17, 14, 6], _grey);
      p.moss(29, -3, 7);
      p.moss(1, -7, 6);
    case WildKind.barrow:
      p.shade(0, -5, 48, 6);
      p.mass(1, -2, p.dome(46, 19, skew: .46), _turf, rough: .16);
      p.box(17, -14, 14, 12, _ink);
      p.mass(17, -2, [11, 11, 11], _grey);
      p.mass(28, -2, [11, 11, 11], _grey);
      p.box(20, -11, 8, 9, const Color(0xff211d22));
      p.mass(15, -13, [
        3,
        4,
        4,
        4,
        4,
        4,
        4,
        4,
        4,
        4,
        4,
        4,
        4,
        4,
        4,
        4,
        4,
        3,
      ], _grey);
      p.mass(9, -1, [2, 3, 3, 2], _grey);
      p.mass(36, -1, [2, 3, 2], _grey);
    case WildKind.frozenFall || WildKind.waterfall:
      final cold = place.kind == WildKind.frozenFall;
      final rock = cold ? _grey : _grey;
      p.shade(0, -5, 48, 6);
      p.mass(2, -9, p.dome(44, 36, skew: .5, bumps: 2), rock);
      p.mass(0, -5, p.dome(17, 21, skew: .55, bumps: 1), rock);
      p.mass(31, -5, p.dome(17, 24, skew: .45, bumps: 1), rock);
      // the fall itself, with a ledge half way down.
      final water = cold ? _ice : _falling;
      p.box(17, -43, 14, 36, _ink);
      p.box(18, -43, 12, 36, water.$2);
      for (var i = 0; i < 12; i++) {
        final v = p.luck(i, 3);
        final c = v < .3 ? water.$3 : (v > .62 ? water.$1 : water.$2);
        p.box(18 + i, -43, 1, 36, c);
        if (cold) p.box(18 + i, -8, 1, 1 + (v * 5).round(), water.$1);
      }
      p.box(18, -43, 12, 1, water.$1);
      p.mass(15, -23, [2, 3, 3, 2], rock);
      p.mass(29, -25, [2, 3, 3], rock);
      p.pool(9, -9, 30, 8, water.$3, water.$1, rock.$4);
      if (cold) {
        for (var i = 0; i < 7; i++) {
          p.box(20 + i, -11, 1, 3 + (p.luck(i, 9) * 4).round(), water.$1);
        }
      } else {
        p.box(17, -9, 14, 2, _falling.$1);
        p.moss(3, -24, 10);
        p.moss(33, -26, 10);
        p.tile('habitat-leafy-shoot', 1, -1);
        p.tile('habitat-wild-grass', 37, 0);
      }
    case WildKind.iceCave:
      p.shade(0, -5, 48, 6);
      p.mass(1, -3, p.dome(46, 29, skew: .4, bumps: 2), _ice, rough: .07);
      p.mouth(13, -3, 20, 19, _ice.$4, _ice.$1);
      p.mouth(16, -3, 14, 14, const Color(0xff2e4a72));
      p.mouth(19, -3, 8, 9, const Color(0xff1d2c4a));
      for (var i = 0; i < 6; i++) {
        final x = 14 + i * 3, long = 3 + (p.luck(i, 4) * 6).round();
        p.box(x, -20, 1, long, _ice.$1);
      }
      p.mass(4, -1, [3, 6, 9, 6, 3], _ice);
      p.mass(38, -1, [4, 7, 5, 2], _ice);
    case WildKind.whaleBones:
      p.shade(1, -3, 46, 4);
      for (var i = 0; i < 6; i++) {
        final x = 9 + i * 6, h = [11, 15, 17, 16, 13, 9][i];
        for (var k = 0; k < h; k++) {
          final lean = (sin(k / h * pi * .62) * 4).round();
          p.box(x + lean - 1, -2 - k - 1, 4, 2, _ink);
        }
        for (var k = 0; k < h; k++) {
          final lean = (sin(k / h * pi * .62) * 4).round();
          p.box(x + lean, -2 - k, 2, 1, k > h - 4 ? _bone.$1 : _bone.$2);
          p.box(x + lean + 1, -2 - k, 1, 1, _bone.$3);
        }
      }
      p.mass(8, -1, List.filled(36, 2), _bone, rough: .2);
      p.mass(0, -1, [3, 5, 7, 8, 8, 8, 7, 6, 4], _bone);
      p.box(4, -5, 2, 2, _bone.$4);
    case WildKind.buriedStatue:
      p.shade(0, -5, 36, 6);
      // a great carved head, sunk to the chin and leaning a little.
      p.mass(
        6,
        -4,
        [
          14, 20, 23, 25, 26, 27, 27, 27, 27, 27, 27, 27, 26, 26, 25, 24, 22, //
          19, 14,
        ],
        _sandstone,
        rough: .06,
      );
      p.box(6, -23, 19, 3, _sandstone.$3); // a band across the brow
      p.box(6, -23, 14, 1, _sandstone.$1);
      p.box(9, -17, 5, 1, _sandstone.$4);
      p.box(18, -17, 5, 1, _sandstone.$4);
      p.box(9, -16, 5, 2, _sandstone.$3);
      p.box(18, -16, 5, 2, _sandstone.$3);
      p.box(15, -17, 2, 7, _sandstone.$1);
      p.box(17, -17, 1, 7, _sandstone.$4);
      p.box(12, -7, 9, 1, _sandstone.$4);
      p.box(13, -6, 7, 1, _sandstone.$1);
      p.mass(1, -1, p.dome(34, 6, skew: .35), _dune, rough: .04);
      p.mass(28, -7, [3, 6, 7, 6, 4], _sandstone);
    case WildKind.rockArch || WildKind.seaArch:
      final sea = place.kind == WildKind.seaArch;
      final c = sea ? _grey : _sandstone;
      if (!sea) p.shade(0, -4, 48, 5);
      final tops = p.dome(46, 32, skew: .42, bumps: 1);
      p.mass(1, -1, tops, c);
      if (!sea) {
        for (var i = 3; i < 44; i++) {
          for (final band in [9, 16, 22]) {
            if (tops[i] > band + 2) p.box(1 + i, -band - i % 2, 1, 1, c.$3);
          }
        }
      }
      p.opening(15, 0, 20, 20, c);
      if (sea) {
        p.surf(-2, 0, 17);
        p.surf(34, 0, 15);
        p.moss(10, -30, 24);
        p.tile('habitat-leafy-shoot', 18, -31);
      }
    case WildKind.brokenColumns:
      p.shade(1, -5, 46, 6);
      // a paved floor, two columns up, one snapped and one lying down.
      p.box(1, -7, 46, 5, _ink);
      p.box(2, -6, 44, 3, _sandstone.$2);
      p.box(2, -6, 44, 1, _sandstone.$1);
      for (var i = 0; i < 6; i++) {
        p.box(8 + i * 7, -6, 1, 3, _sandstone.$4);
      }
      for (final x in [3, 33]) {
        p.tile('wild-column-foot', x, -5, _bone.$2);
        p.tile('wild-column-shaft', x, -16, _bone.$2);
        if (x == 3) p.tile('wild-column-top', x, -27, _bone.$2);
      }
      p.tile('wild-column-broken', 18, -5, _bone.$2);
      p.mass(17, -1, [4, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 4], _bone);
      p.box(21, -6, 1, 5, _bone.$3);
      p.box(26, -6, 1, 5, _bone.$3);
      p.mass(38, -1, [1, 2, 3, 2], _bone);
    case WildKind.hollowStump:
      p.shade(0, -5, 36, 6);
      p.mass(2, -3, [
        3, 6, 11, 18, 23, 26, 25, 27, 26, 24, 25, 27, 28, 27, 25, 24, 26, 27, //
        25, 26, 27, 26, 24, 25, 22, 17, 10, 6, 3, 2,
      ], _bark);
      for (var i = 0; i < 9; i++) {
        p.box(6 + i * 3, -22 + (p.luck(i, 2) * 5).round(), 1, 14, _bark.$3);
      }
      p.mouth(12, -3, 11, 15, _ink, _bark.$1);
      p.box(14, -4, 7, 1, const Color(0xff5a4430));
      p.tile('wild-mushrooms', 22, -14, const Color(0xffffcf70), 10);
      p.shelf(1, -13, const Color(0xffd78a55));
      p.shelf(3, -18, const Color(0xffe6a668));
      p.tile('mushroom', 25, -1);
      p.mass(0, -1, [1, 2, 3, 3, 2, 1, 1], _bark);
    case WildKind.mushroomRing:
      p.box(12, -24, 24, 1, const Color(0x3397d9b0));
      for (var i = 0; i < 12; i++) {
        // back to front, so the near caps stand before the far ones.
        final a = pi * (i ~/ 2) / 5.5, side = i.isEven ? -1 : 1;
        final x = 18 + side * sin(a) * 17, y = -14 - 11 * sin(pi / 2 - a);
        p.shade(x + 2, y - 2, 8, 3);
        p.tile(
          i % 3 == 1 ? 'wild-mushrooms' : 'mushroom',
          x.round(),
          y.round(),
          i % 3 == 1 ? const Color(0xfff3e3c3) : null,
          i % 4 == 0 ? 12 : 10,
        );
      }
      p.tile('habitat-violet-flower', 18, -11);
    case WildKind.fallenLog:
      p.shade(0, -3, 48, 4);
      p.mass(3, -1, [
        for (var i = 0; i < 40; i++) 10 + (i ~/ 9).isOdd.to,
      ], _bark);
      for (var i = 0; i < 7; i++) {
        p.box(5 + i * 5, -8 + i % 3 * 2, 4, 1, _bark.$3);
      }
      p.box(40, -12, 7, 11, _ink); // the sawn end, ringed and hollow
      p.box(41, -11, 5, 9, _bark.$1);
      p.box(42, -9, 3, 5, _bark.$4);
      p.moss(5, -12, 26);
      p.tile('mushroom', 8, -10, null, 10);
      p.tile('wild-mushrooms', 23, -10, const Color(0xff9ce0c0), 10);
      p.shelf(17, -5, const Color(0xffe6a668));
      p.shelf(31, -6, const Color(0xffd78a55));
    case WildKind.geodeCave:
      p.shade(0, -5, 48, 6);
      p.mass(1, -3, p.dome(46, 30, skew: .56, bumps: 2), _violet);
      p.mouth(12, -3, 24, 21, const Color(0xff2a2350), _violet.$1);
      for (var i = 0; i < 7; i++) {
        final h = 4 + (p.luck(i, 8) * 8).round(), x = 13 + i * 3;
        p.shard(x, -3, 3, h, i.isEven ? _cyanRock : _pinkRock);
        if (i < 6) {
          p.box(x + 2, -21 + (i - 3).abs(), 1, 3 + h ~/ 3, _cyanRock.$1);
        }
      }
      p.shard(3, -1, 5, 10, _cyanRock);
      p.shard(39, -1, 5, 8, _pinkRock);
    case WildKind.floatingStones:
      p.shade(5, -6, 26, 6);
      for (final (x, y, n) in [(4, -18, 13), (17, -29, 15), (12, -41, 9)]) {
        final tops = [
          for (var i = 0; i < n; i++) 2 + (i > 1 && i < n - 2).to * 2,
        ];
        p.hang(x, y, n, _violet);
        p.mass(x, y, tops, _violet, cap: _turfTop(place));
      }
      p.shard(20, -33, 4, 8, _cyanRock);
      p.shard(8, -22, 3, 5, _pinkRock);
      p.mass(13, -1, [2, 3, 4, 3, 3, 2], _violet);
    case WildKind.crystalSpire:
      p.shade(0, -4, 36, 5);
      p.shard(3, -2, 9, 22, _pinkRock);
      p.shard(24, -2, 8, 19, _violet);
      p.shard(11, -1, 13, 42, _cyanRock);
      p.shard(6, 0, 6, 11, _cyanRock);
      p.shard(23, 0, 6, 9, _pinkRock);
    case WildKind.ancientOak:
      p.shade(3, -6, 42, 7);
      p.mass(
        16,
        -3,
        [
          2, 4, 8, 15, 19, 21, 22, 22, 22, 22, 21, 20, 18, 12, 6, 3, 2, //
        ],
        _bark,
        snowy: false,
      );
      p.mouth(21, -4, 6, 9, _ink, _bark.$4);
      p.box(11, -24, 8, 2, _bark.$3);
      p.box(29, -26, 8, 2, _bark.$3);
      p.crown();
      p.mass(10, -1, [1, 2, 2, 1], _bark);
      p.mass(33, -1, [1, 2, 2, 2, 1], _bark);
      p.tile('autumn-leaf', 4, 0, null, 8);
      p.tile('autumn-leaf', 36, -2, null, 8);
    case WildKind.forgottenWell:
      p.shade(2, -4, 32, 5);
      p.masonry(8, -2, [2, 2, 2, 2], _grey);
      p.box(8, -14, 20, 4, _ink);
      p.box(9, -13, 18, 2, const Color(0xff1c2a33));
      p.box(9, -25, 2, 13, _bark.$3);
      p.box(26, -20, 2, 8, _bark.$3); // one post has snapped
      p.box(8, -26, 13, 2, _bark.$2);
      p.box(8, -27, 11, 1, _bark.$1);
      p.moss(8, -10, 20);
      p.tile('wild-vine-b', 23, -1, null, 12);
      p.tile('autumn-leaf', 0, 0, null, 8);
      p.mass(1, -7, [2, 3, 3, 2], _grey);
    case WildKind.lostGate:
      p.shade(1, -3, 46, 4);
      p.tile('hamlet-net', 0, 0, _grey.$2);
      p.tile('hamlet-net', 18, -1, _grey.$2); // still hanging, half shut
      for (final x in [12, 31]) {
        p.masonry(x, -1, [5], _grey);
        p.mass(x, -21, [1, 3, 4, 3, 1], _grey);
      }
      p.tile('wild-iron-broken', 36, 0, _grey.$2);
      p.tile('wild-vine-a', 9, -6);
      p.tile('autumn-leaf', 27, 1, null, 8);
    case WildKind.wreck:
      // a hull on its side, ribs showing, with the mast still up.
      p.box(24, -35, 2, 22, _ink);
      p.box(24, -34, 1, 21, _bark.$1);
      p.box(17, -30, 16, 1, _bark.$3);
      for (var i = 0; i < 9; i++) {
        p.box(18 + i, -29, 1, 9 - i + (p.luck(i, 5) * 3).round(), _sail);
      }
      p.mass(
        3,
        -1,
        [
          15,
          15,
          14,
          13,
          12,
          12,
          11,
          11,
          10,
          10,
          10,
          9,
          9,
          9,
          9,
          9,
          3,
          9,
          3,
          8, //
          3, 8, 3, 8, 3, 8, 9, 9, 9, 10, 10, 11, 12, 12, 13, 14, 12, 8,
        ],
        _bark,
        snowy: false,
      );
      p.box(4, -8, 34, 1, _bark.$4);
      p.box(3, -5, 36, 1, _bark.$4);
      p.box(9, -7, 5, 3, _ink);
      p.surf(0, 0, 44);
    case WildKind.rockPools:
      for (final (x, y, w, h) in [
        (3, -20, 17, 8),
        (25, -22, 19, 9),
        (10, -10, 26, 9),
      ]) {
        p.mass(x - 3, y + h + 1, p.dome(w + 6, h + 5, bumps: 1), _grey);
        p.pool(
          x,
          y,
          w,
          h,
          const Color(0xff2f9fae),
          const Color(0xffa8f0e6),
          _grey.$4,
        );
      }
      p.tile('coast-coral', 27, -13, null, 9);
      p.tile('shore-crab', 0, -1, null, 10);
      p.box(15, -5, 2, 2, const Color(0xfff39a6d)); // a starfish
      p.box(14, -4, 4, 1, const Color(0xfff39a6d));
      p.box(29, -5, 1, 1, const Color(0xfffff0c0));
    case WildKind.sunkenTower:
      for (var i = 0; i < 2; i++) {
        p.box(2, -3 - 0 * i, 21, 2, const Color(0x55102020));
      }
      p.masonry(2, -3, [7, 9, 8, 6], _grey);
      p.box(9, -30, 5, 7, _ink);
      p.box(10, -31, 3, 1, _ink);
      p.mouth(8, -3, 8, 11, _ink, _grey.$4);
      p.tile('wild-vine-a', 12, -14);
      p.tile('wild-vine-b', 0, -4);
      p.moss(2, -5, 20);
      p.tile('shore-cane', -3, 0, _reed, 10);
      p.tile('shore-waterlily', 15, 1, _lily, 10);
    case WildKind.greatWillow:
      p.shade(3, -5, 42, 6);
      p.mass(
        17,
        -3,
        [
          2, 4, 9, 16, 20, 21, 21, 20, 18, 14, 8, 4, 2, //
        ],
        _bark,
        snowy: false,
      );
      p.weep();
      p.tile('shore-cane', 0, 0, _reed, 10);
      p.tile('shore-waterlily', 34, 0, _lily, 10);
    case WildKind.lostPunt:
      p.box(4, -1, 28, 2, const Color(0x44102020));
      p.mass(
        3,
        0,
        [
          9,
          9,
          8,
          7,
          6,
          6,
          5,
          5,
          5,
          5,
          4,
          4,
          4,
          4,
          4,
          3,
          3,
          3,
          3,
          3,
          2,
          2,
          2, //
          1, 1,
        ],
        _bark,
        snowy: false,
      );
      p.box(6, -5, 12, 1, _bark.$4);
      p.box(11, -13, 1, 11, _bark.$1); // its pole
      p.tile('shore-cane', 22, 0, _reed);
      p.tile('shore-cane', -4, 0, _reed, 10);
      p.tile('shore-waterlily', 27, 1, _lily, 10);
      p.moss(5, -6, 9);
    case WildKind.hillsideShrine:
      p.shade(0, -4, 36, 5);
      p.mass(2, -10, p.dome(32, 17, bumps: 1), _turf);
      p.mouth(12, -11, 12, 12, _ink, _grey.$2);
      p.tile('hills-temple', 12, -11, const Color(0xffe8a24c));
      for (var i = 0; i < 4; i++) {
        p.box(12 - i, -11 + i * 3, 12 + i * 2, 3, _grey.$3);
        p.box(12 - i, -11 + i * 3, 12 + i * 2, 1, _grey.$1);
      }
      // a red gate stands before the steps.
      const red = Color(0xffc8432f), dim = Color(0xff8e2d25);
      p.box(5, -19, 26, 5, _ink);
      p.box(6, -18, 24, 2, red);
      p.box(8, -15, 20, 1, dim);
      for (final x in [8, 25]) {
        p.box(x - 1, -15, 5, 14, _ink);
        p.box(x, -15, 3, 13, red);
        p.box(x + 2, -15, 1, 13, dim);
      }
      for (final x in [0, 32]) {
        p.box(x, -7, 4, 6, _ink);
        p.box(x + 1, -7, 2, 5, _grey.$2);
        p.box(x - 1, -11, 6, 5, _ink);
        p.box(x, -10, 4, 3, _grey.$2);
        p.box(x + 1, -9, 2, 2, const Color(0xffffd27a));
      }
    case WildKind.bambooGrove:
      p.shade(1, -5, 46, 6);
      for (var i = 0; i < 15; i++) {
        final back = i < 8;
        final x = back ? 3 + i * 6 : 6 + (i - 8) * 6;
        final h = 22 + (p.luck(i, 6) * 13).round();
        p.cane(x, back ? -8 : -2, h, back, i);
      }
    case WildKind.lavaTube:
      p.shade(0, -5, 48, 6);
      p.mass(1, -3, p.dome(46, 26, skew: .6, bumps: 2), _basalt, rough: .16);
      p.mouth(11, -3, 23, 17, const Color(0xff171318), _basalt.$1);
      p.mouth(16, -3, 13, 10, const Color(0xff4a1d1c));
      p.mouth(19, -3, 7, 5, const Color(0xff93341f));
      for (var i = 0; i < 9; i++) {
        p.box(21 + (sin(i * 1.3) * 2).round(), -5 + i ~/ 2, 3, 1, _ember);
      }
      p.mass(36, -1, [2, 4, 5, 4, 2], _basalt);
      p.mass(4, -1, [2, 3, 4, 2], _basalt);
    case WildKind.rockPillars:
      p.shade(0, -3, 48, 4);
      // columns packed side by side, each with its own flat top.
      for (var i = 0; i < 9; i++) {
        final h = (14 + 26 * sin((i + 1) / 10 * pi) - p.luck(i, 7) * 9).round();
        final x = 2 + i * 5, y = -2 + (i.isOdd ? 1 : 0);
        p.box(x - 1, y - h - 1, 7, h + 1, _ink);
        p.box(x, y - h, 5, h, _basalt.$2);
        p.box(x, y - h, 1, h, _basalt.$1);
        p.box(x + 3, y - h, 2, h, _basalt.$3);
        p.box(x, y - h, 5, 2, p.snow > .15 ? _snow : _basalt.$1);
        for (var k = 7; k < h; k += 8) {
          p.box(x, y - k + i % 3, 5, 1, _basalt.$4);
        }
      }
      p.mass(6, 0, [2, 3, 4, 3], _basalt);
      p.mass(33, 0, [2, 3, 3, 2], _basalt);
    case WildKind.mineralPools:
      const rim = Color(0xfff2dfb4);
      for (final (x, y, w, h, c) in [
        (14, -23, 20, 7, Color(0xff3fb3a4)),
        (3, -16, 20, 7, Color(0xff62c0ae)),
        (24, -15, 21, 7, Color(0xff4a9fbe)),
        (10, -8, 28, 7, Color(0xffd9a83f)),
      ]) {
        p.mass(x - 1, y + h + 3, p.dome(w + 2, h + 2, bumps: 0), _bone);
        p.pool(x, y, w, h, c, const Color(0xffe2fff4), rim);
      }
  }
}

// these hold writing, a door or steps that shouldn't be mirrored.
const _faces = {WildKind.hillsideShrine};

const _falling = (
      Color(0xfff1fbff),
      Color(0xffa9d8ea),
      Color(0xff6fb1d3),
      Color(0xff4586b0),
    ),
    _dune = (
      Color(0xfff6dda2),
      Color(0xffe5c07f),
      Color(0xffcfa465),
      Color(0xffb2854f),
    ),
    _cyanRock = (
      Color(0xffd6feff),
      Color(0xff7fe0ee),
      Color(0xff4aa5cd),
      Color(0xff33689e),
    ),
    _pinkRock = (
      Color(0xffffe0f6),
      Color(0xffdd9bdc),
      Color(0xffa765bb),
      Color(0xff6f4390),
    );
const _reed = Color(0xff9aa35c), _lily = Color(0xff4f7d57);
const _sail = Color(0xffd8ccae), _ember = Color(0xffff9a45);

Color _turfTop(WildPlace p) =>
    p.look % 3 == 0 ? const Color(0xff74c4b0) : const Color(0xff8fb56b);

extension on bool {
  int get to => this ? 1 : 0;
}

extension on _Pen {
  /// a hole right through a rock, with the far side's shadow inside.
  void opening(int x, num base, int w, int h, _Rock c) {
    for (var i = 0; i < w; i++) {
      final u = ((i + .5) / w * 2 - 1).abs();
      final d = (u * u * u * h * .6).round();
      final r = Rect.fromLTWH(x + i + .0, base - h + d + .0, 1, h - d + .0);
      box(r.left, r.top - 2, 1, 1, c.$4);
      box(r.left, r.top - 1, 1, 1, _ink);
      canvas.drawRect(r, _clear);
    }
    box(x - 1, base - h * .5, 1, h * .5, _ink);
    box(x + w, base - h * .5, 1, h * .5, _ink);
  }

  void surf(num x, num y, int w) {
    for (var i = 0; i < w; i++) {
      final v = luck((x * 3).round() + i, 31);
      if (v >= .8) continue;
      box(x + i, y - 1 - (v < .25).to, 1, 1, const Color(0xffd9f3f5));
    }
  }

  void shelf(num x, num y, Color c) {
    box(x - 1, y - 1, 8, 4, _ink);
    box(x, y, 6, 1, c);
    box(x + 1, y + 1, 4, 1, const Color(0xfff6e2bd));
  }

  // a leaning six-sided crystal with a lit left face.
  void shard(num x, num base, int w, int h, _Rock c) {
    for (var i = 0; i < w; i++) {
      final u = (i + .5) / w;
      final top = h - (u < .4 ? (.4 - u) * h * .7 : (u - .4) * h * .45).round();
      box(x + i, base - top - 1, 1, top + 1, _ink);
      if (i == 0) box(x - 1, base - top, 1, top, _ink);
      if (i == w - 1) box(x + w, base - top, 1, top, _ink);
      box(x + i, base - top, 1, top, u < .4 ? c.$1 : (u < .7 ? c.$2 : c.$3));
      if (u > .15 && u < .4) box(x + i, base - top + 2, 1, top - 2, c.$2);
    }
  }

  // the ragged underside of a floating stone.
  void hang(num x, num y, int n, _Rock c) {
    for (var i = 0; i < n; i++) {
      final u = ((i + .5) / n * 2 - 1).abs();
      final d = ((1 - u) * n * .5 + luck(i, 41) * 2).round();
      box(x + i, y, 1, d + 1, _ink);
      box(x + i, y, 1, d, i > n * .6 ? c.$4 : c.$3);
    }
  }

  void blob(num cx, num cy, int r, Color dark, Color mid, Color lit, int k) {
    for (final (grow, dx, dy, c) in [(1, 0, 0, _ink), (0, 0, 0, dark)]) {
      final n = r + grow;
      for (var j = -n; j <= n; j++) {
        final half = (_root(1 - (j / n) * (j / n)) * n * 1.25).round();
        box(cx - half + dx, cy + j + dy, half * 2, 1, c);
      }
    }
    for (var j = -r; j <= r; j++) {
      for (var i = -r - 1; i <= r + 1; i++) {
        if (i * i * .7 + j * j > r * r * .8) continue;
        final v = luck(k * 97 + i + 40, j + 40);
        final up = (-i - j * 1.4) / r;
        if (up + v * 1.6 > 1.7) {
          box(cx + i, cy + j, 1, 1, lit);
        } else if (up + v * 1.6 > .55) {
          box(cx + i, cy + j, 1, 1, mid);
        }
      }
    }
  }

  void crown() {
    const spots = [
      (11, -27, 7),
      (37, -28, 7),
      (24, -25, 7),
      (17, -36, 7),
      (31, -36, 7),
      (24, -39, 6),
    ];
    for (final (k, (x, y, r)) in spots.indexed) {
      blob(
        x,
        y,
        r, //
        const Color(0xff8f3f22),
        const Color(0xffcf6a2b), //
        snow > .3 ? _snow : const Color(0xfff2a944),
        k,
      );
    }
  }

  void weep() {
    const dark = Color(0xff3e5e3c),
        mid = Color(0xff628a4d),
        lit = Color(0xff9dbb6a);
    blob(24, -33, 9, dark, mid, snow > .3 ? _snow : lit, 1);
    blob(13, -30, 7, dark, mid, snow > .3 ? _snow : lit, 2);
    blob(35, -30, 7, dark, mid, snow > .3 ? _snow : lit, 3);
    for (var i = 0; i < 20; i++) {
      final x = 3 + i * 2 + (i > 9).to * 2;
      final edge = (i - 9.5).abs() / 9.5;
      final h = (9 + edge * 11 + luck(i, 61) * 6).round();
      if (edge < .2) continue;
      box(x - 1, -31, 3, h + 1, const Color(0x5529252a));
      box(x, -31, 1, h, luck(i, 62) < .5 ? mid : lit);
      box(x + 1, -30, 1, h - 3, dark);
    }
  }

  void cane(num x, num y, int h, bool back, int k) {
    final c = back ? const Color(0xff4f7a3d) : const Color(0xff86ad4e);
    final lit = back ? const Color(0xff6a964b) : const Color(0xffb9d873);
    box(x - 1, y - h, 4, h, const Color(0x6629252a));
    box(x, y - h, 2, h, c);
    box(x, y - h, 1, h, lit);
    for (var j = 4; j < h; j += 5) {
      box(x, y - j, 2, 1, const Color(0xff3d5a30));
    }
    // small leaves near the top only, so the stems stay clear.
    for (var j = 0; j < 4; j++) {
      final up = h - j * 3, side = (j + k).isEven ? -3 : 2;
      box(x + _side, y - up, 3, 1, lit);
      box(x + side + (side < 0 ? -1 : 2), y - up + 1, 2, 1, c);
    }
  }
}

final _clear = Paint()..blendMode = BlendMode.clear;
