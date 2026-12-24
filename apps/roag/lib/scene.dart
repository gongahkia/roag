import 'dart:math' show max, min, pi;
import 'dart:typed_data';
import 'dart:ui';

import 'architecture.dart';
import 'boardwalks.dart';
import 'daylight.dart';
import 'detail_art.dart';
import 'details.dart';
import 'landmark_art.dart';
import 'landmarks.dart';
import 'rng.dart';
import 'seasons.dart';
import 'sprites.dart';
import 'terrain.dart';
import 'terrain_image.dart' show cellPixels;
import 'town.dart';
import 'wild_art.dart';
import 'wild_places.dart';

part 'house_art.dart';

const _c = 12.0; // cell size in world pixels, same as cellPixels

/// wall pieces per material: plain walls, windows, ground-floor doors.
class WallMaterial {
  const WallMaterial(
    this.walls,
    this.windows,
    this.doors,
    this.gap,
    this.glass,
  );
  final List<String> walls, windows, doors;
  final Color gap, glass; // fills the sprite's transparent pixels
}

const plank = WallMaterial(
  [
    'wall-r04-c000',
    'wall-r04-c001',
    'wall-r04-c002',
    'wall-r04-c005',
    'wall-r04-c006',
    'wall-r04-c007',
    'wall-r04-c010',
  ],
  [
    'wall-r04-c003',
    'wall-r04-c004',
    'wall-r04-c013',
    'wall-r04-c008',
    'wall-r04-c009',
  ],
  [
    'wall-r01-c004',
    'wall-r01-c005',
    'wall-r01-c010',
    'wall-r01-c013',
    'wall-r01-c014',
    'wall-r01-c016',
  ],
  Color(0xff3b2a1f),
  Color(0xff2a3038),
);
const brick = WallMaterial(
  [
    'wall-r03-c000',
    'wall-r03-c001',
    'wall-r03-c008',
    'wall-r03-c009',
    'wall-r03-c002',
    'wall-r03-c010',
    'wall-r03-c012',
  ],
  [
    'wall-r03-c003',
    'wall-r03-c004',
    'wall-r03-c015',
    'wall-r03-c016',
    'wall-r03-c013',
  ],
  ['wall-r03-c018'],
  Color(0xffc9b597),
  Color(0xff2a3038),
);
const stone = WallMaterial(
  ['wall-r02-c000', 'wall-r02-c001', 'wall-r02-c005'],
  ['wall-r02-c002', 'wall-r02-c003', 'wall-r02-c004'],
  ['wall-r02-c020'],
  Color(0xff55565e),
  Color(0xff2a3038),
);
const materials = [plank, brick, stone];

WallMaterial materialFor(int height) => height <= 2
    ? plank
    : height <= 4
    ? brick
    : stone;

const roofColors = [
  Color(0xffb0573c), // terracotta
  Color(0xff4f5d72), // slate
  Color(0xff5f7d4c), // moss
  Color(0xff3d7774), // teal
  Color(0xff8a5a7a), // plum
  Color(0xffb88a3e), // ochre
  Color(0xff9e3d36), // red pine
  Color(0xff375078), // blue slate
  Color(0xffdf9857), // baked clay
  Color(0xff228685), // glazed tile
  Color(0xffc34e47), // cap red
  Color(0xff458473), // forest moss
  Color(0xff7956ac), // violet slate
  Color(0xff409bad), // blue crystal
  Color(0xffb5542c), // russet
  Color(0xffc98a30), // amber
  Color(0xff84363d), // wine
  Color(0xffe0665c), // coral
  Color(0xff2f9f9a), // lagoon
  Color(0xffe3a83c), // mango
  Color(0xff5f7f56), // sedge
  Color(0xff4f7078), // peat blue
  Color(0xff8a5f4a), // bog oak
  Color(0xff3f7f72), // jade
  Color(0xff3f5686), // indigo
  Color(0xffb8442f), // vermilion
  Color(0xffb0502f), // ember
  Color(0xff7a7488), // ash
];

Color _shade(Color c, double k) => Color.from(
  alpha: 1,
  red: (c.r * k).clamp(0, 1),
  green: (c.g * k).clamp(0, 1),
  blue: (c.b * k).clamp(0, 1),
);

/// per-structure facts derived from the town each time it changes.
class TownLayout {
  TownLayout(this.town) {
    final t = town.terrain;
    reach = waterReach(town);
    for (final e in town.storeys.entries) {
      houses[e.key] = House.at(
        town,
        e.key % t.width,
        e.key ~/ t.width,
        e.value,
      );
    }
    // connected structures (4-neighbour, any height); anchor = first placed.
    for (final start in town.storeys.keys) {
      if (anchor.containsKey(start)) continue;
      final members = <int>[start];
      anchor[start] = start;
      for (var q = 0; q < members.length; q++) {
        final i = members[q], x = i % t.width, y = i ~/ t.width;
        for (final (nx, ny) in [
          (x + 1, y),
          (x - 1, y),
          (x, y + 1),
          (x, y - 1),
        ]) {
          if (town.heightAt(nx, ny) == 0) continue;
          final j = t.index(nx, ny);
          if (anchor.containsKey(j)) continue;
          anchor[j] = start;
          members.add(j);
        }
      }
      joinComplex(town, members, houses, complexes);
      // doors on ground floors that face open land to the south. One
      // standing in water may open onto water a boardwalk can reach.
      final fronts = members.where((i) {
        final x = i % t.width, y = i ~/ t.width;
        if (town.heightAt(x, y + 1) != 0 || !town.buildable(x, y + 1)) {
          return false;
        }
        if (!t.at(x, y + 1).afloat) return true;
        return t.at(x, y).afloat && reach[t.index(x, y + 1)] == 1;
      }).toList();
      if (fronts.isEmpty) continue;
      var any = false;
      for (final i in fronts) {
        if (hash(t.seed, i, 7) % 3 == 0) {
          doors.add(i);
          any = true;
        }
      }
      if (!any) {
        fronts.sort((a, b) => hash(t.seed, a, 7).compareTo(hash(t.seed, b, 7)));
        doors.add(fronts.first);
      }
    }
  }

  final Town town;
  final houses = <int, House>{};
  final complexes = <int, Complex>{};
  final districts = <int, District>{};
  final landmarks = <int, Landmark>{};
  final wheelSide = <int, int>{}; // -1 west, 0 south, 1 east
  final anchor = <int, int>{};
  final doors = <int>{};

  /// still water a boardwalk can reach (see [waterReach]).
  late final Uint8List reach;

  /// reshapes the houses around an edited cell straight away, so a new block
  /// joins its neighbours before the whole layout is worked out again. Wings,
  /// landmarks and most doors wait for that.
  void touch(int x, int y) {
    final t = town.terrain;
    for (var v = y - 3; v <= y + 3; v++) {
      for (var u = x - 3; u <= x + 3; u++) {
        if (!t.inside(u, v)) continue;
        final i = t.index(u, v), h = town.heightAt(u, v);
        if (h == 0) {
          houses.remove(i);
        } else if (!complexes.containsKey(i)) {
          houses[i] = House.at(town, u, v, h);
        }
      }
    }
    // a house on its own always has its door to the south.
    if (town.heightAt(x, y) == 1 &&
        town.heightAt(x - 1, y) == 0 &&
        town.heightAt(x + 1, y) == 0 &&
        town.heightAt(x, y - 1) == 0 &&
        town.heightAt(x, y + 1) == 0 &&
        town.buildable(x, y + 1) &&
        !t.at(x, y + 1).afloat) {
      doors.add(t.index(x, y));
    }
  }

  // keep one roof treatment across a group, even if only one cell has fittings.
  bool houseRoof(House house) {
    if (complexes.containsKey(house.origin)) return true;
    bool ordinary(int i) => landmarks[i]?.houseRoof ?? true;
    final north = house.origin, south = north + town.terrain.width;
    bool row(int i) => ordinary(i) && (!house.wide || ordinary(i + 1));
    return row(north) && (!house.deep || row(south));
  }

  bool hasBalcony(int cell) {
    final house = houses[cell];
    return town.storeys[cell] == 2 &&
        house != null &&
        (house.wide ||
            house.terraced ||
            complexes[cell]?.form == BuildingForm.corner) &&
        !landmarks.containsKey(cell);
  }
}

/// short, foot-anchored deformation of an edited cell.
class BlockMotion {
  BlockMotion(
    this.x,
    this.y,
    this.start,
    this.raising, {
    this.duration = standard,
  });
  final int x, y;
  final double start;
  final bool raising;
  final double duration;
  static const standard = .24, gentle = .5; // the first blocks of a new town

