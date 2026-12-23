import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'details.dart';
import 'landmarks.dart';
import 'rng.dart';
import 'terrain.dart';

enum Boat { ferry, skiff, sail, row }

/// One trip out and back. Position follows the saved game day, including pause.
class Voyage {
  Voyage(this.boat, this.cells, this.start, this.freezes);

  final Boat boat;
  final List<int> cells;
  final double start;
  final bool freezes;

  double progress(double day) {
    final (speed, rest) = switch (boat) {
      Boat.ferry => (.85, 4.0),
      Boat.skiff => (.58, 7.0),
      Boat.sail => (.32, 0.0),
      Boat.row => (.4, 12.0), // slow, with a long wait at each end
    };
    if (cells.length < 2 || day <= start) return 0;
    final last = cells.length - 1.0;
    final half = last / speed + rest;
    final t = ((day - start) * 150) % (2 * half);
    return t < half
        ? ((t - rest) * speed).clamp(0.0, last)
        : last - ((t - half - rest) * speed).clamp(0.0, last);
  }

  Offset position(int width, double step) {
    Offset centre(int i) => Offset(i % width * 12.0 + 6, i ~/ width * 12.0 + 6);
    return Offset.lerp(
      centre(cells[step.floor()]),
      centre(cells[step.ceil()]),
      step % 1,
    )!;
  }
}

/// Rebuilt on edits. Each vessel gets its own stretch of open water.
class Harbour {
  /// where lantern boats fish after dark (21d).
  late final List<int> nightBoats;
  Harbour(Details details) : terrain = details.town.terrain {
    final town = details.town, t = terrain, w = t.width;
    final open = Uint8List(t.ground.length);
    var sea = false;
    for (var i = 0; i < open.length; i++) {
      final g = t.ground[i];
      if ((g == Ground.deep || g == Ground.shallows || g == Ground.lake) &&
          !town.storeys.containsKey(i) &&
          !details.jetties.containsKey(i) &&
          !details.paths.containsKey(i) &&
          details.layout.landmarks[i] != Landmark.aqueduct) {
        open[i] = 1;
        if (g == Ground.deep) sea = true;
      }
    }

    // 21d: a lantern boat or two drift out from each fishing hamlet after
    // dark, on open water with room around it (not beside the shore).
    final moorings = <int>[], roomy = <int>[];
    for (final i in details.fishingWater.toList()..sort()) {
      if (open[i] == 0) continue;
      final x = i % w, y = i ~/ w;
      var room = true;
      for (var dy = -1; dy <= 1 && room; dy++) {
        for (var dx = -1; dx <= 1 && room; dx++) {
          room = t.inside(x + dx, y + dy) && open[t.index(x + dx, y + dy)] == 1;
        }
      }
      if (!room) continue;
      roomy.add(i);
      if (hash(t.seed, i, 930) % 5 == 0) moorings.add(i);
    }
    // a small lake can miss every pick: it still gets one boat.
    if (moorings.isEmpty && roomy.isNotEmpty) {
      moorings.add(roomy[hash(t.seed, 931) % roomy.length]);
    }
    nightBoats = moorings.take(3).toList();

    // open deep water and lakes near the town, where fish leap now and then.
    final close = Uint8List(open.length);
    for (final b in town.storeys.keys) {
      final bx = b % w, by = b ~/ w;
      for (var dy = -5; dy <= 5; dy++) {
        for (var dx = -5; dx <= 5; dx++) {
          if (t.inside(bx + dx, by + dy)) close[t.index(bx + dx, by + dy)] = 1;
        }
      }
    }
    for (var i = 0; i < close.length; i++) {
      if (close[i] == 0) continue;
      final g = t.ground[i];
      if (open[i] != 0 && (g == Ground.deep || g == Ground.lake)) leaps.add(i);
    }

    for (final b in town.storeys.keys.toList()..sort()) {
      final bx = b % w, by = b ~/ w;
      if (!t.ground[b].afloat) continue;
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        if (t.inside(bx + dx, by + dy) &&
            t.at(bx + dx, by + dy) == Ground.deep &&
            town.heightAt(bx + dx, by + dy) == 0) {
          collars.add(b);
          break;
        }
      }
    }
    for (final i in details.paths.keys.toList()..sort()) {
      if (t.ground[i].afloat) decks.add(i);
    }

    // prefer water directly below the facade, then either side or beyond the roof.
    for (final e in town.storeys.entries) {
      final x = e.key % w, y = e.key ~/ w;
      for (final d in const [2, 0, 4, 6]) {
        final (dx, dy) = dirs[d];
        final reach = dy < 0 ? e.value + 1 : 1;
        for (var k = 1; k <= reach; k++) {
          final u = x + k * dx, v = y + k * dy;
          if (!t.inside(u, v)) break;
          final j = t.index(u, v);
          if (open[j] == 0 && !details.jetties.containsKey(j)) break;
          if (k < reach) continue;
          // if a dock occupies the waterline, reflect beside the planks.
          for (final side in const [0, -1, 1]) {
            final a = u + dy * side, b = v + dx * side;
            if (t.inside(a, b) && open[t.index(a, b)] != 0) {
              reflections[e.key] = t.index(a, b);
              break;
            }
          }
        }
        if (reflections.containsKey(e.key)) break;
      }
    }

