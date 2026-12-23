part of 'scene.dart';

// trim stays outside the lit centre of each Urizen door and window.
void _front(
  Canvas canvas,
  Paint fill,
  Rect tile,
  Landscape land,
  Color roof, {
  required bool door,
  required bool window,
  required bool ground,
}) {
  void box(double x, double y, double w, double h, Color c) {
    fill.color = c;
    canvas.drawRect(Rect.fromLTWH(tile.left + x, tile.top + y, w, h), fill);
  }

  const wood = Color(0xff543326), oak = Color(0xffaf7044);
  switch (land) {
    case Landscape.temperate:
      box(0, 0, 12, 2, wood);
      for (final x in [1.0, 10.0]) {
        box(x, 1, 1, 11, wood);
        if (!door && !window) {
          for (var k = 1; k <= 4; k++) {
            box(x < 6 ? x + k : x - k, 1 + k * 2.0, 1, 3, wood);
          }
        }
      }
    case Landscape.tropicalCoast:
      // pale posts and a woven panel; the ground floor stands on short stilts.
      const post = Color(0xfffaf0d6), cane = Color(0xffb98d54);
      if (!door && !window) {
        for (var y = 3.0; y < 10; y += 2) {
          for (var x = y % 4 == 3 ? 2.0 : 4.0; x < 10; x += 4) {
            box(x, y, 2, 1, cane);
          }
        }
      }
      box(0, 0, 12, 1, cane);
      for (final x in [0.0, 11.0]) {
        box(x, 1, 1, 11, post);
      }
      if (window) {
        // shutters in the roof's colour.
        box(1, 3, 1, 7, roof);
        box(10, 3, 1, 7, roof);
      }
      if (ground && !door) {
        box(0, 10, 12, 2, const Color(0xff3a2c26));
        box(0, 9, 12, 1, cane);
        for (final x in [1.0, 5.0, 9.0]) {
          box(x, 10, 2, 2, const Color(0xff8a6238));
        }
      }
    case Landscape.autumnWoodland:
      // half-timbered: dark beams over cream plaster.
      const beam = Color(0xff4b2f24);
      if (!door && !window) {
        box(0, 0, 12, 12, const Color(0xffdfc391));
        box(0, 11, 12, 1, const Color(0xffbd9a68));
        for (var k = 0; k < 9; k++) {
          box(2.0 + k, 10.0 - k, 1, 2, beam);
        }
      }
      box(0, 0, 12, 2, beam);
      for (final x in [0.0, 11.0]) {
        box(x, 1, 1, 11, beam);
      }
      if (window) box(1, 10, 10, 1, beam);
    case Landscape.mistyMarsh:
      // weathered boards; the ground floor stands on stilts over dark water.
      const board = Color(0xff9a8e6c), damp = Color(0xff57543f);
      if (!door && !window) {
        for (var y = 2.0; y < 12; y += 3) {
          box(1, y, 10, 1, damp);
        }
      }
      box(0, 0, 12, 1, damp);
      for (final x in [0.0, 11.0]) {
        box(x, 1, 1, 11, board);
      }
      if (window) box(1, 10, 10, 1, roof);
      if (ground && !door) {
        box(0, 8, 12, 1, board);
        box(0, 9, 12, 3, const Color(0xff26332f));
        for (final x in [1.0, 5.0, 9.0]) {
          box(x, 9, 2, 3, const Color(0xff6f6044));
        }
        box(3, 11, 2, 1, const Color(0xff6f9a90));
        box(7, 11, 2, 1, const Color(0xff6f9a90));
      }
    case Landscape.terracedHills:
      // white plaster in a dark frame, with a red rail under the windows.
      const beam = Color(0xff43302c);
      if (!door && !window) {
        box(0, 0, 12, 12, const Color(0xfff0e6d2));
        box(0, 11, 12, 1, const Color(0xffcdbfa4));
        box(0, 5, 12, 1, beam);
      }
      box(0, 0, 12, 1, beam);
      for (final x in [0.0, 11.0]) {
        box(x, 1, 1, 11, beam);
      }
      if (window) {
        box(0, 10, 12, 2, const Color(0xffb8402e));
        for (final x in [2.0, 5.0, 8.0]) {
          box(x, 11, 2, 1, const Color(0xfff0e6d2));
        }
      }
    case Landscape.volcanicIsland:
      // dark blocks of lava stone, with a warm sill.
      const ash = Color(0xffaaa2ae), soot = Color(0xff2f2a35);
      box(0, 0, 12, 1, soot);
      for (final (k, y) in const [0.0, 3.0, 6.0, 9.0].indexed) {
        final wide = k.isEven ? 2.0 : 1.0;
        box(0, y + 1, wide, 2, ash);
        box(12 - wide, y + 1, wide, 2, ash);
      }
      if (window) box(2, 10, 8, 1, const Color(0xffe8883c));
      if (ground && !door) box(0, 10, 12, 2, soot);
    case Landscape.tundra:
      box(0, 0, 12, 2, wood);
      for (final x in [1.0, 10.0]) {
        box(x, 1, 2, 11, wood);
        box(x, 1, 1, 10, oak);
      }
      if (ground) {
        for (var x = 0.0; x < 12; x += 3) {
          if (door && (x == 3 || x == 6)) continue;
          box(x, 9, 3, 3, const Color(0xff3c3841));
          box(x, 9, 2, 2, const Color(0xff858794));
        }
      }
    case Landscape.desert:
      const sand = Color(0xffffdea0);
      box(0, 0, 12, 2, sand);
      for (final x in [1.0, 10.0]) {
        box(x, 2, 1, 10, sand);
        box(x - 1, 3, 3, 1, roof);
      }
      if (window) box(2, 9, 9, 1, roof);
    case Landscape.mushroomForest:
      for (final x in [1.0, 10.0]) {
        box(x, 0, 1, 12, wood);
        for (final y in [0.0, 10.0]) {
          box(x < 6 ? 2 : 9, y, 1, 2, wood);
          box(x < 6 ? 3 : 8, y == 0 ? 0 : 11, 1, 1, wood);
        }
      }
    case Landscape.crystalHighlands:
      const pearl = Color(0xffedeafa);
      box(0, 0, 12, 1, roof);
      for (final x in [1.0, 10.0]) {
        box(x, 1, 1, 11, pearl);
        box(x - 1, 1, 3, 1, pearl);
        box(x, 2, 1, 2, roof);
      }
      if (window) box(2, 10, 9, 1, pearl);
  }
}

