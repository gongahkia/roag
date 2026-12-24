import 'dart:ui';

import 'high_life.dart';
import 'sprites.dart';
import 'terrain.dart';

const _ink = Color(0xff29252a),
    _wood = Color(0xffa8764a),
    _dark = Color(0xff694430),
    _pale = Color(0xffe8e0d0),
    _snow = Color(0xffeef3f6);

// what people wear and weave in each land, hung out to dry.
List<Color> _cloths(Landscape land) => switch (land) {
  Landscape.tundra => const [
    Color(0xffb8443c),
    Color(0xff3f5f86),
    Color(0xfff0ece2),
    Color(0xff8a6b52),
    Color(0xff6d8f9c),
  ],
  Landscape.desert || Landscape.volcanicIsland => const [
    Color(0xff2f8f86),
    Color(0xffe8973c),
    Color(0xfffff0cf),
    Color(0xffb8443c),
    Color(0xff7a4a78),
  ],
  Landscape.mushroomForest || Landscape.crystalHighlands => const [
    Color(0xffb07ad0),
    Color(0xff62c2c8),
    Color(0xfff2e6f6),
    Color(0xffe6a24c),
    Color(0xff5f6fc0),
  ],
  Landscape.tropicalCoast => const [
    Color(0xffff7f6a),
    Color(0xff35b5b0),
    Color(0xfffff3d6),
    Color(0xffffc44d),
    Color(0xff4f8fd8),
  ],
  _ => const [
    Color(0xffd06a5a),
    Color(0xff6a92c8),
    Color(0xfff0e6d0),
    Color(0xffe0aa4a),
    Color(0xff7fb07a),
  ],
};

