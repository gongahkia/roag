import 'dart:ui';

import 'details.dart';
import 'high_art.dart';
import 'landmark_art.dart';
import 'landmarks.dart';
import 'rng.dart';
import 'seasons.dart';
import 'sprites.dart';
import 'terrain.dart';
import 'town.dart';
import 'transit_art.dart';

const _c = 12.0;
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

// the same paving runs from busy lanes into the square.
class _Street {
  const _Street(
    this.dirt,
    this.edge,
    this.stone,
    this.joint,
    this.trim, [
    this.pattern,
  ]);
  final Color dirt, edge, stone, joint, trim;
  final String? pattern;

  String paving(int h) => pattern ?? (h.isEven ? 'cobble-a' : 'cobble-b');
}

/// the bare earth of a lane, for trails worn in by feet.
Color trailColour(Landscape land) => _street(land).dirt;

_Street _street(Landscape land) => switch (land) {
  Landscape.temperate => const _Street(
    Color(0xffb89c6a),
    Color(0xff8a7048),
    Color(0xffa39d92),
    Color(0xff6f6a62),
    Color(0xffdcaa69),
  ),
  Landscape.tropicalCoast => const _Street(
    Color(0xffe0c48a),
    Color(0xffb08f5c),
    Color(0xfff2e2be),
    Color(0xffb39a74),
    Color(0xff2fb3a8),
    'yard-paving-shell',
  ),
  // boardwalks over the wet ground.
  Landscape.mistyMarsh => const _Street(
    Color(0xff8d7a58),
    Color(0xff5c5140),
    Color(0xffb09c78),
    Color(0xff665842),
    Color(0xff9fc08a),
    'yard-paving-boards',
  ),
  Landscape.terracedHills => const _Street(
    Color(0xffc2a878),
    Color(0xff8d7850),
    Color(0xffc9c4b4),
    Color(0xff837d72),
    Color(0xffc8442f),
    'yard-paving-slabs',
  ),
  Landscape.volcanicIsland => const _Street(
    Color(0xff97806a),
    Color(0xff5f5150),
    Color(0xff8a8290),
    Color(0xff453f4c),
    Color(0xffe8883c),
    'yard-paving-blocks',
  ),
  Landscape.autumnWoodland => const _Street(
    Color(0xffa3744a),
    Color(0xff6b4a2e),
    Color(0xffc79a68),
    Color(0xff7a5638),
    Color(0xffe8a23c),
    'yard-paving-planks',
  ),
  Landscape.tundra => const _Street(
    Color(0xff947665),
    Color(0xff645b60),
    Color(0xffa5b8c2),
    Color(0xff657483),
    Color(0xffe1eef3),
    'yard-paving-flags',
  ),
  Landscape.desert => const _Street(
    Color(0xffcb824b),
    Color(0xff995136),
    Color(0xffffcb86),
    Color(0xffad6344),
    Color(0xff368f8a),
    'yard-paving-brick',
  ),
  Landscape.mushroomForest => const _Street(
    Color(0xffba7959),
    Color(0xff773f42),
    Color(0xffdf9060),
    Color(0xff924750),
    Color(0xffffbd69),
    'yard-paving-weave',
  ),
  Landscape.crystalHighlands => const _Street(
    Color(0xff8674a9),
    Color(0xff584f82),
    Color(0xffb6c9ed),
    Color(0xff6a67a1),
    Color(0xff9cf5ff),
    'yard-paving-diamond',
  ),
};

/// ground-layer details in passes, so path edges never cover path centres.
/// [alpha] fades paths that are still wearing in or being grassed over.
void drawGround(
  Canvas canvas,
  SpriteAtlas atlas,
  Iterable<Detail> items,
  Map<int, double> alpha,
  PlantLook look,
) {
  for (final part in groundParts(atlas, items, alpha, look).values) {
    part.draw(canvas);
  }
}

