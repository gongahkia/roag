import 'dart:ui';

import 'details.dart';
import 'rng.dart';
import 'sprites.dart';
import 'town.dart';

const _c = 12.0;
const _dirt = Color(0xffb89c6a), _dirtEdge = Color(0xff8a7048);
const _cobble = Color(0xffa39d92), _cobbleEdge = Color(0xff6f6a62);
const _wood = Color(0xff9a7048), _woodDark = Color(0xff6e4e32);
const _post = Color(0xff3b2a1f);
const _cloth = [
  Color(0xffd86a5a),
  Color(0xff6a8ad8),
  Color(0xfff0d070),
  Color(0xfff4f0e8),
  Color(0xff7ab07a),
];

final _sprite = Paint()..filterQuality = FilterQuality.none;
final _fill = Paint();

/// ground-layer details in passes, so path edges never cover path centres.
void drawGround(Canvas canvas, SpriteAtlas atlas, Iterable<Detail> items) {
  final paths = items.where((d) => d.kind == Kind.path).toList();
  for (final d in paths) {
    _pathPass(canvas, d, edge: true);
  }
  for (final d in paths) {
    _pathPass(canvas, d, edge: false);
  }
  for (final d in items) {
    if (d.kind != Kind.path) drawDetail(canvas, atlas, null, d);
  }
}

void _pathPass(Canvas canvas, Detail d, {required bool edge}) {
  final cobble = d.variant == 1;
  final paint = Paint()
    ..color = edge
        ? (cobble ? _cobbleEdge : _dirtEdge)
        : (cobble ? _cobble : _dirt)
    ..strokeWidth = edge ? 7.5 : 5.5
    ..strokeCap = StrokeCap.round;
  final h = hash(d.x, d.y, 31);
  final centre = Offset(
    d.x * _c + 6 + (h % 3 - 1) * .7,
    d.y * _c + 6 + ((h >> 2) % 3 - 1) * .7,
  );
  canvas.drawCircle(centre, paint.strokeWidth / 2, paint);
  for (var k = 0; k < 8; k++) {
    if (d.mask & 1 << k == 0) continue;
    final (dx, dy) = dirs[k];
    canvas.drawLine(
      centre,
      Offset(d.x * _c + 6 + dx * 6, d.y * _c + 6 + dy * 6),
      paint,
    );
  }
  if (edge) return;
  // a few stones or pebbles so the surface is not flat.
  _fill.color = cobble ? _cobbleEdge : const Color(0xffcbb488);
  for (var k = 0; k < (cobble ? 4 : 2); k++) {
    final r = hash(h, k);
    canvas.drawRect(
      Rect.fromLTWH(centre.dx - 2 + r % 4, centre.dy - 2 + (r >> 3) % 4, 1, 1),
      _fill,
    );
  }
}

