import 'dart:ui';

import 'details.dart';
import 'landmark_art.dart';
import 'landmarks.dart';
import 'rng.dart';
import 'seasons.dart';
import 'sprites.dart';
import 'terrain.dart';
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
/// [alpha] fades paths that are still wearing in or being grassed over.
void drawGround(
  Canvas canvas,
  SpriteAtlas atlas,
  Iterable<Detail> items, [
  Map<int, double> alpha = const {},
  PlantLook? look,
]) {
  final paths = items.where((d) => d.kind == Kind.path).toList();
  // a rerouted tile loses the return arm before the old path has faded.
  // borrow just that arm from the crossroads at the old path's opacity.
  final joins = <(Detail, Rect, double)>[];
  final fading = paths.where((d) => d.variant >= Detail.fadingPath);
  if (fading.isNotEmpty) {
    final at = {for (final d in paths) (d.x, d.y): d};
    for (final old in fading) {
      for (var dir = 0; dir < 8; dir += 2) {
        if (old.mask & (1 << dir) == 0) continue;
        final (dx, dy) = dirs[dir];
        final next = at[(old.x + dx, old.y + dy)];
        if (next == null || next.mask & (1 << ((dir + 4) % 8)) != 0) continue;
        final arm = switch (dir) {
          0 => const Rect.fromLTWH(0, 3, 3, 6),
          2 => const Rect.fromLTWH(3, 0, 6, 3),
          4 => const Rect.fromLTWH(9, 3, 3, 6),
          _ => const Rect.fromLTWH(3, 9, 6, 3),
        };
        joins.add((next, arm, alpha[old.key] ?? 1));
      }
    }
  }
  for (final edge in const [true, false]) {
    for (final (d, arm, opacity) in joins) {
      _pathPass(canvas, atlas, d, edge: edge, alpha: opacity, arm: arm);
    }
    for (final d in paths) {
      _pathPass(canvas, atlas, d, edge: edge, alpha: alpha[d.key] ?? 1);
    }
  }
  for (final d in items) {
    if (d.kind != Kind.path) drawDetail(canvas, atlas, null, d, look);
  }
}

// Urizen road tile for a set of links (E=1, S=4, W=16, N=64).
const _roads = {
  4 | 64: 'road-ns-a',
  1 | 16: 'road-ew-a',
  4 | 16: 'road-sw',
  16 | 64: 'road-nw',
  1 | 4: 'road-se',
  1 | 64: 'road-ne',
  4 | 16 | 64: 'road-nsw',
  1 | 4 | 16: 'road-swe',
  1 | 4 | 64: 'road-nse',
  1 | 16 | 64: 'road-nwe',
  1 | 4 | 16 | 64: 'road-nswe',
};

// the tile and the part of it to draw; dead ends use half a straight.
(String, Rect) _roadPiece(int mask, int h) {
  final m = mask & (1 | 4 | 16 | 64);
  final full = Rect.fromLTWH(0, 0, _c, _c);
  var name = _roads[m];
  if (name != null) {
    if (name == 'road-ns-a' && h.isOdd) name = 'road-ns-b';
    if (name == 'road-ew-a' && h.isOdd) name = 'road-ew-b';
    return (name, full);
  }
  return switch (m) {
    64 => ('road-ns-a', const Rect.fromLTWH(0, 0, _c, 9)),
    4 => ('road-ns-a', const Rect.fromLTWH(0, 3, _c, 9)),
    1 => ('road-ew-a', const Rect.fromLTWH(3, 0, 9, _c)),
    16 => ('road-ew-a', const Rect.fromLTWH(0, 0, 9, _c)),
    _ => ('road-nswe', const Rect.fromLTWH(3, 3, 6, 6)),
  };
}