/// the ground layer in the parts it is laid in, each with a fingerprint of
/// what it shows. Draw them in order.
Map<int, ({int sig, void Function(Canvas) draw})> groundParts(
  SpriteAtlas atlas,
  Iterable<Detail> items,
  Map<int, double> alpha,
  PlantLook look,
) {
  final street = _street(look.season.landscape);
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
  // by row, keeping the order within one: nothing in a pass reaches into the
  // same pass of another row.
  final byRow = <int, List<Detail>>{}, joinRows = <int, List<int>>{};
  for (final d in paths) {
    (byRow[d.y] ??= []).add(d);
  }
  for (final (k, j) in joins.indexed) {
    (joinRows[j.$1.y] ??= []).add(k);
  }
  int look1(Detail d) =>
      Object.hash(d.key, d.sprite, d.mask, d.dx, d.dy, alpha[d.key]);
  final context = Object.hash(identityHashCode(atlas), look.season.lookKey);
  final out = <int, ({int sig, void Function(Canvas) draw})>{};
  final rows = byRow.keys.toList()..sort();
  final sigs = {
    for (final y in rows)
      y: Object.hash(
        context,
        Object.hashAll([for (final d in byRow[y]!) look1(d)]),
        Object.hashAll([
          for (final k in joinRows[y] ?? const <int>[])
            Object.hash(joins[k].$1.key, joins[k].$2, joins[k].$3),
        ]),
      ),
  };
  for (final edge in const [true, false]) {
    for (final y in rows) {
      out[y * 2 + (edge ? 0 : 1)] = (
        sig: sigs[y]!,
        draw: (canvas) {
          for (final k in joinRows[y] ?? const <int>[]) {
            final (d, arm, opacity) = joins[k];
            _pathPass(
              canvas,
              atlas,
              d,
              street,
              edge: edge,
              alpha: opacity,
              arm: arm,
            );
          }
          for (final d in byRow[y]!) {
            _pathPass(
              canvas,
              atlas,
              d,
              street,
              edge: edge,
              alpha: alpha[d.key] ?? 1,
            );
          }
        },
      );
    }
  }
  final rest = items.where((d) => d.kind != Kind.path).toList();
  if (rest.isNotEmpty) {
    out[-1] = (
      sig: Object.hash(
        context,
        Object.hashAll([for (final d in rest) look1(d)]),
      ),
      draw: (canvas) {
        for (final d in rest) {
          drawDetail(canvas, atlas, null, d, look);
        }
      },
    );
  }
  return out;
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
  Detail d,
  _Street street, {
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
  final surface = cobble ? street.stone : street.dirt;
  final rim = cobble ? street.joint : street.edge;
  final tint = (edge ? rim : surface).withValues(alpha: alpha);
  final paint = Paint()
    ..filterQuality = FilterQuality.none
    ..colorFilter = ColorFilter.mode(tint, BlendMode.srcIn);
  if (edge || !cobble) {
    canvas.drawImageRect(atlas.image, from, to, paint);
    return;
  }
  // clip the paving pattern to the road, including bends and half tiles.
  canvas.saveLayer(to, Paint());
  canvas.drawImageRect(atlas.image, from, to, paint);
  final stones = atlas[street.paving(h)];
  canvas.drawImageRect(
    atlas.image,
    part.shift(stones.topLeft),
    to,
    Paint()
      ..filterQuality = FilterQuality.none
      ..blendMode = BlendMode.srcATop
      ..colorFilter = ColorFilter.mode(street.joint, BlendMode.srcIn),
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

// both lamp sprites face inward, with the bulb on opposite sides.
Offset lampHead(Detail d) => Offset(
  d.x * _c + d.dx + (d.sprite == 'streetlamp-a' ? 9.5 : 3.5),
  d.y * _c + d.dy + 3.5,
);

/// one detail on its own. [town] is needed for roof details only.
void drawDetail(
  Canvas canvas,
  SpriteAtlas atlas,
  Town? town,
  Detail d,
  PlantLook look,
) {
  final land = look.season.landscape;
  final street = _street(land);
  final left = d.x * _c, top = d.y * _c;
  switch (d.kind) {
    case Kind.path:
      _pathPass(canvas, atlas, d, street, edge: true);
      _pathPass(canvas, atlas, d, street, edge: false);
    case Kind.bridge when d.variant == 2:
      _boardwalk(canvas, atlas, d, left, top);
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
      canvas.drawRect(deck, _fill..color = stone ? street.joint : _woodDark);
      atlas.draw(
        canvas,
        ew ? '$name-ew' : '$name-ns',
        dst,
        paint: stone ? _tint(street.stone) : _timberBridge,
      );
    case Kind.square ||
        Kind.park ||
        Kind.promenade ||
        Kind.stall ||
        Kind.seating ||
        Kind.field ||
        Kind.fountain ||
        Kind.orchard:
      _publicArt(canvas, atlas, d, left, top, look, street);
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
          _fill..color = street.dirt,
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
        look.season.snow,
        span: true,
      );
    case Kind.walkway:
      _walkway(canvas, atlas, left, top, land, street, look.season.snow);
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
      paint.colorFilter = ColorFilter.mode(street.trim, BlendMode.srcIn);
      atlas.draw(canvas, d.sprite!, dst, paint: paint);
    case Kind.lamp:
      final post = switch (land) {
        Landscape.temperate ||
        Landscape.autumnWoodland ||
        Landscape.mistyMarsh ||
        Landscape.terracedHills ||
        Landscape.tropicalCoast => _woodDark,
        Landscape.volcanicIsland => const Color(0xff3b3540),
        Landscape.tundra => const Color(0xff453c43),
        Landscape.desert => street.trim,
        Landscape.mushroomForest => const Color(0xff8b3946),
        Landscape.crystalHighlands => const Color(0xff48417b),
      };
      atlas.draw(
        canvas,
        d.sprite!,
        Rect.fromLTWH(left + d.dx, top + d.dy, _c, _c),
        paint: _tint(post),
      );
      final bulb = land == Landscape.crystalHighlands
          ? street.trim
          : const Color(0xffffd777);
      canvas.drawRect(
        Rect.fromCenter(center: lampHead(d), width: 3, height: 3),
        _fill..color = bulb,
      );
    case Kind.doorstep:
      final district = District.values[d.variant];
      final sprite = d.sprite!;
      final dst = Rect.fromLTWH(left + d.dx + 2, top - 1, 8, 8);
      if (district == District.garden || district == District.residential) {
        final plant = look.garden(sprite, d.key);
        if (plant == null) return;
        atlas.draw(canvas, plant.$1, dst, paint: plant.$2);
      } else {
        final stone = district == District.civic || district == District.castle;
        final colour = stone ? street.trim : const Color(0xffe6ab61);
        canvas.drawRect(
          Rect.fromLTWH(dst.left, dst.bottom - 1, 8, 2),
          _fill..color = stone ? street.joint : _woodDark,
        );
        atlas.draw(
          canvas,
          sprite,
          dst.shift(const Offset(0, 1)),
          paint: _tint(_post),
        );
        atlas.draw(canvas, sprite, dst, paint: _tint(colour));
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
      final shoot = look.garden('habitat-leafy-shoot', d.key)!;
      atlas.draw(
        canvas,
        shoot.$1,
        Rect.fromLTWH(left + (right ? 5 : 0), rail + 1 - height, 7, height),
        paint: shoot.$2,
      );
      if (d.variant == 2) {
        final flowers = look.garden('season-flowers', d.key);
        if (flowers == null) return;
        atlas.draw(
          canvas,
          flowers.$1,
          Rect.fromLTWH(left + (right ? 0 : 3), rail - 7, 9, 6),
          paint: land == Landscape.temperate
              ? _tint(right ? const Color(0xffffab96) : const Color(0xffffdb72))
              : flowers.$2,
        );
      }
    case Kind.rail:
      drawRail(canvas, atlas, left, top, d.mask, look.season.snow);
    case Kind.station:
      drawStation(canvas, land, left, top, look.season.snow);
    case Kind.rooftop:
      final h = town?.heightAt(d.x, d.y) ?? 0;
      if (h == 0) return;
      drawRooftop(
        canvas,
        atlas,
        land,
        left,
        top + _c - (town?.lift(d.x, d.y) ?? 0) - (h + 1) * _c,
        hash(d.x, d.y, 37),
        d.variant,
        look.season.snow,
      );
    case Kind.patina:
      final h = town?.heightAt(d.x, d.y) ?? 0;
      if (h == 0) return;
      final base = top + _c - (town?.lift(d.x, d.y) ?? 0);
      _patina(
        canvas,
        atlas,
        land,
        Offset(left, base - (h + 1) * _c), // the roof tile's corner
        base,
        hash(d.x, d.y, 36),
        old: d.variant == 2,
        snow: look.season.snow,
      );
    case Kind.ivy:
      // leaves climbing the ground floor from the bottom, column by column;
      // on old houses, on up the next floor.
      final base = top + _c, h = hash(d.x, d.y, 34);
      for (var col = 0; col < 12; col++) {
        final r = hash(h, col);
        if (r % 3 == 0) continue;
        final tall =
            (r >> 3) %
                switch (d.variant) {
                  1 => 4,
                  2 => 9,
                  _ => 18,
                } +
            1;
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
      final planted =
          d.kind == Kind.garden ||
          d.kind == Kind.planting ||
          (d.kind == Kind.growth && d.variant <= 1);
      final seen = planted ? look.garden(s, d.key) : look(s, d.key);
      if (seen == null) return;
      final inset = planted && seen.$1 != s && s != 'oak' ? 2.0 : 0.0;
      final dst = Rect.fromLTWH(left + d.dx, top + d.dy, _c, _c).deflate(inset);
      atlas.draw(canvas, seen.$1, dst, paint: seen.$2);
  }
}

// how an old house shows its age (21a, 23a). All drawn in code, apart from the
// crystals, which are the pack's.
void _patina(
  Canvas canvas,
  SpriteAtlas atlas,
  Landscape land,
  Offset roof,
  double base,
  int seed, {
  required bool old,
  required double snow,
}) {
  final left = roof.dx, top = roof.dy;
  void dot(double x, double y, double w, double h, Color c) =>
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), _fill..color = c);
  // soft speckles over the roof.
  void speckle(int count, Color a, Color b) {
    for (var k = 0; k < count; k++) {
      final r = hash(seed, k);
      dot(
        left + 2 + (r >> 2) % 8,
        top + 4 + (r >> 6) % 5,
        1.0 + (r >> 10) % 2,
        1,
        r.isEven ? a : b,
      );
    }
  }

  final snowy = snow > .3;
  switch (land) {
    case Landscape.temperate ||
        Landscape.mushroomForest ||
        Landscape.autumnWoodland ||
        Landscape.mistyMarsh ||
        Landscape.terracedHills ||
        Landscape.tropicalCoast:
      if (snowy) return; // moss hides under snow
      speckle(old ? 16 : 7, const Color(0xcc5f7d3a), const Color(0xcc7d9a48));
    case Landscape.volcanicIsland:
      // fine ash, and ferns taking root in it.
      speckle(old ? 14 : 6, const Color(0xb3a8a0ae), const Color(0xcc6f9a58));
    case Landscape.desert:
      // sun-bleached roofs, and sand drifted against one side of the wall.
      speckle(old ? 16 : 8, const Color(0xb3f3dcae), const Color(0x99e2c08a));
      final right = seed.isEven, reach = old ? 9 : 5;
      for (var k = 0; k < reach; k++) {
        final tall = ((reach - k) * .5).ceilToDouble();
        final x = left + (right ? 11 - k : k);
        dot(x, base - tall, 1, tall, const Color(0xffd0904f));
        dot(x, base - tall, 1, 1, const Color(0xffffdda0));
      }
    case Landscape.tundra:
      if (!snowy) {
        speckle(old ? 14 : 6, const Color(0xccc3c98a), const Color(0xccd19a4e));
        return;
      }
      // icicles along the eaves.
      for (var k = 0; k < (old ? 5 : 3); k++) {
        final r = hash(seed, k, 1), x = left + 1 + k * 2 + (old ? 0 : r % 5);
        final long = 1.0 + (r >> 5) % (old ? 3 : 2);
        dot(x, top + _c, 1, long, const Color(0xffd9f1fa));
        dot(x, top + _c + long, 1, 1, const Color(0xb39fd0e6));
      }
    case Landscape.crystalHighlands:
      final at = 1.0 + seed % 4;
      atlas.draw(
        canvas,
        'wild-crystal',
        Rect.fromLTWH(left + at, top + 1, 6, 6),
        paint: _tint(const Color(0xff68d8d2)),
      );
      if (old) {
        atlas.draw(
          canvas,
          'wild-crystal-edge',
          Rect.fromLTWH(left + (at < 3 ? 7 : 0), top + 4, 5, 5),
          paint: _tint(const Color(0xffb98af0)),
        );
      }
  }
}

// the deck meets the floor above the doors. Keep the whole lane open below.
void _walkway(
  Canvas canvas,
  SpriteAtlas atlas,
  double x,
  double y,
  Landscape land,
  _Street street,
  double snow,
) {
  void box(double dx, double dy, double w, double h, Color c) {
    canvas.drawRect(Rect.fromLTWH(x + dx, y + dy, w, h), _fill..color = c);
  }

  void tile(
    String name,
    double dy,
    double height,
    Color colour, [
    double rows = 12,
  ]) {
    final origin = atlas[name].topLeft;
    canvas.drawImageRect(
      atlas.image,
      origin & Size(_c, rows),
      Rect.fromLTWH(x, y + dy, _c, height),
      _tint(colour),
    );
  }

  final stone = land == Landscape.desert || land == Landscape.crystalHighlands;
  box(0, -2, 12, 2, stone ? street.joint : _post);
  box(0, -2, 12, 1, stone ? street.stone : _wood);
  if (stone) {
    tile('bridge-ew', -7, 6, street.joint, 6);
    box(2, -6, 8, 1, street.stone);
  } else {
    tile('yard-fence', -7, 6, _wood);
    box(0, -6, 12, 1, street.trim);
  }
  switch (land) {
    case Landscape.temperate:
      if (snow < .5) tile('season-flowers', -10, 6, const Color(0xffff9a8d));
    case Landscape.tropicalCoast:
      tile('season-flowers', -11, 7, const Color(0xffff6f8f));
      box(0, -7, 12, 1, street.trim);
    case Landscape.autumnWoodland:
      tile('autumn-leaf', -11, 7, street.trim);
    case Landscape.mistyMarsh:
      tile('shore-cane', -12, 7, street.trim, 7);
    case Landscape.terracedHills:
      // a small tiled roof with raised corners.
      box(0, -12, 12, 2, const Color(0xff2f5f5a));
      box(0, -13, 2, 1, street.trim);
      box(10, -13, 2, 1, street.trim);
      box(0, -10, 12, 1, street.trim);
    case Landscape.volcanicIsland:
      tile('ember-brazier', -12, 8, street.trim, 8);
    case Landscape.tundra:
      for (final dx in [1.0, 9.0]) {
        box(dx, -11, 2, 6, _woodDark);
      }
      box(0, -12, 12, 3, _post);
      box(0, -12, 12, 2, snow > 0 ? street.trim : street.joint);
    case Landscape.desert:
      tile('village-awning', -12, 5, street.trim, 5);
    case Landscape.mushroomForest:
      box(3, -10, 6, 3, street.trim);
      tile('mushroom', -12, 6, const Color(0xfff36357), 6);
    case Landscape.crystalHighlands:
      tile('wild-crystal', -12, 8, street.trim);
      tile('wild-crystal-edge', -12, 8, street.joint);
  }
  if (snow >= .5 && land != Landscape.tundra) {
    box(0, -7, 12, 1, const Color(0xffeff7fc));
  }
}

Paint _tint(Color colour) => Paint()
  ..filterQuality = FilterQuality.none
  ..colorFilter = ColorFilter.mode(colour, BlendMode.srcIn);

final _timberBridge = _tint(const Color(0xffc7945a));
final _canopy = _tint(const Color(0xffc55842));
final _grain = _tint(const Color(0xffefc75e));

void _publicArt(
  Canvas canvas,
  SpriteAtlas atlas,
  Detail d,
  double x,
  double y,
  PlantLook look,
  _Street street,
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
  final winter = look.season.snow >= .5;
  switch (d.kind) {
    case Kind.square || Kind.seating || Kind.stall:
      box(0, 0, 12, 12, street.joint);
      tile(street.paving(h), 0, 0, 12, _tint(street.stone));
      if (d.kind == Kind.square) {
        if (d.mask & 1 != 0) box(0, 0, 1, 12, street.stone);
        if (d.mask & 2 != 0) box(11, 0, 1, 12, street.stone);
        if (d.mask & 4 != 0) box(0, 0, 12, 1, street.stone);
        if (d.mask & 8 != 0) box(0, 11, 12, 1, street.stone);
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
      box(a, b - 1, 2, 2, street.dirt);
    case Kind.fountain:
      box(1, 6, 10, 6, street.joint);
      box(0, 7, 12, 3, const Color(0xffebe0c4));
      box(1, 7, 10, 2, const Color(0xff337387));
      tile('town-fountain', 0, -2, 12);
    case Kind.orchard:
      final tree = look('oak', d.key)!;
      tile(tree.$1, 0, -1, 12, tree.$2);
      if (tree.$1 != 'oak-winter') {
        final fruit = look.season.spring > .5 ? _cloth[3] : _cloth[0];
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
      // farmland grows in stages: tilled (10), sprouting (11), ripe (12).
      if (d.variant == 10) return;
      final grain = d.sprite == 'village-wheat' || d.sprite == 'farm-corn';
      if (d.variant == 11) {
        tile('farm-sprouts', 1, 1, 10);
      } else {
        tile(d.sprite!, 1, 0, 10, grain ? _grain : null);
      }
    default:
      break;
  }
}

// a boardwalk over still water: the timber footbridge on straight runs,
// plank arms on posts where it turns or meets another.
void _boardwalk(
  Canvas canvas,
  SpriteAtlas atlas,
  Detail d,
  double left,
  double top,
) {
  final ew = d.mask & (1 | 16) == (1 | 16) && d.mask & (4 | 64) == 0;
  final ns = d.mask & (4 | 64) == (4 | 64) && d.mask & (1 | 16) == 0;
  final dst = Rect.fromLTWH(left, top, _c, _c);
  if (ew || ns) {
    final deck = ew
        ? Rect.fromLTWH(left, top + 2, 12, 8)
        : Rect.fromLTWH(left + 2, top, 8, 12);
    canvas.drawRect(
      deck.shift(const Offset(1, 2)),
      _fill..color = const Color(0x55000000),
    );
    canvas.drawRect(deck, _fill..color = _woodDark);
    atlas.draw(
      canvas,
      ew ? 'footbridge-ew' : 'footbridge-ns',
      dst,
      paint: _timberBridge,
    );
    return;
  }
  final parts = [Rect.fromLTWH(left + 3, top + 3, 6, 6)];
  if (d.mask & 1 != 0) parts.add(Rect.fromLTWH(left + 9, top + 3, 3, 6));
  if (d.mask & 16 != 0) parts.add(Rect.fromLTWH(left, top + 3, 3, 6));
  if (d.mask & 4 != 0) parts.add(Rect.fromLTWH(left + 3, top + 9, 6, 3));
  if (d.mask & 64 != 0) parts.add(Rect.fromLTWH(left + 3, top, 6, 3));
  for (final r in parts) {
    canvas.drawRect(
      r.shift(const Offset(1, 2)),
      _fill..color = const Color(0x40000000),
    );
  }
  for (final r in parts) {
    canvas.drawRect(r, _fill..color = _wood);
  }
  _fill.color = _woodDark;
  for (final r in parts) {
    final across = r.width >= r.height;
    for (var k = 1.0; k < (across ? r.width : r.height); k += 2) {
      canvas.drawRect(
        across
            ? Rect.fromLTWH(r.left + k, r.top, .5, r.height)
            : Rect.fromLTWH(r.left, r.top + k, r.width, .5),
        _fill,
      );
    }
  }
  _fill.color = _post;
  for (final p in [Offset(left + 3, top + 9), Offset(left + 8, top + 9)]) {
    canvas.drawRect(Rect.fromLTWH(p.dx, p.dy, 1, 2), _fill);
  }
}
