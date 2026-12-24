import 'dart:math' as math;
import 'dart:typed_data';

import 'architecture.dart';
import 'landmarks.dart';
import 'rng.dart';
import 'scene.dart' show TownLayout;
import 'terrain.dart';
import 'town.dart';
import 'transit.dart';
import 'wild_places.dart';

part 'districts.dart';
part 'public_spaces.dart';

enum Kind {
  path, // ground layer
  bridge,
  jetty,
  pier,
  lamp, // row layer, drawn after the buildings of their row
  sign,
  bench,
  garden,
  yard,
  crate,
  line,
  chimney,
  belfry,
  growth, // things that grow over time (lib/growth.dart)
  ivy,
  arch,
  aqueduct,
  balcony,
  square,
  park,
  promenade,
  fountain,
  planting,
  stall,
  seating,
  orchard,
  field,
  walkway,
  doorstep,
  patina, // how old houses age, by landscape (21a, 23a)
  rooftop, // what stands on a roof (33)
  rail, // a cell of railway or tram track (34)
  station, // a railway halt, two cells wide
}

bool groundLayer(Kind k) =>
    k.index <= Kind.pier.index ||
    k == Kind.square ||
    k == Kind.park ||
    k == Kind.promenade ||
    k == Kind.rail;

/// one thing that grew out of the town's layout. [key] stays the same while
/// the thing is still there, so it can fade in once and out once.
class Detail {
  static const fadingPath = 200;

  Detail(
    this.kind,
    this.x,
    this.y, {
    this.variant = 0,
    this.mask = 0,
    this.sprite,
    this.dx = 0,
    this.dy = 0,
  });
  final Kind kind;
  final int x, y, variant;
  final int
  mask; // path links, or west/east/north/south edges of a public space
  final String? sprite;
  final double dx, dy;

  int get key => ((kind.index * 4096 + y) * 4096 + x) * 256 + variant;
}

// 8 neighbours: E, SE, S, SW, W, NW, N, NE.
const dirs = [
  (1, 0),
  (1, 1),
  (0, 1),
  (-1, 1),
  (-1, 0),
  (-1, -1),
  (0, -1),
  (1, -1),
];

bool _water(Ground g) =>
    g == Ground.shallows || g == Ground.deep || g == Ground.lake;

/// derives every detail from the terrain and the blocks.
class Details {
  Details(this.town) {
    final t = town.terrain, seed = t.seed, w = t.width;
    layout = TownLayout(town);
    bool built(int x, int y) => town.heightAt(x, y) > 0;
    bool open(int x, int y) =>
        t.inside(x, y) &&
        !built(x, y) &&
        town.buildable(x, y) &&
        !t.at(x, y).afloat;

    // doorsteps: the open cell in front of each door.
    final steps = <int>[];
    for (final d in layout.doors.toList()..sort()) {
      steps.add(d + w);
    }
    final stepSet = steps.toSet();

    final entrances = <int>{};
    // courtyard gardens: open cells walled in on three or four sides.
    for (var y = 0; y < t.height; y++) {
      for (var x = 0; x < t.width; x++) {
        if (!open(x, y)) continue;
        var walls = 0;
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          if (built(x + dx, y + dy)) walls++;
        }
        if (walls < 3) continue;
        if (!stepSet.contains(t.index(x, y))) gardens.add(t.index(x, y));
        if (built(x, y + 1) || open(x, y + 1)) entrances.add(t.index(x, y));
      }
    }

