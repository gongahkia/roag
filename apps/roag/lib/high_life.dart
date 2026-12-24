import 'dart:math' as math;

import 'architecture.dart';
import 'details.dart';
import 'rng.dart';
import 'terrain.dart';
import 'town.dart';

/// what stands on a roof (33): things on a flat roof, one small thing on an
/// ordinary one, or a deck built on one. The variants of [Kind.rooftop].
const roofTerrace = 0, roofPiece = 1, roofDeck = 2;

/// the fittings roofs gain with age. About two flat roofs in three become a
/// terrace, and about one other house in three gets a deck or something of its
/// land's.
void growRooftops(
  Details details,
  void Function(Detail) add,
  bool Function(double age, double delay) after,
) {
  final town = details.town, t = town.terrain, layout = details.layout;
  final busy = {
    for (final d in details.items)
      if (d.kind == Kind.chimney || d.kind == Kind.belfry) t.index(d.x, d.y),
  };
  for (final MapEntry(key: b, value: h) in town.storeys.entries) {
    final house = layout.houses[b];
    if (house == null || busy.contains(b) || !roofSeen(town, b)) continue;
    if (layout.landmarks.containsKey(b) || layout.complexes.containsKey(b)) {
      continue;
    }
    final pick = hash(t.seed, b, 1300), luck = hash01(t.seed, b, 1301);
    final x = b % t.width, y = b ~/ t.width;
    if (house.roof == Roof.garden) {
      if (pick % 3 == 0 || !after(town.age(b), 2 + 4 * luck)) continue;
      add(Detail(Kind.rooftop, x, y, variant: roofTerrace));
    } else if (h >= 2 && !house.deep && pick % 6 < 2) {
      if (!after(town.age(b), 3 + 7 * luck)) continue;
      final deck = pick % 6 == 0;
      add(Detail(Kind.rooftop, x, y, variant: deck ? roofDeck : roofPiece));
    }
  }
}

/// whether nothing in front hides this roof.
bool roofSeen(Town town, int b) {
  final w = town.terrain.width, x = b % w, y = b ~/ w;
  return town.heightAt(x, y + 1) <= town.storeys[b]!;
}

enum HighKind { balcony, terrace, walkway, bird, cat }

/// someone or something up high, right now. [x], [y] are the feet.
class High {
  const High(
    this.kind,
    this.x,
    this.y,
    this.row, {
    this.look = 0,
    this.facing = 1,
    this.alpha = 1,
    this.flap = false,
    this.flying = false,
  });
  final HighKind kind;
  final double x, y, alpha;
  final int row, look, facing; // row: the building's, for what hides it
  final bool flap, flying;
}

typedef _Perch = ({int cell, double x, double y, int row});

/// where life goes on up high (33). The places come from the layout; who is
/// there follows from the clock alone, so nothing is simulated or saved.
class HighLife {
  HighLife(Details details, List<Detail> grown) {
    final town = details.town, t = town.terrain, w = t.width;
    _seed = t.seed;
    land = t.landscape;
    double top(int b) =>
        (b ~/ w + 1 - town.storeys[b]! - 1) * 12.0 - town.lift(b % w, b ~/ w);
    _Perch at(int b, double dx, double dy) =>
        (cell: b, x: b % w * 12.0 + dx, y: top(b) + dy, row: b ~/ w);
    for (final d in grown) {
      final b = t.index(d.x, d.y);
      if (!town.storeys.containsKey(b)) continue;
      if (d.kind == Kind.rooftop && d.variant != roofPiece) {
        _terraces.add(at(b, 5, 9));
      }
      // the rail of a balcony runs along the top of the ground floor.
      if (d.kind == Kind.balcony) _balconies.add(at(b, 6, 24));
    }
    for (final d in details.items) {
      if (d.kind == Kind.walkway) {
        _walkways.add((
          cell: t.index(d.x, d.y),
          x: d.x * 12.0,
          y: d.y * 12.0 - 1,
          row: d.y,
        ));
      }
    }
    final cells = town.storeys.keys.toList()..sort();
    for (final b in cells) {
      if (!roofSeen(town, b)) continue;
      final h = town.storeys[b]!;
      final landmark = details.layout.landmarks[b];
      if (h >= 3 && landmark == null && hash(_seed, b, 1310) % 5 == 0) {
        _perches.add(at(b, 6, 3));
      }
      // a run of level roofs is a cat's way home.
      if (h > 4 || landmark != null) continue;
      bool level(int c, int x) =>
          x < w &&
          town.storeys[c] == h &&
          town.lift(x, b ~/ w) == town.lift(b % w, b ~/ w) &&
          roofSeen(town, c) &&
          !details.layout.landmarks.containsKey(c);
      if (b % w > 0 && level(b - 1, b % w - 1)) continue;
      var n = 1;
      while (n < 8 && level(b + n, b % w + n)) {
        n++;
      }
      if (n >= 3) _runs.add((at(b, 0, 5), n));
    }
  }

  late final int _seed;
  late final Landscape land;
  final _balconies = <_Perch>[], _terraces = <_Perch>[];
  final _walkways = <_Perch>[], _perches = <_Perch>[];
  final _runs = <(_Perch, int)>[];

  int get places =>
      _balconies.length +
      _terraces.length +
      _walkways.length +
      _perches.length +
      _runs.length;

  static const _most = 14; // on screen at once, birds aside

