import 'dart:math' show pi, sin, cos;
import 'dart:ui';

import 'landmarks.dart';
import 'rng.dart';
import 'sprites.dart';
import 'terrain.dart';

const _ink = Color(0xff29252a),
    _wood = Color(0xff693d2b),
    _timber = Color(0xffb07b45),
    _cream = Color(0xfff0d7a1),
    _gold = Color(0xffffbf54),
    _red = Color(0xffb74b37),
    _slate = Color(0xff4f5d72),
    _stone = Color(0xff99969a),
    _ice = Color(0xffe5edf2),
    _indigo = Color(0xff362d5b),
    _violet = Color(0xff8465cc),
    _cyan = Color(0xff95f5ff);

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
  bool west = false,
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

  // drift along exposed ledges, leaving gaps in a light dusting.
  void ledge(double x, double y, int width) {
    if (snow == 0) return;
    for (var j = 0; j < width; j++) {
      final h = hash01(roof.left.toInt() + j, roof.top.toInt(), y.toInt());
      if (h < snow) box(x + j, y, 1, h + .65 < snow ? 2 : 1, _ice);
    }
  }

  void peak(double y, Color c) {
    for (var j = 0; j < 6; j++) {
      box(5.0 - j, y + 2 * j, 2.0 + j * 2, 2, c);
      box(6, y + 2 * j, 1.0 + j, 2, const Color(0x550e1a22));
      if (snow > 0) {
        final depth = (snow * (6 - j * .6)).roundToDouble();
        final w = depth.clamp(0.0, j + 1.0);
        box(5.0 - j, y + 2 * j, w, 2, _ice);
        box(7.0 + j - w, y + 2 * j, w, 2, const Color(0xffbccddd));
      }
    }
    box(0, y + 11, 12, 1, _ink);
  }

  void dial() {
    box(1, 13, 10, 10, _cream);
    tile('village-clock', 0, 12, 12, _ink);
    box(3, 15, 6, 6, _cream); // clear the printed hands inside the dial
  }

  const jade = Color(0xff327773), aqua = Color(0xff70cecb);
  const sand = Color(0xffffd494), clay = Color(0xffa95738);
  const straw = Color(0xffd3a75c), coral = Color(0xffe0665c);
  const lagoon = Color(0xff2f9f9a), dusky = Color(0xffa67a3e);
  const russet = Color(0xffb5542c), amber = Color(0xffc98a30);
  const moss = Color(0xff6b7a3e);
  const frost = Color(0xffa5d4ed), pine = Color(0xff365a55);

  void band(double y, Color c) {
    box(0, y, 12, 2, c);
    box(0, y + 2, 12, 1, _ink);
    ledge(0, y, 12);
  }

  // two adjoining cells form the two halves of one pitched roof.
  void pitch(Color c) {
    for (var j = 0; j < 6; j++) {
      final x = west ? 10.0 - j * 2 : j * 2.0;
      box(x, j * 2.0, 2, 12 - j * 2.0, c);
      if (!west) box(x, j * 2.0, 2, 12 - j * 2.0, const Color(0x550e1a22));
      box(x, j * 2.0, 2, 1, _cream);
      ledge(x, j * 2.0, 2);
    }
    box(0, 11, 12, 1, _ink);
  }

  // thatch over the whole cell, or over one half of a pair.
  void thatch(double y, double depth, {bool pair = false}) {
    for (var x = 0.0; x < 12; x++) {
      final far = pair ? (west ? 11.5 - x : x + .5) / 12 : (x - 5.5).abs() / 6;
      final top = y + (pair ? 1 - far : far) * (pair ? -4 : 5);
      final from = top.roundToDouble();
      box(x, from, 1, y + depth - from, dusky);
      for (var v = from + 1; v < y + depth - 1; v++) {
        if (hash(x.toInt(), v ~/ 3, 9) % 3 > 0) box(x, v, 1, 1, straw);
      }
      box(x, from, 1, 1, coral);
      box(x, y + depth - 1, 1, 1, x % 3 == 0 ? _cream : dusky);
    }
  }

  void pool() {
    box(0, 3, 12, 9, _stone);
    box(0, 4, 12, 6, jade);
    box(1, 5, 10, 4, aqua);
    box(2, 6, 4, 1, _ice);
    ledge(0, 3, 12);
    ledge(0, 10, 12);
  }

  void dome(bool wide) {
    for (var j = 0; j < 6; j++) {
      final inset = const [5, 3, 2, 1, 1, 0][j].toDouble();
      final y = 2.0 + j;
      if (wide) {
        box(
          west ? inset * 2 : 0,
          y,
          12 - inset * 2,
          10 - j.toDouble(),
          west ? aqua : jade,
        );
      } else {
        box(inset, y, 12 - inset * 2, 10 - j.toDouble(), jade);
        box(inset, y, 6 - inset, 10 - j.toDouble(), aqua);
      }
    }
    box(wide ? (west ? 11 : 0) : 5, -2, wide ? 1 : 2, 5, _gold);
    band(10, _gold);
  }

  // sample two halves of one tile for a continuous canopy across a pair.
  void canopy(String name, Color tint, double top, double depth) {
    final source = atlas[name].topLeft + Offset(west ? 0 : 6, 0);
    canvas.drawImageRect(
      atlas.image,
      source & const Size(6, 12),
      Rect.fromLTWH(roof.left, roof.top + top, 12, depth),
      paint..colorFilter = ColorFilter.mode(tint, BlendMode.srcIn),
    );
    paint.colorFilter = null;
  }

  void crystal(double y) {
    tile('wild-crystal', 0, y, 12, _violet);
    tile('wild-crystal-edge', 0, y, 12, _cyan);
  }

  const reed = Color(0xff9c8c56), sedge = Color(0xff5f7f56);
  const bog = Color(0xff3f5a52), lily = Color(0xffc8d89a);
  const vermilion = Color(0xffc0452f), jadeTile = Color(0xff3f7f72);
  const plaster = Color(0xfff0e6d2), beam = Color(0xff43302c);
  const basalt = Color(0xff57505f), soot = Color(0xff2f2a35);
  const ember = Color(0xffe8883c), glow = Color(0xffffc860);

  // a rounded reed roof, over one cell or half of a pair.
  void reeds(double y, double depth, Color ridge, {bool pair = false}) {
    for (var x = 0.0; x < 12; x++) {
      final far = pair ? (west ? 11.5 - x : x + .5) / 12 : (x - 5.5).abs() / 6;
      final from = y + (far * far * 5).roundToDouble();
      box(x, from, 1, y + depth - from, dusky);
      for (var v = from + 2; v < y + depth - 1; v++) {
        if (hash(x.toInt(), v ~/ 3, 11) % 4 > 0) box(x, v, 1, 1, reed);
      }
      box(x, from, 1, 2, ridge);
      if (x % 3 == 0) box(x, from + 1, 1, 1, lily);
    }
    ledge(0, y + 3, 12);
  }

  // a tiled roof with raised corners, over one cell or half of a pair.
  void tiled(double y, double depth, Color c, {bool pair = false}) {
    for (var v = 0.0; v < depth; v++) {
      final slope = v >= depth - 2
          ? 0.0
          : v < 2
          ? 3.0
          : 2.0;
      final l = pair && !west ? 0.0 : slope, r = pair && west ? 0.0 : slope;
      for (var x = l; x < 12 - r; x++) {
        box(x, y + v, 1, 1, x.toInt() % 3 == 0 ? _ink : c);
      }
    }
    box(pair && !west ? 0 : 2, y, pair ? 10 : 8, 1, _cream);
    for (final x in [if (!pair || west) 0.0, if (!pair || !west) 11.0]) {
      box(x, y + depth - 4, 1, 3, _ink);
    }
    box(0, y + depth - 1, 12, 1, _ink);
    for (var x = 1.0; x < 12; x += 3) {
      box(x, y + depth - 1, 1, 1, _gold);
    }
    ledge(3, y, 6);
    ledge(1, y + depth - 3, 10);
  }

  // a low vault of dark slabs, over one cell or half of a pair.
  void vault(double y, double depth, {bool pair = false}) {
    for (var v = 0.0; v < depth; v++) {
      final slope = v > 2 ? 0.0 : const [3.0, 2.0, 1.0][v.toInt()];
      final l = pair && !west ? 0.0 : slope, r = pair && west ? 0.0 : slope;
      box(l, y + v, 12 - l - r, 1, v % 4 == 3 ? soot : basalt);
    }
    box(pair && !west ? 0 : 3, y, pair ? 9 : 6, 1, ember);
    box(0, y + depth - 1, 12, 1, _ink);
  }

  // a sign on a dark board fills the top storey.
  void board(String name, Color back, Color tint) {
    box(0, 12, 12, 12, back);
    tile(name, 0, 12, 12, tint);
  }

  void posts(Color c, Color side) {
    for (final x in [0.0, 10.0]) {
      box(x, 24, 2, base - 24, c);
      box(x + 1, 24, 1, base - 24, side);
    }
  }

  switch (kind) {
    case Landmark.ferryInn:
      if (height == 2) {
        reeds(1, 12, sedge, pair: true);
        board(
          west ? 'initiative-pilot-boat' : 'reading-lantern',
          bog,
          west ? _cream : glow,
        );
      } else {
        reeds(0, 12, sedge);
      }
      band(base - 13, _timber);
    case Landmark.lilyHall:
      if (height == 4) {
        reeds(0, 13, _violet, pair: true);
        board('shore-waterlily', bog, lily);
        posts(_timber, _wood);
      } else {
        reeds(0, 12, _violet);
        board('season-flowers', bog, const Color(0xffe8a8c8));
      }
      band(23, _cream);
    case Landmark.reedYard:
      if (height == 2) {
        reeds(0, 12, _timber);
        board('hamlet-axe', bog, _cream);
      } else {
        // sheaves of cut reeds, stood up to dry.
        box(0, 2, 12, 10, const Color(0xff4a4634));
        for (final x in [0.0, 4.0, 8.0]) {
          box(x, 2, 4, 9, _ink);
          box(x, 3, 3, 8, reed);
          box(x + 1, 1, 1, 10, const Color(0xffc4b47a));
          box(x, 6, 3, 1, _wood);
        }
        ledge(0, 1, 12);
      }
      band(base - 13, _timber);
    case Landmark.frogPond:
      if (height == 1) {
        box(0, 3, 12, 9, _timber);
        box(0, 4, 12, 7, bog);
        box(0, 5, 12, 5, const Color(0xff5f9a90));
        tile('shore-waterlily', west ? 0 : 5, 3, 7, lily);
        if (west) {
          // a stone frog, with water from its mouth.
          box(7, 1, 4, 4, _stone);
          box(7, 0, 1, 1, _stone);
          box(10, 0, 1, 1, _stone);
          box(8, 5, 2, 3, _ice);
        } else {
          tile('shore-cane', 1, -5, 9, sedge);
        }
        ledge(0, 3, 12);
      } else {
        reeds(0, 12, sedge);
        board('shore-cane', bog, lily);
      }
      band(base - 13, _timber);
    case Landmark.heronTower:
      if (height == 4) {
        // a lookout under a small reed hat, with a heron on top.
        reeds(3, 9, sedge);
        box(5, -4, 1, 8, _slate);
        box(6, -5, 2, 2, _ice);
        box(8, -4, 2, 1, _gold);
        box(4, -1, 5, 3, _ice);
        box(3, 0, 1, 2, _slate);
        board('works-buckler', _ink, _ink);
        box(2, 15, 8, 5, glow);
        box(5, 15, 2, 5, _wood);
        band(23, _timber);
        posts(_wood, _timber);
        for (var y = 27.0; y < base - 12; y += 4) {
          box(2, y, 8, 1, _timber);
        }
      } else {
        reeds(0, 12, sedge);
      }
      band(base - 13, bog);
    case Landmark.lanternMaker:
      if (height == 3) {
        reeds(1, 12, _gold, pair: true);
        board('site-jar', bog, west ? lily : glow);
        band(23, _timber);
      } else {
        // lanterns hung out to dry on a line.
        box(0, 1, 12, 11, const Color(0xff3a4640));
        box(0, 2, 12, 1, _timber);
        for (final (x, c) in [(1.0, glow), (5.0, lily), (9.0, coral)]) {
          box(x, 3, 1, 1, _ink);
          box(x - 1, 4, 3, 4, c);
          box(x, 5, 1, 2, _ice);
        }
        ledge(0, 1, 12);
      }
      band(base - 13, _timber);
    case Landmark.riceBarn:
      if (height == 2) {
        tiled(1, 12, jadeTile, pair: true);
        board(west ? 'hills-rice' : 'village-wheat', _wood, _cream);
      } else {
        box(0, 2, 12, 10, _ink);
        tile('hamlet-sack', 1, 2, 10, const Color(0xffd9bf8a));
        tiled(-1, 5, jadeTile);
      }
      band(base - 13, vermilion);
    case Landmark.hillTemple:
      if (height == 4) {
        tiled(-2, 7, vermilion, pair: true);
        box(1, 5, 10, 3, plaster);
        tiled(6, 7, vermilion, pair: true);
        board(west ? 'music-bellhouse' : 'hills-temple', beam, _gold);
        posts(vermilion, const Color(0xff8a2f24));
      } else {
        tiled(0, 12, vermilion);
        board('hills-gate', beam, vermilion);
      }
      band(23, _gold);
    case Landmark.bambooWorkshop:
      if (height == 2) {
        tiled(0, 12, jadeTile);
        board('hamlet-axe', _wood, _cream);
      } else {
        // cut bamboo leaning on a rack.
        box(0, 2, 12, 10, beam);
        for (var x = 0.0; x < 12; x += 2) {
          final tall = x % 4 == 0 ? 11.0 : 9.0;
          box(x, 12 - tall, 1, tall, const Color(0xff8fc458));
          box(x + 1, 12 - tall, 1, tall, const Color(0xff4f8a40));
          box(x, 6 + x % 3, 2, 1, _cream);
        }
        ledge(0, 1, 12);
      }
      band(base - 13, vermilion);
    case Landmark.blossomCourt:
      if (height == 1) {
        // one blossom tree spreads over both halves of the court.
        box(0, 4, 12, 8, const Color(0xff7fa858));
        box(west ? 10 : 0, 6, 2, 5, _wood);
        if (snow > .5) {
          canopy('oak-winter', _wood, -8, 18);
        } else {
          canopy('oak', const Color(0xffd8688f), -6, 17);
          canopy('oak', const Color(0xffffb8d0), -8, 17);
        }
        box(0, 11, 12, 1, _stone);
      } else {
        tiled(0, 12, jadeTile);
        board('season-flowers', beam, const Color(0xffffa8c8));
      }
      band(base - 13, vermilion);
    case Landmark.pagoda:
      if (height == 4) {
        // three roofs, each a little wider, under a gilded spire.
        box(5, -11, 2, 6, _gold);
        box(4, -8, 4, 1, _gold);
        box(3, -2, 6, 3, plaster);
        for (final (y, inset) in const [(-5.0, 2.0), (1.0, 1.0), (7.0, 0.0)]) {
          box(inset + 1, y, 10 - inset * 2, 2, jadeTile);
          box(inset, y + 2, 12 - inset * 2, 2, jadeTile);
          box(inset, y + 1, 1, 1, _gold);
          box(11 - inset, y + 1, 1, 1, _gold);
          box(inset, y + 4, 12 - inset * 2, 1, _ink);
          ledge(inset + 1, y, 10 - inset.toInt() * 2);
        }
        box(2, 6, 8, 1, plaster);
        box(1, 12, 10, 12, plaster);
        box(4, 14, 4, 6, _ink);
        box(5, 15, 2, 4, glow);
        for (final y in [22.0, 34.0]) {
          box(0, y, 12, 3, jadeTile);
          box(0, y + 3, 12, 1, _ink);
          ledge(0, y, 12);
        }
        for (final x in [0.0, 11.0]) {
          box(x, 12, 1, base - 12, vermilion);
        }
      } else {
        tiled(0, 12, jadeTile);
      }
      band(base - 13, vermilion);
    case Landmark.noodleHouse:
      if (height == 3) {
        tiled(1, 12, _indigo, pair: true);
        board(west ? 'hills-noodles' : 'site-teapot', vermilion, _cream);
        band(23, _gold);
      } else {
        // short cloth curtains over an open counter.
        box(0, 2, 12, 10, _ink);
        tiled(-2, 5, _indigo);
        for (var x = 0.0; x < 12; x += 4) {
          box(x, 3, 3, 4, vermilion);
          box(x + 1, 4, 1, 2, _cream);
        }
        box(0, 9, 12, 2, _timber);
      }
      band(base - 13, vermilion);
    case Landmark.glassworks:
      if (height == 2) {
        vault(1, 12, pair: true);
        board(west ? 'site-vase' : 'workshop-flame', soot, west ? aqua : ember);
      } else {
        // finished glass set out in the sun.
        box(0, 3, 12, 9, soot);
        tile('site-bottle', -1, 3, 8, aqua);
        tile('site-flask', 5, 3, 8, coral);
        box(0, 10, 12, 1, _timber);
      }
      band(base - 13, ember);
    case Landmark.emberHall:
      if (height == 4) {
        vault(0, 13, pair: true);
        board('ember-peak', soot, west ? ember : glow);
        posts(_stone, basalt);
      } else {
        vault(0, 12);
        board('ember-torch', soot, ember);
      }
      band(23, ember);
    case Landmark.obsidianYard:
      if (height == 2) {
        vault(0, 12);
        board('hamlet-axe', soot, _cream);
      } else {
        // blocks of black glass.
        box(0, 3, 12, 9, const Color(0xff6a6070));
        for (final (x, y, w) in const [
          (0.0, 6.0, 5.0),
          (6.0, 7.0, 5.0),
          (3.0, 2.0, 5.0),
        ]) {
          box(x, y, w, 5, _ink);
          box(x + 1, y + 1, w - 2, 1, _violet);
          box(x + 1, y + 1, 1, 3, _ice);
        }
      }
      band(base - 13, ember);
    case Landmark.hotSprings:
      if (height == 1) {
        box(0, 2, 12, 10, basalt);
        box(0, 4, 12, 6, const Color(0xff5cc0c2));
        box(west ? 1 : 0, 5, 11, 4, const Color(0xffc4f0e4));
        box(west ? 3 : 5, 6, 4, 1, _ice);
        for (var x = west ? 0.0 : 2.0; x < 12; x += 4) {
          box(x, 2, 3, 2, _stone);
          box(x + 1, 10, 3, 2, soot);
        }
        // steam stands over the pool.
        for (final (x, y) in const [(3.0, -3.0), (5.0, -6.0), (8.0, -2.0)]) {
          box(x, y, 1, 3, const Color(0x99ffffff));
        }
      } else {
        vault(0, 12);
        board('works-tub', jade, _cream);
      }
      band(base - 13, ember);
    case Landmark.beaconTower:
      if (height == 4) {
        // an open fire in a stone crown.
        tile('ember-brazier', -1, -6, 14, ember);
        box(4, -1, 4, 3, glow);
        box(0, 7, 12, 5, basalt);
        for (final x in [0.0, 5.0, 10.0]) {
          box(x, 4, 2, 4, basalt);
          box(x, 4, 2, 1, _stone);
        }
        box(0, 11, 12, 1, _ink);
        board('ember-torch', soot, ember);
        band(23, ember);
        posts(_stone, basalt);
      } else {
        vault(0, 12);
      }
      band(base - 13, ember);
    case Landmark.foundry:
      if (height == 3) {
        vault(1, 12, pair: true);
        if (west) {
          box(3, -5, 5, 8, soot);
          box(3, -5, 5, 1, _stone);
          box(4, -4, 3, 1, ember);
        }
        board(west ? 'works-hearth' : 'works-cog', soot, west ? ember : _stone);
        band(23, ember);
      } else {
        box(0, 3, 12, 9, soot);
        tile('music-bellhouse', 0, 1, 11, _gold);
        box(0, 1, 12, 2, basalt);
      }
      band(base - 13, ember);
    case Landmark.fruitPavilion:
      if (height == 2) {
        thatch(2, 11, pair: true);
        box(0, 13, 12, 11, _wood);
        tile(
          west ? 'coast-banana' : 'land-orange',
          0,
          12,
          12,
          west ? const Color(0xffffd84a) : const Color(0xffff9a3c),
        );
      } else {
        thatch(0, 7);
        box(0, 7, 12, 5, _ink);
        for (var x = 1.0; x < 11; x += 3) {
          box(x, 9, 2, 2, x % 2 == 0 ? coral : _gold);
        }
      }
      band(base - 13, lagoon);
    case Landmark.islandHall:
      if (height == 4) {
        thatch(3, 10, pair: true);
      } else {
        thatch(0, 12);
      }
      box(0, 12, 12, 12, height == 4 ? lagoon : coral);
      tile(height == 4 ? 'coast-pearl' : 'season-flowers', 0, 12, 12, _cream);
      for (final x in [0.0, 10.0]) {
        box(x, 24, 2, base - 24, _cream);
        box(x + 1, 24, 1, base - 24, dusky);
      }
      band(23, _cream);
    case Landmark.netLoft:
      if (height == 2) {
        thatch(0, 12);
        box(0, 12, 12, 12, _wood);
        tile('habitat-dolphin-fish', 0, 12, 12, aqua);
      } else {
        // nets drying on a frame.
        box(0, 1, 12, 11, const Color(0xff4c3a30));
        tile('hamlet-net', 0, 0, 12, _cream);
        box(0, 1, 12, 1, _timber);
        box(0, 1, 1, 11, _timber);
        box(11, 1, 1, 11, _timber);
      }
      band(base - 13, dusky);
    case Landmark.lagoonBaths:
      if (height == 1) {
        pool();
        tile(
          west ? 'habitat-palm-a' : 'season-flowers',
          west ? -2 : 5,
          west ? -5 : 1,
          west ? 12 : 8,
          west ? const Color(0xff2f8d4a) : const Color(0xffff6f8f),
        );
      } else {
        thatch(0, 12);
        box(0, 12, 12, 12, lagoon);
        tile('works-tub', 0, 12, 12, _cream);
      }
      band(base - 13, _cream);
    case Landmark.pearlTower:
      if (height == 4) {
        // a tall shell winding to a point, over a lantern room.
        for (final (j, w) in const [2.0, 4.0, 6.0, 8.0, 10.0].indexed) {
          final y = -4 + j * 3.2;
          box(6 - w / 2, y.roundToDouble(), w, 4, const Color(0xffffd9c4));
          box(6, y.roundToDouble(), w / 2, 4, const Color(0xffe9a595));
          box(6 - w / 2, y.roundToDouble() + 3, w, 1, coral);
        }
        box(0, 12, 12, 12, _ink);
        tile('coast-pearl', 0, 12, 12, _cream);
        box(5, 16, 3, 3, const Color(0xfffff3cf));
        band(23, _cream);
        for (final x in [0.0, 10.0]) {
          box(x, 26, 2, base - 26, _cream);
        }
      } else {
        box(0, 6, 12, 6, dusky);
        tile('habitat-broad-leaf', 0, -1, 12, const Color(0xff2f8d4a));
      }
      band(base - 13, coral);
    case Landmark.ciderMill:
      if (height == 2) {
        pitch(russet);
        box(0, 12, 12, 12, _ink);
        tile(
          west ? 'ferry-barrel' : 'land-apple',
          0,
          12,
          12,
          west ? _timber : const Color(0xffe0573a),
        );
      } else {
        // a lean-to with a barrel under it.
        box(0, 3, 12, 9, _ink);
        tile('ferry-barrel', 1, 3, 9, _timber);
        box(0, 0, 12, 4, russet);
        box(0, 3, 12, 1, _wood);
        ledge(0, 0, 12);
      }
      band(base - 13, _timber);
    case Landmark.harvestHall:
      if (height == 4) {
        pitch(amber);
      } else {
        peak(0, russet);
      }
      box(0, 12, 12, 12, _wood);
      tile(
        height < 4
            ? 'land-pumpkin'
            : west
            ? 'autumn-leaf'
            : 'farm-hay',
        0,
        12,
        12,
        height < 4 ? const Color(0xffee8236) : _gold,
      );
      for (final x in [0.0, 10.0]) {
        box(x, 24, 2, base - 24, _wood);
        box(x, 24, 1, base - 24, _timber);
      }
      band(22, _gold);
    case Landmark.woodcuttersYard:
      if (height == 2) {
        peak(0, moss);
        box(0, 12, 12, 12, _wood);
        tile('hamlet-axe', 0, 12, 12, _cream);
      } else {
        box(0, 3, 12, 9, _ink);
        tile('works-logs', 0, 2, 11, _timber);
        box(0, 0, 12, 3, moss);
        box(0, 0, 1, 12, _wood);
        ledge(0, 0, 12);
      }
      band(base - 13, _timber);
    case Landmark.orchardCourt:
      if (height == 1) {
        // one tree spreads over both halves of the court.
        box(0, 4, 12, 8, const Color(0xff6f7a3c));
        box(west ? 10 : 0, 6, 2, 5, _wood);
        if (snow > .5) {
          canopy('oak-winter', _wood, -8, 18);
        } else {
          canopy('oak', const Color(0xff8f3f22), -6, 17);
          canopy('oak', const Color(0xffdd8a2e), -8, 17);
          for (final (x, y) in const [(3.0, -3.0), (8.0, 1.0), (5.0, 4.0)]) {
            box(x, y, 1, 1, const Color(0xffd8382e));
          }
        }
        box(0, 11, 12, 1, _stone);
      } else {
        peak(0, russet);
        box(0, 12, 12, 12, _wood);
        tile('land-apple', 0, 12, 12, const Color(0xffe0573a));
      }
      band(base - 13, _timber);
    case Landmark.treetopLookout:
      if (height == 4) {
        box(0, 12, 12, 12, _ink);
        box(4, 4, 4, 9, _wood);
        if (snow > .5) {
          tile('oak-winter', -4, -9, 20, _wood);
        } else {
          tile('oak', -4, -8, 20, const Color(0xff8f3f22));
          tile('oak', -4, -10, 20, const Color(0xffd9702a));
        }
        box(4, 16, 4, 5, _gold);
        tile('reading-lantern', 0, 12, 12, _cream);
        band(23, _timber);
        for (final x in [0.0, 10.0]) {
          box(x, 26, 2, base - 26, _wood);
          box(x, 26, 1, base - 26, _timber);
        }
      } else {
        box(0, 7, 12, 5, _wood);
        tile('court-shrub', 0, -1, 12, _timber);
      }
      band(base - 13, moss);
    case Landmark.mushroomLibrary:
      if (height == 2) {
        box(0, 6, 12, 6, _wood);
        box(west ? 4 : 0, 3, 8, 4, _cream);
        canopy('mushroom', _red, -2, 24);
        box(0, 12, 12, 12, _ink);
        tile(west ? 'workshop-open-book' : 'reading-lantern', 0, 12, 12, _gold);
      } else {
        box(0, 0, 12, 12, _ink);
        box(2, 5, 4, 6, _red);
        box(6, 5, 4, 6, jade);
        tile('workshop-bookcase', 0, 0, 12, _timber);
      }
      band(base - 13, _timber);
    case Landmark.lanternTree:
      box(1, 9, 10, 15, _wood);
      box(0, 12, 12, 12, _ink);
      if (height == 4) {
        canopy('oak', pine, -7, 25);
        canopy('oak', const Color(0xff5f994f), -10, 23);
        tile('winter-sparkles', west ? 4 : 0, -2, 7, _gold);
      } else {
        tile('shore-willow', -2, -4, 16, pine);
      }
      box(0, 10, 12, 2, _wood);
      box(4, 16, 4, 5, _gold);
      tile('reading-lantern', 0, 12, 12, _cream);
      for (final x in [0.0, 10.0]) {
        box(x, 23, 2, base - 23, _wood);
        box(x, 23, 1, base - 23, _timber);
      }
    case Landmark.hollowStumpInn:
      box(0, 2, 12, 10, _wood);
      for (var x = 1.0; x < 12; x += 3) {
        box(x, 4, 1, 8, _timber);
      }
      box(1, 0, 10, 5, _timber);
      box(2, 1, 8, 3, _wood);
      box(4, 2, 4, 1, _gold);
      if (height == 2) {
        box(0, 12, 12, 12, _ink);
        tile('workshop-mug', 0, 12, 12, _cream);
      } else {
        tile('wild-mushrooms', 0, 1, 12, _gold);
      }
      band(base - 13, pine);
    case Landmark.glowcapNursery:
      if (height == 2) {
        peak(0, jade);
        box(0, 12, 12, 12, pine);
        tile('habitat-leafy-shoot', 0, 12, 12, aqua);
      } else {
        box(0, 4, 12, 8, pine);
        tile('habitat-rounded-shrub', 0, 1, 12, jade);
      }
      tile('mushroom', 0, base - 24, 12, _gold);
      band(base - 13, _wood);
    case Landmark.sporeTower:
      if (height == 4) {
        box(2, 7, 8, 8, _wood);
        box(2, 0, 8, 5, _cream);
        tile('mushroom', -3, -3, 18, const Color(0xffec765b));
        box(0, 12, 12, 12, _ink);
        tile('winter-sparkles', 0, 12, 12, _gold);
        band(23, _red);
      } else {
        box(0, 8, 12, 4, _wood);
        tile('mushroom', 0, 1, 12, _red);
      }
      band(base - 13, _timber);
    case Landmark.crystalObservatory:
      if (height == 2) {
        dome(true);
        box(0, 13, 12, 11, _indigo);
        tile(west ? 'world-globe' : 'world-stars', 0, 12, 12, _cyan);
        if (!west) tile('world-telescope', 0, -6, 12, _gold);
      } else {
        box(0, 5, 12, 7, _indigo);
        tile('world-stars', 0, 0, 12, _gold);
      }
      band(base - 13, _violet);
    case Landmark.crystalCathedral:
      peak(0, _violet);
      tile('world-star', 1, -6, 10, _cyan);
      box(0, 12, 12, 12, _indigo);
      box(4, 16, 5, 5, const Color(0xffef83d9));
      tile('wall-r02-c004', 0, 12, 12, _cyan);
      for (final x in [0.0, 10.0]) {
        box(x, 23, 2, base - 23, _ice);
        box(x + 1, 23, 1, base - 23, _violet);
      }
      band(23, _violet);
    case Landmark.floatingShrine:
      if (height == 2) {
        // the shrine floats above this fixed plinth.
        box(0, 12, 12, 12, _indigo);
        tile('world-gem', 0, 12, 12, _cyan);
        band(12, _violet);
      } else {
        crystal(0);
      }
      band(base - 13, _violet);
    case Landmark.geodeHall:
      if (height == 2) {
        box(1, 7, 10, 17, _indigo);
        tile('world-cave', 0, 0, 12, _violet);
        crystal(11);
      } else {
        box(0, 3, 12, 9, _indigo);
        tile('world-cave', 0, -2, 12, _violet);
        tile('world-prism', 2, 3, 8, const Color(0xffef83d9));
      }
      band(base - 13, _violet);
    case Landmark.prismTower:
      if (height == 4) {
        peak(0, _indigo);
        crystal(-5);
        box(0, 12, 12, 12, _indigo);
        tile('world-prism', 0, 12, 12, _cyan);
        for (final (i, c) in const [
          _cyan,
          _violet,
          Color(0xffef83d9),
        ].indexed) {
          box(0, 23.0 + i, 12, 1, c);
        }
        ledge(0, 23, 12);
      } else {
        crystal(0);
        band(10, _indigo);
      }
    case Landmark.greenhouse:
      // glass bays with a continuous frame across the central pair.
      final tall = height == 2;
      final end = tall ? 23.0 : 11.0;
      for (var j = 0; j < 4; j++) {
        final inset = const [5.0, 3.0, 1.0, 0.0][j];
        final l = tall && !west ? 0.0 : inset;
        final r = tall && west ? 0.0 : inset;
        box(l, j * 2.0, 12 - l - r, end - j * 2, aqua);
        box(l, j * 2.0, 12 - l - r, 1, jade);
        ledge(l, j * 2.0, (12 - l - r).toInt());
      }
      if (tall) {
        final plant = west ? 'habitat-broad-leaf' : 'habitat-leafy-shoot';
        tile(plant, 0, 11, 12, pine);
      }
      tile('habitat-rounded-shrub', 1, end - 9, 10, pine);
      for (final x in [0.0, 5.0, 11.0]) {
        box(x, x == 5 ? 1 : 6, 1, end - (x == 5 ? 1 : 6), jade);
      }
      box(0, end - 5, 12, 1, _ice);
      box(0, end, 12, 1, pine);
    case Landmark.townHall:
      if (height == 4) {
        pitch(_red);
        box(0, 12, 12, 12, _ink);
        if (west) {
          dial();
        } else {
          tile('workshop-banner', 0, 12, 12, _gold);
        }
      } else {
        peak(0, _red);
        box(0, 12, 12, 12, _slate);
        tile('works-bust', 0, 12, 12, _cream);
      }
      for (final x in [0.0, 10.0]) {
        box(x, 24, 2, base - 24, _cream);
        box(x + 1, 24, 1, base - 24, _stone);
      }
      band(22, _cream);
    case Landmark.vineyard:
      if (height == 2) {
        peak(0, _red);
        box(0, 12, 12, 12, _wood);
        tile('ferry-barrel', 0, 12, 12, _gold);
      } else {
        box(0, 2, 12, 2, _wood);
        box(0, 3, 1, 9, _wood);
        box(11, 3, 1, 9, _wood);
        tile('habitat-rounded-shrub', 0, -3, 12, pine);
        tile('works-grapes', west ? 1 : 3, 3, 9, const Color(0xff873e79));
        ledge(0, 2, 12);
      }
      band(base - 13, _timber);
    case Landmark.waterGarden:
      if (height == 1) {
        pool();
        tile('shore-waterlily', west ? 1 : 3, 1, 9, pine);
        box(west ? 5 : 7, 5, 2, 2, const Color(0xffffa8bc));
      } else {
        peak(0, jade);
        box(0, 12, 12, 12, _slate);
        tile('town-fountain', 0, 12, 12, aqua);
      }
    case Landmark.clockworkWorkshop:
      if (height == 4) {
        peak(0, _slate);
        box(0, 12, 12, 12, _ink);
        band(23, _timber);
      } else {
        box(0, 4, 12, 8, _slate);
        tile('works-boiler', 0, -1, 12, _gold);
        band(10, _timber);
      }
      band(base - 13, _wood);
    case Landmark.bathhouse:
      if (height == 2) {
        pitch(pine);
        box(0, 12, 12, 12, _wood);
        box(2, 15, 9, 5, aqua);
        tile('works-tub', 0, 12, 12, _cream);
      } else {
        pool();
        tile('ferry-barrel', west ? 0 : 4, 3, 8, _wood);
      }
      band(base - 13, pine);
    case Landmark.mountainLodge:
      if (height == 4) {
        pitch(pine);
      } else {
        peak(0, pine);
      }
      box(0, 12, 12, 12, _wood);
      tile(height == 4 ? 'works-mountain' : 'spruce', 0, 12, 12, _ice);
      for (var x = 1.0; x < 12; x += 3) {
        box(x, base - 17, 1, 5, _wood);
      }
      band(base - 17, _timber);
      band(base - 13, _wood);
    case Landmark.icehouse:
      for (var j = 0; j < 4; j++) {
        final inset = const [4.0, 2.0, 1.0, 0.0][j];
        box(inset, j * 3.0, 12 - inset * 2, 3, frost);
        box(inset, j * 3.0, 12 - inset * 2, 1, _ice);
        box(j.isEven ? 5 : 8, j * 3.0, 1, 3, _ice);
      }
      if (height == 2) {
        box(0, 12, 12, 12, _slate);
        tile('winter-sparkles', 0, 12, 12, _ice);
      }
      band(base - 13, _slate);
    case Landmark.timberLonghouse:
      if (height == 2) {
        peak(0, _red);
        box(0, 12, 12, 12, _wood);
        tile('works-buckler', 0, 12, 12, _gold);
      } else {
        box(0, 1, 12, 11, _wood);
        for (var j = 0.0; j < 4; j++) {
          box(0, 1 + j * 3, 12, 2, _timber);
          ledge(0, 1 + j * 3, 12);
        }
      }
      band(base - 13, _wood);
    case Landmark.hearthHall:
      peak(0, _red);
      if (height == 4) {
        box(0, 12, 12, 12, _ink);
        tile('works-hearth', 0, 12, 12, _stone);
        tile('workshop-flame', 1, 14, 9, _gold);
        band(23, _red);
      } else {
        tile('works-logs', 0, 1, 10, _timber);
      }
      band(base - 13, _wood);
    case Landmark.oasisPavilion:
      if (height == 2) {
        for (var x = 0.0; x < 12; x += 3) {
          box(x, 4, 3, 9, x % 6 == 0 ? jade : sand);
        }
        box(0, 13, 12, 11, _ink);
        tile('town-fountain', 0, 12, 12, aqua);
      } else {
        pool();
        tile(west ? 'habitat-palm-a' : 'habitat-palm-b', 0, -3, 12, pine);
      }
      band(base - 13, jade);
    case Landmark.domedPalace:
      dome(height == 4);
      box(0, 13, 12, 11, jade);
      tile('wall-r03-c016', 0, 12, 12, sand);
      band(23, _gold);
      for (final x in [0.0, 10.0]) {
        box(x, 26, 2, base - 26, sand);
      }
    case Landmark.windcatcher:
      if (height == 2) {
        box(1, 0, 10, 24, sand);
        for (var x = 2.0; x < 11; x += 3) {
          box(x, 2, 2, 16, _wood);
          box(x, 4, 1, 14, clay);
        }
        band(0, clay);
        band(19, jade);
      } else {
        box(0, 4, 12, 8, sand);
        box(1, 5, 10, 4, clay);
        for (var x = 2.0; x < 12; x += 4) {
          box(x, 5, 1, 4, sand);
        }
        band(10, jade);
      }
    case Landmark.caravanserai:
      if (height == 2) {
        box(0, 3, 12, 21, sand);
        for (var x = 0.0; x < 12; x += 4) {
          box(x, 1, 2, 4, sand);
        }
        band(7, clay);
        tile('works-wagon', 0, 12, 12, _wood);
      } else {
        box(0, 2, 12, 10, _wood);
        tile('yard-arch', 0, 1, 12, sand);
      }
      band(base - 13, clay);
    case Landmark.minaret:
      if (height == 4) {
        dome(false);
        box(5, -6, 2, 5, _gold);
        box(4, -4, 4, 2, _gold);
        box(0, 13, 12, 11, sand);
        for (final x in [2.0, 5.0, 8.0]) {
          box(x, 14, 2, 8, _wood);
        }
        for (var x = 0.0; x < 12; x += 3) {
          box(x, 20, 1, 4, clay);
        }
        band(23, jade);
        band(35, sand);
      } else {
        box(0, 4, 12, 8, sand);
        tile('wall-r03-c016', 0, 2, 12, clay);
        band(10, jade);
      }
    case Landmark.honeyHouse:
      // a skep of a roof, with comb showing in the gable.
      const honey = Color(0xffe8a532);
      if (height == 3) {
        pitch(honey);
        box(0, 12, 12, 12, _wood);
        // a jar on one side, a sunlit comb on the other.
        if (west) {
          tile('site-honey', 0, 12, 12, _gold);
        } else {
          for (var r = 0; r < 3; r++) {
            for (var k = 0; k < 3; k++) {
              final hx = 1.0 + k * 3 + (r.isOdd ? 1 : 0);
              box(hx, 13 + r * 3.0, 2, 2, r == 1 && k == 1 ? _cream : honey);
            }
          }
        }
        band(23, _cream);
      } else {
        // two straw hives on a bench among flowers.
        box(0, 5, 12, 7, const Color(0xff5c7f43));
        for (final x in [1.0, 7.0]) {
          box(x + 1, 1, 2, 1, honey);
          box(x, 2, 4, 5, honey);
          box(x, 4, 4, 1, _timber);
          box(x + 1, 5, 2, 2, _ink);
        }
        box(0, 7, 12, 1, _wood);
        tile('season-flowers', 0, 5, 7, _cream);
        tile('season-flowers', 6, 5, 7, _red);
      }
      band(base - 13, honey);
    case Landmark.smokehouse:
      if (height == 3) {
        pitch(_slate);
        box(0, 12, 12, 12, _ink);
        // fish on a rail over the embers.
        box(0, 13, 12, 1, _timber);
        tile('habitat-dolphin-fish', 0, 12, 10, frost);
        box(2, 21, 8, 2, const Color(0xffff803c));
        band(23, _timber);
      } else {
        box(0, 3, 12, 9, _ink);
        tile('works-logs', 0, 2, 11, _timber);
        box(0, 0, 12, 3, _slate);
        ledge(0, 0, 12);
      }
      band(base - 13, frost);
    case Landmark.spiceHouse:
      if (height == 3) {
        dome(true);
        box(0, 13, 12, 11, clay);
        tile(west ? 'site-jar' : 'site-vase', 0, 12, 12, sand);
        band(23, aqua);
      } else {
        // heaps of spice in trays under a cloth.
        box(0, 3, 12, 9, _wood);
        const heaps = [_red, _gold, Color(0xff7d9a48), coral];
        for (var k = 0; k < 4; k++) {
          final hx = (k % 2) * 6.0, hy = 4.0 + (k ~/ 2) * 4;
          final c = heaps[west ? k : 3 - k];
          box(hx + 2, hy, 2, 1, c);
          box(hx + 1, hy + 1, 4, 2, c);
        }
        for (var x = 0.0; x < 12; x += 3) {
          box(x, 0, 3, 3, x % 6 == 0 ? jade : sand);
        }
        ledge(0, 0, 12);
      }
      band(base - 13, sand);
    case Landmark.potionBrewery:
      if (height == 3) {
        box(0, 6, 12, 6, _wood);
        box(west ? 4 : 0, 3, 8, 4, _cream);
        canopy('mushroom', const Color(0xff7a5fb0), -2, 24);
        box(0, 12, 12, 12, _ink);
        tile(
          west ? 'site-flask' : 'site-bottle',
          0,
          12,
          12,
          west ? aqua : const Color(0xffef83d9),
        );
        band(23, jade);
      } else {
        box(0, 3, 12, 9, _ink);
        tile('ferry-barrel', 1, 2, 10, _timber);
        tile('wild-mushrooms', 0, -4, 8, _cream);
      }
      band(base - 13, const Color(0xff7a5fb0));
    case Landmark.jeweller:
      if (height == 3) {
        pitch(_violet);
        box(0, 12, 12, 12, _indigo);
        tile(west ? 'site-necklace' : 'site-ring', 0, 12, 12, _gold);
        band(23, _cyan);
      } else {
        box(0, 4, 12, 8, _indigo);
        tile('world-gem', 1, 1, 10, west ? _cyan : const Color(0xffef83d9));
        ledge(0, 4, 12);
      }
      band(base - 13, _violet);
    case Landmark.weaversMill:
      if (height == 3) {
        pitch(moss);
        box(0, 12, 12, 12, _wood);
        tile(
          west ? 'site-yarn' : 'site-wool',
          0,
          12,
          12,
          west ? _cream : const Color(0xffe0906a),
        );
        band(23, amber);
      } else {
        // dyed cloth drying on a line.
        box(0, 1, 12, 11, const Color(0xff4c3a30));
        const dyes = [russet, _gold, Color(0xff5f8f8a)];
        for (var k = 0; k < 3; k++) {
          final c = dyes[west ? k : 2 - k];
          box(1 + k * 4.0 - (k == 2 ? 1 : 0), 2, 3, 7 + (k % 2) * 2, c);
        }
        box(0, 1, 12, 1, _timber);
        box(0, 1, 1, 11, _timber);
        box(11, 1, 1, 11, _timber);
        ledge(0, 1, 12);
      }
      band(base - 13, russet);
    case Landmark.boatHall:
      if (height == 3) {
        thatch(2, 11, pair: true);
        box(0, 13, 12, 11, lagoon);
        tile(
          west ? 'site-anchor' : 'initiative-pilot-boat',
          0,
          12,
          12,
          west ? _cream : _gold,
        );
        band(23, _cream);
      } else {
        // a painted canoe up on trestles.
        box(0, 1, 12, 11, const Color(0xff4c3a30));
        for (final x in [2.0, 9.0]) {
          box(x, 6, 1, 6, _timber);
        }
        final hull = west ? coral : _gold;
        box(0, 4, 2, 1, hull);
        box(10, 4, 2, 1, hull);
        box(1, 5, 10, 2, hull);
        box(2, 7, 8, 1, dusky);
        box(3, 5, 6, 1, _cream);
        ledge(0, 1, 12);
      }
      band(base - 13, dusky);
    case Landmark.teaHouse:
      if (height > 1) {
        box(0, 12, 12, 12, height == 3 ? pine : _wood);
        tile(height == 3 ? 'site-teapot' : 'site-teacup', 0, 12, 12, _cream);
      } else {
        // a round paper lantern by the door.
        box(5, base - 12, 1, 2, _ink);
        box(3, base - 10, 5, 5, _red);
        box(4, base - 11, 3, 7, _red);
        box(4, base - 9, 3, 3, _gold);
      }
      box(0, base - 13, 12, 2, pine);
      box(0, base - 11, 12, 1, _gold);
      ledge(0, base - 13, 12);
    case Landmark.pottery:
      if (height == 3) {
        box(0, 12, 12, 12, _wood);
        tile(west ? 'site-jar' : 'site-vase', 0, 12, 12, sand);
        box(0, 23, 12, 1, sand);
      } else {
        // pots set out along the yard to dry.
        box(0, base - 3, 12, 2, _timber);
        tile('site-pot', west ? 0 : 4, base - 10, 8, clay);
        tile('site-vase', west ? 6 : -1, base - 9, 7, sand);
      }
      box(0, base - 13, 12, 2, clay);
      ledge(0, base - 13, 12);
    case Landmark.museum:
      if (height == 4) {
        box(0, 12, 12, 12, _slate);
        tile('world-globe', 0, 12, 12, _gold);
      } else {
        box(0, 12, 12, 12, _stone);
        box(1, 13, 10, 10, _ink);
        tile(height == 3 ? 'site-frame' : 'site-vase', 1, 13, 10, _gold);
      }
      box(0, 23, 12, 2, _cream);
      ledge(0, 23, 12);
      if (height > 2) {
        for (final x in [1.0, 10.0]) {
          box(x, 25, 1, base - 25, _cream);
          box(x - 1, base - 2, 3, 2, _cream);
        }
      }
    case Landmark.bakery:
      if (height == 2) {
        box(0, 12, 12, 12, _wood);
        tile('workshop-bread', 0, 12, 12, _gold);
      } else {
        tile('village-wheat', west ? 0 : 5, base - 7, 7, _gold);
      }
      for (var x = 0.0; x < 12; x += 3) {
        box(x, base - 13, 3, 3, x % 6 == 0 ? _cream : _red);
      }
      ledge(0, base - 13, 12);
    case Landmark.blacksmith:
      if (height == 3) {
        box(0, 12, 12, 12, _ink);
        tile('workshop-flame', 0, 11, 10, const Color(0xffff803c));
        tile('workshop-anvil', 0, 12, 12, _stone);
      }
      box(0, base - 13, 12, 3, _ink);
      box(1, base - 12, 10, 1, _slate);
      for (final x in [1.0, 10.0]) {
        box(x, base - 12, 1, 1, _gold);
      }
      ledge(0, base - 13, 12);
    case Landmark.inn:
      box(0, 12, 12, 12, _wood);
      if (height == 3) {
        tile('workshop-mug', 0, 12, 12, _cream);
      } else {
        box(1, 13, 10, 10, _ink);
        box(4, 16, 4, 5, _gold);
        tile('reading-lantern', 0, 12, 12, _cream);
      }
      box(0, base - 13, 12, 3, const Color(0xff396254));
      box(0, base - 11, 12, 1, _gold);
      ledge(0, base - 13, 12);
    case Landmark.library:
      box(0, 12, 12, 12, _ink);
      if (height == 2) {
        tile('workshop-open-book', 0, 12, 12, _cream);
      } else {
        box(2, 17, 3, 6, _red);
        box(7, 17, 3, 6, const Color(0xff38857f));
        tile('workshop-bookcase', 0, 12, 12, _timber);
      }
      box(0, 23, 12, 1, _gold);
    case Landmark.schoolhouse:
      if (height == 2) {
        box(0, 12, 12, 12, _red);
        if (west) {
          dial();
        } else {
          box(1, 13, 10, 10, const Color(0xff355348));
          tile('workshop-open-book', 1, 13, 10, _cream);
        }
      } else {
        box(1, 1, 10, 11, _ink);
        tile('civic-bell', 0, 1, 12, _gold);
        box(0, 0, 12, 2, _red);
        ledge(0, 0, 12);
      }
      box(0, base - 12, 12, 2, _red);
    case Landmark.theatre:
      box(0, 12, 12, 12, _ink);
      if (height == 3) {
        tile(west ? 'workshop-harp' : 'workshop-lute', 1, 13, 10, _gold);
      } else {
        // gathered velvet curtains on either side of the stage.
        for (var y = 0.0; y < 12; y++) {
          final width = 4 + (y - 7).abs();
          box(west ? 0 : 12 - width, 12 + y, width, 1, const Color(0xffa22e47));
        }
        box(west ? 0 : 7, 19, 5, 1, _gold);
      }
      box(0, base - 14, 12, 4, _red);
      for (var x = 1.0; x < 12; x += 3) {
        box(x, base - 13, 1, 1, _cream);
      }
      ledge(0, base - 14, 12);
    case Landmark.courthouse:
      if (height == 4) {
        box(0, 12, 12, 12, _slate);
        tile('workshop-scroll', 0, 12, 12, _cream);
      } else {
        box(0, 12, 12, 12, _stone);
        tile('wall-r02-c004', 0, 12, 12, _ink);
      }
      box(0, 23, 12, 2, _cream);
      for (final x in [1.0, 10.0]) {
        box(x, 25, 1, base - 25, _cream);
        box(x - 1, 25, 3, 1, _cream);
        box(x - 1, base - 2, 3, 2, _cream);
      }
      ledge(0, 23, 12);
    case Landmark.guildHall:
      box(0, 12, 12, 12, _wood);
      if (height == 3) {
        box(1, 13, 10, 10, _slate);
        tile('workshop-shield', 0, 12, 12, _gold);
      } else {
        box(1, 12, 10, 12, _ink);
        tile('workshop-banner', 0, 12, 12, _gold);
      }
      box(0, 23, 12, 1, _timber);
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
        // keep the post and bracket fixed as the board swings.
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(roof.left + 7, roof.top + y - 6, 2, 7));
        tile('craft-hanging-sign', 7, y - 6, 7, _cream);
        canvas.restore();
        box(8, y - 6, 5, 1, _cream);
      }
      final cloth = market ? _red : colour;
      box(0, y, 12, 5, _wood);
      for (var x = 0.0; x < 12; x += 2) {
        box(x, y, 2, 4, x % 4 == 0 ? cloth : _cream);
        box(x, y + 3, 2, 1, const Color(0x440e1a22));
      }
      ledge(0, y, 12);
    case Landmark.watermill || Landmark.farmhouse:
      box(0, 12, 12, 12, _cream);
      for (final x in [0.0, 5.0, 10.0]) {
        box(x, 12, 2, 12, _wood);
      }
      for (var j = 0; j < 4; j++) {
        box(1.0 + j, 15.0 + j * 2, 1, 2, _wood);
        box(10.0 - j, 15.0 + j * 2, 1, 2, _wood);
      }
      box(0, 22, 12, 2, _wood);
      if (kind == Landmark.watermill) {
        box(0, 22, 12, 2, _slate);
        box(4, 16, 4, 5, _ink);
      } else {
        tile('village-wheat', -4, base - 9, 10, _gold);
      }
    case Landmark.windmill:
      peak(0, _red);
      box(0, 12, 12, 24, _cream);
      box(0, 12, 2, 24, _timber);
      box(10, 12, 2, 24, _timber);
      box(0, 34, 12, 2, _wood);
      box(5, 27, 2, 4, _ink);
    case Landmark.lighthouse:
      peak(-6, _red);
      box(0, 6, 12, 8, _ink);
      box(2, 7, 8, 5, _gold);
      box(4, 7, 4, 5, _cream);
      box(-1, 13, 14, 2, _ink);
      ledge(-1, 13, 14);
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
      dial();
      box(0, 24, 12, 1, _gold);
    case Landmark.bell:
      peak(-12, _slate);
      box(0, 0, 12, 10, _ink);
      box(0, 0, 2, 10, _stone);
      box(10, 0, 2, 10, _stone);
      box(0, 10, 12, 2, _stone);
    case Landmark.castle:
      box(0, 2, 12, 10, _slate);
      tile('village-tower', 0, 0, 12, _stone);
      if (height >= 5) box(5, -7, 1, 9, _ink);
      for (final x in [1.0, 5.0, 9.0]) {
        ledge(x, 0, 2);
        if (x < 9) ledge(x + 2, 2, 2);
      }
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
      box(-1, 2, 14, 2, _wood);
      box(-1, 15, 14, 2, _wood);
      box(5, -7, 1, 9, _ink);
      ledge(-1, 2, 14);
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
      box(0, 5, 12, 2, _cream);
      ledge(0, 0, 12);
      ledge(0, 5, 12);
  }
}