    // reserve fountains before routing roads. Plant around the finished paths.
    _commons(open);
    _promenades(open);
    _paths(steps);
    _lanes();
    // the public square and any paths through a cloister have first claim.
    for (final plan in layout.complexes.values.toSet()) {
      if (plan.form != BuildingForm.cloister) continue;
      for (var y = plan.top + 1; y < plan.bottom; y++) {
        for (var x = plan.left + 1; x < plan.right; x++) {
          final i = t.index(x, y);
          if (open(x, y) && !clears(i)) gardens.add(i);
        }
      }
    }
    _furnish();
    final shopfronts = <int>{};
    for (final e in paths.entries) {
      final i = e.key, x = i % w, y = i ~/ w;
      final river = t.at(x, y) == Ground.river;
      final boardwalk = t.at(x, y).afloat;
      // count both approaches, including houses beyond the first riverbank.
      final radius = river ? 3 : 2;
      var busy = 0, tall = false;
      for (var dy = -radius; dy <= radius; dy++) {
        for (var dx = -radius; dx <= radius; dx++) {
          final h = town.heightAt(x + dx, y + dy);
          if (h > 0) busy++;
          if (h >= 3) tall = true;
        }
      }
      final busyPath = busy >= 6 || (!river && tall);
      if (busyPath && stepSet.contains(i) && _bits(e.value) > 1) {
        shopfronts.add(i - w);
      }
      items.add(
        Detail(
          river || boardwalk ? Kind.bridge : Kind.path,
          x,
          y,
          // cobbles or stone; a boardwalk over still water.
          variant: boardwalk ? 2 : (busyPath ? 1 : 0),
          mask: e.value,
        ),
      );
    }

    // lamps, signposts and benches along the network.
    final lamps = [
      for (final d in items)
        if (d.kind == Kind.lamp) t.index(d.x, d.y),
    ];
    final benches = [
      for (final d in items)
        if (d.kind == Kind.bench) t.index(d.x, d.y),
    ];
    bool near(List<int> cells, int i, int r) => cells.any(
      (j) => (j % w - i % w).abs() <= r && (j ~/ w - i ~/ w).abs() <= r,
    );
    // every hamlet apart from the town keeps a lantern by its first door.
    final firstDoor = <int, int>{};
    for (final step in hamlets.keys.toList()..sort()) {
      firstDoor.putIfAbsent(hamlets[step]!, () => step);
    }
    for (final MapEntry(key: h, value: i) in firstDoor.entries) {
      final x = i % w, y = i ~/ w;
      if (h == mainHamlet || t.at(x, y).water || near(lamps, i, 2)) continue;
      lamps.add(i);
      items.add(
        Detail(
          Kind.lamp,
          x,
          y,
          sprite: 'streetlamp-b',
          dx: _freeSide(paths[i] ?? 0) * 4.0,
          dy: -4,
        ),
      );
    }
    for (final i in (paths.keys.toList()..sort())) {
      final x = i % w, y = i ~/ w, mask = paths[i]!;
      // bridges and boardwalks stay bare.
      if (t.at(x, y).water || spaces.containsKey(i)) continue;
      final links = _bits(mask);
      final corner = links == 2 && (mask & (mask >> 4 | mask << 4) & 255) == 0;
      final h = hash(seed, i, 21);
      if ((links >= 3 || corner || h % 6 == 0) &&
          paths.length >= 4 &&
          !near(lamps, i, 2)) {
        lamps.add(i);
        final side = _freeSide(mask);
        items.add(
          Detail(
            Kind.lamp,
            x,
            y,
            sprite: h.isEven ? 'streetlamp-a' : 'streetlamp-b',
            dx: side * 4.0,
            dy: -4,
          ),
        );
        continue;
      }
      if (links >= 3 && h % 3 == 0) {
        items.add(Detail(Kind.sign, x, y, sprite: 'signpost', dx: -4, dy: -3));
        continue;
      }
      var scenic = false;
      for (final (dx, dy) in dirs) {
        final nx = x + dx, ny = y + dy;
        if (!t.inside(nx, ny)) continue;
        final g = t.at(nx, ny);
        if (gardens.contains(t.index(nx, ny)) ||
            _water(g) ||
            g == Ground.river) {
          scenic = true;
        }
      }
      if (scenic && h % 3 == 1 && !near(benches, i, 3)) {
        benches.add(i);
        items.add(Detail(Kind.bench, x, y, variant: _freeSide(mask) + 1));
      }
    }

