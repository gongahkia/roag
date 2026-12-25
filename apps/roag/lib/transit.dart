import 'dart:math' as math;

import 'details.dart';
import 'landmarks.dart';
import 'rng.dart';
import 'terrain.dart';
import 'town.dart';
import 'wild_places.dart';

/// ways of getting about that a layout grows for itself (34): a railway out to
/// a far hamlet, a tram on a long street and a cable car between two towers.
/// Where they are follows from the blocks, and where each car is follows from
/// the clock, so nothing is simulated or saved.

// the pieces of [Kind.rail]. Bits: which of the four sides the track meets.
const railEast = 1, railSouth = 2, railWest = 4, railNorth = 8;

/// added to a rail's mask where it runs down a street, or over a river.
const railStreet = 16, railBridge = 32;

const _steps = [(1, 0), (0, 1), (-1, 0), (0, -1)]; // E S W N

/// a track, cell by cell, from one end to the other.
class Track {
  Track(this.cells, this.width, {this.stations = const []});
  final List<int> cells;
  final int width;
  final List<int> stations; // the cells the two halts stand on

  double get length => cells.length * 12.0;

  int _dir(int a, int b) {
    final d = b - a;
    return d == 1
        ? 0
        : d == width
        ? 1
        : d == -1
        ? 2
        : 3;
  }

  /// the sides the track meets in cell [k].
  int sides(int k) {
    var mask = 0;
    if (k > 0) mask |= 1 << _dir(cells[k], cells[k - 1]);
    if (k < cells.length - 1) mask |= 1 << _dir(cells[k], cells[k + 1]);
    // a last cell carries on straight.
    if (k == 0) mask |= 1 << (_dir(cells[0], cells[1]) + 2) % 4;
    if (k == cells.length - 1) {
      mask |= 1 << (_dir(cells[k - 1], cells[k])) % 4;
    }
    return mask;
  }

  /// a point [along] the track in pixels, and which way it heads there.
  ({double x, double y, double dx, double dy}) at(double along) {
    final s = along.clamp(0.0, length - .01), k = s ~/ 12, f = s / 12 - k;
    final x = cells[k] % width * 12.0 + 6, y = cells[k] ~/ width * 12.0 + 6;
    final into = k == 0
        ? _dir(cells[0], cells[1])
        : _dir(cells[k - 1], cells[k]);
    final on = k == cells.length - 1 ? into : _dir(cells[k], cells[k + 1]);
    final (ax, ay) = _steps[into];
    final (bx, by) = _steps[on];
    if (into == on) {
      return (
        x: x + ax * (f * 12 - 6),
        y: y + ay * (f * 12 - 6),
        dx: ax.toDouble(),
        dy: ay.toDouble(),
      );
    }
    // a quarter circle from the side it enters to the side it leaves by.
    final a = f * math.pi / 2, c = math.cos(a), i = math.sin(a);
    return (
      x: x + ax * (i * 6 - 6) + bx * (6 - c * 6),
      y: y + ay * (i * 6 - 6) + by * (6 - c * 6),
      dx: ax * c + bx * i,
      dy: ay * c + by * i,
    );
  }
}

/// how far along a line something is at [clock], as it eases out of one end,
/// into the other, and waits at both. [speed] is in pixels a second.
({double at, bool moving, bool back}) shuttle(
  double clock,
  double length, {
  required double speed,
  required double wait,
  double phase = 0,
}) {
  final trip = length / speed + 2, whole = 2 * (trip + wait);
  var s = (clock + phase * whole) % whole;
  final back = s >= trip + wait;
  if (back) s -= trip + wait;
  final waiting = s >= trip;
  // two seconds to get going and two to stop.
  final double u;
  if (waiting) {
    u = 1;
  } else if (s < 2) {
    u = s * s / 4 / (trip - 2);
  } else if (s > trip - 2) {
    final r = trip - s;
    u = 1 - r * r / 4 / (trip - 2);
  } else {
    u = (s - 1) / (trip - 2);
  }
  return (at: length * (back ? 1 - u : u), moving: !waiting, back: back);
}