  void draw(
    Canvas canvas,
    SpriteAtlas atlas,
    Town town,
    TownLayout layout,
    double clock,
    double snow,
  ) {
    final h = town.heightAt(x, y);
    final t = ((clock - start) / duration).clamp(0.0, 1.0);
    final rest = 1 - t;
    final bounce = rest * rest * (1 - 5 * t);
    final sy = h == 0 ? 1 - t * t : 1 + (raising ? -.16 : .12) * bounce / h;
    final sx = h == 0
        ? (1 + .45 * t) * (1 - t * t)
        : 1 + (raising ? .09 : -.07) * bounce;
    final cx = (x + .5) * _c, base = (y + 1) * _c;
    canvas.save();
    canvas.translate(cx, base);
    canvas.scale(sx, sy);
    canvas.translate(-cx, -base);
    final motion = _drawBuilding(
      canvas,
      atlas,
      town,
      layout,
      x,
      y,
      h == 0 ? 1 : h,
      Paint(),
      [],
      snow,
    );
    motion?.draw(canvas, atlas, clock, town.now);
    canvas.restore();
  }
}

typedef LandmarkGlow = ({Rect glass, bool cool});

/// the settled scene: ground-level things, then one picture per cell row, so
/// moving things can be drawn between rows and pass behind buildings.
class SceneLayers {
  SceneLayers(this.base, this.rows, this.windows, this.lamps, this.occluders);
  final Picture base;
  final chimneys = <int, List<Offset>>{};
  final motion = <int, List<LandmarkMotion>>{};
  final beacons = <Beacon>[];
  final wildLights = <int, List<Offset>>{};
  Map<int, List<WildPlace>> wild = const {}; // by row, for what moves (32)
  final glows = <int, List<LandmarkGlow>>{};
  final lit = <int>{}; // building cells reflected in the water
  final List<Picture?> rows; // null for empty rows
  final List<Window> windows;
  final List<(Offset, int)> lamps; // lamp head, row
  final List<List<Rect>> occluders; // per row: what hides lights behind it
  bool cached = false; // rows and mirror belong to a [SceneCache]
  Image? mirror; // daytime reflections, flipped at the waterline
  Offset mirrorAt = Offset.zero; // where the image's top left sits
  final mirrored = <Rect>[]; // the water each reflection covers

  void dispose() {
    base.dispose();
    if (cached) return;
    mirror?.dispose();
    for (final r in rows) {
      r?.dispose();
    }
  }
}

/// a window that can light up at night.
class Window {
  Window(this.tile, this.sprite, this.row, this.key);
  final Rect tile;
  final String sprite;
  final int row, key;
}

// a fingerprint of the buildings in each row: everything [_drawBuilding] reads
// about a cell from the town and its layout, including what it asks of the
// rows beside it. 0 for a row without any. Keep the two in step.
Uint32List _rowLooks(Town town, TownLayout layout) {
  final w = town.terrain.width, out = Uint32List(town.terrain.height);
  for (final MapEntry(key: i, value: h) in town.storeys.entries) {
    final y = i ~/ w;
    // blocks added since the layout was made: drawn as they stand.
    final a = layout.houses[i] ?? House.at(town, i % w, y, h);
    final plan = layout.complexes[i];
    final look = Object.hash(
      i,
      h,
      a.origin,
      a.column * 2 + a.row,
      a.span,
      a.colour,
      a.roof,
      a.area,
      a.deep,
      a.terraced,
      layout.landmarks[i],
      layout.landmarks[i - 1], // may be open water under an aqueduct
      layout.wheelSide[i],
      layout.districts[i],
      layout.doors.contains(i),
      layout.houseRoof(a),
      plan == null
          ? null
          : Object.hash(
              plan.form,
              plan.left,
              plan.top,
              plan.width,
              plan.depth,
              // a wing carries on behind this cell's roof.
              layout.complexes.containsKey(i - w) &&
                  town.heightAt(i % w, y - 1) == h,
            ),
    );
    // summed, so the order blocks were placed in does not matter.
    out[y] = (out[y] + look) & 0x3fffffff | 0x40000000;
  }
  return out;
}

