part of 'residents.dart';

// children, pairs out for a stroll, painters and street musicians (23c).

const _firstChild = 100, _maxChildren = 40; // children's slots start here

extension on Residents {
  // about one home in four has a child or two, from its second day.
  double _addChildren(List<(int, int)> want, double day) {
    var next = double.infinity, count = 0;
    for (final i in (town.storeys.keys.toList()..sort())) {
      final h = hash(t.seed, i, 961);
      if (h % 4 != 0 || !_homeDoor.containsKey(i)) continue;
      for (var k = 0; k < 1 + (h >> 4) % 2; k++) {
        if (count >= _maxChildren) return next;
        final due = 1.5 + k * .3;
        if (town.age(i) >= due) {
          want.add((i, _firstChild + k));
          count++;
        } else {
          next = math.min(next, day - town.age(i) + due);
        }
      }
    }
    return next;
  }

  // children dash about near home, often after each other; in when it rains
  // and early to bed.
  void _playOut(Person p, int from) {
    final home = _homeDoor[p.home], w = t.width;
    final indoors = p.doing == Doing.inside;
    p
      ..doing = Doing.linger
      ..wait = .4 + rng.nextDouble() * 2;
    if (home == null) return;
    final sleep = _asleep(p);
    if (indoors && sleep <= 0 && _out >= room) {
      p
        ..doing = Doing.inside
        ..wait = 6 + _luck.nextDouble() * 12;
      return;
    }
    if (sleep > 0 || wet > .4 || rng.nextDouble() < .1 || _out > room) {
      final route = _route(from, home);
      if (route == null) return;
      _walk(p, route);
      _plans[p] = Doing.inside;
      p.wait = sleep > 0 ? sleep : 6 + rng.nextDouble() * 14;
      return;
    }
    int far(int a, int b) =>
        math.max((a % w - b % w).abs(), (a ~/ w - b ~/ w).abs());
    int? to;
    if (rng.nextDouble() < .5) {
      final others = [
        for (final q in people)
          if (q.child && q != p && q.doing != Doing.inside && !q.leaving)
            if (far(_cellAt(q.x, q.y), home) <= 5) _cellAt(q.x, q.y),
      ];
      if (others.isNotEmpty) to = others[rng.nextInt(others.length)];
    }
    if (to == null) {
      final x = home % w + rng.nextInt(7) - 3;
      final y = home ~/ w + rng.nextInt(7) - 3;
      if (t.inside(x, y)) to = t.index(x, y);
    }
    if (to == null || to < 0 || _cost[to] > 3) return;
    if (t.ground[to].water) return; // not out along the jetties
    final route = _route(from, to);
    if (route == null || route.length > 14) return;
    _walk(p, route);
    _plans[p] = Doing.linger;
  }

  // now and then someone asks a neighbour standing nearby along for a walk.
  bool _stroll(Person p, int from) {
    if (_f >= .66) return false; // too late to set out
    if (rng.nextDouble() >= (fine > .5 && _f >= .55 ? .5 : .3)) return false;
    Person? mate;
    var best = 144.0;
    for (final q in people) {
      if (q == p || q.child || q.leaving || q.gone || q.alpha < 1) continue;
      if (!const {
        Doing.linger,
        Doing.chat,
        Doing.sit,
        Doing.tend,
      }.contains(q.doing)) {
        continue;
      }
      if (q._stop != null || q._slot != null) continue;
      if (q._lead != null || q._mate != null) continue;
      final d = (q.x - p.x).abs() + (q.y - p.y).abs();
      if (d < best) {
        best = d;
        mate = q;
      }
    }
    if (mate == null) return false;
    final own = _hamletNear(from), w = t.width;
    final at = _cellAt(mate.x, mate.y);
    final sights = [..._junctions, ..._greens, ..._jettyEnds.keys, ..._paths];
    for (var tries = 0; tries < 6; tries++) {
      final to = sights[rng.nextInt(sights.length)];
      final d = (to % w - from % w).abs() + (to ~/ w - from ~/ w).abs();
      if (d < 5 || d > 24 || _hamletNear(to) != own) continue;
      final fetch = _route(from, at), on = _route(at, to);
      if (fetch == null || on == null) continue;
      _walk(p, [...fetch, ...on.skip(1)]);
      _plans[p] = Doing.linger;
      p
        ..wait = 6 + rng.nextDouble() * 8
        .._mate = mate;
      mate
        .._lead = p
        .._met = false
        ..doing = Doing.linger
        .._side = mate.x >= p.x ? 1 : -1
        ..route = const [];
      return true;
    }
    return false;
  }