    // garden contents.
    const flowers = [
      'season-flowers',
      'habitat-red-flower',
      'habitat-violet-flower',
    ];
    for (final i in gardens) {
      final x = i % w, y = i ~/ w, h = hash(seed, i, 22);
      switch (h % 5) {
        case 0:
          items.add(
            Detail(Kind.garden, x, y, variant: 0, sprite: 'court-well'),
          );
        case 1:
          items.add(
            Detail(Kind.garden, x, y, variant: 1, sprite: 'oak', dy: -2),
          );
        case 2:
          items
            ..add(
              Detail(
                Kind.garden,
                x,
                y,
                variant: 2,
                sprite: 'flower-pot',
                dx: -3,
              ),
            )
            ..add(
              Detail(
                Kind.garden,
                x,
                y,
                variant: 3,
                sprite: 'garden-table',
                dx: 3,
                dy: 1,
              ),
            );
        default:
          for (var k = 0; k < 3; k++) {
            items.add(
              Detail(
                Kind.garden,
                x,
                y,
                variant: 4 + k,
                sprite: k == 1
                    ? 'habitat-rounded-shrub'
                    : flowers[(h >> 4 + k) % 3],
                dx: (k - 1) * 4.0,
                dy: k == 1 ? -3 : 2,
              ),
            );
          }
      }
    }

    // frame the open end, or the front wall of a closed court.
    for (final i in entrances) {
      final x = i % w, y = i ~/ w, front = built(x, y + 1);
      items.add(
        Detail(
          Kind.arch,
          x,
          front ? y + 1 : y,
          sprite: 'yard-arch',
          dy: front ? -town.lift(x, y + 1) : 5,
        ),
      );
    }

    // one dock per waterside structure, with a wider pier at warehouses.
    final spans = aqueducts(town);
    final best =
        <int, (int, int, int, int)>{}; // anchor -> hash, cell, dir, len
    for (final i in town.storeys.keys) {
      final x = i % w, y = i ~/ w, anchor = layout.anchor[i]!;
      for (final d in const [2, 0, 4, 6]) {
        final (dx, dy) = dirs[d];
        var len = 0;
        while (len < 3) {
          final nx = x + dx * (len + 1), ny = y + dy * (len + 1);
          if (!t.inside(nx, ny) ||
              built(nx, ny) ||
              spans.contains(t.index(nx, ny)) ||
              paths.containsKey(t.index(nx, ny)) ||
              !_water(t.at(nx, ny))) {
            break;
          }
          len++;
        }
        if (len == 0) continue;
        // an island's jetty faces south, where its rowboat can be seen.
        final island = t.ground[i].afloat && layout.reach[i] == 0;
        final h = island && d == 2 ? -1 : hash(seed, i, 23 + d);
        final prev = best[anchor];
        if (prev == null || h < prev.$1) best[anchor] = (h, i, d, len);
      }
    }
    layout.landmarks.addAll(
      landmarks(
        town,
        spans: spans,
        shopfronts: shopfronts,
        courts: entrances,
        docks: {for (final jetty in best.values) jetty.$2},
      ),
    );
    for (final i in spans) {
      if (!town.storeys.containsKey(i)) {
        items.add(Detail(Kind.aqueduct, i % w, i ~/ w));
      }
    }
    for (final (h, i, d, avail) in best.values) {
      final pier = layout.landmarks[i] == Landmark.warehouse;
      final len = pier ? avail : 1 + h % avail;
      final x = i % w, y = i ~/ w;
      final (dx, dy) = dirs[d];
      for (var k = 1; k <= len; k++) {
        final cx = x + dx * k, cy = y + dy * k, j = t.index(cx, cy);
        if (jetties.containsKey(j)) break;
        jetties[j] = d;
        items.add(Detail(pier ? Kind.pier : Kind.jetty, cx, cy, variant: d));
        if (k == len) docks[j] = i;
      }
    }
    // add the crosspiece last so it cannot cut off a neighbouring jetty.
    for (final e in docks.entries) {
      if (layout.landmarks[e.value] != Landmark.warehouse) continue;
      final d = jetties[e.key]!;
      final (dx, dy) = dirs[d];
      for (final side in [-1, 1]) {
        final x = e.key % w + dy * side, y = e.key ~/ w + dx * side;
        if (!t.inside(x, y) || !_water(t.at(x, y)) || built(x, y)) continue;
        final j = t.index(x, y);
        if (spans.contains(j) || jetties.containsKey(j)) continue;
        jetties[j] = d;
        items.add(Detail(Kind.pier, x, y, variant: (d + 2) % 8));
      }
    }