/// [items] defaults to the layout's details; [alpha] fades some paths.
SceneLayers recordScene(
  Town town,
  SpriteAtlas atlas,
  Details details, {
  Iterable<Detail>? items,
  Set<int> hidden = const {},
  Map<int, BlockMotion> moving = const {},
  Map<int, double> alpha = const {},
  PlantLook? look,
  double snow = 0,
  SceneCache? cache,
}) {
  final t = town.terrain, layout = details.layout;
  final watch = Stopwatch()..start();
  void lap(String name) {
    sceneLaps[name] = (sceneLaps[name] ?? 0) + watch.elapsedMicroseconds;
    watch
      ..reset()
      ..start();
  }

  var recorder = PictureRecorder();
  var canvas = Canvas(recorder);
  final fill = Paint();
  final sprite = Paint()..filterQuality = FilterQuality.none;
  final shown = (items ?? details.items).where((d) => !hidden.contains(d.key));
  final detailLook = look ?? PlantLook(Seasons(town.now, t.landscape), t.seed);
  final groundItems = shown.where((d) => groundLayer(d.kind)).toList();
  if (cache == null) {
    drawGround(canvas, atlas, groundItems, alpha, detailLook);
  } else {
    canvas.drawPicture(cache._groundOf(atlas, groundItems, alpha, detailLook));
  }
  lap('ground');
  // wild places the town leaves alone (32); one just built on makes way.
  final places = <int, List<WildPlace>>{};
  for (final p in details.wild) {
    if (p.cover.any((c) => town.heightAt(c.$1, c.$2) > 0)) continue;
    (places[p.y] ??= []).add(p);
  }
  final kept = {
    for (final p in places.values.expand((r) => r))
      for (final (x, y) in p.cover)
        if (p.stands(x, y)) t.index(x, y),
  };
  final rowItems = List.generate(t.height, (_) => <Detail>[]);
  for (final d in shown) {
    if (!groundLayer(d.kind) && !kept.contains(t.index(d.x, d.y))) {
      rowItems[d.y].add(d);
    }
  }

  // props grouped by row so buildings can overlap them properly.
  final rows = List.generate(t.height, (_) => <Prop>[]);
  bool occupied(int x, int y) =>
      t.inside(x, y) &&
      (town.heightAt(x, y) > 0 || details.clears(t.index(x, y)));

  for (final p in t.props) {
    if (!occupied(p.x, p.y) && !kept.contains(t.index(p.x, p.y))) {
      // double-sized caps and crystals can hide a door or a path to the north.
      final crowded =
          p.scale > 1 &&
          (occupied(p.x, p.y - 1) ||
              occupied(p.x - 1, p.y - 1) ||
              occupied(p.x + 1, p.y - 1) ||
              occupied(p.x - 1, p.y) ||
              occupied(p.x + 1, p.y));
      rows[p.y].add(crowded ? Prop(p.x, p.y, p.sprite, 0, 0) : p);
    }
  }
  // spring brings extra flowers to open meadow.
  final spring = look?.season.spring ?? 0;
  if (spring > 0 && t.landscape == Landscape.temperate) {
    for (var i = 0; i < t.ground.length; i++) {
      if (t.ground[i] != Ground.meadow || details.clears(i)) continue;
      if (kept.contains(i)) continue;
      final x = i % t.width, y = i ~/ t.width;
      if (town.heightAt(x, y) > 0) continue;
      final h = hash01(t.seed, i, 98);
      if (h >= .07 * spring) continue;
      rows[y].add(
        Prop(
          x,
          y,
          const [
            'habitat-leafy-flower',
            'habitat-violet-flower',
            'habitat-flowering-sprig',
          ][hash(t.seed, i, 101) % 3],
          (hash(t.seed, i, 99) % 7 - 3).toDouble(),
          (hash(t.seed, i, 100) % 5 - 2).toDouble(),
        ),
      );
    }
  }
  lap('props');
  final base = recorder.endRecording();
  lap('base');
  final pictures = List<Picture?>.filled(t.height, null);
  final windows = <Window>[], lamps = <(Offset, int)>[];
  final occluders = List.generate(t.height, (_) => <Rect>[]);
  final scene = SceneLayers(base, pictures, windows, lamps, occluders)
    ..wild = places;
  // rows only change with the buildings in them, the snow, the season's look and their own props and details; an edit or a growth tick
  // re-records just the rows it touched.
  final looks = _rowLooks(town, layout);
  final context = Object.hash(
    identityHashCode(town),
    identityHashCode(atlas),
    snow,
    detailLook.season.lookKey,
  );
  if (cache != null) {
    scene.cached = true;
    if (cache._context != context) cache._clear();
    cache._context = context;
  }
  for (var y = 0; y < t.height; y++) {
    final row = rows[y]..sort((a, b) => a.dy.compareTo(b.dy));
    final built = looks[y] != 0;
    final wilds = places[y] ?? const <WildPlace>[];
    if (row.isEmpty && !built && rowItems[y].isEmpty && wilds.isEmpty) {
      cache?._drop(y);
      continue;
    }
    final sig = Object.hash(
      looks[y],
      Object.hashAll([
        // a cell's props differ only in being there and in stepping aside.
        for (final p in row) Object.hash(p.x, p.dx, p.dy, p.scale),
      ]),
      Object.hashAll([
        for (final d in rowItems[y])
          Object.hash(d.key, d.sprite, d.mask, d.dx, d.dy),
      ]),
      Object.hashAll([
        for (var x = 0; x < t.width; x++)
          if (moving.containsKey(t.index(x, y))) x,
      ]),
      Object.hashAll([for (final p in wilds) p.x]),
    );
    final old = cache?._rows[y];
    if (old != null && old.sig == sig) {
      old.restore(scene, y);
      continue;
    }
    final w0 = windows.length, l0 = lamps.length, b0 = scene.beacons.length;
    // buildings are kept as images (see [SceneCache.drawRow]); the plants
    // behind and the fittings in front are cheap and stay pictures.
    Picture? wild, walls, fittings;
    if (row.isNotEmpty || wilds.isNotEmpty) {
      final c = Canvas(recorder = PictureRecorder());
      for (final p in wilds) {
        drawWildPlace(c, atlas, p, snow);
        final glow = wildGlow(p);
        if (glow != null) (scene.wildLights[y] ??= []).add(glow);
      }
      _drawProps(c, atlas, row, sprite, look, t, scene);
      wild = recorder.endRecording();
    }
    if (built) canvas = Canvas(recorder = PictureRecorder());
    for (var x = 0; x < t.width; x++) {
      final h = town.heightAt(x, y);
      if (h == 0) continue;
      final i = t.index(x, y), lift = town.lift(x, y);
      if (!moving.containsKey(i)) {
        final motion = _drawBuilding(
          canvas,
          atlas,
          town,
          layout,
          x,
          y,
          h,
          fill,
          windows,
          snow,
        );
        if (motion != null) (scene.motion[y] ??= []).add(motion);
        final kind = layout.landmarks[i];
        final base = (y + 1) * _c - lift;
        final left = x * _c, top = base - (h + 1) * _c;
        Rect light(double dx, double dy, double width, double height) =>
            Rect.fromLTWH(left + dx, top + dy, width, height);
        final glass = switch (kind) {
          Landmark.lighthouse => light(2, 7, 8, 5),
          Landmark.shop ||
          Landmark.market => Rect.fromLTWH(left + 1, base - 8, 10, 1),
          Landmark.blacksmith when h == 3 => light(4, 15, 3, 2),
          Landmark.hearthHall when h == 4 => light(4, 18, 4, 3),
          Landmark.smokehouse when h == 3 => light(3, 21, 6, 1),
          Landmark.potionBrewery when h == 3 => light(4, 18, 4, 3),
          Landmark.teaHouse when h == 1 => Rect.fromLTWH(
            left + 4,
            base - 9,
            3,
            3,
          ),
          Landmark.lanternTree => light(4, 16, 4, 5),
          Landmark.pearlTower when h == 4 => light(4, 16, 4, 4),
          Landmark.treetopLookout when h == 4 => light(4, 16, 4, 5),
          Landmark.inn when h == 2 => light(4, 16, 4, 5),
          Landmark.glowcapNursery => Rect.fromLTWH(left + 4, base - 21, 4, 2),
          Landmark.sporeTower when h == 4 => light(3, 15, 2, 2),
          Landmark.floatingShrine when h == 2 => light(5, 17, 3, 2),
          Landmark.crystalCathedral => light(5, 17, 3, 4),
          Landmark.geodeHall => Rect.fromLTWH(left + 5, base - 19, 2, 2),
          Landmark.prismTower when h == 4 => light(5, 17, 2, 3),
          Landmark.theatre => Rect.fromLTWH(left + 1, base - 13, 10, 1),
          _ => null,
        };
        if (glass != null) {
          final cool = kind?.landscape == Landscape.crystalHighlands;
          (scene.glows[y] ??= []).add((glass: glass, cool: cool));
          if (kind == Landmark.lighthouse) {
            scene.beacons.add(
              Beacon(t, glass.center, hash01(t.seed, i, 72) * 2 * pi),
            );
          }
        }
      }
      occluders[y].add(
        Rect.fromLTWH(x * _c, (y - h) * _c - lift, _c, (h + 1) * _c + lift),
      );
    }
    if (built) walls = recorder.endRecording();
    if (rowItems[y].isNotEmpty) canvas = Canvas(recorder = PictureRecorder());
    for (final d in rowItems[y]) {
      drawDetail(canvas, atlas, town, d, detailLook);
      if (d.kind == Kind.aqueduct) {
        final left = d.x * _c, top = (y - 3) * _c;
        occluders[y].addAll([
          Rect.fromLTWH(left, top, _c, 15),
          Rect.fromLTWH(left, top, 2, 4 * _c),
          Rect.fromLTWH(left + 10, top, 2, 4 * _c),
        ]);
      }
      if (d.kind == Kind.chimney) {
        (scene.chimneys[y] ??= []).add(chimneyTop(town, d));
      }
      if (d.kind == Kind.lamp) lamps.add((lampHead(d), y));
    }
    if (rowItems[y].isNotEmpty) fittings = recorder.endRecording();
    recorder = PictureRecorder();
    canvas = Canvas(recorder);
    for (final p in [wild, walls, fittings]) {
      if (p != null) canvas.drawPicture(p);
    }
    pictures[y] = recorder.endRecording();
    if (cache == null) {
      wild?.dispose();
      walls?.dispose();
      fittings?.dispose();
    } else {
      // generous bounds for baking the row into an image when zoomed out.
      var area = Rect.zero;
      void grow(Rect r) => area = area.isEmpty ? r : area.expandToInclude(r);
      for (final r in occluders[y]) {
        grow(r.inflate(4));
      }
      for (final d in rowItems[y]) {
        grow(
          Rect.fromLTRB(
            d.x * _c - 14,
            (y - 4) * _c,
            (d.x + 1) * _c + 14,
            (y + 2) * _c,
          ),
        );
      }
      for (final p in wilds) {
        grow(wildBounds(p));
      }
      for (final p in row) {
        grow(
          Rect.fromLTRB(
            p.x * _c + p.dx - 14,
            p.y * _c + p.dy - 40,
            p.x * _c + p.dx + 26,
            p.y * _c + p.dy + 14,
          ),
        );
      }
      cache._drop(y);
      cache._rows[y] = _Row(
        sig,
        _whole(area),
        pictures[y]!,
        wild,
        walls,
        fittings,
        windows.sublist(w0),
        lamps.sublist(l0),
        [...occluders[y]],
        scene.motion[y],
        scene.glows[y],
        scene.chimneys[y],
        scene.wildLights[y],
        scene.beacons.sublist(b0),
      );
    }
  }
  lap('rows');
  final reflected = _reflections(scene, town, details, moving, snow);
  final mirrorKey = Object.hash(
    context,
    Object.hashAll([
      for (final (x, y, h, depth) in reflected)
        Object.hash(x, h, depth, looks[y]),
    ]),
  );
  if (cache != null && cache._mirrorKey == mirrorKey) {
    scene.mirror = cache._mirror;
    scene.mirrorAt = cache._mirrorAt;
  } else {
    _recordMirror(scene, town, atlas, details, reflected, snow);
    if (cache != null) {
      cache._mirror?.dispose();
      cache
        .._mirror = scene.mirror
        .._mirrorAt = scene.mirrorAt
        .._mirrorKey = mirrorKey;
    }
  }
  lap('mirror');
  return scene;
}

Rect _whole(Rect r) => Rect.fromLTRB(
  r.left.floorToDouble(),
  r.top.floorToDouble(),
  r.right.ceilToDouble(),
  r.bottom.ceilToDouble(),
);

Image _bake(Picture source, Rect area, [int scale = 1]) {
  final recorder = PictureRecorder();
  Canvas(recorder)
    ..scale(scale * 1.0)
    ..translate(-area.left, -area.top)
    ..drawPicture(source);
  final picture = recorder.endRecording();
  final image = picture.toImageSync(
    area.width.toInt() * scale,
    area.height.toInt() * scale,
  );
  picture.dispose();
  return image;
}