/// what stands on one roof (33). [x], [y] is the roof tile's corner. Small
/// pack sprites, with posts, cloth, poles and birds drawn in code.
void drawRooftop(
  Canvas canvas,
  SpriteAtlas atlas,
  Landscape land,
  double x,
  double y,
  int look,
  int variant,
  double snow,
) {
  final paint = Paint()..filterQuality = FilterQuality.none;
  void box(double dx, double dy, double w, double h, Color c) {
    paint
      ..colorFilter = null
      ..color = c;
    canvas.drawRect(Rect.fromLTWH(x + dx, y + dy, w, h), paint);
  }

  void tile(String name, double dx, double dy, double size, [Color? tint]) {
    final at = Rect.fromLTWH(x + dx, y + dy, size, size);
    atlas.drawOutline(canvas, atlas[name], at, SpriteAtlas.outlinePaint(1));
    paint
      ..color = _ink
      ..colorFilter = tint == null
          ? null
          : ColorFilter.mode(tint, BlendMode.srcIn);
    atlas.draw(canvas, name, at, paint: paint);
  }

  // cloth hung between two posts over the back edge.
  void washing(List<Color> cloths) {
    for (final dx in const [0.0, 10.0]) {
      box(dx, -7, 2, 10, _ink);
      box(dx, -7, 1, 10, _wood);
    }
    box(2, -6, 8, 1, _pale);
    if (snow > .5) return;
    for (var k = 0; k < 3; k++) {
      final h = 3 + (look >> k * 2) % 3;
      box(2 + k * 3, -5, 2, h.toDouble(), cloths[(look >> k * 3) % 5]);
    }
  }

  // a striped awning on two posts.
  void awning(Color a, Color b) {
    box(1, -4, 1, 9, _dark);
    box(10, -4, 1, 9, _dark);
    box(-1, -8, 14, 5, _ink);
    for (var k = 0; k < 6; k++) {
      final c = snow > .5 ? _snow : (k.isEven ? a : b);
      box(k * 2, -7, 2, k.isEven ? 3 : 4, c);
    }
  }

  // a reclining chair with a striped seat.
  void chair(Color c) {
    for (var k = 0; k < 6; k++) {
      final rise = k < 3 ? 3.0 - k : 0.0;
      box(4.0 + k, 1 - rise, 2, 3, _ink);
      box(4.0 + k, 2 - rise, 1, 1, k.isEven ? c : const Color(0xffff7f6a));
    }
    box(5, 4, 1, 2, _dark);
    box(9, 3, 1, 3, _dark);
  }

  if (variant == roofDeck) {
    // planks and a rail, set level on the slope.
    box(-1, 2, 14, 9, _ink);
    box(0, 3, 12, 5, const Color(0xffb58a58));
    box(0, 5, 12, 1, const Color(0xff8a6440));
    box(0, 8, 12, 2, const Color(0xff604732));
  }
  if (variant != roofPiece) {
    // a third dry their washing; the rest are laid out in the land's own way.
    if (look % 3 == 0) return washing(_cloths(land));
    final second = look % 2 == 0;
    switch (land) {
      case Landscape.temperate:
        if (second) return awning(const Color(0xffd8574a), _pale);
        // a striped beehive.
        box(5, 0, 6, 7, _ink);
        for (var k = 0; k < 5; k++) {
          final c = k.isEven ? const Color(0xfff2c14e) : _dark;
          box(6, 1.0 + k, 4, 1, c);
        }
      case Landscape.tundra:
        if (second) return tile('ember-brazier', 4, -3, 9);
        tile('works-logs', 3, -2, 9);
      case Landscape.desert:
        awning(const Color(0xff2f8f86), const Color(0xfff3d9a0));
        if (!second) tile('site-pot', 4, -1, 7);
      case Landscape.mushroomForest:
        if (second) return tile('site-jar', 4, -2, 8, const Color(0xffffc766));
        tile('mushroom', 3, -5, 11);
      case Landscape.crystalHighlands:
        if (second) return tile('world-telescope', 2, -4, 10);
        tile('wild-crystal', 4, -5, 10, const Color(0xffdd9bdc));
      case Landscape.autumnWoodland:
        tile('land-pumpkin', 4, -1, 8);
        if (second) tile('land-pumpkin', -1, 1, 6);
      case Landscape.tropicalCoast:
        if (second) return awning(const Color(0xffff7f6a), _pale);
        chair(const Color(0xfff6e2bd));
      case Landscape.mistyMarsh:
        // reeds stood up to dry.
        for (var k = 0; k < 3; k++) {
          box(2 + k * 3, -6, 3, 11, _ink);
          box(2 + k * 3, -5, 2, 9, const Color(0xffc9b268));
          box(2 + k * 3, -1, 2, 1, _dark);
        }
      case Landscape.terracedHills:
        if (second) return tile('site-teapot', 5, 0, 7);
        // paper lanterns on a line.
        box(0, -7, 1, 10, _dark);
        box(11, -7, 1, 10, _dark);
        box(1, -6, 10, 1, _dark);
        for (final dx in const [2.0, 5.0, 8.0]) {
          box(dx, -5, 2, 3, const Color(0xffe2553f));
          box(dx, -4, 2, 1, const Color(0xffffc766));
        }
      case Landscape.volcanicIsland:
        // peppers strung up in the warm air.
        box(0, -7, 1, 10, _dark);
        box(11, -7, 1, 10, _dark);
        box(1, -6, 10, 1, _dark);
        for (var k = 0; k < 5; k++) {
          box(1 + k * 2, -5, 1, 2.0 + k % 2, const Color(0xffd8402c));
        }
    }
    return;
  }

  void pole(double h, [Color c = _dark]) {
    box(5, 4 - h - 1, 3, h + 1, _ink);
    box(6, 4 - h, 1, h, c);
  }

  void nest(Color bird, Color wing, {bool tall = true}) {
    box(2, 0, 9, 4, _ink);
    box(3, 1, 7, 2, const Color(0xffa8854c));
    box(3, 1, 7, 1, const Color(0xffcfae6a));
    if (snow > .5) return; // gone for the winter
    box(4, -4, 5, 4, _ink);
    box(5, -3, 3, 3, bird);
    box(4, -2, 2, 2, wing);
    if (tall) {
      box(7, -7, 3, 5, _ink);
      box(8, -6, 1, 4, bird);
      box(9, -6, 2, 1, const Color(0xffe58a3c));
    } else {
      box(8, -4, 2, 1, const Color(0xffe58a3c));
    }
  }

  switch (land) {
    case Landscape.temperate:
      // a weathervane.
      pole(11);
      box(1, -5, 11, 3, _ink);
      box(2, -4, 9, 1, const Color(0xffd7a441));
      box(2, -5, 2, 1, const Color(0xffd7a441));
      box(7, -8, 3, 3, const Color(0xffd7a441));
    case Landscape.tundra:
      pole(12, _wood);
      box(7, -8, 5, 4, _ink);
      box(7, -7, 4, 2, const Color(0xffc8432f));
    case Landscape.desert:
      // a wind tower that catches the breeze.
      box(3, -7, 7, 11, _ink);
      box(4, -6, 5, 9, const Color(0xffdfae73));
      box(4, -6, 1, 9, const Color(0xfff6d6a0));
      box(5, -4, 1, 4, _dark);
      box(7, -4, 1, 4, _dark);
      box(3, -7, 7, 1, const Color(0xfff6d6a0));
    case Landscape.mushroomForest:
      tile('wild-mushrooms', 2, -5, 8, const Color(0xffffd27a));
    case Landscape.crystalHighlands:
      tile('wild-crystal', 2, -7, 10, const Color(0xff95f5ff));
    case Landscape.autumnWoodland:
      nest(const Color(0xff8a6a52), const Color(0xff64493a), tall: false);
    case Landscape.tropicalCoast:
      nest(const Color(0xfff6f3ea), const Color(0xffa9b4bd), tall: false);
    case Landscape.mistyMarsh:
      nest(const Color(0xfff6f3ea), const Color(0xff3a3f4a));
    case Landscape.terracedHills:
      // carp streamers.
      pole(14);
      for (final (dy, c) in const [
        (-9.0, Color(0xffd8483a)),
        (-5.0, Color(0xff3f6fae)),
      ]) {
        box(7, dy - 1, 7, 4, _ink);
        box(7, dy, 6, 2, c);
        box(7, dy, 1, 1, _pale);
        box(12, dy + (look.isEven ? 0 : 1), 1, 1, _pale);
      }
    case Landscape.volcanicIsland:
      tile('ferry-barrel', 2, -4, 8); // rain water
  }
}
