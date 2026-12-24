part of 'residents.dart';

// what each land's people like to do together (30). They gather and leave
// like a picnic does; nothing here is planned ahead or saved.

enum _Site { green, sand, bank }

class _Pastime {
  const _Pastime(
    this.land,
    this.from,
    this.to,
    this.seats, {
    this.site = _Site.green,
    this.snow = false,
    this.anySnow = false,
    this.wide = false,
    this.small = 0,
  });
  final Landscape land;
  final double from, to; // when it can start
  final List<(double, double)> seats; // adults; on a bank, places on the water
  final _Site site;
  final bool snow, anySnow; // only on snow, or whether or not it lies
  final bool wide; // needs two clear cells either side, and in front
  final int small; // how many children can join
}

const _ring = [(-15.0, -3.0), (15.0, -3.0), (-13.0, 7.0), (13.0, 7.0)];
const _pastimes = {
  Share.bowls: _Pastime(Landscape.temperate, .14, .5, [
    (-17.0, 1.0),
    (-21.0, -6.0),
    (-23.0, 6.0),
  ], wide: true),
  Share.boats: _Pastime(
    Landscape.temperate,
    .14,
    .55,
    [(0.0, 0.0), (0.0, 0.0)],
    site: _Site.bank,
    small: 3,
  ),
  Share.iceFishing: _Pastime(
    Landscape.tundra,
    .12,
    .6,
    [(0.0, 0.0), (0.0, 0.0), (0.0, 0.0)],
    site: _Site.bank,
    snow: true,
  ),
  Share.snowballs: _Pastime(
    Landscape.tundra,
    .14,
    .55,
    [(-20.0, -2.0), (20.0, 0.0), (-17.0, 7.0), (18.0, 8.0)],
    snow: true,
    wide: true,
    small: 3,
  ),
  Share.hawk: _Pastime(Landscape.desert, .14, .55, [
    (0.0, 0.0),
    (-13.0, 4.0),
    (14.0, 3.0),
  ], small: 2),
  Share.pebbles: _Pastime(Landscape.desert, .14, .6, [
    (-13.0, 0.0),
    (13.0, 0.0),
    (-4.0, 9.0),
  ]),
  Share.soup: _Pastime(Landscape.mushroomForest, .22, .62, _ring, small: 2),
  Share.jars: _Pastime(Landscape.mushroomForest, .54, .7, [
    (-12.0, 0.0),
    (12.0, 2.0),
    (1.0, 8.0),
  ], small: 3),
  Share.prism: _Pastime(Landscape.crystalHighlands, .16, .46, [
    (-9.0, 1.0),
    (4.0, 9.0),
    (-6.0, 9.0),
  ], small: 2),
  Share.gems: _Pastime(Landscape.crystalHighlands, .14, .55, [
    (-12.0, 0.0),
    (11.0, 2.0),
    (0.0, 8.0),
  ], small: 2),
  Share.leaves: _Pastime(Landscape.autumnWoodland, .14, .55, [
    (-16.0, 0.0),
    (16.0, 1.0),
  ], small: 3),
  Share.chestnuts: _Pastime(
    Landscape.autumnWoodland,
    .34,
    .68,
    _ring,
    anySnow: true,
    small: 2,
  ),
  Share.beachBall: _Pastime(
    Landscape.tropicalCoast,
    .16,
    .55,
    [(-16.0, 0.0), (16.0, 1.0), (0.0, 9.0), (1.0, -8.0)],
    site: _Site.sand,
    small: 2,
  ),
  Share.drums: _Pastime(Landscape.tropicalCoast, .52, .7, _ring, small: 2),
  Share.punt: _Pastime(Landscape.mistyMarsh, .14, .62, [
    (-7.0, 0.0),
    (6.0, 0.0),
  ], site: _Site.bank),
  Share.frogRace: _Pastime(
    Landscape.mistyMarsh,
    .14,
    .55,
    [(-19.0, 1.0), (20.0, 0.0), (11.0, 13.0)],
    wide: true,
    small: 2,
  ),
  Share.kites: _Pastime(
    Landscape.terracedHills,
    .14,
    .52,
    [(-9.0, 2.0), (10.0, 0.0)],
    wide: true,
    small: 2,
  ),
  Share.tea: _Pastime(Landscape.terracedHills, .2, .58, [
    (-12.0, 0.0),
    (12.0, 0.0),
    (-7.0, 8.0),
    (8.0, 8.0),
  ]),
  Share.spring: _Pastime(Landscape.volcanicIsland, .12, .7, [
    (-10.0, 0.0),
    (9.0, 1.0),
    (0.0, -3.0),
  ], site: _Site.bank),
  Share.warmGround: _Pastime(
    Landscape.volcanicIsland,
    .22,
    .6,
    _ring,
    small: 2,
  ),
};