// the lowest two storeys of each building that stands over open water,
// flipped at the waterline and clipped to the open water below: never under
// a boardwalk or bridge. Frozen lakes and shallows show none. Baked
// once into an image, so each frame draws it in one cheap call.
void _recordMirror(
  SceneLayers scene,
  Town town,
  SpriteAtlas atlas,
  Details details,
  List<(int, int, int, int)> reflected,
  double snow,
) {
  mirrorWatch.start();
  try {
    _bakeMirror(scene, town, atlas, details, reflected, snow);
  } finally {
    mirrorWatch.stop();
  }
}

/// keeps row pictures and the reflection image between recordings, so only
/// what changed is drawn again. Owns them: call [dispose] when done.
class SceneCache {
  SceneCache({this.tileBytes = 96 << 20});

  int? _context, _mirrorKey, _groundSig;
  Picture? _ground; // paths, yards and squares
  // the ground in the order it is laid: road edges, then surfaces, by row,
  // then everything else. Only the parts that changed are drawn again.
  final _groundParts = <int, (int, Picture)>{};
  Image? _groundImage;
  final _rows = <int, _Row>{};
  Image? _mirror;
  Offset _mirrorAt = Offset.zero;

  void _drop(int y) => _rows.remove(y)?.dispose();

  Picture _groundOf(
    SpriteAtlas atlas,
    List<Detail> items,
    Map<int, double> alpha,
    PlantLook look,
  ) {
    final parts = groundParts(atlas, items, alpha, look);
    final sig = Object.hashAll([
      for (final MapEntry(:key, :value) in parts.entries) ...[key, value.sig],
    ]);
    if (_ground != null && _groundSig == sig) return _ground!;
    _groundParts.removeWhere((k, old) {
      if (parts.containsKey(k)) return false;
      old.$2.dispose();
      return true;
    });
    final recorder = PictureRecorder(), canvas = Canvas(recorder);
    for (final MapEntry(:key, :value) in parts.entries) {
      var kept = _groundParts[key];
      if (kept == null || kept.$1 != value.sig) {
        kept?.$2.dispose();
        final part = PictureRecorder();
        value.draw(Canvas(part));
        kept = _groundParts[key] = (value.sig, part.endRecording());
      }
      canvas.drawPicture(kept.$2);
    }
    _ground?.dispose();
    _groundImage?.dispose();
    _groundImage = null;
    _groundSig = sig;
    return _ground = recorder.endRecording();
  }

  /// row [y] baked into an image and where to draw it, for drawing a
  /// zoomed-out view cheaply: one textured quad instead of every sprite.
  (Image, Offset)? rowImage(int y) {
    final r = _rows[y];
    if (r == null || r.area.isEmpty) return null;
    return (r.image ??= _bake(r.picture, r.area), r.area.topLeft);
  }

  // a house is dozens of small draws, so replaying a big town's every frame
  // was most of its cost. Zoomed in, buildings are drawn from tiles instead,
  // baked three times over so sprites drawn small keep every pixel.
  static const detail = 3, _tileWidth = 16 * cellPixels;
  static const _bakesPerFrame = 16;
  final int tileBytes; // roughly how much memory tiles may keep
  int _frame = 0, _bakes = 0;

  int get tilesHeld =>
      _rows.values.fold(0, (n, r) => n + r.tiles.values.nonNulls.length);

  /// starts a zoomed-in frame, and lets go of the tiles longest out of view
  /// once they take too much memory.
  void beginFrame() {
    _frame++;
    _bakes = 0;
    if (_frame % 60 != 0) return;
    final held = [
      for (final r in _rows.values)
        for (final MapEntry(:key, :value) in r.tiles.entries)
          if (value != null) (r, key, value),
    ];
    var bytes = held.fold(0, (sum, h) => sum + h.$3.bytes);
    if (bytes <= tileBytes) return;
    held.sort((a, b) => a.$3.used.compareTo(b.$3.used));
    for (final (r, k, tile) in held) {
      if (bytes <= tileBytes || tile.used >= _frame - 1) break;
      bytes -= tile.bytes;
      r.tiles.remove(k);
      tile.image.dispose();
    }
  }

  /// draws row [y] where it crosses [view], zoomed in. Only a few tiles are
  /// baked each frame; until a row has all it needs, it replays its picture.
  void drawRow(Canvas canvas, int y, Rect view) {
    final r = _rows[y];
    if (r == null) return;
    if (r.plants != null) canvas.drawPicture(r.plants!);
    if (r.walls != null) {
      final from = (view.left / _tileWidth).floor();
      final to = (view.right / _tileWidth).floor();
      var ready = true;
      for (var k = from; k <= to && ready; k++) {
        if (r.tiles.containsKey(k)) continue;
        final area = r.standing(k * _tileWidth * 1.0, _tileWidth * 1.0);
        if (area == null) {
          r.tiles[k] = null;
        } else if (_bakes < _bakesPerFrame) {
          _bakes++;
          r.tiles[k] = _Tile(_bake(r.walls!, area, detail), area);
        } else {
          ready = false;
        }
      }
      if (ready) {
        for (var k = from; k <= to; k++) {
          final tile = r.tiles[k];
          if (tile == null) continue;
          tile.used = _frame;
          canvas.drawImageRect(
            tile.image,
            Offset.zero & Size(tile.image.width * 1.0, tile.image.height * 1.0),
            tile.area,
            _tilePaint,
          );
        }
      } else {
        canvas.drawPicture(r.walls!);
      }
    }
    if (r.fittings != null) canvas.drawPicture(r.fittings!);
  }

  // hard edges, so neighbouring tiles meet without a seam.
  static final _tilePaint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  void _clear() {
    for (final r in _rows.values) {
      r.dispose();
    }
    _rows.clear();
    _mirror?.dispose();
    _mirror = null;
    _mirrorKey = null;
  }

  /// the ground layer baked into one image, for zoomed-out views.
  Image? groundImage(int width, int height) {
    if (_ground == null) return null;
    return _groundImage ??= _ground!.toImageSync(width, height);
  }

  void dispose() {
    _clear();
    _context = null;
    _ground?.dispose();
    _groundImage?.dispose();
    for (final (_, p) in _groundParts.values) {
      p.dispose();
    }
    _groundParts.clear();
    _ground = _groundImage = null;
    _groundSig = null;
  }
}

// a stretch of a row's buildings baked at [SceneCache.detail].
class _Tile {
  _Tile(this.image, this.area);
  final Image image;
  final Rect area;
  int used = 0;
  int get bytes => image.width * image.height * 4;
}

// one recorded row and everything it added to the scene.
class _Row {
  _Row(
    this.sig,
    this.area,
    this.picture,
    this.plants,
    this.walls,
    this.fittings,
    this.windows,
    this.lamps,
    this.occluders,
    this.motion,
    this.glows,
    this.chimneys,
    this.wild,
    this.beacons,
  );
  final int sig;
  final Rect area;
  final Picture picture; // the three below together
  final Picture? plants, walls, fittings;
  Image? image; // baked on first zoomed-out draw
  final tiles = <int, _Tile?>{}; // the buildings, for zoomed-in views

  void dispose() {
    picture.dispose();
    plants?.dispose();
    walls?.dispose();
    fittings?.dispose();
    image?.dispose();
    for (final t in tiles.values) {
      t?.image.dispose();
    }
  }

  final List<Window> windows;
  final List<(Offset, int)> lamps;
  final List<Rect> occluders;
  final List<LandmarkMotion>? motion;
  final List<LandmarkGlow>? glows;
  final List<Offset>? chimneys, wild;
  final List<Beacon> beacons;

  // whole-pixel bounds of the buildings between [left] and [left] + [width].
  Rect? standing(double left, double width) {
    Rect? area;
    for (final o in occluders) {
      final r = o.inflate(4);
      if (r.right > left && r.left < left + width) {
        area = area?.expandToInclude(r) ?? r;
      }
    }
    if (area == null) return null;
    return _whole(
      area.intersect(Rect.fromLTRB(left, area.top, left + width, area.bottom)),
    );
  }

  void restore(SceneLayers scene, int y) {
    scene.rows[y] = picture;
    scene.windows.addAll(windows);
    scene.lamps.addAll(lamps);
    scene.occluders[y].addAll(occluders);
    if (motion != null) scene.motion[y] = motion!;
    if (glows != null) scene.glows[y] = glows!;
    if (chimneys != null) scene.chimneys[y] = chimneys!;
    if (wild != null) scene.wildLights[y] = wild!;
    scene.beacons.addAll(beacons);
  }
}

/// dev only: time spent baking reflections, read by the profiler.
final mirrorWatch = Stopwatch();

/// dev only: microseconds spent in each stage of [recordScene].
final sceneLaps = <String, int>{};