  // the second of a pair waits to be fetched, then keeps beside the first,
  // whichever way they turn, stepping in close where there is no room.
  void _keepPace(Person q, double dt) {
    final p = q._lead!;
    if (!q._met) {
      q.facing = p.x >= q.x ? 1 : -1;
      if ((p.x - q.x).abs() + (p.y - q.y).abs() > 9) return;
      q._met = true;
    }
    final walking = p.doing == Doing.walk && p.step < p.route.length;
    if (walking) {
      final cell = p.route[p.step];
      final dx = _cx(cell) - p.x, dy = _cy(cell) - p.y;
      if (dx.abs() > dy.abs() + 1) q._side = dx > 0 ? -1 : 1; // just behind
    }
    bool clear(double x, double y) {
      final i = _cellAt(x, y);
      return i >= 0 && _cost[i].isFinite;
    }

    var tx = p.x + q._side * 6;
    final ty = p.y + .5;
    if (!clear(tx, ty)) tx = p.x;
    final dx = tx - q.x, dy = ty - q.y, len = math.sqrt(dx * dx + dy * dy);
    final move = math.min(len, Residents.walkSpeed * 1.5 * dt);
    if (len > .01 && !_held(q.x, q.y, tx, ty)) {
      var x = q.x + dx / len * move, y = q.y + dy / len * move;
      if (!clear(x, y)) (x, y) = (p.x, p.y); // round a tight corner
      q
        ..x = x
        ..y = y
        ..stride += move;
    }
    q
      ..doing = walking || len > 1 ? Doing.walk : Doing.linger
      ..facing = walking ? p.facing : (p.x >= q.x ? 1 : -1);
  }

  // a pair goes its separate ways.
  void _part(Person p) {
    if (p._table != null) {
      p
        .._table = null
        ..fx = 0
        ..fy = 0
        ..dx = 0
        ..dy = 0
        ..hop = 0
        ..sink = 0;
    }
    final mate = p._mate, lead = p._lead;
    p
      .._mate = null
      .._lead = null;
    lead?._mate = null;
    if (mate != null) {
      mate
        .._lead = null
        ..route = const []
        ..doing = Doing.linger
        ..wait = .5 + rng.nextDouble();
    }
  }

  // a free easel or street corner calls to someone every so often.
  bool _perform(Person p, int from) {
    if (rng.nextDouble() >= .05) return false;
    final w = t.width;
    final spots = [
      for (final s in _stops)
        if ((s.activity == Doing.paint || s.activity == Doing.play) &&
            _f >= s.from &&
            _f < s.to - .05)
          if ((s.cell % w - from % w).abs() + (s.cell ~/ w - from ~/ w).abs() <
              40)
            s,
    ];
    if (spots.isEmpty) return false;
    final stop = spots[rng.nextInt(spots.length)];
    if (people.any((q) => q._stop?.cell == stop.cell)) return false;
    final route = _route(from, stop.cell);
    if (route == null) return false;
    _walk(p, route);
    p._stop = stop;
    return true;
  }