final _board = Paint()
  ..filterQuality = FilterQuality.none
  ..colorFilter = const ColorFilter.mode(_cream, BlendMode.srcIn);

/// Drawn between cached rows so a nearer building hides the moving parts.
class LandmarkMotion {
  LandmarkMotion(this.kind, this.roof, this.height, this.phase);

  final Landmark kind;
  final Offset roof;
  final int height;
  final double phase;

  void draw(Canvas canvas, SpriteAtlas atlas, double clock, double day) {
    final p = Paint()..isAntiAlias = false;
    void box(double x, double y, double w, double h, Color colour) {
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), p..color = colour);
    }

    canvas.save();
    canvas.translate(roof.dx, roof.dy);
    switch (kind) {
      case Landmark.sporeTower:
        for (var i = 0; i < 6; i++) {
          final t = (clock * .24 + phase + i / 6) % 1;
          final x = 5 + 5 * sin(phase + i * 2.4 + t * 3);
          box(
            x.roundToDouble(),
            -(t * 13).roundToDouble(),
            1,
            1,
            i.isEven ? _gold : _cream,
          );
        }
      case Landmark.floatingShrine:
        canvas.translate(0, (sin(clock * 1.6 + phase) * 2).roundToDouble() - 3);
        for (var j = 0.0; j < 5; j++) {
          box(4 - j, -7 + j, 4 + 2 * j, 1, j == 4 ? _gold : _violet);
        }
        box(1, -2, 10, 9, _indigo);
        for (final x in [1.0, 10.0]) {
          box(x, -2, 1, 9, _ice);
        }
        atlas.draw(
          canvas,
          'world-star',
          const Rect.fromLTWH(2, -2, 8, 8),
          paint: p
            ..colorFilter = const ColorFilter.mode(_gold, BlendMode.srcIn),
        );
        p.colorFilter = null;
        box(0, 7, 12, 2, _cyan);
      case Landmark.prismTower:
        final t = .5 + .5 * sin(clock * 1.8 + phase);
        final x = 1 + (9 * t).roundToDouble();
        final y = 20 - (6 * t).roundToDouble();
        box(x - 1, y, 3, 1, _ice);
        box(x, y - 1, 1, 3, _ice);
      case Landmark.watermill:
        canvas.rotate(clock * .55 + phase);
        canvas.drawCircle(Offset.zero, 5, p..color = _wood);
        atlas.draw(
          canvas,
          'village-wheel',
          const Rect.fromLTWH(-7, -7, 13, 13),
          paint: Paint()
            ..colorFilter = const ColorFilter.mode(_timber, BlendMode.srcIn),
        );
        box(-1, -1, 2, 2, _cream);
      case Landmark.windmill:
        canvas.translate(6, 15);
        canvas.rotate(clock * pi / 10 + phase);
        for (var i = 0; i < 4; i++) {
          canvas.rotate(pi / 2);
          box(0, -1, 15, 2, _wood);
          box(6, -4, 9, 3, _cream);
          for (var r = 6.0; r < 15; r += 4) {
            box(r, -4, 1, 3, _timber);
          }
        }
        box(-2, -2, 4, 4, _ink);
        box(-1, -1, 2, 2, _gold);
      case Landmark.castle || Landmark.watchtower:
        for (var j = 0; j < 6; j++) {
          final wave = sin(clock * 2.4 + phase - j * .65) * j / 5;
          final y = -7 + wave.roundToDouble();
          box(6.0 + j, y, 1, 3, _red);
          if (j < 4) box(6.0 + j, y, 1, 1, _gold);
        }
      case Landmark.shop:
        canvas.translate(11, height * 12.0 - 6);
        canvas.rotate(.14 * sin(clock * 2 + phase));
        final src = atlas['craft-hanging-sign'].topLeft;
        canvas.drawImageRect(
          atlas.image,
          const Rect.fromLTWH(4, 3, 6, 6).shift(src),
          const Rect.fromLTWH(-2, 0, 4, 4),
          _board,
        );
      case Landmark.clockworkWorkshop:
        canvas.translate(6, 18);
        canvas.rotate(clock * .45 + phase);
        atlas.draw(
          canvas,
          'works-cog',
          const Rect.fromLTWH(-6, -6, 12, 12),
          paint: Paint()
            ..colorFilter = const ColorFilter.mode(_gold, BlendMode.srcIn),
        );
        box(-1, -1, 2, 2, _cream);
      case Landmark.clock || Landmark.schoolhouse || Landmark.townHall:
        canvas.translate(6, 18);
        // solar noon is halfway between dawn and dusk (.05 and .70).
        final hours = (day - .375) * 24;
        void hand(double turns, double length, double width) {
          final a = turns * 2 * pi;
          canvas.drawLine(
            Offset.zero,
            Offset(sin(a), -cos(a)) * length,
            p
              ..color = _ink
              ..strokeWidth = width,
          );
        }
        hand(hours / 12, 2.4, 1.4);
        hand(hours, 3.6, .85);
        box(-.5, -.5, 1, 1, _wood);
      default:
        break;
    }
    canvas.restore();
  }
}