    // keep turning wheels off crossings and out of each other's way.
    final used = <int>{};
    for (final i in town.storeys.keys.toList()..sort()) {
      if (town.storeys[i] != 2 || layout.landmarks.containsKey(i)) continue;
      for (final d in [2, 0, 4]) {
        final (dx, dy) = dirs[d];
        final x = i % w + dx, y = i ~/ w + dy;
        if (!t.inside(x, y) || t.at(x, y) != Ground.river) continue;
        final j = t.index(x, y);
        if (paths.containsKey(j) || spans.contains(j) || !used.add(j)) continue;
        layout.landmarks[i] = Landmark.watermill;
        layout.wheelSide[i] = dx;
        break;
      }
    }

    // the three-storey curtain walls link the existing flag towers.
    for (final e in layout.complexes.entries) {
      if (e.value.form != BuildingForm.castle) continue;
      final site = layout.landmarks[e.key];
      if (site == null || site == Landmark.clock || site == Landmark.bell) {
        layout.landmarks[e.key] = Landmark.castle;
      }
    }
    addFrontageBuildings(town, layout.landmarks);
    _frontages(open);
    _districts();

    // reserve landmark roofs for their own fittings.
    for (final e in town.storeys.entries) {
      final i = e.key, x = i % w, y = i ~/ w, h = e.value;
      final landmark = layout.landmarks[i];
      final chimney = switch (landmark) {
        Landmark.bakery || Landmark.bathhouse => h == 2,
        Landmark.hearthHall || Landmark.harvestHall => h == 4,
        Landmark.blacksmith || Landmark.pottery => h == 3,
        // one flue over the pair of tall halves.
        Landmark.smokehouse => h == 3 && town.heightAt(x - 1, y) == 3,
        null =>
          !layout.complexes.containsKey(i) &&
              layout.houses[i]!.roof != Roof.garden &&
              hash(seed, i, 24) % 5 == 0,
        _ => false,
      };
      if (landmark == Landmark.bell) {
        items.add(Detail(Kind.belfry, x, y, variant: h, sprite: 'civic-bell'));
      } else if (chimney && town.heightAt(x, y - 1) < h) {
        items.add(Detail(Kind.chimney, x, y, variant: h));
      }
    }

    // span a dry lane at the second storey, leaving the ground free.
    for (final i in town.storeys.keys) {
      final x = i % w, y = i ~/ w;
      if (!built(x + 2, y) || !open(x + 1, y)) continue;
      if (t.at(x, y).afloat || t.at(x + 2, y).afloat) {
        continue;
      }
      final gap = t.index(x + 1, y);
      if (entrances.contains(gap) ||
          gardens.contains(gap) ||
          spaces.containsKey(gap)) {
        continue;
      }
      if (town.heightAt(x, y) >= 2 && town.heightAt(x + 2, y) >= 2) {
        items.add(Detail(Kind.walkway, x + 1, y));
      } else if (hash(seed, i, 25) % 3 != 0) {
        items.add(Detail(Kind.line, x, y));
      }
    }

