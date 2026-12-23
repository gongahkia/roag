part of 'residents.dart';

typedef _Stop = ({
  int cell,
  Doing activity,
  int facing,
  String? prop, // held, or set down beside them when [ground]
  bool ground,
  double from, // the part of the day it happens in
  double to,
});

typedef _Add = void Function(
  int x,
  int y,
  Doing activity, [
  int facing,
  String? prop,
  bool ground,
  (double, double) when,
]);

typedef _Slot = ({int cell, double ox, double oy, int facing});

// morning, daytime and evening outings, as fractions of the day.
const _morning = (.09, .35), _daytime = (.09, .66), _evening = (.55, .76);

extension on Residents {
  void _season(double day) {
    _f = day - day.floorToDouble();
    _day = day;
    final season = Seasons(day, t.landscape);
    _snowy = season.snow >= .5;
    _warmth = season.warmth;
    _butterflies = _f >= .09 && _f < .66 && season.index < 2 && !_snowy;
  }

  void _streetLife(Details details) {
    final stops = <int, _Stop>{}; // by cell, then by part of the day
    final planted = {
      for (final d in details.items)
        if (d.kind == Kind.planting) t.index(d.x, d.y),
    };
    final w = t.width;
    var keep = false; // neighbourhood outings leave earlier ones in place
    void add(
      int x,
      int y,
      Doing activity, [
      int facing = 0,
      String? prop,
      bool ground = false,
      (double, double) when = _daytime,
    ]) {
      if (!t.inside(x, y)) return;
      final i = t.index(x, y);
      // on water, only decks: jetties and boardwalks.
      if (_cost[i].isInfinite ||
          (t.ground[i].water && _cost[i] > 1) ||
          planted.contains(i)) {
        return;
      }
      final key = i * 2 + (when == _evening ? 1 : 0);
      if (keep && stops.containsKey(key)) return;
      stops[key] = (
        cell: i,
        activity: activity,
        facing: facing,
        prop: prop,
        ground: ground,
        from: when.$1,
        to: when.$2,
      );
    }

    for (final d in details.items) {
      final x = d.x, y = d.y;
      switch (d.kind) {
        case Kind.field:
          add(x, y, Doing.farm);
        case Kind.stall || Kind.seating || Kind.fountain:
          // face the table, stall or fountain from either side of it.
          final activity = d.kind == Kind.stall ? Doing.trade : Doing.meet;
          add(x - 1, y, activity, 1);
          add(x + 1, y, activity, -1);
          if (d.kind == Kind.stall) add(x, y + 1, activity);
          if (d.kind == Kind.seating) {
            // a mug at the café tables after work.
            for (final s in const [-1, 1]) {
              add(x + s, y, Doing.meet, -s, 'workshop-mug', false, _evening);
            }
          }
        case Kind.park:
          // some lawns hold a picnic instead of a stroll.
          if (d.mask == 0) {
            hash(t.seed, t.index(x, y), 33).isEven
                ? add(x, y, Doing.sit, 1, 'works-grapes', true)
                : add(x, y, Doing.meet);
          }
        case Kind.promenade:
          add(x, y, Doing.meet, dirs[d.variant].$1);
        default:
          break;
      }
    }
    for (final i in details.layout.doors) {
      final activity = switch (details.layout.landmarks[i]) {
        Landmark.market || Landmark.shop => Doing.trade,
        Landmark.warehouse => Doing.haul,
        _ => null,
      };
      if (activity != null) add(i % w, i ~/ w + 1, activity);
    }
    // a drink at the end of a jetty as the light goes.
    for (final e in _jettyEnds.entries) {
      final (dx, _) = dirs[e.value];
      final i = e.key;
      add(i % w, i ~/ w, Doing.meet, dx, 'workshop-mug', false, _evening);
    }
    keep = true;
    _neighbourhoods(details.layout, add);
    _wildSites(details, add);
    _artists(details, add);
    _beaches(details, add);
    _stops = stops.values.toList();
    final current = _stops.toSet();
    for (final p in people) {
      final stop = p._stop;
      if (stop != null &&
          stop.activity != Doing.listen &&
          stop.activity != Doing.sell &&
          stop.activity != Doing.shop &&
          !current.contains(stop)) {
        _stopWalking(p);
      }
    }
  }

