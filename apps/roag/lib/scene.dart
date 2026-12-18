import 'dart:typed_data';
import 'dart:ui';

import 'detail_art.dart';
import 'details.dart';
import 'rng.dart';
import 'sprites.dart';
import 'terrain.dart';
import 'terrain_image.dart' show cellPixels;
import 'town.dart';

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
  ['wall-r04-c000', 'wall-r04-c001', 'wall-r04-c002'],
  ['wall-r04-c003', 'wall-r04-c004', 'wall-r04-c013'],
  ['wall-r01-c004', 'wall-r01-c005', 'wall-r01-c010'],
  Color(0xff3b2a1f),
  Color(0xff2a3038),
);
const brick = WallMaterial(
  ['wall-r03-c000', 'wall-r03-c001', 'wall-r03-c008', 'wall-r03-c009'],
  ['wall-r03-c003', 'wall-r03-c004', 'wall-r03-c015', 'wall-r03-c016'],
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
      // doors on ground floors that face open land to the south.
      final fronts = members.where((i) {
        final x = i % t.width, y = i ~/ t.width;
        return t.at(x, y) != Ground.shallows &&
            town.heightAt(x, y + 1) == 0 &&
            town.buildable(x, y + 1) &&
            t.at(x, y + 1) != Ground.shallows;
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
  final anchor = <int, int>{};
  final doors = <int>{};
}

/// records paths, shadows, props, buildings and details, back to front, into
/// one picture. Details in [hidden] are left out (they are being animated).
/// the settled scene: ground-level things, then one picture per cell row, so
/// moving things can be drawn between rows and pass behind buildings.
class SceneLayers {
  SceneLayers(this.base, this.rows);
  final Picture base;
  final List<Picture?> rows; // null for empty rows

  void dispose() {
    base.dispose();
    for (final r in rows) {
      r?.dispose();
    }
  }
}

/// [items] defaults to the layout's details; [alpha] fades some paths.
SceneLayers recordScene(
  Town town,
  SpriteAtlas atlas,
  Details details, {
  Iterable<Detail>? items,
  Set<int> hidden = const {},
  Map<int, double> alpha = const {},
}) {
  final t = town.terrain, layout = details.layout;
  var recorder = PictureRecorder();
  var canvas = Canvas(recorder);
  final fill = Paint();
  final sprite = Paint()..filterQuality = FilterQuality.none;
  final shown = (items ?? details.items).where((d) => !hidden.contains(d.key));
  drawGround(canvas, atlas, shown.where((d) => groundLayer(d.kind)), alpha);
  final rowItems = List.generate(t.height, (_) => <Detail>[]);
  for (final d in shown) {
    if (!groundLayer(d.kind)) rowItems[d.y].add(d);
  }

  // soft shadows cast east and a contact shadow below each front wall.
  canvas.saveLayer(null, Paint()..color = const Color(0x47000000));
  fill.color = const Color(0xff0e1a22);
  for (final e in town.storeys.entries) {
    final x = e.key % t.width, y = e.key ~/ t.width, h = e.value;
    final reach = (2 + h * 3.0).clamp(0, 18).toDouble();
    canvas.drawRect(
      Rect.fromLTWH((x + 1) * _c, y * _c + 3 - town.lift(x, y), reach, _c - 3),
      fill,
    );
    canvas.drawRect(Rect.fromLTWH(x * _c, (y + 1) * _c, _c, 2), fill);
  }
  canvas.restore();

  // props grouped by row so buildings can overlap them properly.
  final rows = List.generate(t.height, (_) => <Prop>[]);
  for (final p in t.props) {
    if (town.heightAt(p.x, p.y) == 0 && !details.clears(t.index(p.x, p.y))) {
      rows[p.y].add(p);
    }
  }
  final base = recorder.endRecording();
  final pictures = List<Picture?>.filled(t.height, null);
  for (var y = 0; y < t.height; y++) {
    final row = rows[y]..sort((a, b) => a.dy.compareTo(b.dy));
    var built = false;
    for (var x = 0; x < t.width && !built; x++) {
      built = town.heightAt(x, y) > 0;
    }
    if (row.isEmpty && !built && rowItems[y].isEmpty) continue;
    recorder = PictureRecorder();
    canvas = Canvas(recorder);
    if (row.isNotEmpty) _drawProps(canvas, atlas, row, sprite);
    for (var x = 0; x < t.width; x++) {
      final h = town.heightAt(x, y);
      if (h > 0) _drawBuilding(canvas, atlas, town, layout, x, y, h, fill);
    }
    for (final d in rowItems[y]) {
      drawDetail(canvas, atlas, town, d);
    }
    pictures[y] = recorder.endRecording();
  }
  return SceneLayers(base, pictures);
}

void _drawProps(Canvas canvas, SpriteAtlas atlas, List<Prop> row, Paint p) {
  final xf = Float32List(row.length * 4), rects = Float32List(row.length * 4);
  for (var k = 0; k < row.length; k++) {
    final prop = row[k], src = atlas[prop.sprite];
    xf
      ..[k * 4] = 1
      ..[k * 4 + 1] = 0
      ..[k * 4 + 2] = prop.x * cellPixels + prop.dx
      ..[k * 4 + 3] = prop.y * cellPixels + prop.dy;
    rects
      ..[k * 4] = src.left
      ..[k * 4 + 1] = src.top
      ..[k * 4 + 2] = src.right
      ..[k * 4 + 3] = src.bottom;
  }
  canvas.drawRawAtlas(atlas.image, xf, rects, null, null, null, p);
}

void _drawBuilding(
  Canvas canvas,
  SpriteAtlas atlas,
  Town town,
  TownLayout layout,
  int x,
  int y,
  int h,
  Paint fill,
) {
  final t = town.terrain, i = t.index(x, y), seed = t.seed;
  final lift = town.lift(x, y);
  final left = x * _c, base = (y + 1) * _c - lift; // bottom of the front wall
  final sprite = Paint()..filterQuality = FilterQuality.none;
  bool same(int nx, int ny) =>
      town.heightAt(nx, ny) == h && town.lift(nx, ny) == lift;

  // equal-height runs split into houses: roofs at most two cells deep, and
  // seams along a row wherever the hash says one house ends.
  var ys = y;
  while (same(x, ys - 1)) {
    ys--;
  }
  final segStart = ys + (y - ys) ~/ 2 * 2;
  final segEnd = same(x, segStart + 1) ? segStart + 1 : segStart;
  bool seam(int ax) => hash(seed, t.index(ax, segStart), 5) % 3 == 0;
  var hx = x;
  while (same(hx - 1, y) && !seam(hx - 1)) {
    hx--;
  }
  final house = t.index(hx, segStart);
  final westSeam = !same(x - 1, y) || seam(x - 1);
  final eastSeam = !same(x + 1, y) || seam(x);

  final m = materialFor(h);
  final wall = m.walls[hash(seed, house, 1) % m.walls.length];
  final window = m.windows[hash(seed, house, 3) % m.windows.length];
  final door = m.doors[hash(seed, house, 2) % m.doors.length];

  if (lift > 0) {
    // posts down into the water, and a deck edge.
    fill.color = const Color(0xff3b2a1f);
    canvas.drawRect(Rect.fromLTWH(left + 1, base, 2, lift + 1), fill);
    canvas.drawRect(Rect.fromLTWH(left + 9, base, 2, lift + 1), fill);
    fill.color = const Color(0xff7a5636);
    canvas.drawRect(Rect.fromLTWH(left, base, _c, 1), fill);
  }

  final hW = town.heightAt(x - 1, y), hE = town.heightAt(x + 1, y);
  for (var k = 0; k < h; k++) {
    final dst = Rect.fromLTWH(left, base - (k + 1) * _c, _c, _c);
    final String piece;
    if (k == 0 && layout.doors.contains(i)) {
      piece = door;
    } else if (hash01(seed, i, k + 10) < (k == 0 ? .35 : .6)) {
      piece = window;
    } else {
      piece = wall;
    }
    fill.color = piece == wall ? m.gap : m.glass;
    canvas.drawRect(dst, fill);
    canvas.drawImageRect(atlas.image, atlas[piece], dst, sprite);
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

  // roof: a gable whose ridge runs east-west across the house.
  final depth = (segEnd - segStart + 1) * _c, ridge = (depth * .42).round();
  final roof = roofColors[hash(seed, house, 4) % roofColors.length];
  final top = base - (h + 1) * _c;
  for (var r = 0; r < _c; r++) {
    final p = (y - segStart) * _c.toInt() + r;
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
    canvas.drawRect(Rect.fromLTWH(left, top + r, _c, 1), fill);
    // staggered joints between tiles on each course.
    final d = (p - ridge).abs();
    if (p == 0 || p == ridge || p == depth - 1 || d % 3 == 0) continue;
    fill.color = _shade(roof, p < ridge ? .62 : .84);
    for (var jx = (d ~/ 3).isEven ? 1.0 : 3.0; jx < _c; jx += 4) {
      canvas.drawRect(Rect.fromLTWH(left + jx, top + r, 1, 1), fill);
    }
  }
  // gable ends at the edges of each house.
  fill.color = _shade(roof, .5);
  if (westSeam) canvas.drawRect(Rect.fromLTWH(left, top, 1, _c), fill);
  if (eastSeam) canvas.drawRect(Rect.fromLTWH(left + _c - 1, top, 1, _c), fill);
}