  // places at the market: one behind each stall, two in front (25b).
  void _pitch() {
    final m = markets!, w = t.width, out = <int, _Stop>{};
    void add(int i, Doing activity, int facing) {
      if (i < 0 || i >= _cost.length || _cost[i].isInfinite) return;
      if (t.ground[i].water) return;
      out[i] ??= (
        cell: i,
        activity: activity,
        facing: facing,
        prop: null,
        ground: false,
        from: Markets.start,
        to: Markets.end,
      );
    }

    for (final s in m.stands) {
      add(s.cell, Doing.sell, s.hue.isEven ? 1 : -1);
    }
    for (final (k, s) in m.stands.indexed) {
      final i = m.buyers[k], side = s.cell % w - i % w;
      add(i, Doing.shop, side == 0 ? 1 : side);
      add(side == 0 ? i + 1 : i + w, Doing.shop, side == 0 ? -1 : side);
    }
    _pitches = out.values.toList();
    final current = _pitches.toSet();
    for (final p in people) {
      final stop = p._stop;
      if ((stop?.activity == Doing.sell || stop?.activity == Doing.shop) &&
          !current.contains(stop)) {
        _stopWalking(p);
      }
    }
  }

  // on a market morning many people sell or look round; stalls fill first.
  bool _market(Person p, int from) {
    final open = markets?.at(_day) ?? 0;
    if (open < .3 || _pitches.isEmpty || _luck.nextDouble() >= .55) {
      return false;
    }
    final w = t.width, taken = {for (final q in people) ?q._stop?.cell};
    final free = [
      for (final s in _pitches)
        if (!taken.contains(s.cell) &&
            (s.cell % w - from % w).abs() + (s.cell ~/ w - from ~/ w).abs() <
                40)
          s,
    ];
    final sell = free.where((s) => s.activity == Doing.sell).toList();
    final pool = sell.isNotEmpty ? sell : free;
    if (pool.isEmpty) return false;
    final stop = pool[_luck.nextInt(pool.length)];
    final route = _route(from, stop.cell);
    if (route == null) return false;
    _walk(p, route);
    p._stop = stop;
    return true;
  }

  // on a warm, fine day the beach calls to a few people at a time (24b).
  bool _sunny(Person p, int from) {
    if (beach < .5 || _luck.nextDouble() >= .3) return false;
    final w = t.width;
    int far(int i) => (i % w - from % w).abs() + (i ~/ w - from ~/ w).abs();
    final spots = [
      for (final s in _stops)
        if (s.activity == Doing.bask && far(s.cell) < 34) s,
    ];
    if (spots.isEmpty) return false;
    final stop = spots[_luck.nextInt(spots.length)];
    if (people.any((q) => q._stop?.cell == stop.cell)) return false;
    final route = _route(from, stop.cell);
    if (route == null) return false;
    _walk(p, route);
    p._stop = stop;
    return true;
  }

  // places for a parasol: open sand by the sea, a short walk from the homes.
  void _beaches(Details details, _Add add) {
    _openSand = [];
    if (t.landscape == Landscape.tundra) return;
    final w = t.width, sand = <int>{};
    for (final b in town.storeys.keys) {
      for (var dy = -9; dy <= 9; dy++) {
        for (var dx = -9; dx <= 9; dx++) {
          final x = b % w + dx, y = b ~/ w + dy;
          if (!t.inside(x, y) || t.at(x, y) != Ground.beach) continue;
          sand.add(y * w + x);
        }
      }
    }
    bool open(int x, int y) {
      if (!t.inside(x, y)) return false;
      final i = t.index(x, y);
      return t.ground[i] == Ground.beach &&
          _cost[i] <= 3 &&
          !details.clears(i) &&
          t.propCells[i] == 0;
    }

    final spots = sand.toList()
      ..sort((a, b) => hash(t.seed, a, 984).compareTo(hash(t.seed, b, 984)));
    final most = math.min(12, 2 + town.storeys.length ~/ 8), used = <int>[];
    for (final i in spots) {
      if (used.length >= most) break;
      final x = i % w, y = i ~/ w, side = hash(t.seed, i, 985).isEven ? 1 : -1;
      if (!open(x, y) || !open(x + side, y)) continue;
      var sea = false;
      for (var dy = -3; dy <= 3; dy++) {
        for (var dx = -3; dx <= 3; dx++) {
          sea |=
              t.inside(x + dx, y + dy) &&
              t.at(x + dx, y + dy) == Ground.shallows;
        }
      }
      if (!sea) continue;
      if (used.any((j) => (x - j % w).abs() < 4 && (y - j ~/ w).abs() < 2)) {
        continue;
      }
      used.add(i);
      add(x, y, Doing.bask, side, 'beach-parasol', true);
    }
    // clear of the parasols.
    _openSand = [
      for (final i in sand)
        if (!used.any(
          (j) => (i % w - j % w).abs() < 4 && (i ~/ w - j ~/ w).abs() < 3,
        ))
          i,
    ];
    castles = [
      for (final i in used)
        for (final j in [hash(t.seed, i, 985).isEven ? i - 1 : i + 1])
          if (hash(t.seed, i, 986).isEven && open(j % w, i ~/ w)) j,
    ];
  }