/// lays the railway: from the edge of the main town to the furthest hamlet it
/// can reach over open ground. Returns null for a town without one.
Track? layRailway(Details d, bool Function(int x, int y) open) {
  final town = d.town, t = town.terrain, w = t.width;
  if (d.hamlets.isEmpty || town.storeys.length < 40) return null;
  final doors = <int, List<int>>{};
  for (final MapEntry(key: step, value: h) in d.hamlets.entries) {
    (doors[h] ??= []).add(step);
  }
  final home = doors[d.mainHamlet];
  if (home == null || doors.length < 2) return null;
  final used = <int>{
    for (final e in d.items)
      if (!t.at(e.x, e.y).water) t.index(e.x, e.y),
    for (final p in standingWild(d))
      for (final (x, y) in p.cover)
        if (t.inside(x, y)) t.index(x, y),
  };
  bool dry(int x, int y) {
    if (!open(x, y) || t.at(x, y).water) return false;
    final i = t.index(x, y);
    return !d.clears(i) && !used.contains(i);
  }

  double apart(int a, int b) =>
      ((a % w - b % w).abs() + (a ~/ w - b ~/ w).abs()).toDouble();
  // hamlets worth a railway, furthest first.
  final far = <(double, int)>[];
  for (final MapEntry(key: h, value: steps) in doors.entries) {
    if (h == d.mainHamlet || steps.length < 2) continue;
    var near = double.infinity;
    for (final a in steps) {
      for (final b in home) {
        near = math.min(near, apart(a, b));
      }
    }
    if (near >= 14 && near <= 60) far.add((near, h));
  }
  far.sort((a, b) {
    final c = b.$1.compareTo(a.$1);
    return c != 0 ? c : a.$2.compareTo(b.$2);
  });
  // a halt: four clear cells in a row beside a place, with room for a
  // platform behind them.
  int? halt(List<int> steps, int toward) {
    int? found;
    var best = double.infinity;
    final seen = <int>{};
    for (final s in steps) {
      for (var dy = -5; dy <= 5; dy++) {
        for (var dx = -7; dx <= 4; dx++) {
          final x = s % w + dx, y = s ~/ w + dy;
          if (!t.inside(x, y) || !t.inside(x + 3, y - 1)) continue;
          final i = t.index(x, y);
          if (!seen.add(i)) continue;
          final cost = apart(i, toward) + 2 * apart(i, s);
          if (cost > best || cost == best && i > found!) continue;
          var clear = true;
          for (var k = 0; clear && k < 4; k++) {
            clear = dry(x + k, y) && (k == 0 || k == 3 || dry(x + k, y - 1));
            // and nothing in front that would hide it.
            for (var f = 1; clear && f < Town.maxStoreys; f++) {
              clear = town.heightAt(x + k, y + f) <= f - 1;
            }
          }
          // a waiting train is a carriage longer than its halt: not over a road.
          if (!clear ||
              d.paths.containsKey(i - 1) ||
              d.paths.containsKey(i + 4)) {
            continue;
          }
          best = cost;
          found = i;
        }
      }
    }
    return found;
  }

  for (final (_, h) in far.take(2)) {
    final a = halt(home, doors[h]!.first);
    if (a == null) return null;
    final b = halt(doors[h]!, a);
    if (b == null) continue;
    final track = _route(d, dry, a, b);
    if (track != null) return track;
  }
  return null;
}