void _pathPass(
  Canvas canvas,
  SpriteAtlas atlas,
  Detail d, {
  required bool edge,
  double alpha = 1,
  Rect? arm,
}) {
  final cobble = d.variant == 1, h = hash(d.x, d.y, 31);
  final (name, part) = arm == null ? _roadPiece(d.mask, h) : ('road-nswe', arm);
  final src = atlas[name];
  final from = part.shift(src.topLeft);
  var to = part.shift(Offset(d.x * _c, d.y * _c));
  if (edge) to = to.shift(const Offset(0, 1)); // a darker lip below
  final tint =
      (edge ? (cobble ? _cobbleEdge : _dirtEdge) : (cobble ? _cobble : _dirt))
          .withValues(alpha: alpha);
  final paint = Paint()
    ..filterQuality = FilterQuality.none
    ..colorFilter = ColorFilter.mode(tint, BlendMode.srcIn);
  if (edge || !cobble) {
    canvas.drawImageRect(atlas.image, from, to, paint);
    return;
  }
  // cobbles: the sheet's cobblestone pattern, only inside the road shape.
  canvas.saveLayer(to, Paint());
  canvas.drawImageRect(atlas.image, from, to, paint);
  final stones = atlas[h.isEven ? 'cobble-a' : 'cobble-b'];
  canvas.drawImageRect(
    atlas.image,
    part.shift(stones.topLeft),
    to,
    Paint()
      ..filterQuality = FilterQuality.none
      ..blendMode = BlendMode.srcATop
      ..colorFilter = const ColorFilter.mode(_cobbleEdge, BlendMode.srcIn),
  );
  canvas.restore();
}

Offset chimneyTop(Town? town, Detail d) {
  // sink the stack into sloping roofs and keep the crystal spire clear.
  final side = hash(d.x, d.y, 33);
  final (x, y) = switch (town?.terrain.landscape) {
    Landscape.crystalHighlands => (side.isEven ? 2.5 : 9.5, 2.0),
    Landscape.tundra => (side.isEven ? 5.5 : 6.5, 0.0),
    Landscape.mushroomForest => (4.5 + side % 5, -1.0),
    _ => (4.5 + side % 5, -3.0),
  };
  return Offset(
    d.x * _c + x,
    (d.y - d.variant) * _c - (town?.lift(d.x, d.y) ?? 0) + y,
  );
}