  // passers-by gather in front of someone playing.
  bool _listen(Person p, int from) {
    final w = t.width;
    for (final q in people) {
      if (q.doing != Doing.play || q == p) continue;
      final at = q._stop?.cell;
      if (at == null) continue;
      final d = (at % w - from % w).abs() + (at ~/ w - from ~/ w).abs();
      if (d > 14 || rng.nextDouble() >= .5) continue;
      for (final dy in const [0, 1, -1]) {
        final x = at % w + q.facing, y = at ~/ w + dy;
        if (!t.inside(x, y)) continue;
        final i = t.index(x, y);
        if (_cost[i] > 3 || t.ground[i].water) continue;
        if (people.any((o) => o._stop?.cell == i)) continue;
        final route = _route(from, i);
        if (route == null) continue;
        _walk(p, route);
        p._stop = (
          cell: i,
          activity: Doing.listen,
          facing: -q.facing,
          prop: null,
          ground: false,
          from: 0,
          to: 1,
        );
        return true;
      }
    }
    return false;
  }

  // painters set up facing water, trees or flowers a little way from the
  // homes; musicians stand by the busier corners.
  void _artists(Details details, _Add add) {
    final w = t.width;
    bool free(int x, int y) {
      if (!t.inside(x, y)) return false;
      final i = t.index(x, y);
      return _cost[i] <= 3 &&
          !t.ground[i].water &&
          !details.clears(i) &&
          !_planted.contains(i) &&
          t.propCells[i] == 0;
    }

    var easels = 0;
    for (final b in town.storeys.keys.toList()..sort()) {
      if (easels >= 4) break;
      final h = hash(t.seed, b, 962);
      if (h % 5 != 0) continue;
      for (var k = 0; k < 40; k++) {
        final r = hash(h, k), side = r.isEven ? 1 : -1;
        final x = b % w + (r >> 2) % 11 - 5, y = b ~/ w + (r >> 7) % 9 - 4;
        // the easel stands on the next cell, the view beyond it.
        if (!free(x, y) || !free(x + side, y) || !t.inside(x + 2 * side, y)) {
          continue;
        }
        final view = t.index(x + 2 * side, y);
        if (!t.ground[view].water && t.propCells[view] == 0) continue;
        add(x, y, Doing.paint, side, 'easel', true);
        easels++;
        break;
      }
    }

    final corners = [
      for (final j in _junctions)
        if (!t.ground[j].water) j,
    ]..sort((a, b) => hash(t.seed, a, 963).compareTo(hash(t.seed, b, 963)));
    final want = town.storeys.length < 8
        ? 0
        : math.min(5, 1 + town.storeys.length ~/ 30);
    var players = 0;
    for (final j in corners) {
      if (players >= want) break;
      for (final (dx, dy) in const [(1, -1), (-1, -1), (1, 1), (-1, 1)]) {
        final x = j % w + dx, y = j ~/ w + dy;
        if (!free(x, y)) continue;
        final tune = hash(t.seed, j, 964).isEven
            ? 'workshop-lute'
            : 'workshop-harp';
        add(x, y, Doing.play, -dx, tune, false, (.12, .74));
        players++;
        break;
      }
    }
  }
}