    // yards beside small houses; crates or flower pots by doors.
    for (var y = 0; y < t.height; y++) {
      for (var x = 0; x < t.width; x++) {
        final i = t.index(x, y);
        if (!open(x, y) || clears(i)) {
          continue;
        }
        final hw = town.heightAt(x - 1, y), he = town.heightAt(x + 1, y);
        final small = (hw > 0 && hw <= 2) || (he > 0 && he <= 2);
        final h = hash(seed, i, 26);
        if (!small || h % 4 != 0) continue;
        yards.add(i);
        const animals = ['vegetables', 'yard-chicken', 'yard-goat', 'yard-dog'];
        items
          ..add(
            Detail(Kind.yard, x, y, variant: 0, sprite: 'yard-fence', dy: 3),
          )
          ..add(
            Detail(
              Kind.yard,
              x,
              y,
              variant: 1,
              sprite: animals[(h >> 3) % 4],
              dy: -2,
            ),
          );
      }
    }
    final furnished = {
      for (final d in items)
        if (!groundLayer(d.kind)) t.index(d.x, d.y),
    };
    for (final s in steps) {
      if (spaces.containsKey(s)) continue;
      final x = s % w, y = s ~/ w, h = hash(seed, s, 27);
      final side = h.isEven ? -4.0 : 4.0;
      final district = layout.districts[s - w];
      if (district != null) {
        if (furnished.contains(s) || h % 3 == 0) continue;
        final pair = switch (district) {
          District.harbour => ('ferry-barrel', 'ferry-crate'),
          District.market => ('market-basket', 'workshop-bread'),
          District.craft => ('works-logs', 'workshop-anvil'),
          District.garden => ('habitat-rounded-shrub', 'season-flowers'),
          District.civic => ('works-bust', 'reading-lantern'),
          District.castle => ('works-buckler', 'workshop-shield'),
          District.residential => ('flower-pot', 'habitat-leafy-shoot'),
        };
        items.add(
          Detail(
            Kind.doorstep,
            x,
            y,
            variant: district.index,
            sprite: (h >> 2).isEven ? pair.$1 : pair.$2,
            dx: side,
          ),
        );
        continue;
      }
      var wet = false;
      for (var dy = -3; dy <= 3 && !wet; dy++) {
        for (var dx = -3; dx <= 3 && !wet; dx++) {
          wet = t.inside(x + dx, y + dy) && _water(t.at(x + dx, y + dy));
        }
      }
      if (wet && h % 3 != 0) {
        items.add(
          Detail(
            Kind.crate,
            x,
            y,
            sprite: (h >> 2).isEven ? 'ferry-barrel' : 'ferry-crate',
            dx: side,
            dy: -3,
          ),
        );
      } else if (!wet && h % 3 == 0) {
        items.add(
          Detail(Kind.crate, x, y, sprite: 'flower-pot', dx: side, dy: -3),
        );
      }
    }