// which settled buildings stand over open water: (x, y, storeys, how many
// cells of water below show the reflection). Notes the cells on the scene.
List<(int, int, int, int)> _reflections(
  SceneLayers scene,
  Town town,
  Details details,
  Map<int, BlockMotion> moving,
  double snow,
) {
  final t = town.terrain;
  bool open(int x, int y) {
    if (!t.inside(x, y) || town.heightAt(x, y) > 0) return false;
    final i = t.index(x, y), g = t.ground[i];
    // boardwalk and bridge planks have gaps a reflection would show through;
    // solid jetties leave the water beside them to reflect.
    if (!g.water || details.paths.containsKey(i)) return false;
    return g == Ground.deep || g == Ground.river || snow < .5;
  }

  final shown = <(int, int, int, int)>[];
  for (final i in town.storeys.keys.toList()..sort()) {
    final x = i % t.width, y = i ~/ t.width;
    if (moving.containsKey(i) || !open(x, y + 1)) continue;
    final depth = open(x, y + 2) ? 2 : 1;
    for (var k = 1; k <= depth; k++) {
      scene.mirrored.add(Rect.fromLTWH(x * _c, (y + k) * _c, _c, _c));
    }
    shown.add((x, y, town.storeys[i]!, depth));
  }
  return shown;
}

void _bakeMirror(
  SceneLayers scene,
  Town town,
  SpriteAtlas atlas,
  Details details,
  List<(int, int, int, int)> reflected,
  double snow,
) {
  if (reflected.isEmpty) return;
  final layout = details.layout;
  final bounds = scene.mirrored.reduce((a, b) => a.expandToInclude(b));
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)..translate(-bounds.left, -bounds.top);
  final fill = Paint();
  for (final (x, y, h, depth) in reflected) {
    final water = (y + 1) * _c;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(x * _c, water, _c, depth * _c));
    canvas.translate(0, 2 * water);
    canvas.scale(1, -1);
    _drawBuilding(canvas, atlas, town, layout, x, y, h, fill, [], snow);
    canvas.restore();
  }
  final picture = recorder.endRecording();
  scene.mirror = picture.toImageSync(bounds.width.ceil(), bounds.height.ceil());
  scene.mirrorAt = bounds.topLeft;
  picture.dispose();
}

/// building shadows for the sun's direction, length and strength (see
/// [Daylight.sun]), plus a contact shadow below each front wall.
///
/// [cache] keeps a picture per row, so an edit redraws one row's shadows.
Picture recordShadows(
  Town town,
  (double, double, double) sun, [
  Map<int, (int, Picture)>? cache,
]) {
  final t = town.terrain;
  final (dir, length, strength) = sun;
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  if (strength <= 0) return recorder.endRecording();
  final fill = Paint()..color = const Color(0xff0e1a22);
  canvas.saveLayer(
    null,
    Paint()..color = Color.fromRGBO(0, 0, 0, .28 * strength),
  );
  final rows = <int, List<int>>{}; // row -> cells
  for (final i in town.storeys.keys) {
    (rows[i ~/ t.width] ??= []).add(i);
  }
  void row(Canvas canvas, List<int> cells) {
    for (final i in cells) {
      final x = i % t.width, y = i ~/ t.width, h = town.storeys[i]!;
      final reach = ((2 + h * 3.0) * length * dir.abs())
          .clamp(0, 26)
          .toDouble();
      final top = y * _c + 3 - town.lift(x, y);
      canvas.drawRect(
        dir >= 0
            ? Rect.fromLTWH((x + 1) * _c, top, reach, _c - 3)
            : Rect.fromLTWH(x * _c - reach, top, reach, _c - 3),
        fill,
      );
      canvas.drawRect(Rect.fromLTWH(x * _c, (y + 1) * _c, _c, 2), fill);
    }
  }

  cache?.removeWhere((y, old) {
    if (rows.containsKey(y)) return false;
    old.$2.dispose();
    return true;
  });
  for (final MapEntry(key: y, value: cells) in rows.entries) {
    if (cache == null) {
      row(canvas, cells);
      continue;
    }
    cells.sort();
    final sig = Object.hash(
      dir,
      length,
      Object.hashAll([for (final i in cells) i * 16 + town.storeys[i]!]),
    );
    var kept = cache[y];
    if (kept == null || kept.$1 != sig) {
      kept?.$2.dispose();
      final part = PictureRecorder();
      row(Canvas(part), cells);
      kept = cache[y] = (sig, part.endRecording());
    }
    canvas.drawPicture(kept.$2);
  }
  canvas.restore();
  return recorder.endRecording();
}

/// lights from buildings, lamps and wild props at day fraction [f], row by row
/// so buildings further south hide the lights behind them. Draw it inside its
/// own layer (it erases), added (BlendMode.plus) over the darkened world.
Picture recordLights(
  SceneLayers scene,
  SpriteAtlas atlas,
  Terrain terrain,
  double f,
) {
  scene.lit.clear();
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  final byRow = <int, List<Window>>{};
  for (final w in scene.windows) {
    if (!Daylight.windowLit(terrain.seed, w.key, f)) continue;
    scene.lit.add(w.key ~/ Town.maxStoreys);
    (byRow[w.row] ??= []).add(w);
  }
  final lampRows = <int, List<Offset>>{};
  for (final (p, row) in scene.lamps) {
    (lampRows[row] ??= []).add(p);
  }
  final hide = Paint()..blendMode = BlendMode.clear;
  final pane = Paint()..color = const Color(0xffffc86a);
  final glassLight = Paint()
    ..color = switch (terrain.landscape) {
      Landscape.crystalHighlands => const Color(0xff81ebff),
      Landscape.mushroomForest => const Color(0xffff9e45),
      Landscape.volcanicIsland => const Color(0xffff9a4a),
      _ => pane.color,
    };
  final frame = Paint()
    ..blendMode = BlendMode.dstOut
    ..filterQuality = FilterQuality.none;
  for (var y = 0; y < scene.occluders.length; y++) {
    for (final c in scene.wildLights[y] ?? const <Offset>[]) {
      final glow = terrain.landscape == Landscape.mushroomForest
          ? const Color(0x9cff9752)
          : terrain.landscape == Landscape.volcanicIsland
          ? const Color(0xb0ff6a30)
          : const Color(0xad50eaff);
      canvas.drawCircle(
        c,
        14,
        Paint()
          ..shader = Gradient.radial(c, 14, [glow, glow.withValues(alpha: 0)]),
      );
    }
    for (final r in scene.occluders[y]) {
      canvas.drawRect(r, hide);
    }
    for (final p in lampRows[y] ?? const <Offset>[]) {
      canvas.drawCircle(
        p.translate(0, 8),
        20,
        Paint()
          ..shader = Gradient.radial(
            p.translate(0, 8),
            20,
            terrain.landscape == Landscape.crystalHighlands
                ? const [Color(0x665ecbff), Color(0x005ecbff)]
                : const [Color(0x66ffb050), Color(0x00ffb050)],
          ),
      );
      canvas.drawRect(
        Rect.fromCenter(center: p, width: 3, height: 3),
        glassLight,
      );
    }
    for (final (:glass, :cool) in scene.glows[y] ?? const <LandmarkGlow>[]) {
      final c = glass.center;
      scene.lit.add(terrain.index(c.dx ~/ _c, y));
      canvas.drawCircle(
        c,
        16,
        Paint()
          ..shader = Gradient.radial(
            c,
            16,
            cool
                ? const [Color(0x955ecbff), Color(0x005ecbff)]
                : const [Color(0x99ffa844), Color(0x00ffa844)],
          ),
      );
      canvas.drawRect(glass, cool ? glassLight : pane);
    }
    for (final w in byRow[y] ?? const <Window>[]) {
      final c = w.tile.center;
      canvas.drawCircle(
        c,
        11,
        Paint()
          ..shader = Gradient.radial(c, 11, const [
            Color(0x40ffb050),
            Color(0x00ffb050),
          ]),
      );
      // glass glows inside the frame; the frame itself stays dark.
      canvas.drawRect(w.tile.deflate(2.5), glassLight);
      canvas.drawImageRect(atlas.image, atlas[w.sprite], w.tile, frame);
    }
  }
  return recorder.endRecording();
}

final _stem = Paint()
  ..filterQuality = FilterQuality.none
  ..colorFilter = const ColorFilter.mode(Color(0xffffe2ad), BlendMode.srcIn);
final _gleam = Paint()
  ..filterQuality = FilterQuality.none
  ..colorFilter = const ColorFilter.mode(Color(0xb5f6ffff), BlendMode.srcIn);
final _facet = Paint()
  ..filterQuality = FilterQuality.none
  ..colorFilter = const ColorFilter.mode(Color(0xff504485), BlendMode.srcIn);