  /// everyone up there at [clock], within sight.
  List<High> now({
    required double clock,
    required double night,
    required bool fair,
    required bool cold,
    required bool Function(double x, double y) visible,
  }) {
    final out = <High>[];
    // each place has its own rhythm: [long] seconds, used one time in [odds].
    (double, int)? turn(int cell, int salt, double long, int odds) {
      final p = clock / long + hash01(_seed, cell, salt);
      final n = p.floor(), h = hash(_seed, cell, salt, n);
      return h % odds == 0 ? ((p - n) * long, h ~/ odds) : null;
    }

    double fade(double age, double stay) =>
        math.min(1, math.min(age, stay - age) / .6).clamp(0, 1).toDouble();
    if (fair && night < .5) {
      for (final p in _balconies) {
        if (out.length >= _most) break;
        if (!visible(p.x, p.y)) continue;
        final here = turn(p.cell, 1320, 26, cold ? 14 : 6);
        if (here == null || here.$1 > 20) continue;
        out.add(
          High(
            HighKind.balcony,
            p.x + here.$2 % 3 - 1,
            p.y,
            p.row,
            look: here.$2,
            facing: (here.$1 / 5).floor().isEven == here.$2.isEven ? 1 : -1,
            alpha: fade(here.$1, 20),
          ),
        );
      }
      for (final p in _terraces) {
        if (out.length >= _most || cold) break;
        if (!visible(p.x, p.y)) continue;
        final here = turn(p.cell, 1321, 40, 4);
        if (here == null || here.$1 > 34) continue;
        out.add(
          High(
            HighKind.terrace,
            p.x,
            p.y,
            p.row,
            look: here.$2,
            facing: here.$2.isEven ? 1 : -1,
            alpha: fade(here.$1, 34),
          ),
        );
      }
    }
    if (night < .8) {
      for (final p in _walkways) {
        if (out.length >= _most) break;
        if (!visible(p.x, p.y)) continue;
        final here = turn(p.cell, 1322, 9, 4);
        if (here == null || here.$1 > 3) continue;
        final right = here.$2.isEven, u = here.$1 / 3;
        out.add(
          High(
            HighKind.walkway,
            p.x + 1 + 10 * (right ? u : 1 - u),
            p.y,
            p.row,
            look: here.$2,
            facing: right ? 1 : -1,
            alpha: fade(here.$1 * 2, 6),
            flap: (here.$1 * 4).floor().isOdd,
          ),
        );
      }
    }
    if (fair) {
      for (final (p, n) in _runs) {
        final here = turn(p.cell, 1323, 30, 9);
        final long = n * 12.0 - 8, walk = long / 7;
        if (here == null || here.$1 > walk + 6) continue;
        // half way along it sits for a while.
        final age = here.$1, half = walk / 2;
        final moved = age < half ? age : math.max(half, age - 6);
        final right = here.$2.isEven, u = moved / walk;
        final x = p.x + 4 + long * (right ? u : 1 - u);
        if (!visible(x, p.y)) continue;
        out.add(
          High(
            HighKind.cat,
            x,
            p.y,
            p.row,
            look: here.$2,
            facing: right ? 1 : -1,
            alpha: fade(age, walk + 6),
            flap: moved != half && (age * 4).floor().isOdd,
          ),
        );
      }
    }
    // small flocks sit along a ledge, then take off, circle and settle.
    final late = land == Landscape.mushroomForest; // bats, out at dusk
    if (late ? night > .15 && night < .9 : night < .4) {
      for (final p in _perches) {
        final long = 46.0 + hash(_seed, p.cell, 1331) % 20;
        final q = clock / long + hash01(_seed, p.cell, 1330);
        final age = (q - q.floor()) * long, h = hash(_seed, p.cell, 1332);
        const flight = 12.0;
        final flying = age < flight && fair;
        if (late && !flying) continue;
        if (!visible(p.x, p.y)) continue;
        for (var i = 0; i < 3 + h % 3; i++) {
          final seat = p.x - 5 + i * 3 - h % 2;
          if (!flying) {
            // now and then one bobs to peck.
            final peck = (clock * 2 + i * 1.7).floor() % 9 == 0;
            out.add(
              High(
                HighKind.bird,
                seat,
                p.y + (peck ? 1 : 0),
                p.row,
                look: h + i,
                facing: (h >> i).isEven ? 1 : -1,
              ),
            );
            continue;
          }
          final late = age - i * .25;
          if (late <= 0) {
            out.add(High(HighKind.bird, seat, p.y, p.row, look: h + i));
            continue;
          }
          final u = math.min(1.0, late / (flight - 1.5));
          final out0 = math.sin(u * math.pi); // out, round and home again
          final a = u * 4 * math.pi + i * .35;
          out.add(
            High(
              HighKind.bird,
              seat + math.sin(a) * 34 * out0,
              p.y - 20 * out0 + (math.cos(a) - 1) * 9 * out0,
              p.row,
              look: h + i,
              facing: math.cos(a) >= 0 ? 1 : -1,
              flap: (clock * 7 + i).floor().isOdd,
              flying: u < 1,
            ),
          );
        }
      }
    }
    return out;
  }
}

/// a shape crossing a lit window (33): how far across it is, 0 to 1, or null.
/// Only a window or so in twelve has one at any moment.
double? windowShape(int seed, int key, double clock) {
  const long = 7.0;
  final p = clock / long + hash01(seed, key, 1340), n = p.floor();
  final h = hash(seed, key, 1341, n);
  if (h % 7 != 0) return null;
  final u = (p - n) / .55;
  return u > 1 ? null : ((h >> 4).isEven ? u : 1 - u);
}