    _transit(open);
    for (final d in items) {
      byKey[d.key] = d;
    }
  }

  final Town town;
  late final TownLayout layout;
  final paths = <int, int>{}; // cell -> link mask
  // doorstep -> its hamlet (a group joined by roads), and the biggest one.
  final hamlets = <int, int>{};
  int mainHamlet = -1;
  // each hamlet's trade, from the land around its first doorstep: 0 fishing,
  // 1 woodcutting, 2 farmstead (not the main town); and the water by fishers.
  final trades = <int, int>{};
  final fishingWater = <int>{};
  final gardens = <int>{};
  final spaces = <int, Kind>{};
  final obstacles = <int>{}; // solid fittings off paths and doorsteps
  final yards = <int>{};
  final docks = <int, int>{}; // tip -> building
  final jetties = <int, int>{}; // cell -> direction from the house
  final items = <Detail>[];
  final byKey = <int, Detail>{};

  /// the railway to a far hamlet and the tram, if there are any (34).
  Track? railway, tram;
  final rails = <int>{}; // cells the railway keeps clear

  void _transit(bool Function(int, int) open) {
    final t = town.terrain, w = t.width;
    railway = layRailway(this, open);
    tram = findTram(this);
    void lay(Track line, int extra) {
      for (var k = 0; k < line.cells.length; k++) {
        final i = line.cells[k];
        final wet = t.ground[i] == Ground.river ? railBridge : 0;
        items.add(
          Detail(
            Kind.rail,
            i % w,
            i ~/ w,
            variant: extra == 0 ? 0 : 1,
            mask: line.sides(k) | extra | wet,
          ),
        );
      }
    }

    if (railway case final line?) {
      rails.addAll(line.cells);
      for (final s in line.stations) {
        rails.addAll([s, s + 1]);
        items.add(Detail(Kind.station, s % w, s ~/ w));
      }
      lay(line, 0);
    }
    if (tram case final line?) lay(line, railStreet);
  }

  /// what the town has left standing out in the wild (32).
  late final wild = standingWild(this);

  /// cells whose wild props (trees, flowers) make way for the town.
  bool clears(int i) =>
      paths.containsKey(i) ||
      gardens.contains(i) ||
      yards.contains(i) ||
      rails.contains(i) ||
      spaces.containsKey(i);

  // links every doorstep into one network: repeatedly grow the cheapest route
  // from the network so far to the nearest unlinked doorstep.
  void _paths(List<int> steps) {
    if (steps.isEmpty) return;
    final t = town.terrain, w = t.width, n = t.ground.length;
    final cost = Float64List(n);
    for (var i = 0; i < n; i++) {
      final x = i % w, y = i ~/ w;
      final g = t.ground[i];
      cost[i] = town.heightAt(x, y) > 0 || obstacles.contains(i)
          ? double.infinity
          : switch (g) {
              Ground.meadow => 1,
              Ground.beach => 1.4,
              Ground.forest => 1.8,
              Ground.wetland => 2.5,
              Ground.river => 8,
              // boardwalks, only as far out as they reach.
              _ when layout.reach[i] == 1 => 5,
              _ => double.infinity,
            };
      if (gardens.contains(i)) cost[i] = 6;
    }
    for (final s in steps) {
      paths[s] = 1 << 6; // a doorstep links north to its door
    }
    // one Dijkstra run (4 directions): cells that join the network drop to distance 0 and
    // spread again, so each doorstep is reached from the nearest network.
    // Each doorstep's road is kept as a chain: its cells from the doorstep
    // out to the cell where it met the network, and what it cost. Roads too
    // long for the places they join are dropped afterwards, so a far group of
    // buildings keeps its own lanes as a hamlet (see _hamlets).
    final chains = <List<int>>[], costs = <double>[], meets = <int>[];
    final owner = Int32List(n)..fillRange(0, n, -1);
    final at = Int32List(n);
    final todo = Uint8List(n), tree = Uint8List(n);
    for (final s in steps.skip(1)) {
      todo[s] = 1;
    }
    var remaining = steps.length - 1;
    final dist = Float64List(n)..fillRange(0, n, double.infinity);
    // what a road weighs against the hamlet limit: like its cost, except
    // boardwalks count as plain distance (whether a boardwalk can reach at
    // all is already settled by the layout's reach).
    final span = Float64List(n);
    final prev = Int32List(n)..fillRange(0, n, -1);
    final heap = CellHeap();
    void join(int i) {
      tree[i] = 1;
      dist[i] = 0;
      span[i] = 0;
      heap.push(i, 0);
    }

    join(steps.first);
    chains.add([steps.first]);
    costs.add(0);
    meets.add(-1);
    owner[steps.first] = 0;
    while (remaining > 0 && heap.isNotEmpty) {
      final (i, di) = heap.pop();
      if (di > dist[i]) continue; // stale entry
      if (todo[i] == 1) {
        todo[i] = 0;
        remaining--;
        final c = chains.length, cells = <int>[], weight = span[i];
        var k = i;
        while (tree[k] == 0) {
          owner[k] = c;
          at[k] = cells.length;
          cells.add(k);
          join(k);
          if (prev[k] < 0) break;
          k = prev[k];
        }
        chains.add(cells);
        costs.add(weight);
        meets.add(tree[k] == 1 && owner[k] != c ? k : -1);
        continue;
      }
      final x = i % w, y = i ~/ w;
      for (var d = 0; d < 8; d += 2) {
        // orthogonal steps only: the road tiles join on cell edges.
        final (dx, dy) = dirs[d];
        final nx = x + dx, ny = y + dy;
        if (!t.inside(nx, ny)) continue;
        final j = t.index(nx, ny);
        if (cost[j].isInfinite) continue;
        final slope = (t.elevation[j] - t.elevation[i]).abs() * 20;
        final nd = dist[i] + cost[j] + slope;
        if (nd < dist[j]) {
          dist[j] = nd;
          span[j] =
              span[i] +
              (t.ground[j].water && cost[j] == 5 ? 1 : cost[j]) +
              slope;
          prev[j] = i;
          heap.push(j, nd);
        }
      }
    }
    _hamlets(chains, costs, meets, owner, at, steps);
  }

  /// lays the roads, keeping each one only if it is short enough for the
  /// places it joins: up to 12 + 2√size in road cost, where size counts the
  /// doors of the larger side, so a bigger town builds longer roads. A lone cottage joins within about 14 meadow
  /// cells; a 25-door village reaches 22. Cheap links are taken first, so
  /// clusters grow before their long roads are judged.
  void _hamlets(
    List<List<int>> chains,
    List<double> costs,
    List<int> meets,
    Int32List owner,
    Int32List at,
    List<int> steps,
  ) {
    final m = chains.length;
    final parent = List<int>.generate(m, (k) => k), size = List.filled(m, 1);
    int find(int a) {
      while (parent[a] != a) {
        a = parent[a] = parent[parent[a]];
      }
      return a;
    }

    final keep = List.filled(m, false)..[0] = true;
    final order =
        [
          for (var c = 1; c < m; c++)
            if (meets[c] >= 0) c,
        ]..sort((a, b) {
          final byCost = costs[a].compareTo(costs[b]);
          return byCost != 0 ? byCost : a.compareTo(b);
        });
    for (final c in order) {
      final a = find(c), b = find(owner[meets[c]]);
      if (a == b) continue;
      final limit = 12 + 2 * math.sqrt(math.max(size[a], size[b]));
      if (costs[c] > limit) continue;
      keep[c] = true;
      parent[a] = b;
      size[b] += size[a];
    }
    final doors = <int, int>{};
    for (var c = 0; c < m; c++) {
      final h = find(c);
      hamlets[chains[c].first] = h;
      doors[h] = (doors[h] ?? 0) + 1;
    }
    // a door no road can reach (an island) is a hamlet of its own.
    for (final s in steps) {
      if (hamlets.containsKey(s)) continue;
      hamlets[s] = m + s;
      doors[m + s] = 1;
    }
    for (final h in doors.keys.toList()..sort()) {
      if (mainHamlet < 0 || doors[h]! > doors[mainHamlet]!) mainHamlet = h;
    }
    final t = town.terrain, w = t.width;
    for (final step in hamlets.keys.toList()..sort()) {
      final h = hamlets[step]!;
      if (h == mainHamlet) continue;
      final first = !trades.containsKey(h);
      final hx = step % w, hy = step ~/ w;
      var water = 0, wood = 0;
      for (var v = hy - 4; v <= hy + 4; v++) {
        for (var u = hx - 4; u <= hx + 4; u++) {
          if (!t.inside(u, v)) continue;
          final g = t.at(u, v);
          if (g.water) water++;
          if (g == Ground.forest) wood++;
        }
      }
      if (first) trades[h] = water >= 8 ? 0 : (wood >= 12 ? 1 : 2);
      if (trades[h] != 0) continue;
      for (var v = hy - 4; v <= hy + 4; v++) {
        for (var u = hx - 4; u <= hx + 4; u++) {
          if (t.inside(u, v) && t.at(u, v).water) {
            fishingWater.add(t.index(u, v));
          }
        }
      }
    }
    // a dropped road still keeps the stretch that kept roads branch from.
    final reach = List.filled(m, 0);
    for (var c = 0; c < m; c++) {
      reach[c] = keep[c] ? chains[c].length - 1 : 0;
    }
    for (var c = m - 1; c > 0; c--) {
      final p = meets[c];
      if (p < 0 || !keep[c]) continue;
      final o = owner[p];
      if (at[p] > reach[o]) reach[o] = at[p];
    }
    for (var c = 0; c < m; c++) {
      final cells = chains[c];
      for (var k = 0; k < reach[c]; k++) {
        _link(cells[k], cells[k + 1]);
      }
      if (keep[c] && meets[c] >= 0) _link(cells.last, meets[c]);
    }
  }

  // lanes people wore join whatever road or lane they touch.
  void _lanes() {
    final t = town.terrain, w = t.width;
    final open = [
      for (final i in town.lanes.toList()..sort())
        if (!town.storeys.containsKey(i) &&
            !t.ground[i].water &&
            !obstacles.contains(i))
          i,
    ];
    final added = <int>[];
    for (final i in open) {
      if (paths.containsKey(i)) continue;
      paths[i] = 0;
      added.add(i);
    }
    for (final i in added) {
      final x = i % w, y = i ~/ w;
      for (var d = 0; d < 8; d += 2) {
        final (dx, dy) = dirs[d];
        if (!t.inside(x + dx, y + dy)) continue;
        final j = t.index(x + dx, y + dy);
        if (!paths.containsKey(j) || paths[i]! & 1 << d != 0) continue;
        _link(i, j);
      }
    }
  }

  void _link(int a, int b) {
    final w = town.terrain.width;
    final dx = b % w - a % w, dy = b ~/ w - a ~/ w;
    final d = dirs.indexOf((dx, dy));
    paths[a] = (paths[a] ?? 0) | 1 << d;
    paths[b] = (paths[b] ?? 0) | 1 << (d + 4) % 8;
  }
}