// one batched draw per paint, so seasonal colours cost little.
void _drawProps(
  Canvas canvas,
  SpriteAtlas atlas,
  List<Prop> row,
  Paint plain,
  PlantLook? look,
  Terrain terrain,
  SceneLayers scene,
) {
  final groups = <Paint, List<(Prop, String)>>{};
  final accents = <Paint, List<(Prop, String)>>{};
  for (final p in row) {
    final seen = look == null
        ? (p.sprite, plain)
        : look(
            p.sprite,
            (p.y * terrain.width + p.x) * 4 + (p.dx * 7).round() % 4,
          );
    if (seen == null) continue;
    (groups[seen.$2] ??= []).add((p, seen.$1));
    if (seen.$1 == 'mushroom' &&
        terrain.landscape == Landscape.mushroomForest) {
      (accents[_stem] ??= []).add((p, 'mushroom'));
    } else if (seen.$1 == 'wild-crystal') {
      (accents[_gleam] ??= []).add((p, 'wild-crystal'));
      (accents[_facet] ??= []).add((p, 'wild-crystal-edge'));
    }
    if (p.scale > 1) {
      (scene.wildLights[p.y] ??= []).add(
        Offset(p.x * _c + p.dx + 6, p.y * _c + p.dy - 3),
      );
    }
  }
  groups.addAll(accents);
  for (final e in groups.entries) {
    final list = e.value;
    // tint the stalk or the sunward facet without moving the sprite.
    final top = e.key == _stem ? 6 : 0;
    final left = e.key == _gleam ? 4 : 0;
    final xf = Float32List(list.length * 4);
    final rects = Float32List(list.length * 4);
    for (var k = 0; k < list.length; k++) {
      final (prop, name) = list[k];
      final src = atlas[name];
      final extra = (prop.scale - 1) * cellPixels;
      xf
        ..[k * 4] = prop.scale
        ..[k * 4 + 1] = 0
        ..[k * 4 + 2] =
            prop.x * cellPixels + prop.dx - extra / 2 + left * prop.scale
        ..[k * 4 + 3] =
            prop.y * cellPixels + prop.dy - extra + top * prop.scale;
      rects
        ..[k * 4] = src.left + left
        ..[k * 4 + 1] = src.top + top
        ..[k * 4 + 2] = e.key == _gleam ? src.left + 6 : src.right
        ..[k * 4 + 3] = src.bottom;
    }
    canvas.drawRawAtlas(atlas.image, xf, rects, null, null, null, e.key);
  }
}

// the one- and two-cell roofs repeat across the map. Bake their tile
// courses once and keep the seams and snow specific to each building.
final _roofs = _roofSheet();

Image _roofSheet() {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder), fill = Paint();
  for (final (i, roof) in roofColors.indexed) {
    final left = i * _c;
    for (final depth in [_c, 2 * _c]) {
      final top = depth - _c, ridge = (depth * .42).round();
      for (var p = 0; p < depth; p++) {
        Color c;
        if (p == ridge) {
          c = _shade(roof, 1.22);
        } else if (p < ridge) {
          c = _shade(roof, (ridge - p) % 3 == 0 ? .64 : .74);
        } else {
          c = _shade(roof, (p - ridge) % 3 == 0 ? .86 : 1);
        }
        if (p == 0) c = _shade(roof, .5);
        if (p == depth - 1) c = const Color(0xff1b1716);
        fill.color = c;
        canvas.drawRect(Rect.fromLTWH(left, top + p, _c, 1), fill);
        // staggered joints between tiles on each course.
        final d = (p - ridge).abs();
        if (p == 0 || p == ridge || p == depth - 1 || d % 3 == 0) continue;
        fill.color = _shade(roof, p < ridge ? .62 : .84);
        for (var jx = (d ~/ 3).isEven ? 1.0 : 3.0; jx < _c; jx += 4) {
          canvas.drawRect(Rect.fromLTWH(left + jx, top + p, 1, 1), fill);
        }
      }
    }
  }
  final picture = recorder.endRecording();
  final image = picture.toImageSync(
    roofColors.length * cellPixels,
    3 * cellPixels,
  );
  picture.dispose();
  return image;
}