/// how people move while they are at it.
extension Playing on Table {
  bool get local => _pastimes.containsKey(kind);

  /// sitting or crouching, rather than on their feet.
  bool get sits => switch (kind) {
    Share.bowls ||
    Share.boats ||
    Share.snowballs ||
    Share.hawk ||
    Share.jars ||
    Share.prism ||
    Share.gems ||
    Share.leaves ||
    Share.beachBall ||
    Share.frogRace ||
    Share.kites ||
    Share.spring => false,
    _ => true,
  };

  /// on the water, so it is finished before anyone goes home.
  bool get afloat => kind == Share.punt || kind == Share.spring;

  /// a lit fire, with its glow.
  bool get lit =>
      kind == Share.story ||
      kind == Share.soup ||
      kind == Share.chestnuts ||
      kind == Share.drums;

  /// rises over the first seconds and falls over the last.
  double get ease {
    if (!_began) return 0;
    final u = (math.min(age, _left) / 2.5).clamp(0.0, 1.0);
    return u * u * (3 - 2 * u);
  }

  /// who has the ball, who is next, and how far it has flown, 0 to 1.
  (int, int, double)? get toss {
    final n = _guests.length;
    if (!_began || n < 2) return null;
    const every = 1.5;
    final turn = age ~/ every;
    int who(int k) {
      // each throw goes to someone else.
      var at = 0;
      for (var j = 1; j <= k; j++) {
        at = (at + 1 + hash(cell, j, 991) % (n - 1)) % n;
      }
      return at;
    }

    return (who(turn), who(turn + 1), age / every - turn);
  }

  /// whose turn it is to jump, and how far through it they are, 0 to 1.
  (int, double)? get leap {
    if (!_began || _guests.isEmpty) return null;
    const every = 2.6;
    final turn = age ~/ every;
    return (turn % _guests.length, age / every - turn);
  }

  /// how far the punt has gone from where it was boarded.
  double get drift {
    if (kind != Share.punt || !_began) return 0;
    final u = ((age - 2.5) / math.max(1, age + _left - 5)).clamp(0.0, 1.0);
    return reach * (.5 - .5 * math.cos(u * math.pi * 2));
  }

  void _pose(int k, Person p) {
    var dx = 0.0, dy = 0.0, hop = 0.0, sink = 0.0;
    if (_began && p.doing == Doing.share) {
      switch (kind) {
        case Share.leaves:
          final (who, u) = leap!;
          if (who == k) {
            // a run, a jump into the middle, then back to their place.
            final go = u < .45 ? u / .45 : (u < .7 ? 1.0 : (1 - u) / .3);
            dx = (x - p.x) * go;
            dy = (y - 1 - p.y) * go;
            if (u > .2 && u < .45) hop = math.sin((u - .2) / .25 * math.pi) * 9;
          }
        case Share.beachBall:
          final (from, to, u) = toss!;
          if (from == k && u < .3) hop = math.sin(u / .3 * math.pi) * 3;
          if (to == k && u > .75) hop = math.sin((u - .75) * 4 * math.pi) * 3;
        case Share.snowballs:
          final u = (age / 1.9 + k * .37) % 1;
          if (u < .2) hop = math.sin(u * 5 * math.pi) * 2;
        case Share.bowls:
          final turn = age ~/ 3.2, u = age / 3.2 - turn;
          if (turn % 6 < 5 && turn % _guests.length == k && u < .4) {
            dx = math.sin(u / .4 * math.pi) * 5;
          }
        case Share.jars:
          dx = math.sin(age * .8 + k * 2) * 4;
          dy = math.cos(age * .6 + k * 3) * 2;
          p.facing = math.cos(age * .8 + k * 2) >= 0 ? 1 : -1;
        case Share.frogRace:
          // everyone jumps as the first one home comes in.
          final u = age % 9;
          if (u > 6 && u < 7.6) hop = (math.sin(u * 9 + k)).abs() * 3;
        case Share.drums:
          if (p.child || k > 1) hop = (math.sin(age * 5 + k)).abs() * 2;
        case Share.punt || Share.spring:
          final seats = _pastimes[kind]!.seats, s = seats[k % seats.length];
          dx = (x + drift + s.$1 - p.x) * ease;
          dy = (y + s.$2 - p.y) * ease;
          if (kind == Share.spring) sink = 5 * ease;
          if (kind == Share.punt && ease == 1) {
            p.facing = (age - 2.5) * 2 < age + _left - 5
                ? reach.sign.toInt()
                : -reach.sign.toInt();
          }
        default:
      }
    }
    p
      ..dx = dx
      ..dy = dy
      ..hop = hop
      ..sink = sink;
  }
}