  // one small doorstep activity per structure, chosen by its neighbourhood.
  void _neighbourhoods(TownLayout layout, _Add add) {
    final w = t.width, seen = <int>{};
    final tundra = t.landscape == Landscape.tundra;
    for (final door in layout.doors.toList()..sort()) {
      if (!seen.add(layout.anchor[door] ?? door)) continue;
      final district = districtAt(layout, door);
      if (district == null) continue;
      final x = door % w, y = door ~/ w + 1, h = hash(t.seed, door, 32);
      final pick = h.isEven;
      final site = layout.landmarks[door] != null;
      switch (district) {
        case District.harbour:
          add(x, y, Doing.haul, 0, pick ? 'ferry-barrel' : 'ferry-crate');
        case District.market:
          add(x, y, Doing.trade, 0, 'workshop-bread', false, _morning);
        case District.craft:
          site
              ? add(x, y, Doing.work, 1, 'workshop-anvil', true)
              : add(x, y, Doing.haul, 0, 'works-logs');
        case District.garden:
          add(x, y, Doing.work, pick ? 1 : -1, 'flower-pot', true);
        case District.civic:
          final book = pick ? 'workshop-open-book' : 'workshop-scroll';
          add(x, y, Doing.sit, 0, book);
        case District.castle:
          final arms = pick ? 'workshop-shield' : 'works-buckler';
          add(x, y, Doing.meet, 0, arms, false, (.09, .76));
        case District.residential:
          if (h % 4 == 1) {
            final tune = pick ? 'workshop-lute' : 'workshop-harp';
            add(x, y, Doing.meet, 0, tune, false, (.4, .76));
          }
      }
      // tundra homes light a small fire outside on cold evenings.
      if (tundra &&
          h % 3 == 0 &&
          (district == District.residential || district == District.garden)) {
        add(x, y, Doing.sit, 1, 'works-hearth', true, _evening);
      }
    }
  }

  // people gather by tall caps at dusk, or polish tall crystals by day.
  void _wildSites(Details details, _Add add) {
    final caps = t.landscape == Landscape.mushroomForest;
    if (!caps && t.landscape != Landscape.crystalHighlands) return;
    final w = t.width, near = <int>{};
    for (final b in town.storeys.keys) {
      for (var dy = -6; dy <= 6; dy++) {
        for (var dx = -6; dx <= 6; dx++) {
          if (t.inside(b % w + dx, b ~/ w + dy)) near.add(b + dy * w + dx);
        }
      }
    }
    var count = 0;
    for (final p in t.props) {
      if (p.scale <= 1 || count >= 12) continue;
      final i = t.index(p.x, p.y);
      if (!near.contains(i) || details.clears(i)) continue;
      if (town.storeys.containsKey(i)) continue;
      // stand to one side, facing it.
      final side = hash(t.seed, i, 34).isEven ? 1 : -1;
      if (!t.inside(p.x + side, p.y)) continue;
      if (_cost[i + side].isInfinite) continue;
      count++;
      caps
          ? add(p.x + side, p.y, Doing.meet, -side, null, false, _evening)
          : add(p.x + side, p.y, Doing.work, -side, 'winter-sparkles', true);
    }
  }

  // in the desert, many head indoors from the midday heat.
  bool _siesta(Person p, int from) {
    if (t.landscape != Landscape.desert || _f < .3 || _f >= .45) return false;
    if (rng.nextDouble() >= .6) return false;
    final home = _homeDoor[p.home];
    final route = home == null ? null : _route(from, home);
    if (route == null) return false;
    _walk(p, route);
    _plans[p] = Doing.inside;
    p.wait = (.45 - _f) * secondsPerDay + rng.nextDouble() * 6;
    return true;
  }

