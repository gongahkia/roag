import 'dart:math' as math;

import 'details.dart';
import 'rng.dart';
import 'terrain.dart';

// what kind of spot a wild place looks for.
enum _Spot { open, high, wet, sea }

/// rare things out in the empty land (32): three for each landscape. [wide]
/// and [deep] are the cells one stands on; [tall] is how many rows it covers.
enum WildKind {
  mossyRuin(Landscape.temperate, 4, 2, 3, _Spot.open),
  standingStones(Landscape.temperate, 4, 2, 3, _Spot.open),
  barrow(Landscape.temperate, 4, 2, 2, _Spot.high),
  frozenFall(Landscape.tundra, 4, 2, 4, _Spot.high),
  iceCave(Landscape.tundra, 4, 2, 3, _Spot.high),
  whaleBones(Landscape.tundra, 4, 1, 2, _Spot.open),
  buriedStatue(Landscape.desert, 3, 2, 3, _Spot.open),
  rockArch(Landscape.desert, 4, 1, 3, _Spot.high),
  brokenColumns(Landscape.desert, 4, 2, 3, _Spot.open),
  hollowStump(Landscape.mushroomForest, 3, 2, 3, _Spot.open),
  mushroomRing(Landscape.mushroomForest, 4, 3, 3, _Spot.open),
  fallenLog(Landscape.mushroomForest, 4, 1, 2, _Spot.open),
  geodeCave(Landscape.crystalHighlands, 4, 2, 3, _Spot.high),
  floatingStones(Landscape.crystalHighlands, 3, 2, 4, _Spot.open),
  crystalSpire(Landscape.crystalHighlands, 3, 1, 4, _Spot.high),
  ancientOak(Landscape.autumnWoodland, 4, 2, 4, _Spot.open),
  forgottenWell(Landscape.autumnWoodland, 3, 2, 2, _Spot.open),
  lostGate(Landscape.autumnWoodland, 4, 1, 2, _Spot.open),
  seaArch(Landscape.tropicalCoast, 4, 1, 3, _Spot.sea),
  wreck(Landscape.tropicalCoast, 4, 1, 3, _Spot.sea),
  rockPools(Landscape.tropicalCoast, 4, 2, 2, _Spot.open),
  sunkenTower(Landscape.mistyMarsh, 2, 2, 4, _Spot.wet),
  greatWillow(Landscape.mistyMarsh, 4, 2, 4, _Spot.wet),
  lostPunt(Landscape.mistyMarsh, 3, 1, 1, _Spot.wet),
  waterfall(Landscape.terracedHills, 4, 2, 4, _Spot.high),
  hillsideShrine(Landscape.terracedHills, 3, 2, 3, _Spot.high),
  bambooGrove(Landscape.terracedHills, 4, 2, 3, _Spot.open),
  lavaTube(Landscape.volcanicIsland, 4, 2, 3, _Spot.high),
  rockPillars(Landscape.volcanicIsland, 4, 1, 4, _Spot.high),
  mineralPools(Landscape.volcanicIsland, 4, 2, 2, _Spot.open);

  const WildKind(this.landscape, this.wide, this.deep, this.tall, this._spot);
  final Landscape landscape;
  final int wide, deep, tall;
  final _Spot _spot;
}

/// one wild place. [x] is its west cell and [y] the row its base stands on.
class WildPlace {
  const WildPlace(this.kind, this.x, this.y, this.look);
  final WildKind kind;
  final int x, y, look; // look: a hash that varies the art

  bool stands(int cx, int cy) =>
      cx >= x && cx < x + kind.wide && cy <= y && cy > y - kind.deep;

  /// the cells it stands on or hides. Anything of the town's here makes it
  /// give way.
  Iterable<(int, int)> get cover sync* {
    final rows = kind.tall > kind.deep ? kind.tall : kind.deep;
    for (var cy = y - rows + 1; cy <= y; cy++) {
      for (var cx = x; cx < x + kind.wide; cx++) {
        yield (cx, cy);
      }
    }
  }
}

final _found = Expando<List<WildPlace>>();

/// every wild place the land itself holds: two to five, far apart and away
/// from the middle of the map, where towns begin. They depend on the terrain
/// alone, so nothing is saved and building never moves one.
List<WildPlace> wildPlaces(Terrain t) => _found[t] ??= _find(t);