int _bits(int m) {
  var c = 0;
  for (; m != 0; m &= m - 1) {
    c++;
  }
  return c;
}

// -1 for the west side of a path cell, 1 for the east, whichever is free.
int _freeSide(int mask) => mask & 1 != 0 && mask & 16 == 0 ? -1 : 1;

// min-heap of (cell, priority), ties broken by cell index.
class CellHeap {
  final _cells = <int>[];
  final _keys = <double>[];
  bool get isNotEmpty => _cells.isNotEmpty;

  bool _less(int a, int b) =>
      _keys[a] < _keys[b] || (_keys[a] == _keys[b] && _cells[a] < _cells[b]);

  void _swap(int a, int b) {
    final c = _cells[a], k = _keys[a];
    _cells[a] = _cells[b];
    _keys[a] = _keys[b];
    _cells[b] = c;
    _keys[b] = k;
  }

  void push(int cell, double key) {
    _cells.add(cell);
    _keys.add(key);
    var c = _cells.length - 1;
    while (c > 0) {
      final p = (c - 1) >> 1;
      if (!_less(c, p)) break;
      _swap(c, p);
      c = p;
    }
  }

  (int, double) pop() {
    final top = (_cells.first, _keys.first);
    final lc = _cells.removeLast(), lk = _keys.removeLast();
    if (_cells.isNotEmpty) {
      _cells[0] = lc;
      _keys[0] = lk;
      var p = 0;
      while (true) {
        final l = p * 2 + 1, r = l + 1;
        var m = p;
        if (l < _cells.length && _less(l, m)) m = l;
        if (r < _cells.length && _less(r, m)) m = r;
        if (m == p) break;
        _swap(m, p);
        p = m;
      }
    }
    return top;
  }
}