// the way between two halts, with few bends. It crosses roads and rivers
// square on, and keeps off everything else.
Track? _route(Details d, bool Function(int, int) dry, int a, int b) {
  final town = d.town, t = town.terrain, w = t.width;
  final east = b % w > a % w;
  // leave each halt by the end that faces the other.
  final from = east ? a + 3 : a, to = east ? b : b + 3;
  final ax = a % w, ay = a ~/ w, bx = b % w, by = b ~/ w;
  final left = math.max(1, math.min(ax, bx) - 9),
      right = math.min(w - 2, math.max(ax, bx) + 12),
      top = math.max(2, math.min(ay, by) - 9),
      bottom = math.min(t.height - 2, math.max(ay, by) + 9);
  final halts = {
    for (final h in [a, b])
      for (var k = 0; k < 4; k++) ...[h + k, h + k - w],
  };
  // 0 no, 1 open, 2 a crossing: straight over only.
  int passes(int i, int dir) {
    final x = i % w, y = i ~/ w;
    if (x < left || x > right || y < top || y > bottom) return 0;
    if (i != to && halts.contains(i)) return 0;
    if (dry(x, y)) return 1;
    if (town.storeys.containsKey(i)) return 0;
    if (t.ground[i] == Ground.river) return d.paths.containsKey(i) ? 0 : 2;
    final road = d.paths[i];
    if (road == null || t.ground[i].water || d.spaces.containsKey(i)) return 0;
    // a road's links are bits 0, 2, 4, 6 for E, S, W, N.
    final along = dir.isEven ? 1 | 1 << 4 : 1 << 2 | 1 << 6;
    return road & along == 0 && road & ~along != 0 ? 2 : 0;
  }

  final best = <int, double>{}, prev = <int, int>{};
  final heap = CellHeap();
  final start = from * 4 + (east ? 0 : 2);
  double guess(int i) =>
      ((i % w - to % w).abs() + (i ~/ w - to ~/ w).abs()).toDouble();
  best[start] = 0;
  heap.push(start, guess(from));
  final last = east ? 0 : 2; // and arrive along the far halt
  var tries = 0;
  while (heap.isNotEmpty && tries++ < 9000) {
    final (s, key) = heap.pop();
    final i = s ~/ 4, dir = s % 4, cost = best[s]!;
    if (key > cost + guess(i) + 1e-6) continue;
    if (i == to && dir == last) {
      final cells = <int>[];
      for (int? c = s; c != null; c = prev[c]) {
        cells.add(c ~/ 4);
      }
      final way = cells.reversed.toList();
      // the same cell twice would be a loop.
      if (way.toSet().length != way.length || way.length > 90) return null;
      return Track(
        [
          for (var k = 0; k < 3; k++) east ? a + k : a + 3 - k,
          ...way,
          for (var k = 1; k < 4; k++) east ? b + k : b + 3 - k,
        ],
        w,
        stations: [a + 1 - w, b + 1 - w],
      );
    }
    final here = i == from ? 1 : passes(i, dir);
    for (var n = 0; n < 4; n++) {
      if (n == (dir + 2) % 4 || n != dir && (here == 2 || i == from)) continue;
      final (dx, dy) = _steps[n];
      final j = i + dy * w + dx, pass = passes(j, n);
      if (pass == 0) continue;
      // no bend right after a bend, so long carriages look right.
      final bend = n == dir ? 0.0 : 2.5;
      final wood = t.ground[j] == Ground.forest ? .3 : 0.0;
      final next = cost + 1 + bend + wood + (pass == 2 ? 2 : 0);
      final key = j * 4 + n;
      if (next >= (best[key] ?? double.infinity)) continue;
      best[key] = next;
      prev[key] = s;
      heap.push(key, next + guess(j));
    }
  }
  return null;
}

/// the longest straight east-west street, if it is long enough for a tram.
Track? findTram(Details d) {
  final town = d.town, t = town.terrain, w = t.width;
  if (town.storeys.length < 50) return null;
  var start = -1, most = 13;
  for (var y = 0; y < t.height; y++) {
    var run = 0;
    for (var x = 0; x < w; x++) {
      final i = t.index(x, y), mask = d.paths[i];
      final road =
          mask != null && !t.at(x, y).water && d.spaces[i] != Kind.square;
      if (!road) {
        run = 0;
        continue;
      }
      // the last cell must lead east into this one.
      final joined = run > 0 && d.paths[i - 1]! & 1 != 0;
      run = joined ? run + 1 : 1;
      if (run > most) {
        most = run;
        start = i - run + 1;
      }
    }
  }
  return start < 0
      ? null
      : Track([for (var k = 0; k < math.min(most, 40); k++) start + k], w);
}

/// a cable between the facing walls of two towers, just below their roofs, in
/// world pixels.
typedef Cable = ({double x0, double y0, double x1, double y1, int a, int b});