// work in whole-house pixels, clipping each piece to its own depth-sorted
// cell. The same coordinates apply while an individual block bounces.
void _regionalRoof(
  Canvas canvas,
  SpriteAtlas atlas,
  Paint fill,
  Rect tile,
  House house,
  Landscape land,
  Color roof,
  double snow,
) {
  final width = house.span * _c, depth = house.deep ? 24.0 : 12.0;
  final mid = width / 2;
  canvas.save();
  canvas.clipRect(tile, doAntiAlias: false);
  canvas.translate(tile.left - house.column * _c, tile.top - house.row * _c);
  void box(double x, double y, double w, double h, Color c) {
    fill.color = c;
    canvas.drawRect(Rect.fromLTWH(x, y, w, h), fill);
  }

  const dark = Color(0xff31242b), cream = Color(0xffffdf99);
  final shade = _shade(roof, .62), light = _shade(roof, 1.32);
  switch (land) {
    case Landscape.temperate:
      throw StateError('temperate roofs use the tile sheet');
    case Landscape.tropicalCoast:
      // thatch whose ridge dips in the middle and rises to a point at each
      // end, bound along the top with cloth in the house's colour.
      const straw = Color(0xffd3a75c), thick = Color(0xffa67a3e);
      const pale = Color(0xffecc981);
      for (var x = 0.0; x < width; x++) {
        final far = ((x + .5) - mid).abs() / mid;
        final y0 = (4 * (1 - far * far)).roundToDouble();
        box(x, y0, 1, depth - y0, thick);
        for (var y = y0; y < depth - 1; y++) {
          final h = hash(x.toInt(), y ~/ 3, house.origin) % 7;
          box(
            x,
            y,
            1,
            1,
            h == 0
                ? pale
                : h < 3
                ? thick
                : straw,
          );
        }
        box(x, y0, 1, 2, roof);
        box(x, y0, 1, 1, light);
      }
      // layers of straw, and a ragged edge.
      for (var y = 8.0; y < depth - 2; y += 5) {
        box(1, y, width - 2, 1, const Color(0x50402a18));
      }
      for (var x = 0.0; x < width; x++) {
        final long = hash(x.toInt(), house.origin, 7).isEven;
        box(x, depth - 1, 1, 1, long ? pale : dark);
      }
    case Landscape.autumnWoodland:
      // a hipped roof of shingles in the colours of turning leaves.
      double inset(double y) =>
          y > 6 ? 0 : const [4.0, 3.0, 3.0, 2.0, 2.0, 1.0, 1.0][y.toInt()];
      final gold = Color.lerp(roof, const Color(0xffe8a63c), .45)!;
      for (var y = 0.0; y < depth; y++) {
        final l = inset(y);
        box(l, y, width - l * 2, 1, shade);
        final course = y ~/ 3;
        if (y % 3 == 2) continue; // the shadow under each course
        for (var x = course.isOdd ? -2.0 : 0.0; x < width; x += 3) {
          final a = max(x, l), b = min(x + 2, width - l - 1);
          if (b < a) continue;
          final h = hash(course, x.toInt(), house.origin) % 6;
          final c = h == 0
              ? gold
              : h == 1
              ? shade
              : y % 3 == 0
              ? light
              : roof;
          box(a, y, b - a + 1, 1, c);
        }
      }
      if (snow > 0) {
        for (var y = 0.0; y < (snow * (depth - 3)).ceil(); y++) {
          final l = inset(y);
          box(l, y, width - l * 2, 1, const Color(0xffeef3f6));
          box(width - l - 2, y, 2, 1, const Color(0xffc5d0dc));
        }
      }
      box(0, depth - 1, width, 1, dark);
    case Landscape.mistyMarsh:
      // a deep, rounded roof of cut reeds under a ridge of the house's colour.
      const reed = Color(0xff9c8c56), old = Color(0xff6f6440);
      const pale = Color(0xffc4b47a);
      double inset(double y) =>
          y > 4 ? 0 : const [4.0, 2.0, 1.0, 1.0, 0.0][y.toInt()];
      for (var y = 0.0; y < depth; y++) {
        final l = inset(y);
        for (var x = l; x < width - l; x++) {
          final h = hash(x.toInt(), y ~/ 4, house.origin) % 8;
          box(
            x,
            y,
            1,
            1,
            h == 0
                ? pale
                : h < 3
                ? old
                : reed,
          );
        }
      }
      box(3, 1, width - 6, 3, shade);
      box(3, 1, width - 6, 1, light);
      for (var x = 4.0; x < width - 4; x += 3) {
        box(x, 2, 1, 2, light); // stitches along the ridge
      }
      for (var y = 9.0; y < depth - 2; y += 6) {
        box(0, y, width, 1, const Color(0x44302818));
      }
      if (snow > 0) {
        for (var y = 0.0; y < (snow * (depth - 3)).ceil(); y++) {
          final l = inset(y);
          box(l, y, width - l * 2, 1, const Color(0xffeef3f6));
        }
      }
      for (var x = 0.0; x < width; x++) {
        final long = hash(x.toInt(), house.origin, 7).isEven;
        box(x, depth - 1, 1, 1, long ? old : dark);
      }
    case Landscape.terracedHills:
      // rows of round tiles, sweeping out to raised corners.
      double inset(double y) => y < 3
          ? 2
          : y < 6
          ? 3
          : y < 8
          ? 1
          : 0; // solid from there on, so joined roofs leave no gaps
      for (var y = 0.0; y < depth; y++) {
        final l = inset(y);
        for (var x = l; x < width - l; x++) {
          final rib = x.toInt() % 3;
          box(
            x,
            y,
            1,
            1,
            rib == 0
                ? shade
                : rib == 1
                ? roof
                : light,
          );
        }
      }
      if (snow > 0) {
        // the tiles' ribs and dark sides show, so it stands out on snowy ground.
        for (var y = 1.0; y < (snow * (depth - 5)).ceil(); y++) {
          final l = inset(y);
          box(l, y, width - l * 2, 1, const Color(0xffeef3f6));
          for (var x = l; x < width - l; x++) {
            if (x.toInt() % 3 == 0) box(x, y, 1, 1, const Color(0xffc5d0dc));
          }
          box(l, y, 1, 1, dark);
          box(width - l - 1, y, 1, 1, dark);
        }
      }
      // the ridge, its raised ends, and the lifted eaves.
      box(2, 1, width - 4, 2, dark);
      box(2, 1, width - 4, 1, light);
      box(1, 0, 2, 2, dark);
      box(width - 3, 0, 2, 2, dark);
      box(0, depth - 5, 1, 3, dark);
      box(width - 1, depth - 5, 1, 3, dark);
      box(0, depth - 2, width, 2, dark);
      for (var x = 1.0; x < width; x += 3) {
        box(x, depth - 2, 1, 1, cream);
      }
    case Landscape.volcanicIsland:
      // a low vault of dark slabs, with a glowing vent along the top.
      const slab = Color(0xff57505f), seam = Color(0xff37313d);
      double inset(double y) => y > 2 ? 0 : const [2.0, 2.0, 1.0][y.toInt()];
      for (var y = 0.0; y < depth; y++) {
        final l = inset(y), course = y ~/ 4;
        box(l, y, width - l * 2, 1, y % 4 == 3 ? seam : slab);
        if (y % 4 == 3) continue;
        for (var x = course.isOdd ? 0.0 : 3.0; x < width; x += 6) {
          if (x >= l && x < width - l) box(x, y, 1, 1, seam);
          final tone = hash(course, x.toInt(), house.origin) % 3;
          if (tone > 0) continue;
          for (var u = x + 1; u < x + 6; u++) {
            if (u >= l && u < width - l) box(u, y, 1, 1, roof);
          }
        }
      }
      box(3, 0, width - 6, 1, light);
      box(mid - 3, 2, 6, 3, dark);
      box(mid - 2, 3, 4, 1, const Color(0xffffa648));
      box(0, depth - 3, width, 2, roof);
      box(0, depth - 3, width, 1, light);
      box(0, depth - 1, width, 1, dark);
    case Landscape.tundra:
      // a steep timber gable, with snow on both slopes.
      for (var k = 0; k < mid; k++) {
        final y = (k * 11 / mid).floorToDouble();
        for (final x in [mid - k - 1, mid + k]) {
          box(x, y, 1, depth - y, dark);
          box(x, y, 1, depth - y - 2, x < mid ? roof : shade);
          box(x, y, 1, 1, light);
          if (snow > 0) {
            final cover = (snow * (depth - y - 1)).ceilToDouble();
            box(
              x,
              y,
              1,
              cover,
              x < mid ? const Color(0xffeef3f6) : const Color(0xffbbcddd),
            );
          }
        }
      }
      if (house.deep) {
        for (var y = 12.0; y < depth - 2; y += 3) {
          box(0, y, width, 1, const Color(0x240e1a22));
        }
      }
      box(mid - 1, depth - 6, 2, 5, dark);
      box(mid - 3, depth - 4, 6, 1, dark);
      box(mid - 2, depth - 3, 4, 1, const Color(0xffd39551));
    case Landscape.desert:
      // inset terrace behind a pale parapet and striped shade cloth.
      const sand = Color(0xffffd493), clay = Color(0xffa96343);
      box(0, 2, width, depth - 2, dark);
      box(1, 2, width - 2, depth - 3, clay);
      box(0, 1, width, 1, sand);
      box(2, 4, width - 4, depth - 6, const Color(0xffe4a367));
      for (final x in [0.0, width - 2]) {
        box(x, 0, 2, depth - 2, sand);
        box(x, 1, 2, 2, clay);
      }
      if (house.deep) {
        box(3, 7, width - 6, 8, shade);
        box(3, 8, width - 6, 6, roof);
        for (var x = 4.0; x < width - 3; x += 4) {
          box(x, 10, 2, 2, sand);
        }
      }
      box(0, depth - 5, width, 4, shade);
      for (var x = 0.0; x < width; x += 2) {
        box(x, depth - 5, 2, 3, x % 4 == 0 ? roof : cream);
        box(x, depth - 2, 1, 1, x % 4 == 0 ? light : sand);
      }
    case Landscape.mushroomForest:
      // the top five rows of Urizen's mushroom form a spotted cap.
      final cap = atlas['mushroom'].topLeft + const Offset(1, 1);
      box(0, depth - 6, width, 6, dark);
      box(1, depth - 3, width - 2, 2, cream);
      for (var x = 2.0; x < width; x += 3) {
        box(x, depth - 3, 1, 2, const Color(0xffc98661));
      }
      final spot = (depth - 2) / 5;
      final start = (2 * spot).roundToDouble();
      box(3, spot.roundToDouble(), width - 6, start, cream);
      box(0, start, width, (4 * spot).roundToDouble() - start, cream);
      canvas.drawImageRect(
        atlas.image,
        cap & const Size(10, 5),
        Rect.fromLTWH(0, 0, width, depth - 2),
        Paint()..colorFilter = ColorFilter.mode(roof, BlendMode.srcIn),
      );
      box(0, depth - 6, width, 2, const Color(0x23140a25));
      box(1, depth - 4, width - 2, 2, const Color(0x600e1a22));
    case Landscape.crystalHighlands:
      // stepped facets flank a pale central spire.
      for (var k = 0; k < mid; k++) {
        final y = 3 + (k / mid * 6).floorToDouble();
        final facet = ((1 - k / mid) * (depth - y)).ceilToDouble();
        box(mid - k - 1, y, 1, depth - y, roof);
        box(mid - k - 1, y, 1, facet, light);
        box(mid + k, y, 1, depth - y, shade);
        box(mid + k, y, 1, facet, roof);
        if (snow > 0) {
          final cover = (snow * (depth - y - 2)).ceilToDouble();
          box(mid - k - 1, y, 1, cover, const Color(0xffeef3f6));
          box(mid + k, y, 1, cover, const Color(0xffc5cadd));
        }
      }
      final dst = Rect.fromLTWH(mid - 4, 0, 8, 10);
      atlas.draw(
        canvas,
        'wild-crystal',
        dst,
        paint: Paint()..colorFilter = ColorFilter.mode(light, BlendMode.srcIn),
      );
      atlas.draw(
        canvas,
        'wild-crystal-edge',
        dst,
        paint: Paint()
          ..colorFilter = const ColorFilter.mode(
            Color(0xffc4ffff),
            BlendMode.srcIn,
          ),
      );
      box(0, depth - 1, width, 1, shade);
  }
  canvas.restore();
}