LandmarkMotion? _drawBuilding(
  Canvas canvas,
  SpriteAtlas atlas,
  Town town,
  TownLayout layout,
  int x,
  int y,
  int h,
  Paint fill,
  List<Window> windows,
  double snow,
) {
  final t = town.terrain, i = t.index(x, y), seed = t.seed;
  final lift = town.lift(x, y);
  final left = x * _c, base = (y + 1) * _c - lift; // bottom of the front wall
  final sprite = Paint()..filterQuality = FilterQuality.none;
  // the last block still shrinks away after it has left the layout.
  final house = layout.houses[i] ?? House.at(town, x, y, h);
  final plan = layout.complexes[i];
  final westSeam = house.column == 0;
  final special = town.storeys.containsKey(i) ? layout.landmarks[i] : null;
  final landscape = town.terrain.landscape;
  final m = switch (landscape) {
    _ when special?.masonry == true => stone,
    Landscape.mushroomForest => h <= 4 ? plank : brick,
    Landscape.crystalHighlands => stone,
    Landscape.autumnWoodland => h <= 4 ? plank : brick,
    Landscape.tropicalCoast => h <= 3 ? plank : stone,
    Landscape.mistyMarsh => h <= 4 ? plank : brick,
    Landscape.terracedHills => h <= 5 ? plank : stone,
    Landscape.volcanicIsland => stone,
    Landscape.tundra => h <= 2 ? plank : stone,
    Landscape.desert => h <= 3 ? brick : stone,
    Landscape.temperate => switch (house.area) {
      Neighbourhood.coast when h <= 3 => plank,
      Neighbourhood.centre when h <= 2 => brick,
      _ => materialFor(h),
    },
  };
  if (landscape == Landscape.mushroomForest) {
    sprite.colorFilter = ColorFilter.mode(
      m == plank ? const Color(0x96c66f55) : const Color(0x99874b61),
      BlendMode.srcATop,
    );
  } else if (landscape == Landscape.crystalHighlands) {
    sprite.colorFilter = const ColorFilter.mode(
      Color(0xc5c6c4f2),
      BlendMode.srcATop,
    );
  } else if (landscape == Landscape.tropicalCoast) {
    sprite.colorFilter = ColorFilter.mode(
      m == plank ? const Color(0xb0ecd3a0) : const Color(0xc0f3e8d2),
      BlendMode.srcATop,
    );
  } else if (landscape == Landscape.mistyMarsh) {
    sprite.colorFilter = ColorFilter.mode(
      m == plank ? const Color(0x9c8a8468) : const Color(0x906f7464),
      BlendMode.srcATop,
    );
  } else if (landscape == Landscape.terracedHills) {
    sprite.colorFilter = const ColorFilter.mode(
      Color(0xb8ead9bc),
      BlendMode.srcATop,
    );
  } else if (landscape == Landscape.volcanicIsland) {
    sprite.colorFilter = const ColorFilter.mode(
      Color(0xb0645d6c),
      BlendMode.srcATop,
    );
  } else if (landscape == Landscape.autumnWoodland) {
    sprite.colorFilter = ColorFilter.mode(
      m == plank ? const Color(0x80b0713f) : const Color(0x808a4a34),
      BlendMode.srcATop,
    );
  } else if (landscape == Landscape.desert) {
    sprite.colorFilter = ColorFilter.mode(
      m == brick ? const Color(0xbff8ca8b) : const Color(0xcee7ae78),
      BlendMode.srcATop,
    );
  } else if (landscape == Landscape.tundra) {
    sprite.colorFilter = ColorFilter.mode(
      m == plank ? const Color(0x82628591) : const Color(0x9c91a8ba),
      BlendMode.srcATop,
    );
  } else if (m == plank && house.area == Neighbourhood.coast) {
    sprite.colorFilter = const ColorFilter.mode(
      Color(0x49799b9a),
      BlendMode.srcATop,
    );
  } else if (m == brick) {
    sprite.colorFilter = const ColorFilter.mode(
      Color(0x6657463b),
      BlendMode.srcATop,
    );
  }
  // the block's shape picks more of its look: a terrace shares one front
  // along its run, a pair shares a double door, a lone cottage gets
  // shutters, a lone tower arched windows, and tall houses an attic light.
  bool level(int u) => town.heightAt(u, y) == h && town.lift(u, y) == lift;
  var run = x;
  if (house.terraced) {
    while (level(run - 1)) {
      run--;
    }
  }
  final id = house.terraced ? t.index(run, y) : house.origin;
  final alone =
      !house.wide &&
      !house.terraced &&
      !house.deep &&
      town.heightAt(x - 1, y) == 0 &&
      town.heightAt(x + 1, y) == 0;
  final wall = m.walls[hash(seed, id, 1) % m.walls.length];
  final frontage = special?.frontage.isNotEmpty ?? false;
  final style = special == null || frontage || plan != null ? landscape : null;
  final window = switch (style) {
    Landscape.tundra => m == plank ? 'wall-r04-c004' : 'wall-r02-c003',
    Landscape.desert => 'wall-r03-c016',
    Landscape.mushroomForest => 'wall-r04-c013',
    Landscape.crystalHighlands => 'wall-r02-c004',
    _ when alone && h >= 4 && m == brick => 'wall-r03-c014',
    _ when alone && h <= 2 && m == plank => 'wall-r04-c009',
    _ => m.windows[hash(seed, id, 3) % m.windows.length],
  };
  // a tall house's top storey gets an attic light where it has a window.
  final attic = style == Landscape.temperate && special == null && h >= 3
      ? switch (m) {
          plank => 'wall-r04-c014',
          brick => 'wall-r03-c017',
          _ => null,
        }
      : null;
  final door = switch (style) {
    Landscape.desert => 'wall-r03-c018',
    Landscape.mushroomForest => 'wall-r04-c015',
    _ when house.wide && m == plank && special == null => 'wall-r01-c015',
    // neighbours in a terrace alternate between two doors.
    _ when house.terraced =>
      m.doors[(hash(seed, id, 2) + (x - run)) % m.doors.length],
    _ => m.doors[hash(seed, id, 2) % m.doors.length],
  };
  final district = layout.districts[i];
  // keep the regional palette and bias neighbouring roofs towards two hues.
  final hue = switch (district) {
    District.harbour => house.colour.isEven ? 3 : 1,
    District.market => house.colour.isEven ? 0 : 5,
    District.craft => house.colour.isEven ? 1 : 0,
    District.garden => house.colour.isEven ? 2 : 5,
    District.civic => house.colour.isEven ? 4 : 3,
    District.castle => house.colour.isEven ? 1 : 4,
    _ => house.colour,
  };
  final colour = switch (special) {
    Landmark.farmhouse => 5,
    Landmark.watermill => 0,
    Landmark.market => 0,
    Landmark.warehouse => 1,
    _ => switch (landscape) {
      Landscape.mushroomForest => const [10, 11, 11, 4, 10, 5][hue],
      Landscape.crystalHighlands => const [12, 13, 7, 13, 12, 7][hue],
      Landscape.tundra => const [6, 7, 1, 7, 6, 3][hue],
      Landscape.desert => const [8, 9, 0, 9, 5, 8][hue],
      Landscape.tropicalCoast => const [17, 18, 2, 18, 17, 19][hue],
      Landscape.autumnWoodland => const [14, 16, 2, 15, 16, 15][hue],
      Landscape.mistyMarsh => const [22, 21, 20, 21, 4, 20][hue],
      Landscape.terracedHills => const [25, 24, 23, 24, 25, 23][hue],
      Landscape.volcanicIsland => const [26, 27, 11, 27, 26, 26][hue],
      Landscape.temperate => hue,
    },
  };
  final roof = roofColors[colour];
  final glass = style == Landscape.mushroomForest
      ? const Color(0xffefab57)
      : m.glass;

  if (lift > 0 && t.at(x, y) == Ground.shallows) {
    // posts down into the water, and a deck edge.
    fill.color = const Color(0xff3b2a1f);
    canvas.drawRect(Rect.fromLTWH(left + 1, base, 2, lift + 1), fill);
    canvas.drawRect(Rect.fromLTWH(left + 9, base, 2, lift + 1), fill);
    fill.color = const Color(0xff7a5636);
    canvas.drawRect(Rect.fromLTWH(left, base, _c, 1), fill);
  } else if (lift > 0) {
    // a stone foundation out of deep water: the bottom courses of a stone
    // wall, a darker wet band at the waterline and a little foam.
    final src = atlas[stone.walls[hash(seed, i, 64) % stone.walls.length]];
    final rise = lift + 1;
    fill.color = stone.gap;
    canvas.drawRect(Rect.fromLTWH(left, base, _c, rise), fill);
    canvas.drawImageRect(
      atlas.image,
      Rect.fromLTWH(src.left, src.bottom - rise, src.width, rise),
      Rect.fromLTWH(left, base, _c, rise),
      Paint()..filterQuality = FilterQuality.none,
    );
    fill.color = const Color(0x59101820);
    canvas.drawRect(Rect.fromLTWH(left, base + rise - 2, _c, 2), fill);
    fill.color = const Color(0x40ffffff);
    canvas.drawRect(Rect.fromLTWH(left, base, _c, 1), fill);
    fill.color = const Color(0x8ce8f4f8);
    final foam = hash(seed, i, 65);
    for (var k = 0; k < 3; k++) {
      canvas.drawRect(
        Rect.fromLTWH(left + (foam >> (k * 4)) % 11, base + rise, 2, 1),
        fill,
      );
    }
  }

  final hW = town.heightAt(x - 1, y), hE = town.heightAt(x + 1, y);
  for (var k = 0; k < h; k++) {
    final dst = Rect.fromLTWH(left, base - (k + 1) * _c, _c, _c);
    final balcony = k == 1 && layout.hasBalcony(i);
    final String piece;
    final covered = special?.covered(k, h) ?? false;
    if (covered) {
      piece = wall;
    } else if (k == 0 && layout.doors.contains(i)) {
      piece = door;
      windows.add(Window(dst, door, y, i * Town.maxStoreys));
    } else if (balcony ||
        k == 0 && (frontage || house.wide || house.terraced) ||
        hash01(seed, i, k + 10) < (k == 0 ? .35 : .6)) {
      piece = attic != null && k == h - 1 && !balcony ? attic : window;
      windows.add(Window(dst, piece, y, i * Town.maxStoreys + k));
    } else {
      piece = wall;
    }
    fill.color = piece != wall
        ? glass
        : landscape == Landscape.desert
        ? const Color(0xff996040)
        : m.gap;
    canvas.drawRect(dst, fill);
    canvas.drawImageRect(atlas.image, atlas[piece], dst, sprite);
    if (style != null && !covered) {
      _front(
        canvas,
        fill,
        dst,
        landscape,
        roof,
        door: piece == door,
        window: piece == window || piece == attic,
        ground: k == 0,
      );
    }
    if (piece == window && special == null) {
      if (balcony) {
        _rail(canvas, fill, left, dst.bottom);
      } else if (landscape == Landscape.temperate &&
          (k == 0 || hash(seed, i, k, 50) % 4 == 0)) {
        fill.color = _shade(roof, .72);
        for (final dx in [1, 9]) {
          canvas.drawRect(Rect.fromLTWH(left + dx, dst.top + 3, 2, 6), fill);
        }
        if (snow < .5 && hash(seed, i, k, 51).isEven) {
          fill.color = const Color(0xff613929);
          canvas.drawRect(Rect.fromLTWH(left + 3, dst.top + 10, 6, 2), fill);
          atlas.draw(
            canvas,
            'season-flowers',
            Rect.fromLTWH(left + 2, dst.top + 6, 8, 5),
            paint: _flowers,
          );
        }
      }
    }
    // crisp outlines at open air and between houses.
    fill.color = const Color(0xff1b1716);
    if (hW <= k || westSeam) {
      canvas.drawRect(Rect.fromLTWH(left, dst.top, 1, _c), fill);
    }
    if (hE <= k) {
      canvas.drawRect(Rect.fromLTWH(left + _c - 1, dst.top, 1, _c), fill);
    }
  }
  // eave shadow along the top of the wall.
  fill.color = const Color(0x55000000);
  canvas.drawRect(Rect.fromLTWH(left, base - h * _c, _c, 2), fill);

  final top = base - (h + 1) * _c;
  final dst = Rect.fromLTWH(left, top, _c, _c);
  LandmarkMotion motion([Offset? origin]) => LandmarkMotion(
    special!,
    origin ?? dst.topLeft,
    h,
    hash01(seed, i, 71) * 2 * pi,
  );
  final west = house.wide
      ? house.column == 0
      : x == 0 || layout.landmarks[i - 1] != special;
  void trim(Complex plan) => _complexTrim(
    canvas,
    atlas,
    fill,
    dst,
    plan,
    landscape,
    roof,
    x,
    y,
    h,
    snow,
  );
  if (special != null && special.customRoof) {
    drawLandmark(canvas, atlas, special, dst, h, roof, snow, west: west);
    if (plan != null && special == Landmark.castle) trim(plan);
    return switch (special) {
      Landmark.windmill || Landmark.clock || Landmark.watchtower => motion(),
      Landmark.castle when h >= 5 => motion(),
      Landmark.townHall when west && h == 4 => motion(),
      Landmark.clockworkWorkshop ||
      Landmark.sporeTower ||
      Landmark.prismTower when h == 4 => motion(),
      Landmark.floatingShrine when h == 2 => motion(),
      _ => null,
    };
  }
  // a wing behind the slope needs a solid join under its clipped corners.
  if (plan != null &&
      house.row == 0 &&
      layout.complexes.containsKey(i - t.width) &&
      town.heightAt(x, y - 1) == h &&
      town.lift(x, y - 1) == lift) {
    canvas.drawRect(dst, fill..color = _shade(roof, .72));
  }
  final ordinary = layout.houseRoof(house);
  final profile = frontage && house.roof == Roof.garden
      ? Roof.ridge
      : house.roof;
  if (ordinary && profile != Roof.garden && landscape != Landscape.temperate) {
    _regionalRoof(canvas, atlas, fill, dst, house, landscape, roof, snow);
  } else {
    _tiledRoof(
      canvas,
      atlas,
      fill,
      dst,
      house,
      t,
      colour,
      snow,
      i,
      ordinary ? profile : null,
    );
  }
  if (plan != null) {
    trim(plan);
  } else if (district != null &&
      special == null &&
      profile != Roof.garden &&
      (!house.deep || house.row == 1)) {
    _districtEaves(canvas, atlas, fill, dst, district, landscape, roof, snow);
  }
  if (special != null) {
    drawLandmark(canvas, atlas, special, dst, h, roof, snow, west: west);
    if (special == Landmark.schoolhouse && west) return motion();
  }
  if (special == Landmark.watermill) {
    final side = layout.wheelSide[i]!;
    return motion(Offset(left + 6 + side * 9, base + (side == 0 ? 2 : -5)));
  }
  return special == Landmark.shop ? motion() : null;
}

