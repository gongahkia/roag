part of 'residents.dart';

// things a few people do together: a picnic, a meal at a laid table, a game
// of cards or stories by a small fire (23d).

enum Share {
  picnic,
  meal,
  cards,
  story,
  // each land's own (30), see pastimes.dart.
  bowls,
  boats,
  iceFishing,
  snowballs,
  hawk,
  pebbles,
  soup,
  jars,
  prism,
  gems,
  leaves,
  chestnuts,
  beachBall,
  drums,
  punt,
  frogRace,
  kites,
  tea,
  spring,
  warmGround,
}

// where each guest settles, in pixels from the middle; adults, then children.
const _seats = {
  Share.picnic: [(-11.0, 1.0), (11.0, 1.0), (-7.0, -8.0), (7.0, -8.0)],
  Share.meal: [(-6.0, -5.0), (6.0, -5.0), (-15.0, 1.0), (15.0, 1.0)],
  Share.cards: [(-10.0, 0.0), (10.0, 0.0), (0.0, -7.0)],
  Share.story: [(-12.0, -1.0), (12.0, -1.0), (-6.0, -9.0), (7.0, -9.0)],
};
const _smallSeats = [(-4.0, 8.0), (4.0, 7.0), (12.0, 6.0)];

/// one shared thing, there for as long as its guests are.
class Table {
  Table._(this.kind, this.cell, this.x, this.y);
  final Share kind;
  final int cell;
  final double x, y; // the foot of whatever is set down
  final _guests = <Person>[];
  List<Person> get guests => _guests;
  double age = 0; // seconds since it began
  double reach = 0; // how far a punt goes, and which way
  double alpha = 0;
  double _left = 30; // seconds: first for everyone to come, then to enjoy it
  bool _began = false, _over = false;

  int get seated => _guests.where((p) => p.doing == Doing.share).length;

  String? _held(Person p) {
    final k = _guests.indexOf(p);
    if (p.child) return null;
    return switch (kind) {
      Share.story => k == 0 ? 'workshop-open-book' : null,
      Share.picnic => k == 1 ? 'workshop-bread' : null,
      Share.iceFishing => 'fishing-rod',
      Share.soup => k > 0 ? 'workshop-mug' : null,
      Share.jars => 'site-jar',
      Share.tea => k > 0 ? 'site-teacup' : null,
      Share.warmGround => k == 1 ? 'workshop-bread' : null,
      _ => null,
    };
  }
}

extension on Residents {
  bool _tableSpot(int x, int y, {bool middle = false}) {
    if (!t.inside(x, y)) return false;
    final i = t.index(x, y);
    if (_cost[i] > 3 || t.ground[i].water || t.propCells[i] != 0) return false;
    if (_planted.contains(i)) return false;
    if (!middle) return true;
    // in plain view: not behind anything tall.
    for (var k = 1; k <= Town.maxStoreys; k++) {
      for (var dx = -1; dx <= 1; dx++) {
        if (town.heightAt(x + dx, y + k) >= k) return false;
      }
    }
    return !_details!.clears(i);
  }

  bool _tableRoom(int i) {
    final x = i % t.width, y = i ~/ t.width;
    return _tableSpot(x, y, middle: true) &&
        _tableSpot(x - 1, y) &&
        _tableSpot(x + 1, y) &&
        _tableSpot(x, y + 1) &&
        _tableSpot(x, y - 1);
  }

  // every so often someone with nothing on asks a few neighbours over.
  void _invite(double dt) {
    _nextHost -= dt;
    if (_nextHost > 0) return;
    _nextHost = 4 + _luck.nextDouble() * 8;
    if (wet > .1 || _f < .14 || _f >= .7) return;
    // evenings leave room for a fire or two beside whatever is still going.
    final most = 1 + math.min(3, town.storeys.length ~/ 30);
    if (tables.length >= most + (_f >= .5 ? 2 : 0)) return;
    final hosts = [
      for (final p in people)
        if (!p.child && p._free) p,
    ];
    for (var k = 0; k < 3 && hosts.isNotEmpty; k++) {
      final p = hosts.removeAt(_luck.nextInt(hosts.length));
      if (_host(p, _cellAt(p.x, p.y))) return;
    }
  }

  bool _host(Person p, int from) {
    final usual = [
      if (!_snowy && _f >= .14 && _f < .5) ...[Share.picnic, Share.cards],
      if (!_snowy && _f >= .24 && _f < .5) Share.meal,
      if (_f >= .5) Share.story,
    ];
    // about half of what people do together belongs to the land (30).
    final local = _localKinds();
    if (local.isNotEmpty && (usual.isEmpty || _luck.nextDouble() < .5)) {
      if (_gather(p, from, local[_luck.nextInt(local.length)])) return true;
    }
    if (usual.isEmpty) return false;
    return _gather(p, from, usual[_luck.nextInt(usual.length)]);
  }