/// one detail on its own. [town] is needed for roof details only; [look]
/// gives plants their seasonal colours.
void drawDetail(
  Canvas canvas,
  SpriteAtlas atlas,
  Town? town,
  Detail d, [
  PlantLook? look,
]) {
  final left = d.x * _c, top = d.y * _c;
  switch (d.kind) {
    case Kind.path:
      _pathPass(canvas, atlas, d, edge: true);
      _pathPass(canvas, atlas, d, edge: false);
    case Kind.bridge:
      final ew = d.mask & (1 | 16) != 0;
      final stone = d.variant == 1;
      final name = stone ? 'bridge' : 'footbridge';
      final dst = Rect.fromLTWH(left, top, _c, _c);
      final deck = stone
          ? dst
          : ew
          ? Rect.fromLTWH(left, top + 2, 12, 8)
          : Rect.fromLTWH(left + 2, top, 8, 12);
      canvas.drawRect(
        deck.shift(const Offset(1, 2)),
        _fill..color = const Color(0x55000000),
      );
      canvas.drawRect(
        deck,
        _fill..color = stone ? const Color(0xff565461) : _woodDark,
      );
      atlas.draw(
        canvas,
        ew ? '$name-ew' : '$name-ns',
        dst,
        paint: stone ? _stoneBridge : _timberBridge,
      );
    case Kind.square ||
        Kind.park ||
        Kind.promenade ||
        Kind.stall ||
        Kind.seating ||
        Kind.field ||
        Kind.fountain ||
        Kind.orchard:
      _publicArt(canvas, atlas, d, left, top, look);
    case Kind.pier:
      final vertical = d.variant == 2 || d.variant == 6;
      final dst = Rect.fromLTWH(left, top, _c, _c);
      canvas.drawRect(dst, _fill..color = _woodDark);
      atlas.draw(
        canvas,
        vertical ? 'footbridge-ns' : 'footbridge-ew',
        dst,
        paint: _timberBridge,
      );
      for (final a in [0.0, 10.0]) {
        final post = Rect.fromLTWH(
          left + (vertical ? a : 1),
          top + (vertical ? 1 : a),
          2,
          3,
        );
        canvas.drawRect(post, _fill..color = _post);
        canvas.drawRect(
          Rect.fromLTWH(post.left, post.top, 2, 1),
          _fill..color = _dirt,
        );
      }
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
    case Kind.aqueduct:
      drawLandmark(
        canvas,
        atlas,
        Landmark.aqueduct,
        Rect.fromLTWH(left, top - 3 * _c, _c, _c),
        3,
        _wood,
        look?.season.snow ?? 0,
        span: true,
      );
    case Kind.arch:
      final dst = Rect.fromLTWH(left, top + d.dy, _c, _c);
      final paint = Paint()..filterQuality = FilterQuality.none;
      paint.colorFilter = const ColorFilter.mode(_post, BlendMode.srcIn);
      atlas.draw(
        canvas,
        d.sprite!,
        dst.shift(const Offset(0, 1)),
        paint: paint,
      );
      paint.colorFilter = const ColorFilter.mode(
        Color(0xffdcaa69),
        BlendMode.srcIn,
      );
      atlas.draw(canvas, d.sprite!, dst, paint: paint);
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
        canvas.drawImageRect(
          atlas.image,
          atlas['civic-bell'],
          Rect.fromLTWH(left, roofTop, _c, _c),
          _sprite,
        );
        return;
      }
      final tip = chimneyTop(town, d), cx = tip.dx - 1.5;
      _fill.color = const Color(0xff7a3e30);
      canvas.drawRect(Rect.fromLTWH(cx, tip.dy + 1, 3, 6), _fill);
      _fill.color = const Color(0xff9a5a48);
      canvas.drawRect(Rect.fromLTWH(cx, tip.dy + 1, 1, 6), _fill);
      _fill.color = const Color(0xff3a2420);
      canvas.drawRect(Rect.fromLTWH(cx - 1, tip.dy, 5, 1), _fill);
    case Kind.balcony:
      final right = hash(d.x, d.y, 35).isEven;
      final rail = top - (town?.lift(d.x, d.y) ?? 0);
      final height = d.variant == 1 ? 6.0 : 10.0;
      const shoot = 'habitat-leafy-shoot';
      atlas.draw(
        canvas,
        shoot,
        Rect.fromLTWH(left + (right ? 5 : 0), rail + 1 - height, 7, height),
        paint: look?.call(shoot, d.key)?.$2 ?? _sprite,
      );
      if (d.variant == 2 &&
          (look == null || look('season-flowers', d.key) != null)) {
        atlas.draw(
          canvas,
          'season-flowers',
          Rect.fromLTWH(left + (right ? 0 : 3), rail - 7, 9, 6),
          paint: Paint()
            ..filterQuality = FilterQuality.none
            ..colorFilter = ColorFilter.mode(
              right ? const Color(0xffffab96) : const Color(0xffffdb72),
              BlendMode.srcIn,
            ),
        );
      }
    case Kind.ivy:
      // leaves climbing the ground floor from the bottom, column by column.
      final base = top + _c, h = hash(d.x, d.y, 34);
      for (var col = 0; col < 12; col++) {
        final r = hash(h, col);
        if (r % 3 == 0) continue;
        final tall = (r >> 3) % (d.variant == 1 ? 4 : 9) + 1;
        for (var k = 0; k < tall; k++) {
          if ((r >> (k + 6)) & 3 == 0) continue; // gaps between leaves
          _fill.color = (r >> (k + 9)).isEven
              ? const Color(0xff3f6a32)
              : const Color(0xff5a8a42);
          canvas.drawRect(Rect.fromLTWH(left + col, base - 1 - k, 1, 1), _fill);
        }
      }
    default:
      final s = d.sprite;
      if (s == null) return;
      final seen = look == null ? (s, _sprite) : look(s, d.key);
      if (seen == null) return;
      canvas.drawImageRect(
        atlas.image,
        atlas[seen.$1],
        Rect.fromLTWH(left + d.dx, top + d.dy, _c, _c),
        seen.$2,
      );
  }
}

Paint _tint(Color colour) => Paint()
  ..filterQuality = FilterQuality.none
  ..colorFilter = ColorFilter.mode(colour, BlendMode.srcIn);

final _stoneBridge = _tint(const Color(0xffc4bfaf));
final _timberBridge = _tint(const Color(0xffc7945a));
final _pavers = _tint(const Color(0xffc5b89f));
final _canopy = _tint(const Color(0xffc55842));
final _grain = _tint(const Color(0xffefc75e));