(Color, String) _regionalTrim(Landscape land) => switch (land) {
  Landscape.temperate => (const Color(0xffffd589), 'works-buckler'),
  Landscape.autumnWoodland => (const Color(0xfff2b54a), 'autumn-leaf'),
  Landscape.tropicalCoast => (const Color(0xfffff0cf), 'coast-pearl'),
  Landscape.mistyMarsh => (const Color(0xffc8d89a), 'shore-waterlily'),
  Landscape.terracedHills => (const Color(0xffffd9a0), 'season-flowers'),
  Landscape.volcanicIsland => (const Color(0xffffb060), 'ember-peak'),
  Landscape.tundra => (const Color(0xffcce9ff), 'works-mountain'),
  Landscape.desert => (const Color(0xffffdc93), 'world-star'),
  Landscape.mushroomForest => (const Color(0xffffbe72), 'mushroom'),
  Landscape.crystalHighlands => (const Color(0xff8cf4ff), 'world-gem'),
};

// keep the silhouette of the local roof above a narrow band at the eaves.
void _districtEaves(
  Canvas canvas,
  SpriteAtlas atlas,
  Paint fill,
  Rect tile,
  District district,
  Landscape land,
  Color roof,
  double snow,
) {
  final x = tile.left, y = tile.bottom;
  final trim = _regionalTrim(land).$1, dark = _shade(roof, .45);
  void box(double dx, double dy, double w, double h, Color c) {
    canvas.drawRect(Rect.fromLTWH(x + dx, y + dy, w, h), fill..color = c);
  }

  switch (district) {
    case District.harbour:
      box(0, -2, 12, 2, const Color(0xff254451));
      box(0, -2, 12, 1, const Color(0xff80d4ce));
      for (final dx in [1.0, 9.0]) {
        box(dx, -3, 2, 4, dark);
        box(dx, -3, 1, 3, trim);
      }
    case District.market:
      box(0, -4, 12, 5, dark);
      final cloth = land == Landscape.desert ? const Color(0xffb65636) : roof;
      for (var dx = 0.0; dx < 12; dx += 4) {
        box(dx, -3, 2, 4, trim);
        box(dx + 2, -3, 2, 3, cloth);
      }
    case District.craft:
      box(0, -3, 12, 3, const Color(0xff432b26));
      box(0, -3, 12, 1, const Color(0xffd58653));
      for (var dx = 1.0; dx < 12; dx += 3) {
        box(dx, -2, 1, 1, trim);
      }
    case District.garden:
      box(0, -2, 12, 2, const Color(0xff3c6241));
      box(0, -1, 12, 1, dark);
      // one pumpkin every other cell is plenty.
      final sparse =
          land == Landscape.autumnWoodland || land == Landscape.tropicalCoast;
      final bare = sparse && (x / _c).round().isOdd;
      if (snow < .5 && !bare) {
        final (plant, leaves) = switch (land) {
          Landscape.temperate => (
            'habitat-leafy-shoot',
            const Color(0xff76a953),
          ),
          Landscape.tropicalCoast => (
            'season-flowers',
            const Color(0xffff6f8f),
          ),
          Landscape.autumnWoodland => ('land-pumpkin', const Color(0xffee8236)),
          Landscape.mistyMarsh => ('shore-cane', const Color(0xffa8b86a)),
          Landscape.terracedHills => (
            'season-flowers',
            const Color(0xffffa8c8),
          ),
          Landscape.volcanicIsland => (
            'habitat-broad-leaf',
            const Color(0xff6fa84e),
          ),
          Landscape.tundra => ('polar-pines', const Color(0xff63a89a)),
          Landscape.desert => ('wild-cactus', const Color(0xff548357)),
          Landscape.mushroomForest => (
            'wild-mushrooms',
            const Color(0xfff79c87),
          ),
          Landscape.crystalHighlands => (
            'wild-crystal',
            const Color(0xff69ddd8),
          ),
        };
        atlas.draw(
          canvas,
          plant,
          Rect.fromLTWH(x + 2, y - 6, 8, 7),
          paint: Paint()
            ..colorFilter = ColorFilter.mode(leaves, BlendMode.srcIn),
        );
        box(3, -3, 2, 2, trim);
        box(8, -5, 1, 2, trim);
      }
    case District.civic:
      box(0, -3, 12, 3, dark);
      box(0, -3, 12, 1, trim);
      for (var dx = 1.0; dx < 12; dx += 3) {
        box(dx, -2, 2, 1, trim);
      }
      box(0, 0, 12, 1, trim);
    case District.castle:
      box(0, -2, 12, 2, dark);
      for (var dx = 0.0; dx < 12; dx += 4) {
        box(dx, -4, 3, 3, dark);
        box(dx, -4, 3, 1, trim);
      }
      box(4, -2, 4, 4, dark);
      box(5, -2, 2, 3, const Color(0xffcb473b));
      box(5, 1, 2, 1, trim);
    case District.residential:
      for (final dx in [1.0, 9.0]) {
        box(dx, -2, 2, 3, dark);
        box(dx, -2, 1, 2, trim);
      }
  }
}