  bool _gather(Person p, int from, Share kind) {
    final w = t.width, plan = _pastimes[kind];
    final shore = switch (plan?.site) {
      _Site.bank => _banks,
      _Site.sand => _sands,
      _ => null,
    };
    final trading = (markets?.at(_day) ?? 0) > 0; // keep clear of the stalls
    bool open(int i) =>
        _pastimeRoom(kind, i) &&
        !_stops.any((s) => s.cell == i) &&
        !(trading && _pitches.any((s) => _cells(s.cell, i) < 4)) &&
        !tables.any((o) => (o.x - _cx(i)).abs() + (o.y - _cy(i)).abs() < 60);
    int? at;
    if (shore != null) {
      // of a few places by the water or on the sand, the one with someone
      // nearest: they have the idea.
      final free = [
        for (final q in people)
          if (!q.child && q._free) q,
      ];
      var far = 220.0;
      for (var tries = 0; tries < 24; tries++) {
        final i = shore[_luck.nextInt(shore.length)];
        if (!open(i)) continue;
        for (final q in free) {
          final d = (q.x - _cx(i)).abs() + (q.y - _cy(i)).abs();
          if (d >= far) continue;
          far = d;
          at = i;
          p = q;
        }
      }
    } else {
      final looks = plan == null ? 24 : 60;
      for (var tries = 0; tries < looks && at == null; tries++) {
        final x = from % w + _luck.nextInt(13) - 6;
        final y = from ~/ w + _luck.nextInt(11) - 5;
        if (t.inside(x, y) && open(t.index(x, y))) at = t.index(x, y);
      }
    }
    if (at == null) return false;

    final table = Table._(kind, at, _cx(at), _cy(at));
    if (kind == Share.punt) table.reach = _reach(at);
    final bank = plan?.site == _Site.bank;
    final seats = bank
        ? [
            for (final i in _standsBy(at))
              (_cx(i) + (table.x - _cx(i)) * .2 - table.x, _cy(i) - table.y),
          ]
        : plan?.seats ?? _seats[kind]!;
    final places = bank ? plan!.seats.length : seats.length;
    bool seat(Person q, (double, double) s) {
      final x = table.x + s.$1, y = table.y + s.$2;
      final cell = _cellAt(x, y);
      final route = _route(_cellAt(q.x, q.y), cell);
      if (route == null || route.length > 26) return false;
      if (q != p) _part(q);
      q
        .._stop = null
        .._table = table
        ..fx = x - _cx(cell) - q.ox
        ..fy = y - _cy(cell) - q.oy;
      _walk(q, route);
      table._guests.add(q);
      return true;
    }

    final near = [
      for (final q in people)
        if (q != p && q._free)
          if ((q.x - table.x).abs() + (q.y - table.y).abs() < 200) q,
    ]..sort((a, b) => _apart(a, table).compareTo(_apart(b, table)));
    if (!near.any((q) => !q.child) || !seat(p, seats[0])) return false;
    final want = math.min(seats.length, 2 + _luck.nextInt(places - 1));
    final most = plan?.small ?? _smallSeats.length;
    var small = 0;
    for (final q in near) {
      if (q.child) {
        final welcome =
            kind == Share.picnic || kind == Share.story || plan != null;
        if (!welcome || small >= math.min(most, _smallSeats.length)) continue;
        // by the water, they take what room is left.
        if (bank && want + small >= seats.length) continue;
        final s = bank ? seats[want + small] : _smallSeats[small];
        if (seat(q, s)) small++;
      } else if (table._guests.length - small < want) {
        seat(q, seats[table._guests.length - small]);
      }
    }
    tables.add(table);
    return true;
  }

  int _cells(int a, int b) =>
      (a % t.width - b % t.width).abs() + (a ~/ t.width - b ~/ t.width).abs();

  double _apart(Person q, Table o) => (q.x - o.x).abs() + (q.y - o.y).abs();

  // waits for the guests, lets them enjoy it, then sees them off.
  void _share(double dt, double fade) {
    if (dt > 0) _invite(dt);
    for (final o in tables) {
      o._guests.removeWhere((p) => p._table != o);
      final here = o.seated;
      final shown = !o._over && here > 0;
      o.alpha = (o.alpha + (shown ? fade : -fade)).clamp(0, 1);
      if (dt == 0 || o._over) continue;
      o._left -= dt;
      if (!o._began && here > 1 && (here == o._guests.length || o._left <= 0)) {
        o
          .._began = true
          .._left = 25 + _luck.nextDouble() * 20;
        // nobody joins a boat that has already left.
        if (o.afloat) {
          for (final p in o._guests.toList()) {
            if (p.doing != Doing.share) _stopWalking(p);
          }
          o._guests.removeWhere((p) => p._table != o);
        }
      }
      // it breaks up when done, in the rain, late on, or if nobody came.
      // out on the water, they come back first.
      if (o._began) o.age += dt;
      for (final (k, p) in o._guests.indexed) {
        o._pose(k, p);
      }
      final away = o.afloat && o._began;
      if (o._left <= 0 ||
          !away && (wet > .4 || _f >= .8) ||
          o._guests.length < (away ? 1 : 2)) {
        _breakUp(o);
      }
    }
    tables.removeWhere((o) => o._over && o.alpha <= 0);
  }

  void _breakUp(Table o) {
    o._over = true;
    for (final p in o._guests.toList()) {
      if (p._table != o) continue;
      _part(p);
      p
        ..route = const []
        ..doing = Doing.linger
        ..wait = _luck.nextDouble() * 3;
    }
    o._guests.clear();
  }

  // the town changed: anything built over is packed away.
  void _clearTables() {
    for (final o in tables) {
      if (!o._over && !_pastimeRoom(o.kind, o.cell)) _breakUp(o);
    }
  }
}

extension on Person {
  // with nothing much on, and near enough to ask.
  bool get _free =>
      !leaving &&
      !gone &&
      alpha >= 1 &&
      _stop == null &&
      _slot == null &&
      _table == null &&
      _lead == null &&
      _mate == null &&
      (child
          ? doing == Doing.linger || doing == Doing.walk
          : const {
              Doing.linger,
              Doing.chat,
              Doing.sit,
              Doing.tend,
            }.contains(doing));
}