    final tips = details.docks.keys.toList()..sort();
    if (tips.isNotEmpty) _fromDocks(details, tips, open);
    if (sea) {
      _offshore(
        open,
        tips.isEmpty ? t.index(w ~/ 2, t.height ~/ 2) : tips.first,
      );
    }
    _seaLife(details, open, close);
  }

  // after the boats have their lanes: where people swim, and far from any
  // home, where whales come up (24b).
  void _seaLife(Details details, Uint8List open, Uint8List close) {
    final town = details.town, t = terrain, w = t.width;
    bool free(int x, int y, Ground g) =>
        t.inside(x, y) && t.at(x, y) == g && open[t.index(x, y)] == 1;
    if (town.storeys.isNotEmpty && t.landscape != Landscape.tundra) {
      final near = <int>{};
      for (final b in town.storeys.keys) {
        for (var dy = -9; dy <= 9; dy++) {
          for (var dx = -9; dx <= 9; dx++) {
            final x = b % w + dx, y = b ~/ w + dy;
            if (!free(x, y, Ground.shallows)) continue;
            near.add(y * w + x);
          }
        }
      }
      final bays = <int>[];
      for (final i in near) {
        final x = i % w, y = i ~/ w;
        if (!free(x - 1, y, Ground.shallows) ||
            !free(x + 1, y, Ground.shallows)) {
          continue;
        }
        var sand = false;
        for (var dy = -2; dy <= 2 && !sand; dy++) {
          for (var dx = -2; dx <= 2 && !sand; dx++) {
            sand =
                t.inside(x + dx, y + dy) &&
                t.at(x + dx, y + dy) == Ground.beach;
          }
        }
        if (sand) bays.add(i);
      }
      // each cell has its own rank, so building elsewhere moves nobody.
      int rank(int i) => hash(t.seed, i, 980);
      bays.sort((a, b) => rank(a).compareTo(rank(b)));
      final most = 2 + town.storeys.length ~/ 12;
      for (final i in bays) {
        if (swims.length >= math.min(8, most)) break;
        if (swims.any(
          (j) => (i % w - j % w).abs() < 4 && (i ~/ w - j ~/ w).abs() < 2,
        )) {
          continue;
        }
        swims.add(i);
      }
    }

    // one place in each wide patch of sea, with deep water all round.
    const across = 18, down = 14;
    for (var top = 0; top < t.height; top += down) {
      for (var left = 0; left < w; left += across) {
        var best = -1, least = 1 << 62;
        for (var y = top + 1; y < math.min(top + down, t.height - 1); y++) {
          for (var x = left + 2; x < math.min(left + across, w - 2); x++) {
            final i = y * w + x;
            if (close[i] == 1 || open[i] == 0 || t.ground[i] != Ground.deep) {
              continue;
            }
            final h = hash(t.seed, i, 981);
            if (h >= least) continue;
            var room = true;
            for (var dy = -1; dy <= 1 && room; dy++) {
              for (var dx = -2; dx <= 2 && room; dx++) {
                room = free(x + dx, y + dy, Ground.deep);
              }
            }
            if (!room) continue;
            least = h;
            best = i;
          }
        }
        if (best >= 0) whales.add(best);
      }
    }
  }

  final Terrain terrain;
  final trips = <Voyage>[];
  final reflections = <int, int>{}; // building -> open water
  final leaps = <int>[]; // where a fish may jump
  late final waters = leaps.toSet(); // deep water and lakes near the town
  final collars = <int>[]; // buildings in deep water, ringed by ice in winter
  final decks = <int>[]; // boardwalks, which darken in the rain
  final swims = <int>[]; // shallows off a beach, for warm days
  final whales = <int>[]; // open sea, far from the homes

  void _fromDocks(Details details, List<int> tips, Uint8List open) {
    final t = terrain, w = t.width;
    final berths = <int, List<int>>{};
    for (final tip in tips) {
      final dir = details.jetties[tip]!;
      final (dx, dy) = dirs[dir];
      final places = <int>[];
      void berth(int x, int y) {
        if (t.inside(x, y) && open[t.index(x, y)] != 0) {
          places.add(t.index(x, y));
        }
      }

      final x = tip % w, y = tip ~/ w;
      berth(x + dx, y + dy);
      for (final s in [-1, 1]) {
        final u = x + dy * s, v = y + dx * s;
        berth(u, v);
        if (t.inside(u, v) && details.jetties[t.index(u, v)] == dir) {
          berth(u + dx, v + dy);
        }
      }
      if (places.isNotEmpty) berths[tip] = places;
    }

    final previous = Int32List(open.length);
    // breadth first, edge to edge. No diagonal shortcuts around headlands.
    List<int> search(
      List<int> starts,
      int dir, {
      Map<int, int>? targets,
      int range = 0,
    }) {
      final queue = [
        for (final i in starts)
          if (open[i] != 0) i,
      ];
      if (queue.isEmpty) return [];
      previous.fillRange(0, previous.length, -1);
      for (final i in queue) {
        previous[i] = i;
      }
      var distance = 0, end = queue.length;
      for (var head = 0; head < queue.length; head++) {
        if (head == end) {
          end = queue.length;
          distance++;
        }
        final i = queue[head], x = i % w, y = i ~/ w;
        if (targets == null
            ? distance >= range
            : distance > 0 && targets.containsKey(i)) {
          return _trace(previous, i);
        }
        for (final turn in const [0, 2, 6, 4]) {
          final (dx, dy) = dirs[(dir + turn) % 8];
          if (!t.inside(x + dx, y + dy)) continue;
          final j = t.index(x + dx, y + dy);
          if (open[j] == 0 || previous[j] != -1) continue;
          previous[j] = i;
          queue.add(j);
        }
      }
      return targets == null ? _trace(previous, queue.last) : [];
    }

    double built(int tip) => details.town.builtAt[details.docks[tip]]!;
    // an island rows to the nearest boardwalk, shore or other jetty.
    final reach = details.layout.reach;
    bool island(int tip) {
      final home = details.docks[tip]!;
      return t.ground[home].afloat && reach[home] == 0;
    }

    final islands = [
      for (final tip in berths.keys)
        if (island(tip)) tip,
    ];
    if (islands.isNotEmpty) {
      final landing = <int, int>{};
      for (var i = 0; i < open.length; i++) {
        if (open[i] == 0) continue;
        final x = i % w, y = i ~/ w;
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          if (!t.inside(x + dx, y + dy)) continue;
          final j = t.index(x + dx, y + dy), g = t.ground[j];
          if (details.paths.containsKey(j) ||
              (!g.water && g != Ground.rock) ||
              (details.docks.containsKey(j) && !island(j))) {
            landing[i] = j;
            break;
          }
        }
      }
      for (final tip in islands.take(8)) {
        final route = search(
          berths[tip]!,
          details.jetties[tip]!,
          targets: landing,
        );
        if (route.isNotEmpty) _add(open, Boat.row, route, built(tip));
      }
    }
    // bound route searches while dragging along a crowded coast.
    final active = berths.keys.where((tip) => !island(tip)).take(16);
    final waiting = active.toSet();
    while (waiting.length > 1) {
      final tip = waiting.first;
      waiting.remove(tip);
      final targets = {
        for (final j in waiting)
          for (final c in berths[j]!) c: j,
      };
      final route = search(
        berths[tip]!,
        details.jetties[tip]!,
        targets: targets,
      );
      if (route.isEmpty) continue;
      final other = targets[route.last]!;
      waiting.remove(other);
      _add(
        open,
        Boat.ferry,
        route,
        built(tip) > built(other) ? built(tip) : built(other),
      );
    }
    for (final tip in active) {
      final route = search(
        berths[tip]!,
        details.jetties[tip]!,
        range: 6 + hash(t.seed, tip, 114) % 5,
      );
      if (route.isNotEmpty) _add(open, Boat.skiff, route, built(tip));
    }
  }

  void _add(Uint8List open, Boat boat, List<int> route, double start) {
    for (final i in route) {
      open[i] = 0;
    }
    final freezes =
        boat == Boat.row || route.any((i) => terrain.ground[i] != Ground.deep);
    trips.add(Voyage(boat, route, start, freezes));
  }

  // favour long stretches of deep water within sight of the harbour.
  void _offshore(Uint8List open, int near) {
    final t = terrain, w = t.width;
    final lanes = <List<int>>[];
    for (final horizontal in [true, false]) {
      final across = horizontal ? w : t.height,
          down = horizontal ? t.height : w;
      for (var v = 0; v < down; v++) {
        var run = <int>[];
        for (var u = 0; u <= across; u++) {
          final i = horizontal ? v * w + u : u * w + v;
          if (u < across && open[i] != 0 && t.ground[i] == Ground.deep) {
            run.add(i);
            if (run.length < 24) continue;
          }
          if (run.length >= 10) {
            lanes.add(run);
            run = [];
          } else {
            run.clear();
          }
        }
      }
    }
    int distance(int i, int j) =>
        (i % w - j % w).abs() + (i ~/ w - j ~/ w).abs();
    int middle(List<int> lane) => lane[lane.length ~/ 2];
    int score(List<int> lane) =>
        distance(middle(lane), near) * 100 +
        hash(t.seed, lane.first, 115) % 100;
    lanes.sort((a, b) => score(a).compareTo(score(b)));
    final sails = <int>[];
    for (final lane in lanes) {
      if (sails.any((i) => distance(i, middle(lane)) < 20) ||
          lane.any((i) => open[i] == 0)) {
        continue;
      }
      sails.add(middle(lane));
      _add(open, Boat.sail, lane, -hash01(t.seed, lane.first, 116) * 80);
      if (sails.length == 3) break;
    }
  }

  List<int> _trace(Int32List previous, int i) {
    final path = [i];
    while (previous[i] != i) {
      i = previous[i];
      path.add(i);
    }
    return path.reversed.toList();
  }
}