/// up to two cables between towers that stand well apart, over lower roofs.
List<Cable> findCables(Town town, bool Function(int cell) taken) {
  final t = town.terrain, w = t.width;
  final towers = [
    for (final MapEntry(key: i, value: h) in town.storeys.entries)
      if (h >= 4 && !taken(i) && town.heightAt(i % w, i ~/ w + 1) < h) i,
  ]..sort();
  double top(int i) =>
      (i ~/ w - town.storeys[i]!) * 12.0 - town.lift(i % w, i ~/ w);
  bool clear(int a, int b) {
    final ax = a % w, ay = a ~/ w, bx = b % w, by = b ~/ w;
    final ha = town.storeys[a]!, hb = town.storeys[b]!;
    final n = (bx - ax).abs();
    for (var k = 1; k < n; k++) {
      final u = k / n, x = ax + (bx - ax).sign * k;
      final y = (ay + (by - ay) * u).round(), h = ha + (hb - ha) * u;
      // a cabin hangs about two storeys below the cable.
      if (town.heightAt(x, y) > h - 2) return false;
    }
    return true;
  }

  final pairs = <(double, int, int)>[];
  for (final a in towers.take(60)) {
    for (final b in towers.take(60)) {
      final dx = b % w - a % w, dy = (b ~/ w - a ~/ w).abs();
      if (dx < 9 || dx > 34 || dy > dx * .25) continue;
      // about sixteen cells apart is best.
      pairs.add(((dx - 16).abs() + dy * .5, a, b));
    }
  }
  pairs.sort((p, q) {
    final c = p.$1.compareTo(q.$1);
    return c != 0 ? c : (p.$2 * 65536 + p.$3).compareTo(q.$2 * 65536 + q.$3);
  });
  final out = <Cable>[];
  for (final (_, a, b) in pairs) {
    // a second only in a big town.
    if (out.length == (town.storeys.length < 160 ? 1 : 2)) break;
    // keep a second one well away from the first.
    if (out.any(
      (c) => [c.a, c.b].any(
        (o) => [
          a,
          b,
        ].any((n) => (o % w - n % w).abs() < 8 && (o ~/ w - n ~/ w).abs() < 8),
      ),
    )) {
      continue;
    }
    if (!clear(a, b)) continue;
    out.add((
      x0: a % w * 12.0 + 15,
      y0: top(a) + 4,
      x1: b % w * 12.0 - 3,
      y1: top(b) + 4,
      a: a,
      b: b,
    ));
  }
  return out;
}

/// how much a cable sags [u] of the way along it.
double sag(Cable c, double u) => 4 * u * (1 - u) * (4 + (c.x1 - c.x0) * .035);

/// everything that runs in a town.
class Transit {
  Transit(Details d)
    : railway = d.railway,
      tram = d.tram,
      cables = findCables(
        d.town,
        // nothing hangs in the way of turning sails.
        (c) => d.layout.landmarks[c] == Landmark.windmill,
      ),
      _seed = d.town.terrain.seed;
  final Track? railway, tram;
  final List<Cable> cables;
  final int _seed;

  /// the train's front, in pixels along the railway. The whole train stays on
  /// the track, so the ends leave room for its [cars].
  static const cars = 5, coach = 12.0;
  ({double at, bool moving, bool back}) train(double clock) => shuttle(
    clock,
    railway!.length - cars * coach,
    speed: 24,
    wait: 24,
    phase: hash01(_seed, 1400),
  );

  /// the stretch of track the train covers from [clock] until [ahead] seconds
  /// later, in pixels along the railway.
  (double, double) sweep(double clock, double ahead) {
    final a = train(clock).at, b = train(clock + ahead).at;
    return (math.min(a, b), math.max(a, b) + cars * coach);
  }

  /// where each cell of the railway comes along it.
  late final rails = {
    for (final (k, c) in (railway?.cells ?? const <int>[]).indexed) c: k,
  };

  static const tramLong = 24.0;
  ({double at, bool moving, bool back}) tramAt(double clock) => shuttle(
    clock,
    tram!.length - tramLong,
    speed: 13,
    wait: 9,
    phase: hash01(_seed, 1401),
  );

  /// how far along cable [k] each of its two cabins is, 0 to 1. They pass
  /// each other half way.
  (double, double) cabins(int k, double clock) {
    final c = cables[k];
    final long = c.x1 - c.x0;
    final s = shuttle(
      clock,
      long,
      speed: 9,
      wait: 6,
      phase: hash01(_seed, 1402, k),
    );
    final u = .04 + .92 * s.at / long;
    return (u, 1 - u);
  }

  /// how far someone at ([x], [y]) steps aside for the tram, in pixels.
  double aside(double x, double y, double clock) {
    final line = tram;
    if (line == null) return 0;
    final from = line.at(0);
    if ((y - from.y).abs() > 7) return 0;
    final mid = from.x + tramAt(clock).at + tramLong / 2;
    final near = 1 - ((x - mid).abs() - tramLong / 2 - 2) / 14;
    if (near <= 0) return 0;
    final away = y < from.y ? -7.0 : 7.0;
    return (away - (y - from.y)) * math.min(1, near);
  }
}