/// one detail on its own. [town] is needed for roof details only.
void drawDetail(Canvas canvas, SpriteAtlas atlas, Town? town, Detail d) {
  final left = d.x * _c, top = d.y * _c;
  switch (d.kind) {
    case Kind.path:
      _pathPass(canvas, d, edge: true);
      _pathPass(canvas, d, edge: false);
    case Kind.bridge:
      final ew = d.mask & (1 | 16) != 0;
      _fill.color = const Color(0x40000000);
      canvas.drawRect(Rect.fromLTWH(left + 1, top + 1, _c, _c), _fill);
      _fill.color = _woodDark;
      canvas.drawRect(Rect.fromLTWH(left, top, _c, _c), _fill);
      canvas.drawImageRect(
        atlas.image,
        atlas[ew ? 'bridge-ew' : 'bridge-ns'],
        Rect.fromLTWH(left, top, _c, _c),
        _sprite,
      );
    case Kind.jetty:
      final vertical = d.variant == 2 || d.variant == 6;
      final r = vertical
          ? Rect.fromLTWH(left + 3, top, 6, _c)
          : Rect.fromLTWH(left, top + 4, _c, 5);
      _fill.color = const Color(0x40000000);
      canvas.drawRect(r.shift(const Offset(1, 2)), _fill);
      _fill.color = _wood;
      canvas.drawRect(r, _fill);
      _fill.color = _woodDark;
      for (var k = 1.0; k < (vertical ? r.height : r.width); k += 2) {
        canvas.drawRect(
          vertical
              ? Rect.fromLTWH(r.left, r.top + k, r.width, .5)
              : Rect.fromLTWH(r.left + k, r.top, .5, r.height),
          _fill,
        );
      }
      _fill.color = _post;
      for (final p in [r.bottomLeft, r.bottomRight - const Offset(1, 0)]) {
        canvas.drawRect(Rect.fromLTWH(p.dx, p.dy, 1, 2), _fill);
      }
    case Kind.bench:
      final bx = left + (d.variant == 0 ? 1 : 6), by = top + 4;
      _fill.color = _post;
      canvas.drawRect(Rect.fromLTWH(bx, by + 2, 1, 2), _fill);
      canvas.drawRect(Rect.fromLTWH(bx + 4, by + 2, 1, 2), _fill);
      _fill.color = _woodDark;
      canvas.drawRect(Rect.fromLTWH(bx, by - 1, 5, 1), _fill);
      _fill.color = _wood;
      canvas.drawRect(Rect.fromLTWH(bx, by + 1, 5, 1.5), _fill);
    case Kind.line:
      final x1 = (d.x + 1) * _c, y1 = (d.y + 1) * _c - 9;
      _fill.color = const Color(0xffe8e0d0);
      for (var px = 0; px < 12; px++) {
        final t = (px + .5) / 12, sag = (3 * (1 - (2 * t - 1) * (2 * t - 1)));
        canvas.drawRect(
          Rect.fromLTWH(x1 + px, y1 + sag.roundToDouble(), 1, 1),
          _fill,
        );
      }
      final h = hash(d.x, d.y, 32);
      for (var k = 0; k < 3; k++) {
        final px = 2 + k * 3.0, t = (px + 1) / 12;
        final sag = (3 * (1 - (2 * t - 1) * (2 * t - 1))).roundToDouble();
        _fill.color = _cloth[(h >> k * 3) % _cloth.length];
        canvas.drawRect(
          Rect.fromLTWH(x1 + px, y1 + sag + 1, 2, 3 + (h >> k) % 2),
          _fill,
        );
      }
    case Kind.chimney || Kind.belfry:
      final lift = town?.lift(d.x, d.y) ?? 0;
      final roofTop = (d.y + 1) * _c - lift - (d.variant + 1) * _c;
      if (d.kind == Kind.belfry) {
        _fill.color = const Color(0xff3a3030);
        canvas.drawRect(Rect.fromLTWH(left + 2, roofTop - 6, 8, 8), _fill);
        canvas.drawImageRect(
          atlas.image,
          atlas['civic-bell'],
          Rect.fromLTWH(left, roofTop - 8, _c, _c),
          _sprite,
        );
        return;
      }
      final cx = left + 3 + hash(d.x, d.y, 33) % 5;
      _fill.color = const Color(0xff7a3e30);
      canvas.drawRect(Rect.fromLTWH(cx, roofTop - 2, 3, 6), _fill);
      _fill.color = const Color(0xff9a5a48);
      canvas.drawRect(Rect.fromLTWH(cx, roofTop - 2, 1, 6), _fill);
      _fill.color = const Color(0xff3a2420);
      canvas.drawRect(Rect.fromLTWH(cx - 1, roofTop - 3, 5, 1), _fill);
    default:
      final s = d.sprite;
      if (s == null) return;
      canvas.drawImageRect(
        atlas.image,
        atlas[s],
        Rect.fromLTWH(left + d.dx, top + d.dy, _c, _c),
        _sprite,
      );
  }
}