extension on Residents {
  // lakes near the homes with a dry place to stand, and open sand.
  void _shores(Details details) {
    _banks.clear();
    _sands.clear();
    final land = t.landscape;
    final wanted = {
      for (final p in _pastimes.values)
        if (p.land == land) p.site,
    };
    if (wanted.contains(_Site.bank)) {
      final w = t.width, seen = <int>{};
      for (final b in town.storeys.keys) {
        for (var dy = -9; dy <= 9; dy++) {
          for (var dx = -9; dx <= 9; dx++) {
            final x = b % w + dx, y = b ~/ w + dy;
            if (!t.inside(x, y) || !seen.add(y * w + x)) continue;
            if (_lake(x, y) && _lake(x - 1, y) && _lake(x + 1, y)) {
              if (_standsBy(y * w + x).length > 1) _banks.add(y * w + x);
            }
          }
        }
      }
      _banks.sort();
    }
    if (wanted.contains(_Site.sand)) _sands.addAll(_openSand..sort());
  }

  // open still water, with nothing built over it.
  bool _lake(int x, int y) {
    if (!t.inside(x, y) || t.at(x, y) != Ground.lake) return false;
    final i = t.index(x, y);
    return town.heightAt(x, y) == 0 &&
        !_details!.paths.containsKey(i) &&
        !_details!.jetties.containsKey(i);
  }

  // dry cells beside a cell of water.
  List<int> _standsBy(int i) {
    final x = i % t.width, y = i ~/ t.width;
    return [
      for (var dy = -1; dy <= 1; dy++)
        for (var dx = -1; dx <= 1; dx++)
          if (_tableSpot(x + dx, y + dy)) t.index(x + dx, y + dy),
    ];
  }

  bool _pastimeRoom(Share kind, int i) {
    final p = _pastimes[kind], w = t.width, x = i % w, y = i ~/ w;
    if (p == null) return _tableRoom(i);
    if (p.site == _Site.bank) {
      if (!_lake(x, y) || !_lake(x - 1, y) || !_lake(x + 1, y)) return false;
      final go = kind == Share.punt ? _reach(i) ~/ _c : 0;
      if (kind == Share.punt && go == 0) return false;
      // nothing tall in front, anywhere along the way.
      for (var u = math.min(x, x + go) - 1; u <= math.max(x, x + go) + 1; u++) {
        for (var k = 1; k <= Town.maxStoreys; k++) {
          if (town.heightAt(u, y + k) >= k) return false;
        }
      }
      return _standsBy(i).length > 1;
    }
    if (!_tableRoom(i)) return false;
    // clear of the fields, gardens and paddocks round about.
    final side = p.wide ? 2 : 1;
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -side; dx <= side; dx++) {
        final j = i + dy * w + dx;
        if (_planted.contains(j) ||
            _details!.yards.contains(j) ||
            _details!.gardens.contains(j)) {
          return false;
        }
      }
    }
    if (p.wide) {
      if (!_tableSpot(x - 2, y) || !_tableSpot(x + 2, y)) return false;
      // room in front too, or a roof hides the nearest of them.
      for (var u = x - 2; u <= x + 2; u++) {
        if (town.heightAt(u, y + 1) > 0 || town.heightAt(u, y + 2) > 0) {
          return false;
        }
      }
    }
    return p.site != _Site.sand || t.ground[i] == Ground.beach;
  }

  // how far a punt can go from here, in pixels: right if positive.
  double _reach(int i) {
    final x = i % t.width, y = i ~/ t.width;
    int run(int way) {
      var n = 0;
      while (n < 7 && _lake(x + way * (n + 1), y)) {
        n++;
      }
      return n;
    }

    // it is two cells long, so it stops short of the bank.
    final right = run(1) - 1, left = run(-1) - 1;
    if (math.max(right, left) < 2) return 0;
    return (right >= left ? right : -left) * _c;
  }

  // the local things to do just now, if any.
  List<Share> _localKinds() => [
    for (final MapEntry(key: kind, value: p) in _pastimes.entries)
      if (p.land == t.landscape &&
          _f >= p.from &&
          _f < p.to &&
          (p.anySnow || p.snow == _snowy) &&
          switch (p.site) {
            _Site.green => true,
            _Site.sand => _sands.isNotEmpty,
            _Site.bank => _banks.isNotEmpty,
          })
        kind,
  ];
}