  // prefer a nearby outing, with room for one visitor per spot.
  bool _visit(Person p, int from) {
    if (_stops.isEmpty || rng.nextDouble() >= .42) return false;
    _Stop? best;
    var distance = 25;
    final w = t.width;
    for (var k = 0; k < 5; k++) {
      final stop = _stops[rng.nextInt(_stops.length)];
      if (_snowy && stop.activity == Doing.farm) continue;
      if (stop.activity == Doing.bask) continue; // see _sunny
      if (_f < stop.from || _f >= stop.to) continue;
      final i = stop.cell;
      final d = (i % w - from % w).abs() + (i ~/ w - from ~/ w).abs();
      if (d >= distance || people.any((q) => q._stop?.cell == i)) continue;
      best = stop;
      distance = d;
    }
    if (best == null) return false;
    final route = _route(from, best.cell);
    if (route == null) return false;
    _walk(p, route);
    p._stop = best;
    return true;
  }

  bool _habitat(Critter kind, int i) {
    if (i < 0 || town.storeys.containsKey(i) || _details!.clears(i)) {
      return false;
    }
    final g = t.ground[i];
    return kind == Critter.crab
        ? g == Ground.beach
        : g == Ground.meadow || g == Ground.forest;
  }

  void _wildlife(Details details, List<Detail> grown, Set<int> near) {
    final flowers = <int>{
      for (final d in grown)
        if (d.kind == Kind.growth && d.variant <= 1) t.index(d.x, d.y),
      for (final d in details.items)
        if (d.kind == Kind.orchard ||
            (d.kind == Kind.planting && d.sprite == 'season-flowers'))
          t.index(d.x, d.y),
    };
    for (final a in animals) {
      if (a.kind == Critter.butterfly) {
        if (!flowers.contains(a.cell)) a.gone = true;
      } else if (a.kind == Critter.rabbit || a.kind == Critter.crab) {
        if (!near.contains(a.cell) ||
            !_habitat(a.kind, a.cell) ||
            !_habitat(a.kind, _cellAt(a.x, a.y)) ||
            !_habitat(a.kind, _cellAt(a.tx, a.ty))) {
          a.gone = true;
        }
      }
    }

    void populate(
      Critter kind,
      String sprite,
      List<int> sites,
      int density,
      int limit,
    ) {
      final count = math.min(limit, (sites.length / density).ceil());
      final present = animals.where((a) => !a.gone && a.kind == kind);
      final occupied = <int>{};
      for (final a in present) {
        occupied.addAll([a.cell, _cellAt(a.x, a.y), _cellAt(a.tx, a.ty)]);
      }
      sites.removeWhere(occupied.contains);
      _resize(kind, math.min(count, present.length + sites.length), (_) {
        final i = sites.removeAt(rng.nextInt(sites.length));
        return Animal(kind, sprite, i, _cx(i), _cy(i));
      });
    }

    for (final kind in [Critter.rabbit, Critter.crab]) {
      final sites = near.where((i) => _habitat(kind, i)).toList();
      if (kind == Critter.rabbit) {
        populate(kind, 'wild-rabbit', sites, 70, 5);
      } else {
        populate(kind, 'shore-crab', sites, 12, 4);
      }
    }
    populate(Critter.butterfly, 'wild-butterfly', flowers.toList(), 4, 6);
  }