// fittings follow the roof cell while it bounces, and stay out of lit panes.
void _complexTrim(
  Canvas canvas,
  SpriteAtlas atlas,
  Paint fill,
  Rect tile,
  Complex plan,
  Landscape land,
  Color roof,
  int x,
  int y,
  int height,
  double snow,
) {
  final left = tile.left, top = tile.top;
  final end = x == plan.left || x == plan.right;
  final front = y == plan.bottom;
  final centre = (plan.left + plan.right - 2 * x) * 6.0;
  final middle = centre.abs() <= 6;
  final (trim, emblem) = _regionalTrim(land);
  final dark = _shade(roof, .47);
  void box(double dx, double dy, double w, double h, Color c) {
    canvas.drawRect(Rect.fromLTWH(left + dx, top + dy, w, h), fill..color = c);
  }

  void sprite(String name, double dy, double size, Color c) {
    atlas.draw(
      canvas,
      name,
      Rect.fromLTWH(left + (12 - size) / 2, top + dy, size, size),
      paint: Paint()
        ..filterQuality = FilterQuality.none
        ..colorFilter = ColorFilter.mode(c, BlendMode.srcIn),
    );
  }

  // centre a single crest across the seam on even-width buildings.
  void crest(String name) {
    canvas.save();
    canvas.clipRect(tile, doAntiAlias: false);
    canvas.translate(centre, 0);
    box(1, 2, 10, 8, dark);
    sprite(name, 0, 11, trim);
    canvas.restore();
  }

  if ((plan.form == BuildingForm.manor || plan.form == BuildingForm.hall) &&
      plan.depth >= 4 &&
      y == plan.top + 1 &&
      !end) {
    _gable(canvas, fill, tile, roof, true, snow);
  }
  switch (plan.form) {
    case BuildingForm.corner:
      // return the gallery along the outer side of the wing.
      _rail(canvas, fill, left, tile.bottom);
      if (end) {
        final edge = x == plan.left ? 0.0 : 10.0;
        final start = y == plan.top ? 6.0 : 0.0;
        box(edge, start, 2, 10 - start, dark);
        box(edge, start, 1, 10 - start, trim);
        for (var k = start + 1; k < 9; k += 4) {
          box(edge, k, 2, 1, trim);
        }
      }
    case BuildingForm.court:
      box(0, 10, 12, 2, dark);
      box(0, 10, 12, 1, trim);
      if (end && front) {
        sprite('reading-lantern', 2, 9, dark);
        sprite('reading-lantern', 1, 9, trim);
      }
    case BuildingForm.cloister:
      box(0, 5, 12, 7, dark);
      sprite('yard-arch', 0, 12, trim);
      if (front && !end && snow < .5) {
        sprite('season-flowers', -3, 8, const Color(0xffffa798));
      }
    case BuildingForm.manor:
      if (!front) return;
      if (end) _gable(canvas, fill, tile, roof, true, snow);
      box(0, 11, 12, 1, trim);
      if (middle && !end) crest('works-bust');
    case BuildingForm.hall:
      if (!front) return;
      box(0, 10, 12, 2, dark);
      box(0, 10, 12, 1, trim);
      for (final dx in [0.0, 10.0]) {
        box(dx, 12, 2, height * 12.0, trim);
        box(dx + 1, 12, 1, height * 12.0, dark);
      }
      if (middle) {
        crest(emblem);
      } else if (end) {
        sprite('workshop-banner', 1, 10, trim);
      }
    case BuildingForm.terraces:
      box(0, 11, 12, 1, trim);
    case BuildingForm.castle:
      box(0, 10, 12, 2, dark);
      box(0, 10, 12, 1, trim);
      if (height >= 5) {
        sprite(emblem, 1, 9, trim);
      } else if (middle && front) {
        crest('workshop-banner');
      }
    case BuildingForm.canal:
      final deck = (height + 1) * 12.0;
      box(0, deck - 1, 12, 2, const Color(0xff573928));
      box(0, deck - 1, 12, 1, const Color(0xffd7a56a));
      box(1, deck - 3, 2, 4, const Color(0xff70442d));
      box(1, deck - 3, 2, 1, trim);
      if (end && front) sprite('village-wheel', 1, 10, trim);
  }
}