void _publicArt(
  Canvas canvas,
  SpriteAtlas atlas,
  Detail d,
  double x,
  double y,
  PlantLook? look,
) {
  void box(double dx, double dy, double w, double h, Color c) {
    canvas.drawRect(Rect.fromLTWH(x + dx, y + dy, w, h), _fill..color = c);
  }

  void tile(String name, double dx, double dy, double size, [Paint? paint]) {
    atlas.draw(
      canvas,
      name,
      Rect.fromLTWH(x + dx, y + dy, size, size),
      paint: paint ?? _sprite,
    );
  }

  final h = hash(d.x, d.y, 113);
  final winter = (look?.season.snow ?? 0) >= .5;
  switch (d.kind) {
    case Kind.square || Kind.seating || Kind.stall:
      box(0, 0, 12, 12, const Color(0xff968675));
      tile(h.isEven ? 'cobble-a' : 'cobble-b', 0, 0, 12, _pavers);
      if (d.kind == Kind.square) {
        if (d.mask & 1 != 0) box(0, 0, 1, 12, _cobble);
        if (d.mask & 2 != 0) box(11, 0, 1, 12, _cobble);
        if (d.mask & 4 != 0) box(0, 0, 12, 1, _cobble);
        if (d.mask & 8 != 0) box(0, 11, 12, 1, _cobble);
      } else if (d.kind == Kind.seating) {
        tile('cafe-left', -1, 3, 6);
        tile('cafe-right', 7, 3, 6);
        tile('garden-table', 2, 1, 8);
        box(4, 3, 4, 2, const Color(0xfff7d994));
        box(6, 2, 1, 2, const Color(0xffc55343));
      } else {
        box(1, 0, 10, 10, _post);
        tile('market-canopy', 0, -2, 12, _canopy);
        for (var col = 2.0; col <= 10; col += 4) {
          box(col, -1, 2, 4, const Color(0xfff8de9f));
        }
        box(1, 7, 10, 3, _wood);
        box(2, 5, 3, 2, _cloth[0]);
        box(6, 6, 4, 1, _cloth[2]);
      }
    case Kind.park:
      if (!winter) {
        box(0, 0, 12, 12, const Color(0x6077ad52));
        if (d.mask & 1 != 0) box(0, 0, 1, 12, const Color(0x80536f35));
        if (d.mask & 2 != 0) box(11, 0, 1, 12, const Color(0x80536f35));
      }
    case Kind.promenade:
      final (dx, dy) = dirs[d.variant];
      box(0, 0, 12, 12, _woodDark);
      for (var k = 0.0; k < 12; k += 3) {
        final c = (h + k).toInt().isEven ? _wood : const Color(0xffb08254);
        if (dx == 0) {
          box(k, 0, 2, 12, c);
        } else {
          box(0, k, 12, 2, c);
        }
      }
      final a = dx > 0 ? 10.0 : 0.0, b = dy > 0 ? 10.0 : 0.0;
      box(a, b, dx == 0 ? 12 : 2, dy == 0 ? 12 : 2, _post);
      box(a, b - 1, 2, 2, _dirt);
    case Kind.fountain:
      box(1, 6, 10, 6, _cobbleEdge);
      box(0, 7, 12, 3, const Color(0xffebe0c4));
      box(1, 7, 10, 2, const Color(0xff337387));
      tile('town-fountain', 0, -2, 12);
    case Kind.orchard:
      final tree = look == null ? ('oak', _sprite) : look('oak', d.key)!;
      tile(tree.$1, 0, -1, 12, tree.$2);
      if (tree.$1 != 'oak-winter') {
        final fruit = (look?.season.spring ?? 0) > .5 ? _cloth[3] : _cloth[0];
        box(3, 4, 2, 1, fruit);
        box(7, 2, 1, 2, fruit);
        box(8, 6, 1, 1, fruit);
      }
    case Kind.field:
      if (winter) return;
      box(0, 0, 12, 12, const Color(0xff916136));
      for (var k = 0.0; k < 12; k += 4) {
        box(k, 0, 1, 12, _woodDark);
      }
      tile(d.sprite!, 1, 0, 10, _grain);
    default:
      break;
  }
}