  // take one cardinal step at a time, staying close to the original patch.
  void _wander(Animal a) {
    final w = t.width, i = _cellAt(a.x, a.y);
    final start = rng.nextInt(4);
    for (var k = 0; k < 4; k++) {
      final (dx, dy) = dirs[(start + k) % 4 * 2];
      final x = i % w + dx, y = i ~/ w + dy;
      if (!t.inside(x, y) ||
          (x - a.cell % w).abs() > 3 ||
          (y - a.cell ~/ w).abs() > 3) {
        continue;
      }
      final j = t.index(x, y);
      if (!_habitat(a.kind, j)) continue;
      // leave space for a neighbour already there or on its way.
      if (animals.any(
        (b) =>
            b.kind == a.kind &&
            !b.gone &&
            (_cellAt(b.x, b.y) == j || _cellAt(b.tx, b.ty) == j),
      )) {
        continue;
      }
      a.tx = _cx(j);
      a.ty = _cy(j);
      break;
    }
    a.wait = 1 + rng.nextDouble() * 4;
  }

  // up to 32 places in rings around the heart of the celebration,
  // nearest first, one to a cell, all facing in. The cells straight south
  // stay clear so the centrepiece shows.
  void _gathering() {
    final a = celebrations?.anchor ?? -1;
    final slots = <_Slot>[];
    if (a >= 0) {
      final w = t.width, ax = a % w, ay = a ~/ w;
      final places = celebrations!.places;
      for (var r = 1; r <= (places > 16 ? 3 : 2); r++) {
        for (var dy = -r; dy <= r; dy++) {
          for (var dx = -r; dx <= r; dx++) {
            if (math.max(dx.abs(), dy.abs()) != r || slots.length >= places) {
              continue;
            }
            if (dx == 0 && dy > 0) continue;
            if (!t.inside(ax + dx, ay + dy)) continue;
            final j = t.index(ax + dx, ay + dy);
            if (_cost[j].isInfinite || t.ground[j].water) continue;
            final h = hash(t.seed, j, 35);
            final facing = dx != 0 ? -dx.sign : (h.isEven ? 1 : -1);
            slots.add((
              cell: j,
              ox: h % 5 - 2.0,
              oy: (h >> 3) % 3 - 1.0,
              facing: facing,
            ));
          }
        }
      }
    }
    // and someone behind each food stall, once the first few have come.
    for (final s in celebrations?.stands ?? const <Stand>[]) {
      if (slots.length < 6 || _cost[s.cell].isInfinite) continue;
      slots
        ..removeWhere((o) => o.cell == s.cell)
        ..insert(5, (cell: s.cell, ox: 0, oy: -1, facing: 1));
    }
    _slots = slots;
    final current = slots.toSet();
    for (final p in people) {
      if (p._slot != null && !current.contains(p._slot)) _stopWalking(p);
    }
  }

  // join the gathering, or stay on at it, while it lasts.
  bool _celebrate(Person p, Celebration fest, int from) {
    final mine = p._slot;
    if (mine != null && from == mine.cell) {
      p
        ..doing = Doing.celebrate
        ..facing = mine.facing
        ..wait = 3 + rng.nextDouble() * 3;
      return true;
    }
    if (p.leaving || fest.phase > .85) return false;
    if (!celebrations!.invites(p.home, p.slot, _day.floor())) return false;
    final taken = {for (final q in people) ?q._slot};
    final players = fest.kind == Festival.musicNight ? 4 : 2;
    var tries = 0;
    for (final (k, s) in _slots.indexed) {
      if (taken.contains(s)) continue;
      if (tries++ >= 3) break;
      final route = _route(from, s.cell);
      if (route == null) continue;
      p
        .._slot = s
        ..fx = s.ox - p.ox
        ..fy = s.oy - p.oy
        .._cheer = k < players
            ? (k.isEven ? 'workshop-lute' : 'workshop-harp')
            : switch (fest.kind) {
                Festival.harvestFeast ||
                Festival.pumpkinNight ||
                Festival.pearlNight ||
                Festival.lanternFeast ||
                Festival.harbourNight => k % 3 == 0 ? 'workshop-mug' : null,
                Festival.maypole ||
                Festival.blossomFair => k % 4 == 0 ? 'season-flowers' : null,
                _ => null,
              };
      _walk(p, route);
      _plans[p] = Doing.celebrate;
      p.wait = 3;
      return true;
    }
    return false;
  }
}