/// Build the water mask once with the scene. Aim the sweep towards open sea.
class Beacon {
  Beacon(Terrain t, this.lamp, this.phase) {
    final cx = (lamp.dx / 12).floor(), cy = (lamp.dy / 12).floor();
    var direction = Offset.zero;
    for (var y = cy - 11; y <= cy + 11; y++) {
      for (var x = cx - 11; x <= cx + 11; x++) {
        if (!t.inside(x, y)) continue;
        final g = t.at(x, y);
        if (g != Ground.shallows && g != Ground.deep) continue;
        final cell = Rect.fromLTWH(x * 12.0, y * 12.0, 12, 12);
        final delta = cell.center - lamp;
        if (delta.distanceSquared > reach * reach) continue;
        _water.addRect(cell);
        direction += delta;
      }
    }
    _bearing = direction.direction;
  }

  static const reach = 132.0;
  static final _cone = Path()
    ..moveTo(0, -1)
    ..lineTo(reach, -19)
    ..lineTo(reach, 19)
    ..lineTo(0, 1)
    ..close();
  final Offset lamp;
  final double phase;
  final _water = Path();
  late final double _bearing;

  void draw(Canvas canvas, double clock, double night) {
    if (night <= 0) return;
    canvas.save();
    canvas.clipPath(_water, doAntiAlias: false);
    canvas.translate(lamp.dx, lamp.dy);
    canvas.rotate(_bearing + 1.22 * sin(clock * .42 + phase));
    canvas.drawPath(
      _cone,
      Paint()
        ..shader = Gradient.linear(Offset.zero, const Offset(reach, 0), [
          Color.fromRGBO(255, 236, 166, .72 * night),
          const Color(0x00ffeca6),
        ]),
    );
    canvas.restore();
  }
}