void _tiledRoof(
  Canvas canvas,
  SpriteAtlas atlas,
  Paint fill,
  Rect dst,
  House house,
  Terrain terrain,
  int colour,
  double snow,
  int i,
  Roof? houseProfile,
) {
  final profile = houseProfile ?? Roof.ridge;
  final seed = terrain.seed, landscape = terrain.landscape;
  final left = dst.left, top = dst.top, id = house.origin;
  final westSeam = house.column == 0, eastSeam = house.column == house.span - 1;
  final depth = house.deep ? 2 * _c : _c, ridge = (depth * .42).round();
  final strip = (house.deep ? 1 + house.row : 0) * _c;
  final roof = roofColors[colour];
  final taper =
      houseProfile != null && profile != Roof.garden && house.row == 0;
  if (taper) {
    final slope = Path();
    for (var k = 0; k < 4; k++) {
      final inset = 3.0 - k;
      slope.addRect(
        Rect.fromLTRB(
          left + (westSeam ? inset : 0),
          top + k,
          dst.right - (eastSeam ? inset : 0),
          k == 3 ? dst.bottom : top + k + 1,
        ),
      );
    }
    canvas.save();
    canvas.clipPath(slope, doAntiAlias: false);
  }
  if (profile == Roof.garden) {
    fill.color = const Color(0xff997458);
    canvas.drawRect(dst, fill);
    fill.color = const Color(0xff604732);
    for (var r = 0; r < 12; r += 3) {
      canvas.drawRect(Rect.fromLTWH(left, top + r, _c, 1), fill);
    }
  } else {
    canvas.drawImageRect(
      _roofs,
      Rect.fromLTWH(colour * _c, strip, _c, _c),
      dst,
      Paint(),
    );
  }
  // snow settles on the roof, more on the back slope, never on the eave.
  if (snow > 0) {
    for (var r = 0; r < _c; r++) {
      final p = house.row * cellPixels + r;
      if (p == depth - 1) continue;
      final cover = snow * (p <= ridge ? 1.3 : .9);
      if (hash01(seed, id, 200 + p) >= cover) continue;
      fill.color = p < ridge
          ? const Color(0xffd6e0ea)
          : const Color(0xffeef3f6);
      final gap = hash(seed, i, 220 + r) % 2.0;
      final start = westSeam ? gap : 0.0, end = eastSeam ? gap : 0.0;
      canvas.drawRect(
        Rect.fromLTWH(left + start, top + r, _c - start - end, 1),
        fill,
      );
    }
  }
  switch (profile) {
    case Roof.ridge:
      break;
    case Roof.hip:
      // each corner slopes in to a short central ridge.
      final east = house.column == 1;
      for (var r = 0; r < 12; r++) {
        final p = house.row * cellPixels + r;
        if (p == 23) continue;
        final w = (p <= ridge ? p : (23 - p) * ridge / (23 - ridge))
            .roundToDouble();
        if (w == 0) continue;
        fill.color = east ? const Color(0x580e1a22) : const Color(0x38fff0bd);
        canvas.drawRect(
          Rect.fromLTWH(east ? dst.right - w : left, top + r, w, 1),
          fill,
        );
        fill.color = snow > .5 ? const Color(0xffc2cfda) : _shade(roof, 1.25);
        canvas.drawRect(
          Rect.fromLTWH(east ? dst.right - w : left + w - 1, top + r, 1, 1),
          fill,
        );
      }
    case Roof.gable || Roof.dormer:
      _gable(canvas, fill, dst, roof, house.roof == Roof.dormer, snow);
    case Roof.garden:
      final plant = switch (landscape) {
        Landscape.mushroomForest => 'mushroom',
        Landscape.crystalHighlands => 'wild-crystal',
        Landscape.desert => 'wild-cactus',
        Landscape.tundra => 'polar-pines',
        Landscape.tropicalCoast => 'habitat-broad-leaf',
        Landscape.volcanicIsland => 'habitat-broad-leaf',
        Landscape.mistyMarsh => 'shore-cane',
        Landscape.temperate ||
        Landscape.autumnWoodland ||
        Landscape.terracedHills =>
          snow > .5 ? 'oak-winter' : 'habitat-rounded-shrub',
      };
      atlas.draw(canvas, plant, Rect.fromLTWH(left, top, 8, 9));
      if (snow < .5) {
        atlas.draw(
          canvas,
          'flower-pot',
          Rect.fromLTWH(left + 6, top + 2, 6, 7),
        );
      }
      _rail(canvas, fill, left, dst.bottom);
  }
  // gable ends at the edges of each house.
  fill.color = _shade(roof, .5);
  if (westSeam) canvas.drawRect(Rect.fromLTWH(left, top, 1, _c), fill);
  if (eastSeam) canvas.drawRect(Rect.fromLTWH(left + _c - 1, top, 1, _c), fill);
  if (taper) canvas.restore();
}

final _flowers = Paint()
  ..filterQuality = FilterQuality.none
  ..colorFilter = const ColorFilter.mode(Color(0xffffb280), BlendMode.srcIn);

void _rail(Canvas c, Paint p, double x, double bottom) {
  p.color = const Color(0x880e1a22);
  c.drawRect(Rect.fromLTWH(x, bottom - 4, 12, 5), p);
  p.color = const Color(0xff322722);
  c.drawRect(Rect.fromLTWH(x, bottom - 1, 12, 1), p);
  p.color = const Color(0xffb58a58);
  for (var dx = 1; dx <= 10; dx += 3) {
    c.drawRect(Rect.fromLTWH(x + dx, bottom - 4, 1, 3), p);
  }
  p.color = const Color(0xffecc893);
  c.drawRect(Rect.fromLTWH(x, bottom - 4, 12, 1), p);
  p.color = const Color(0x770e1a22);
  c.drawRect(Rect.fromLTWH(x, bottom - 3, 12, 1), p);
}

void _gable(
  Canvas c,
  Paint p,
  Rect tile,
  Color roof,
  bool dormer,
  double snow,
) {
  final x = tile.center.dx, y = tile.bottom - (dormer ? 2 : 1);
  final width = dormer ? 3 : 5;
  final edge = snow > .5 ? const Color(0xffeef3f6) : _shade(roof, 1.28);
  final shadow = _shade(roof, .45);
  for (var dx = width - 1; dx >= 0; dx--) {
    final h = (width - dx) * (dormer ? 1.0 : 1.5) + 2;
    final top = (y - h).floorToDouble();
    p.color = const Color(0xffc59b6c);
    c.drawRect(Rect.fromLTRB(x - dx - 1, top, x + dx + 1, y), p);
    p.color = shadow;
    c.drawRect(Rect.fromLTWH(x - dx - 1, top, 2.0 * dx + 2, 2), p);
    p.color = edge;
    c.drawRect(Rect.fromLTWH(x - dx - 1, top, 2.0 * dx + 2, 1), p);
  }
  p.color = const Color(0xff302a28);
  c.drawRect(Rect.fromLTWH(x - width, y - 1, width * 2.0, 1), p);
  c.drawRect(Rect.fromLTWH(x - 1, y - 4, 2, 3), p);
}