List<WildPlace> _find(Terrain t) {
  const most = 5, apart = 24, clear = 16;
  final out = <WildPlace>[];
  final kinds = [
    for (final k in WildKind.values)
      if (k.landscape == t.landscape) k,
  ];
  WildPlace? best(WildKind k, int round) {
    WildPlace? found;
    var top = -1.0;
    for (var y = k.tall; y < t.height - 1; y++) {
      for (var x = 1; x < t.width - k.wide - 1; x++) {
        final cx = x + k.wide / 2 - t.width / 2, cy = y - t.height / 2;
        if (cx * cx + cy * cy < clear * clear) continue;
        final i = t.index(x, y);
        final luck = hash01(t.seed, i, 1200 + k.index, round);
        // rank by luck first: the ground is only read for a likely winner.
        if (luck * .5 + .5 <= top) continue;
        if (out.any((o) => _near(o, x, y, apart))) continue;
        final fit = _fit(t, k, x, y);
        if (fit == null) continue;
        final score = luck * .5 + fit * .5;
        if (score > top) {
          top = score;
          found = WildPlace(k, x, y, hash(t.seed, i, 1240));
        }
      }
    }
    return found;
  }

  for (var round = 0; round < 2; round++) {
    for (final k in kinds) {
      if (out.length >= most) break;
      if (round > 0 && hash01(t.seed, k.index, 1241) > .6) continue;
      final place = best(k, round);
      if (place != null) out.add(place);
    }
  }
  return out;
}

bool _near(WildPlace o, int x, int y, int apart) {
  final dx = o.x - x, dy = o.y - y;
  return dx * dx + dy * dy < apart * apart;
}

// how well a spot suits, 0 to 1, or null if it can't stand there.
double? _fit(Terrain t, WildKind k, int x, int y) {
  var high = 0.0, wet = 0, near = 0, liked = 0;
  final likes = switch (k) {
    WildKind.rockPools => Ground.beach,
    WildKind.bambooGrove => Ground.forest,
    _ => null,
  };
  for (var cy = y - k.deep + 1; cy <= y; cy++) {
    for (var cx = x; cx < x + k.wide; cx++) {
      if (!t.inside(cx, cy)) return null;
      final g = t.at(cx, cy);
      final fits = switch (k._spot) {
        _Spot.sea => g == Ground.shallows,
        _Spot.wet =>
          g == Ground.wetland || g == Ground.lake || g == Ground.shallows,
        _Spot.high =>
          g == Ground.rock || g == Ground.meadow || g == Ground.forest,
        _Spot.open =>
          g == Ground.meadow || g == Ground.forest || g == Ground.beach,
      };
      if (!fits) return null;
      if (g.water) wet++;
      high += t.elevation[t.index(cx, cy)];
      if (g == Ground.rock) near++;
      if (g == likes) liked++;
    }
  }
  final cells = k.wide * k.deep;
  switch (k._spot) {
    case _Spot.high:
      return math.min(1, high / cells * .8 + near / cells * .4);
    case _Spot.wet:
      return .4 + .6 * wet / cells;
    case _Spot.sea:
      // within sight of the shore.
      for (var d = 1; d <= 5; d++) {
        for (final (dx, dy) in [
          (-d, 0),
          (k.wide + d - 1, 0),
          (0, d),
          (0, -d),
        ]) {
          if (t.inside(x + dx, y + dy) && !t.at(x + dx, y + dy).water) {
            return 1 - d * .12;
          }
        }
      }
      return .1;
    case _Spot.open:
      return likes == null ? .6 : liked / cells;
  }
}

/// the wild places the town has left alone.
List<WildPlace> standingWild(Details details) {
  final town = details.town, t = town.terrain;
  final places = wildPlaces(t);
  if (places.isEmpty || town.storeys.isEmpty) return places;
  final used = {for (final d in details.items) t.index(d.x, d.y)};
  return [
    for (final p in places)
      if (!p.cover.any((c) {
        if (!t.inside(c.$1, c.$2)) return false;
        final i = t.index(c.$1, c.$2);
        return town.storeys.containsKey(i) ||
            details.clears(i) ||
            used.contains(i);
      }))
        p,
  ];
}
