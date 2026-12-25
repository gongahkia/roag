import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'celebrations.dart';
import 'details.dart';
import 'land_life.dart';
import 'landmarks.dart';
import 'markets.dart';
import 'rng.dart';
import 'scene.dart' show TownLayout;
import 'seasons.dart';
import 'terrain.dart';
import 'town.dart';
import 'transit.dart';

part 'company.dart';
part 'pastimes.dart';
part 'street_life.dart';
part 'together.dart';

const _c = 12.0;

enum Doing {
  walk,
  linger,
  sit,
  fish,
  tend,
  chat,
  inside,
  meet,
  farm,
  trade,
  haul,
  work, // bends over a pot, an anvil or a crystal
  celebrate, // dances or plays at the season's gathering
  paint, // at an easel (23c)
  play, // music in the street
  listen, // to them
  share, // a picnic, a meal, a game or a story (23d)
  bask, // under a parasol on the beach (24b)
  sell, // behind a market stall (25b)
  shop, // in front of one
}

/// someone who lives in the town. Positions are world pixels at the feet.
class Person {
  Person(
    this.home,
    this.slot,
    this.sprite,
    this.tint,
    this.item, {
    this.child = false,
  });
  int home; // the built cell they belong to
  final int slot; // which of that home's residents
  final String sprite;
  final Color tint;
  final bool item; // carries their own item rather than empty-handed
  final bool child;
  Person? _lead, _mate; // who they stroll beside, and who strolls beside them

  /// walking or resting beside someone else (counted once per pair).
  bool get strolling => _lead != null && _met;
  Table? _table; // who they are sharing something with

  /// some have an umbrella for rainy days.
  late final bool umbrella = !child && hash(home, slot, 971).isEven;
  int _side = 1; // which side of the leader they keep to
  bool _met = false; // the leader has come to fetch them
  double x = 0, y = 0, ox = 0, oy = 0; // ox, oy: own spot within a cell
  List<int> route = const [];
  int step = 0;
  Doing doing = Doing.linger;
  double wait = 0, alpha = 0, stride = 0, chatCooldown = 0;
  int facing = 1; // 1 right, -1 left
  bool leaving = false, gone = false;
  _Stop? _stop;
  _Slot? _slot; // a place at a celebration
  String? _cheer; // what they bring to it
  double fx = 0, fy = 0; // the celebration place, from their own spot
  // where they are at a pastime, from where they stood (30): along, up, and
  // how deep in the water.
  double dx = 0, dy = 0, hop = 0, sink = 0;

  /// what they are sharing, once they are there.
  Table? get table => doing == Doing.share ? _table : null;
  String? get holding => _slot != null
      ? _cheer
      : _table != null
      ? (doing == Doing.share ? _table!._held(this) : null)
      : _stop?.prop != null
      ? (_stop!.ground ? null : _stop!.prop)
      : switch (_stop?.activity) {
          Doing.trade || Doing.shop => 'market-basket',
          Doing.haul => 'ferry-crate',
          _ => doing == Doing.fish ? 'fishing-rod' : null,
        };

  /// a prop set down beside them once they have arrived.
  String? get beside =>
      _stop != null && _stop!.ground && doing == _stop!.activity
      ? _stop!.prop
      : null;
  bool get pitchfork => doing == Doing.tend || _stop?.activity == Doing.farm;
}

enum Critter { pet, duck, yard, rabbit, crab, butterfly, cart, rider, cyclist }

/// an animal, anchored to a habitat or free to wander.
class Animal {
  Animal(this.kind, this.sprite, this.cell, this.x, this.y);
  final Critter kind;
  final String sprite;
  int cell; // home cell (yard), or the cell it is in
  double x, y, tx = 0, ty = 0, wait = 0;
  int facing = 1;
  double alpha = 0;
  double hop = 0;
  bool gone = false;
  int look = 0; // which wagon, or whose bicycle
  int heading = -1, trip = 0; // carts: last direction, links left to go
}

const _tints = [
  Color(0xffd06a5a), // brick red
  Color(0xff5a82c0), // blue
  Color(0xff6aa85a), // green
  Color(0xffe0aa4a), // ochre
  Color(0xff9a6ab0), // plum
  Color(0xffeee6d4), // linen
  Color(0xffb07a52), // tan
  Color(0xff4a9a9a), // teal
];

/// the people and animals of the town. Not part of the deterministic town:
/// they use the seed, but their wanderings are not replayed exactly.
class Residents {
  Residents(this.town, {this.secondsPerDay = 150})
    : rng = Rng(hash(town.terrain.seed, 71));

  final double secondsPerDay;
  double _f = .15; // fraction of the day, for bedtimes
  // the sky, set by the game (21c): how wet it is (0 to 1), and how fine
  // the evening is (0 to 1).
  double wet = 0, fine = 0;

  final Town town;
  final Rng rng;
  final people = <Person>[];
  final tables = <Table>[]; // things being shared just now
  late final _luck = Rng(hash(t.seed, 973)); // decides who hosts, and where
  double _nextHost = 5; // seconds until someone thinks of it
  final animals = <Animal>[];
  static const maxPeople = 200, walkSpeed = 9.0; // pixels per game second

  /// how many can be out before the streets feel full; the rest stay in and
  /// take turns (26). Small towns never reach it.
  int get room => math.max(24, 12 + (_paths.length * .28).round());
  int _out = 0; // how many are out, or not on their way in

  Float32List _cost = Float32List(0);
  // how worn each open cell is by feet: trails show where people cut across
  // the grass. Not saved: they wear in again as people walk.
  Float32List wear = Float32List(0);
  final _worn = <int>{};

  /// where children leave a sandcastle on a beach day (24b).
  var castles = <int>[];

  /// still water near the homes: ducks, dragonflies and skaters (21b).
  final pond = <int>[];
  final _banks = <int>[], _sands = <int>[]; // where pastimes can be (30)
  var _openSand = <int>[];
  LandSites? land; // seasonal life on land (23b)
  // seconds each cell has stayed deeply worn; after three game days beside
  // a road or lane it becomes a lane itself (20c, slowed in 21e).
  final _deep = <int, double>{};
  // the day each lane was last walked on (since this load). A lane unused
  // for [laneRest] days grasses over (21e).
  final _laneUsed = <int, double>{};
  static const laneRest = 8.0, laneDays = 3.0;
  int wornVersion = 0; // bumps when any cell's trail level changes
  static int trail(double v) =>
      v >= .8 ? 3 : (v >= .4 ? 2 : (v >= .15 ? 1 : 0));
  var _doors = <int>[]; // doorsteps
  var _homeDoor = <int, int>{}; // built cell -> its structure's doorstep
  var _hamlet = <int, int>{}; // path cell -> which joined-up network
  final _near = <int, int?>{}; // cell -> hamlet nearby, filled as asked
  var _benches = <int, double>{}; // cell -> seat x within the cell
  var _jettyEnds = <int, int>{}; // cell -> direction of the water
  var _tending = <int>[]; // gardens and yards
  var _junctions = <int>[];
  var _greens = <int>[]; // grown trees and flowers
  var _paths = <int>[];
  var _stops = <_Stop>[];
  var _planted = <int>{}; // fields, paddocks and whatever stands in them
  double _warmth = 0; // for the beach

  /// how good a day it is for the beach, 0 to 1.
  double get beach => _f < .14 || _f >= .62
      ? 0
      : ((_warmth - .5) * 4).clamp(0.0, 1.0) *
            (1 - 3 * wet).clamp(0.0, 1.0) *
            ((fine - .15) * 4).clamp(0.0, 1.0) *
            math.min(1.0, math.min(_f - .14, .62 - _f) * 20);
  bool _snowy = false, _butterflies = false;
  double _day = 0;
  var _slots = <_Slot>[];
  Celebrations? celebrations;
  Markets? markets;
  var _pitches = <_Stop>[]; // places to sell or shop on a market morning
  Details? _details;

  /// the town's railway, the real clock its train runs by, and how many times
  /// faster than that people move (34).
  Transit? transit;
  double clock = 0, pace = 1;
  (double, double)? _onFoot, _onWheels; // track to keep clear of just now

  // whether going from ([x], [y]) towards ([tx], [ty]) would step onto the
  // railway as the train comes. Anyone already on it carries on across.
  bool _held(double x, double y, double tx, double ty, [bool wheels = false]) {
    final sweep = wheels ? _onWheels : _onFoot;
    if (sweep == null) return false;
    final dx = tx - x, dy = ty - y, len = math.sqrt(dx * dx + dy * dy);
    if (len < .01) return false;
    final rails = transit!.rails, near = wheels ? 7 : 4;
    final k = rails[_cellAt(x + dx / len * near, y + dy / len * near)];
    if (k == null || rails.containsKey(_cellAt(x, y))) return false;
    return (k + 1) * 12 > sweep.$1 - 3 && k * 12 < sweep.$2 + 3;
  }

  Terrain get t => town.terrain;

  // ducks keep to lakes and the shallows, and to deep water beside buildings.
  bool _duckWater(int x, int y) {
    if (!t.inside(x, y)) return false;
    final g = t.at(x, y);
    if (g == Ground.lake || g == Ground.shallows) return true;
    if (g != Ground.deep) return false;
    for (var v = y - 2; v <= y + 2; v++) {
      for (var u = x - 2; u <= x + 2; u++) {
        if (town.heightAt(u, v) > 0 && t.at(u, v).afloat) return true;
      }
    }
    return false;
  }

  double _cx(int i) => (i % t.width) * _c + 6;
  double _cy(int i) => (i ~/ t.width) * _c + 9;

  /// re-reads the town after edits or growth; adds and retires residents.
  /// Returns the next day on which someone new is due to move in.
  double sync(Details details, List<Detail> grown, double day) {
    _details = details;
    _planted = {
      for (final d in grown)
        if (d.kind == Kind.field || d.kind == Kind.growth) d.y * t.width + d.x,
    };
    final n = t.ground.length, w = t.width;
    _cost = Float32List(n);
    if (wear.length != n) wear = Float32List(n);
    for (var i = 0; i < n; i++) {
      final g = t.ground[i];
      _cost[i] = switch (g) {
        Ground.meadow || Ground.forest || Ground.wetland || Ground.beach => 3,
        Ground.rock => 8,
        _ => double.infinity,
      };
    }
    for (final i in details.gardens) {
      _cost[i] = 2;
    }
    for (final i in details.yards) {
      _cost[i] = 2;
    }
    for (final i in details.jetties.keys) {
      _cost[i] = 1;
    }
    for (final e in details.spaces.entries) {
      if (e.value == Kind.square || e.value == Kind.promenade) _cost[e.key] = 1;
      if (e.value == Kind.park) _cost[e.key] = 2;
    }
    for (final i in details.obstacles) {
      _cost[i] = double.infinity;
    }
    for (final i in details.paths.keys) {
      _cost[i] = 1;
    }
    for (final i in town.storeys.keys) {
      _cost[i] = double.infinity;
    }

    // nobody stops on a level crossing.
    _paths = [
      for (final c in details.paths.keys)
        if (!details.rails.contains(c)) c,
    ]..sort();
    // a lane or a building over a trail takes its place.
    for (final i in _worn.toList()) {
      if (details.paths.containsKey(i) || town.storeys.containsKey(i)) {
        wear[i] = 0;
        _worn.remove(i);
        _deep.remove(i);
        wornVersion++;
      }
    }
    // number each joined-up stretch of road: a far hamlet keeps its own.
    _hamlet = {};
    _near.clear();
    for (final start in _paths) {
      if (_hamlet.containsKey(start)) continue;
      final todo = [start];
      _hamlet[start] = start;
      while (todo.isNotEmpty) {
        final i = todo.removeLast(), mask = details.paths[i]!;
        for (var d = 0; d < 8; d += 2) {
          if (mask & 1 << d == 0) continue;
          final (dx, dy) = dirs[d];
          if (!t.inside(i % w + dx, i ~/ w + dy)) continue;
          final j = t.index(i % w + dx, i ~/ w + dy);
          if (details.paths.containsKey(j) && !_hamlet.containsKey(j)) {
            _hamlet[j] = start;
            todo.add(j);
          }
        }
      }
    }
    _doors = [for (final d in details.layout.doors.toList()..sort()) d + w];
    final byStructure = <int, int>{};
    for (final d in details.layout.doors.toList()..sort()) {
      byStructure.putIfAbsent(details.layout.anchor[d]!, () => d + w);
    }
    _homeDoor = {
      for (final i in town.storeys.keys)
        i: ?byStructure[details.layout.anchor[i]],
    };
    _benches = {
      for (final d in details.items)
        if (d.kind == Kind.bench) d.y * w + d.x: d.variant == 0 ? 3.5 : 8.5,
    };
    _jettyEnds = {for (final i in details.docks.keys) i: details.jetties[i]!};
    // some boardwalks have a spot to fish from, beside open water.
    for (final i in details.paths.keys.toList()..sort()) {
      final x = i % w, y = i ~/ w;
      if (!t.ground[i].afloat || hash(t.seed, i, 130) % 3 != 0) continue;
      if (details.layout.doors.contains(i - w)) continue; // a doorstep
      for (final d in const [0, 4]) {
        final (dx, _) = dirs[d];
        if (!t.inside(x + dx, y)) continue;
        final j = t.index(x + dx, y);
        if (t.ground[j].afloat &&
            !details.paths.containsKey(j) &&
            !details.jetties.containsKey(j) &&
            town.heightAt(x + dx, y) == 0) {
          _jettyEnds[i] = d;
          break;
        }
      }
    }
    _tending = [...details.gardens, ...details.yards]..sort();
    _junctions = [
      for (final d in details.items)
        if (d.kind == Kind.fountain) (d.y + 1) * w + d.x,
      for (final e in details.paths.entries)
        if (_links(e.value) >= 3) e.key,
    ]..sort();
    _greens = [
      for (final d in grown)
        if (d.kind == Kind.growth && d.variant >= 8) d.y * w + d.x,
    ];

    _season(day);
    _streetLife(details);
    _shores(details);
    celebrations = Celebrations(details);
    markets = Markets(details);
    _pitch();
    _gathering();
    _clearTables();
    final next = _syncPeople(day);
    _syncAnimals(details, grown);
    return next;
  }

  int _links(int m) {
    var c = 0;
    for (; m != 0; m &= m - 1) {
      c++;
    }
    return c;
  }

  double _syncPeople(double day) {
    // who should live here: one per footprint, one more per two extra storeys.
    final want = <(int, int)>[];
    var next = double.infinity;
    for (final i in (town.storeys.keys.toList()..sort())) {
      if (!_homeDoor.containsKey(i)) continue;
      final h = town.storeys[i]!, count = 1 + (h - 1) ~/ 2;
      for (var k = 0; k < count; k++) {
        final due = .5 + k * .2;
        if (town.age(i) >= due) {
          want.add((i, k));
        } else {
          next = math.min(next, day - town.age(i) + due);
        }
      }
    }
    if (want.length > maxPeople) want.length = maxPeople;
    next = math.min(next, _addChildren(want, day));
    final wanted = want.toSet();
    final present = <(int, int)>{};
    for (final p in people) {
      if (p.leaving) continue;
      if (!wanted.contains((p.home, p.slot))) {
        _leave(p);
      } else {
        present.add((p.home, p.slot));
      }
    }
    for (final (home, slot) in want) {
      if (present.contains((home, slot))) continue;
      final h = hash(t.seed, home, slot);
      final body = h.isEven ? 0 : 1;
      final col = (h >> 3) % 5 < 3 ? 104 : 105 + (h >> 6) % 29;
      final p = Person(
        home,
        slot,
        'folk-r0$body-c${col.toString().padLeft(3, '0')}',
        _tints[(h >> 11) % _tints.length],
        col != 104,
        child: slot >= _firstChild,
      );
      final door = _homeDoor[home]!;
      p
        ..ox = rng.nextDouble() * 4 - 2
        ..oy = rng.nextDouble() * 3 - 1.5
        ..x = _cx(door)
        ..y = _cy(door) - 3
        ..wait = rng.nextDouble() * 2;
      // a big town doesn't step out all at once.
      if (want.length > room && _luck.nextDouble() > room / want.length) {
        p
          ..doing = Doing.inside
          ..wait = 4 + _luck.nextDouble() * 16;
      }
      people.add(p);
    }
    // anyone standing somewhere newly built steps to the nearest open cell.
    for (final p in people) {
      final i = _cellAt(p.x, p.y);
      if (i >= 0 && _cost[i].isInfinite) {
        final to = _nearestOpen(i);
        if (to >= 0) {
          p
            ..x = _cx(to) + p.ox
            ..y = _cy(to) + p.oy;
        }
        _stopWalking(p);
      }
    }
    return next;
  }

  void _leave(Person p) {
    _part(p);
    p.leaving = true;
    p._stop = null;
    p._slot = null;
    if (p.doing == Doing.inside) {
      p.gone = true; // already indoors
      return;
    }
    final from = _cellAt(p.x, p.y);
    int? best;
    var bestD = 1 << 30;
    for (final d in _doors) {
      final dd =
          (d % t.width - from % t.width).abs() +
          (d ~/ t.width - from ~/ t.width).abs();
      if (dd < bestD) {
        bestD = dd;
        best = d;
      }
    }
    final route = best == null ? null : _route(from, best);
    if (route == null) {
      p.doing = Doing.inside; // just fade where they stand
      p.gone = true;
    } else {
      _walk(p, route);
    }
  }

  void _syncAnimals(Details details, List<Detail> grown) {
    final w = t.width;
    // yard and paddock animals follow their yards and paddocks.
    final yardAnimals = {
      for (final d in [...details.items, ...grown])
        if (d.kind == Kind.yard && d.variant == 1 && d.sprite != 'vegetables')
          d.y * w + d.x: d.sprite!,
    };
    for (final a in animals) {
      if (a.kind == Critter.yard && yardAnimals[a.cell] != a.sprite) {
        a.gone = true;
      }
    }
    final have = {
      for (final a in animals)
        if (a.kind == Critter.yard && !a.gone) a.cell,
    };
    for (final e in yardAnimals.entries) {
      if (have.contains(e.key)) continue;
      final x = _cx(e.key), y = _cy(e.key);
      animals.add(
        Animal(Critter.yard, e.value, e.key, x, y)
          ..tx = x
          ..ty = y,
      );
    }

    // a cat or dog for every eight structures, on the paths.
    final structures = details.layout.anchor.values.toSet().length;
    final pets = _paths.isEmpty ? 0 : math.min(6, structures ~/ 8);
    _resize(Critter.pet, pets, (k) {
      final cell = _paths[rng.nextInt(_paths.length)];
      return Animal(
        Critter.pet,
        k.isEven ? 'cat' : 'yard-dog',
        cell,
        _cx(cell),
        _cy(cell),
      );
    });

    // a horse and cart for every twenty structures, up to three, once the
    // town has roads enough to travel: on land paths only, not over water.
    final roads = [
      for (final c in _paths)
        if (!t.ground[c].water) c,
    ];
    final carts = roads.length < 30 ? 0 : math.min(3, structures ~/ 20);
    _resize(Critter.cart, carts, (k) {
      final cell = roads[hash(t.seed, k, 90) % roads.length];
      return Animal(Critter.cart, 'yard-horse', cell, _cx(cell), _cy(cell))
        ..look = k;
    });

    // travellers on horseback pass along the same roads by day (23c).
    final riders = roads.length < 30 ? 0 : math.min(2, structures ~/ 15);
    _resize(Critter.rider, riders, (k) {
      final cell = roads[hash(t.seed, k, 960) % roads.length];
      return Animal(Critter.rider, 'rider', cell, _cx(cell), _cy(cell));
    });

    // and cyclists, where the ground is firm enough for wheels (34).
    final wheels = switch (t.landscape) {
      Landscape.tundra || Landscape.desert || Landscape.mistyMarsh => 0,
      _ => roads.length < 60 ? 0 : math.min(2, structures ~/ 25),
    };
    _resize(Critter.cyclist, wheels, (k) {
      final cell = roads[hash(t.seed, k, 1420) % roads.length];
      return Animal(Critter.cyclist, 'cyclist', cell, _cx(cell), _cy(cell))
        ..look = k;
    });

    // sample habitats around the town once for all the roaming animals.
    final near = <int>{};
    if (town.storeys.isNotEmpty) {
      for (final b in town.storeys.keys) {
        final bx = b % w, by = b ~/ w;
        for (var dy = -8; dy <= 8; dy += 2) {
          for (var dx = -8; dx <= 8; dx += 2) {
            if (!t.inside(bx + dx, by + dy)) continue;
            near.add(t.index(bx + dx, by + dy));
          }
        }
      }
    }
    _wildlife(details, grown, near);
    land = LandSites(town, details, grown);
    final water =
        near
            .where(
              (i) =>
                  _duckWater(i % w, i ~/ w) &&
                  !town.storeys.containsKey(i) &&
                  !details.paths.containsKey(i) &&
                  !details.jetties.containsKey(i),
            )
            .toList()
          ..sort();
    pond
      ..clear()
      ..addAll(water);
    _resize(Critter.duck, math.min(6, water.length ~/ 6), (_) {
      final cell = water[rng.nextInt(water.length)];
      return Animal(Critter.duck, 'habitat-duck', cell, _cx(cell), _cy(cell));
    });
  }

  void _resize(Critter kind, int count, Animal Function(int k) make) {
    final mine = animals.where((a) => a.kind == kind && !a.gone).toList();
    for (var k = count; k < mine.length; k++) {
      mine[k].gone = true;
    }
    for (var k = mine.length; k < count; k++) {
      final a = make(k);
      animals.add(
        a
          ..tx = a.x
          ..ty = a.y,
      );
    }
  }

  // the hamlet of a cell: its own road's, or the nearest road's within 2.
  int? _hamletNear(int c) {
    if (c < 0) return null;
    return _near.containsKey(c) ? _near[c] : _near[c] = _findHamlet(c);
  }

  int? _findHamlet(int c) {
    final w = t.width;
    for (var r = 0; r <= 2; r++) {
      for (var dy = -r; dy <= r; dy++) {
        for (var dx = -r; dx <= r; dx++) {
          if (dx.abs() != r && dy.abs() != r) continue;
          final x = c % w + dx, y = c ~/ w + dy;
          if (!t.inside(x, y)) continue;
          final h = _hamlet[t.index(x, y)];
          if (h != null) return h;
        }
      }
    }
    return null;
  }

  int _cellAt(double x, double y) {
    final cx = (x / _c).floor(), cy = ((y - 1) / _c).floor();
    return t.inside(cx, cy) ? t.index(cx, cy) : -1;
  }

  int _nearestOpen(int from) {
    final w = t.width, fx = from % w, fy = from ~/ w;
    for (var r = 1; r <= 4; r++) {
      for (var dy = -r; dy <= r; dy++) {
        for (var dx = -r; dx <= r; dx++) {
          if (!t.inside(fx + dx, fy + dy)) continue;
          final j = t.index(fx + dx, fy + dy);
          if (_cost[j].isFinite) return j;
        }
      }
    }
    return -1;
  }

  /// cheapest 4-way route by A*, preferring paths; null if there is none.
  List<int>? _route(int from, int to) {
    if (from < 0 || to < 0 || _cost[to].isInfinite) return null;
    final w = t.width, tx = to % w, ty = to ~/ w;
    final dist = <int, double>{from: 0}, prev = <int, int>{};
    final open = _Queue();
    open.push(from, 0);
    var expanded = 0;
    while (open.isNotEmpty && expanded++ < 8000) {
      final (i, _) = open.pop();
      if (i == to) {
        final out = <int>[i];
        for (var k = i; prev.containsKey(k);) {
          k = prev[k]!;
          out.add(k);
        }
        return out.reversed.toList();
      }
      final x = i % w, y = i ~/ w, di = dist[i]!;
      for (var d = 0; d < 8; d += 2) {
        final (dx, dy) = dirs[d];
        if (!t.inside(x + dx, y + dy)) continue;
        final j = t.index(x + dx, y + dy), c = _cost[j];
        if (c.isInfinite) continue;
        final nd = di + c;
        if (nd < (dist[j] ?? double.infinity)) {
          dist[j] = nd;
          prev[j] = i;
          final hx = (x + dx - tx).abs() + (y + dy - ty).abs();
          open.push(j, nd + hx);
        }
      }
    }
    return null;
  }

  void _walk(Person p, List<int> route) {
    p
      ..route = route
      ..step = route.length > 1 ? 1 : 0
      ..doing = Doing.walk;
  }

  void _stopWalking(Person p) {
    _part(p);
    p
      .._stop = null
      .._slot = null
      ..route = const []
      ..doing = Doing.linger
      ..wait = .3;
  }

  // somewhere to go next, by chance; no schedules. At night, home to bed.
  void _choose(Person p) {
    _part(p);
    p._stop = null;
    final from = _cellAt(p.x, p.y);
    if (p.child) return _playOut(p, from);
    // guests set out a little early, to be there for most of it (26).
    final fest = celebrations?.at(_day) ?? celebrations?.at(_day + .07);
    if (fest != null && _celebrate(p, fest, from)) return;
    p
      .._slot = null
      .._cheer = null
      ..fx = 0
      ..fy = 0;
    final sleep = _asleep(p);
    if (sleep > 0) {
      final home = _homeDoor[p.home];
      final route = home == null ? null : _route(from, home);
      if (route != null) {
        _walk(p, route);
        _plans[p] = Doing.inside;
        p.wait = sleep;
        return;
      }
    }
    if (_siesta(p, from)) return;
    if (_stayIn(p, from)) return;
    // in the rain, people hurry home or wait it out under the eaves.
    final raining = wet > .4;
    if (!raining && _f >= .09 && _f < .76) {
      if (_market(p, from) ||
          _sunny(p, from) ||
          _perform(p, from) ||
          _listen(p, from) ||
          _stroll(p, from) ||
          _visit(p, from)) {
        return;
      }
    }
    final evening = fine > .5 && _f >= .6;
    int? to;
    Doing then = Doing.linger;
    for (var tries = 0; tries < 4 && to == null; tries++) {
      final r = rng.nextDouble();
      List<int> pool;
      if (raining) {
        if (r < (p.umbrella ? .25 : .55)) {
          pool = [_homeDoor[p.home] ?? -1];
          then = Doing.inside;
        } else if (p.umbrella && r < .7) {
          pool = _junctions; // out in it, quite dry
          then = Doing.linger;
        } else {
          pool = _doors; // a doorstep: under the eaves
          then = Doing.linger;
        }
      } else if (evening && r < .3) {
        pool = _benches.keys.toList(); // a fine evening on a bench
        then = Doing.sit;
      } else if (r < .22) {
        pool = _doors; // visit someone
      } else if (r < .36) {
        pool = _benches.keys.toList();
        then = Doing.sit;
      } else if (r < .48) {
        pool = _jettyEnds.keys.toList();
        then = Doing.fish;
      } else if (r < .6) {
        pool = _tending;
        then = Doing.tend;
      } else if (r < .72) {
        pool = _junctions;
      } else if (r < .8) {
        pool = _greens;
      } else if (r < .9) {
        pool = [_homeDoor[p.home] ?? -1];
        then = Doing.inside;
      } else {
        pool = _paths;
      }
      pool = pool.where((c) => c >= 0).toList();
      // most outings stay in the person's own hamlet; now and then someone
      // walks across the open country to another.
      final own = _hamletNear(_homeDoor[p.home] ?? from);
      if (own != null && rng.nextDouble() < .9) {
        final near = pool.where((c) => _hamletNear(c) == own).toList();
        if (near.isNotEmpty) pool = near;
      }
      if (pool.isEmpty) {
        then = Doing.linger;
        continue;
      }
      // the nearest of a few, where nobody else is standing.
      var best = 1 << 30;
      for (var k = 0; k < 4; k++) {
        final i = pool[rng.nextInt(pool.length)];
        if (then != Doing.inside && _standing.contains(i)) continue;
        final far =
            (i % t.width - from % t.width).abs() +
            (i ~/ t.width - from ~/ t.width).abs();
        if (far >= best || (far == 0 && then != Doing.inside)) continue;
        best = far;
        to = i;
      }
    }
    final route = to == null ? null : _route(from, to);
    if (route == null) {
      p
        ..doing = Doing.linger
        ..wait = 2 + rng.nextDouble() * 4;
      return;
    }
    _walk(p, route);
    p.wait = switch (then) {
      Doing.sit => 14 + rng.nextDouble() * 16,
      Doing.fish => 12 + rng.nextDouble() * 18,
      Doing.tend => 12 + rng.nextDouble() * 12,
      Doing.inside => 6 + rng.nextDouble() * (raining ? 40 : 20),
      _ when raining => 10 + rng.nextDouble() * 15, // waiting it out
      _ => 8 + rng.nextDouble() * 12,
    };
    _plans[p] = then;
    if (then != Doing.inside) _standing.add(to!);
  }

  // cells where someone stands, or is about to.
  final _standing = <int>{};

  bool _invited(Person p) =>
      !p.child &&
      p._slot == null &&
      p._table == null &&
      celebrations!.invites(p.home, p.slot, _day.floor());

  bool _headingIn(Person p) =>
      p.doing == Doing.inside ||
      (p.doing == Doing.walk &&
          p._stop == null &&
          p._table == null &&
          p._slot == null &&
          _plans[p] == Doing.inside);

  void _countOut() {
    _out = 0;
    _standing.clear();
    for (final p in people) {
      if (p.gone || p.leaving || _headingIn(p)) continue;
      _out++;
      _standing.add(
        p.doing == Doing.walk && p.route.isNotEmpty
            ? p.route.last
            : _cellAt(p.x, p.y),
      );
    }
  }

  // when the streets are full, go home, or stay there a little longer.
  bool _stayIn(Person p, int from) {
    final indoors = p.doing == Doing.inside;
    if (_out + (indoors ? 1 : 0) <= room) {
      if (indoors) _out++;
      return false;
    }
    if (indoors) {
      p.wait = 6 + _luck.nextDouble() * 12;
      return true;
    }
    final home = _homeDoor[p.home];
    final route = home == null ? null : _route(from, home);
    if (route == null) return false;
    _out--;
    _walk(p, route);
    _plans[p] = Doing.inside;
    p.wait = 15 + _luck.nextDouble() * 25;
    return true;
  }

  final _plans = Expando<Doing>();

  // arriving: start whatever they came for.
  void _arrive(Person p) {
    final cell = _cellAt(p.x, p.y);
    if (p.leaving) {
      p.doing = Doing.inside;
      p.gone = true;
      return;
    }
    final table = p._table;
    if (table != null) {
      p
        ..doing = Doing.share
        ..facing = table.x >= p.x ? 1 : -1
        ..wait = 999; // until it breaks up
      return;
    }
    final stop = p._stop;
    if (stop != null) {
      p.doing = stop.activity;
      if (stop.facing != 0) p.facing = stop.facing;
      p.wait = switch (stop.activity) {
        Doing.paint || Doing.play => 25 + rng.nextDouble() * 20,
        Doing.listen => 10 + rng.nextDouble() * 10,
        Doing.sell => 900, // until it packs up
        Doing.shop => 5 + _luck.nextDouble() * 8,
        Doing.bask => 40 + _luck.nextDouble() * 40,
        _ => 14 + rng.nextDouble() * 14,
      };
      return;
    }
    final mate = p._mate;
    if (mate != null) p.facing = mate.x >= p.x ? 1 : -1;
    var plan = _plans[p] ?? Doing.linger;
    final slot = p._slot;
    if (plan == Doing.celebrate && slot != null) p.facing = slot.facing;
    if (plan == Doing.sit && _benches[cell] != null) {
      p.x = (cell % t.width) * _c + _benches[cell]!;
      p.y = _cy(cell) - 1;
    } else if (plan == Doing.fish && _jettyEnds[cell] != null) {
      final (dx, _) = dirs[_jettyEnds[cell]!];
      p.facing = dx == 0 ? p.facing : dx;
    } else if (plan == Doing.sit || plan == Doing.fish) {
      plan = Doing.linger;
    }
    p.doing = plan;
  }

  // most people are home from some time at dusk until some time after dawn;
  // one in ten are night walkers. Returns game seconds until they wake.
  double _asleep(Person p) {
    final h = hash(t.seed, p.home, p.slot, 91);
    if (h % 10 == 0 && !p.child) return 0;
    // fine evenings keep people out a little later.
    final bed = (p.child ? .58 : .66) + (h >> 4) % 100 / 1000 + .05 * fine,
        wake = .03 + (h >> 12) % 80 / 1000;
    if (_f < bed && _f >= wake) return 0;
    return ((wake - _f) % 1) * secondsPerDay;
  }

  /// moves everyone on by [dt] game seconds, at game day [day].
  void update(double dt, double fade, [double? day]) {
    if (_details == null) return;
    if (day != null) _season(day);
    final line = transit?.railway == null ? null : transit;
    // long enough to be across before it comes: a cart is longer and slower.
    _onFoot = line?.sweep(clock, 2.8 / pace);
    _onWheels = line?.sweep(clock, 5 / pace);
    final closed = (markets?.at(_day) ?? 0) == 0;
    if (dt > 0) _countOut();
    // a festival has begun, or will soon, and has places left.
    final calling =
        _f >= .54 &&
        _f < .8 &&
        (celebrations?.at(_day) ?? celebrations?.at(_day + .07)) != null &&
        people.where((p) => p._slot != null).length < _slots.length;
    for (final p in people) {
      p.chatCooldown = math.max(0, p.chatCooldown - dt);
      final hidden = p.doing == Doing.inside || p.gone;
      p.alpha = (p.alpha + (hidden ? -fade : fade)).clamp(0, 1);
      if (p._stop?.activity == Doing.farm && _snowy) _stopWalking(p);
      if (p._stop?.activity == Doing.bask && beach == 0) _stopWalking(p);
      if (closed &&
          (p._stop?.activity == Doing.sell ||
              p._stop?.activity == Doing.shop)) {
        _stopWalking(p);
      }
      if (dt == 0) continue;
      if (p._mate != null && _f >= .8) _stopWalking(p); // time to turn in
      if (p._lead != null) {
        _keepPace(p, dt);
        continue;
      }
      if (p.doing == Doing.walk) {
        _step(p, dt);
        continue;
      }
      if (p.gone) continue;
      p.wait -= dt;
      // nobody sits through the start of a festival.
      if (calling && p.wait > 8 && _invited(p)) {
        p.wait = 8 * _luck.nextDouble();
      }
      if (p.wait > 0) continue;
      if (p.doing == Doing.chat && p.route.isNotEmpty) {
        p.doing = Doing.walk;
        continue;
      }
      _choose(p);
    }
    people.removeWhere((p) => p.gone && p.alpha <= 0);
    _share(dt, fade);
    if (dt > 0) {
      _chats();
      _wearAway(dt);
    }
    for (final a in animals) {
      final hidden =
          a.gone ||
          (a.kind == Critter.butterfly && !_butterflies) ||
          ((a.kind == Critter.rider || a.kind == Critter.cyclist) &&
              (_f < .08 || _f >= .7));
      a.alpha = (a.alpha + (hidden ? -fade : fade)).clamp(0, 1);
      if (dt > 0 && !hidden) _animal(a, dt);
    }
    animals.removeWhere((a) => a.gone && a.alpha <= 0);
  }

  // each crossing wears a cell a little (a trail shows after 3 crossings and
  // is well worn after 14); unused trails grass over in about a quarter of an
  // hour.
  /// wears a cell as one crossing does.
  void tread(int i) {
    final d = _details;
    if (town.lanes.contains(i)) _laneUsed[i] = _day;
    if (i < 0 || d == null || d.paths.containsKey(i)) return;
    if (t.ground[i].water || town.storeys.containsKey(i)) return;
    final before = trail(wear[i]);
    wear[i] = math.min(1.2, wear[i] + .06);
    _worn.add(i);
    if (trail(wear[i]) != before) wornVersion++;
  }

  void _wearAway(double dt) {
    final lanes = <int>[];
    _worn.removeWhere((i) {
      final before = trail(wear[i]);
      wear[i] = math.max(0, wear[i] - dt / 900);
      if (trail(wear[i]) != before) wornVersion++;
      if (wear[i] >= 1) {
        final held = (_deep[i] ?? 0) + dt;
        _deep[i] = held;
        if (held >= laneDays * secondsPerDay && _besideRoad(i)) lanes.add(i);
      } else {
        _deep.remove(i);
      }
      return wear[i] == 0;
    });
    for (final i in lanes) {
      if (_thickens(i)) continue;
      if (town.addLane(i)) {
        _deep.remove(i);
        _laneUsed[i] = _day;
      }
    }
    // lanes nobody has walked for a while grass over again.
    if (town.lanes.isEmpty) return;
    final idle = <int>[];
    for (final i in town.lanes) {
      final used = _laneUsed.putIfAbsent(i, () => _day);
      if (_day - used > laneRest) idle.add(i);
    }
    for (final i in idle..sort()) {
      town.removeLane(i);
      _laneUsed.remove(i);
    }
  }

  bool _besideRoad(int i) {
    final paths = _details?.paths;
    if (paths == null) return false;
    final w = t.width, x = i % w, y = i ~/ w;
    for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      if (!t.inside(x + dx, y + dy)) continue;
      final j = t.index(x + dx, y + dy);
      if (paths.containsKey(j) || town.lanes.contains(j)) return true;
    }
    return false;
  }

  // whether a lane at [i] would only widen the roads into a slab: it fills a
  // two by two patch, and the roads it touches already meet around it.
  bool _thickens(int i) {
    final paths = _details!.paths, w = t.width, x = i % w, y = i ~/ w;
    // the eight cells around it in a ring; even ones share an edge with it.
    const ring = [
      (0, -1), (1, -1), (1, 0), (1, 1), //
      (0, 1), (-1, 1), (-1, 0), (-1, -1),
    ];
    final road = [
      for (final (dx, dy) in ring)
        t.inside(x + dx, y + dy) &&
            (paths.containsKey(i + dy * w + dx) ||
                town.lanes.contains(i + dy * w + dx)),
    ];
    var sides = 0, joined = 0; // joined: neighbours linked by a corner
    for (var k = 0; k < 8; k += 2) {
      if (!road[k]) continue;
      sides++;
      if (road[k + 1] && road[(k + 2) % 8]) joined++;
    }
    return joined > 0 && joined >= sides - 1;
  }

  /// the cells with a visible trail, and how worn: 1 to 3.
  Iterable<(int, int)> get trails sync* {
    for (final i in _worn.toList()..sort()) {
      final l = trail(wear[i]);
      if (l > 0) yield (i, l);
    }
  }

  void _step(Person p, double dt) {
    if (p.step >= p.route.length) {
      p.route = const [];
      _arrive(p);
      return;
    }
    final cell = p.route[p.step];
    if (_cost[cell].isInfinite) {
      // built over on the way: think again.
      _stopWalking(p);
      return;
    }
    final last = p.step == p.route.length - 1;
    // keep to one side of the way, so people pass each other.
    var kx = 0.0, ky = 0.0;
    if (!last) {
      final on = p.route[p.step + 1] - cell;
      if (on.abs() == 1) {
        ky = on * 2.0 - .5;
      } else {
        kx = -on.sign * 3.0;
      }
    }
    final tx = _cx(cell) + (last ? p.ox + p.fx : p.ox * .5 + kx);
    final ty = _cy(cell) + (last ? p.oy + p.fy : p.oy * .5 + ky);
    final dx = tx - p.x, dy = ty - p.y, len = math.sqrt(dx * dx + dy * dy);
    final pace = p.child
        ? 1.7
        : p._mate != null
        ? .75
        : p._slot != null
        ? 1.6
        : 1.0;
    // hurrying, unless they have an umbrella.
    final hurry = p.umbrella ? 1 : 1 + .6 * wet.clamp(0, 1);
    final move = walkSpeed * pace * dt * hurry;
    if (dx.abs() > .3) p.facing = dx > 0 ? 1 : -1;
    if (_held(p.x, p.y, tx, ty)) return;
    p.stride += move;
    if (len <= move) {
      p
        ..x = tx
        ..y = ty
        ..step = p.step + 1;
      if (!p.child) tread(cell); // light feet leave no trails
    } else {
      p
        ..x += dx / len * move
        ..y += dy / len * move;
    }
  }

  // two walkers who meet sometimes stop to talk.
  void _chats() {
    final walking = people.where(
      (p) =>
          p.doing == Doing.walk &&
          !p.leaving &&
          !p.child &&
          p._lead == null &&
          p._mate == null,
    );
    final byCell = <int, Person>{};
    for (final p in walking) {
      final c = _cellAt(p.x, p.y);
      if (_details?.rails.contains(c) ?? false) continue;
      final other = byCell[c];
      if (other == null) {
        byCell[c] = p;
        continue;
      }
      if (p.chatCooldown > 0 || other.chatCooldown > 0) continue;
      p.chatCooldown = other.chatCooldown = 25;
      if (rng.nextDouble() > .35) continue;
      for (final (a, b) in [(p, other), (other, p)]) {
        a
          ..doing = Doing.chat
          ..wait = 2 + rng.nextDouble() * 3
          ..facing = b.x >= a.x ? 1 : -1;
      }
    }
  }

  // a cart rolls one link at a time along the land paths, mostly straight
  // on, rarely turning back, and rests a while at the end of each trip.
  void _cart(Animal a) {
    final paths = _details?.paths ?? const {};
    final w = t.width;
    bool road(int c) => paths.containsKey(c) && !t.ground[c].water;
    if (!road(a.cell)) {
      final roads = [
        for (final c in _paths)
          if (!t.ground[c].water) c,
      ];
      if (roads.isEmpty) return;
      a
        ..cell = roads[rng.nextInt(roads.length)]
        ..x = _cx(a.cell)
        ..y = _cy(a.cell)
        ..heading = -1;
    }
    if (a.trip <= 0) {
      a.trip = 6 + rng.nextInt(10);
    }
    final mask = paths[a.cell]!;
    final options =
        [
          for (var d = 0; d < 8; d += 2)
            if (mask & 1 << d != 0) d,
        ].where((d) {
          final (ox, oy) = dirs[d];
          return t.inside(a.cell % w + ox, a.cell ~/ w + oy) &&
              road(t.index(a.cell % w + ox, a.cell ~/ w + oy));
        }).toList();
    final back = a.heading < 0 ? -1 : (a.heading + 4) % 8;
    final ahead = options.where((d) => d != back).toList();
    if (options.isEmpty) {
      a.wait = 3;
      return;
    }
    final d = ahead.contains(a.heading) && rng.nextDouble() < .7
        ? a.heading
        : ahead.isNotEmpty
        ? ahead[rng.nextInt(ahead.length)]
        : back;
    final (ox, oy) = dirs[d];
    a
      ..heading = d
      ..cell = t.index(a.cell % w + ox, a.cell ~/ w + oy)
      ..tx = _cx(a.cell)
      ..ty = _cy(a.cell)
      ..trip -= 1
      ..wait = a.trip <= 0 ? 4 + rng.nextDouble() * 8 : 0;
  }

  void _animal(Animal a, double dt) {
    final speed = switch (a.kind) {
      Critter.pet => 11.0,
      Critter.duck => 3.0,
      Critter.yard => 2.0,
      Critter.rabbit => 19.0,
      Critter.crab => 9.0,
      Critter.butterfly => 4.0,
      Critter.cart => 7.0,
      Critter.rider => 14.0,
      Critter.cyclist => 17.0,
    };
    final dx = a.tx - a.x, dy = a.ty - a.y, len = math.sqrt(dx * dx + dy * dy);
    if (len > .2) {
      if (a.kind != Critter.butterfly &&
          _held(a.x, a.y, a.tx, a.ty, a.kind == Critter.cart)) {
        return;
      }
      final move = math.min(len, speed * dt);
      a
        ..x += dx / len * move
        ..y += dy / len * move;
      if (dx.abs() > .2) a.facing = dx > 0 ? 1 : -1;
      if (a.kind == Critter.rabbit) {
        a.hop = math.min(2.0, math.min(a.hop + move * .55, (len - move) * .55));
      }
      return;
    }
    a.wait -= dt;
    if (a.wait > 0 || a.gone) return;
    final w = t.width;
    switch (a.kind) {
      case Critter.rabbit || Critter.crab:
        _wander(a);
      case Critter.butterfly:
        a
          ..tx = _cx(a.cell) + rng.nextDouble() * 9 - 4.5
          ..ty = _cy(a.cell) + rng.nextDouble() * 5 - 3
          ..wait = rng.nextDouble() * .7;
      case Critter.yard:
        a
          ..tx = _cx(a.cell) + rng.nextDouble() * 6 - 3
          ..ty = _cy(a.cell) + rng.nextDouble() * 3 - 2
          ..wait = 2 + rng.nextDouble() * 5;
      case Critter.pet:
        // wander a few links along the paths, then sit a while.
        final paths = _details?.paths ?? const {};
        var cell = _cellAt(a.x, a.y);
        for (var k = 0; k < 1 + rng.nextInt(4); k++) {
          final mask = paths[cell];
          if (mask == null) break;
          final options = [
            for (var d = 0; d < 8; d += 2)
              if (mask & 1 << d != 0) d,
          ];
          if (options.isEmpty) break;
          final (ox, oy) = dirs[options[rng.nextInt(options.length)]];
          cell = t.index(cell % w + ox, cell ~/ w + oy);
        }
        if (!paths.containsKey(cell) && _paths.isNotEmpty) {
          cell = _paths[rng.nextInt(_paths.length)];
          a
            ..x = _cx(cell)
            ..y = _cy(cell);
        }
        a
          ..cell = cell
          ..tx = _cx(cell) + rng.nextDouble() * 4 - 2
          ..ty = _cy(cell) + rng.nextDouble() * 2 - 1
          ..wait = rng.nextDouble() < .4 ? 4 + rng.nextDouble() * 8 : .3;
      case Critter.cart || Critter.rider || Critter.cyclist:
        _cart(a);
      case Critter.duck:
        final x = a.cell % w + rng.nextInt(3) - 1;
        final y = a.cell ~/ w + rng.nextInt(3) - 1;
        if (t.inside(x, y) &&
            _duckWater(x, y) &&
            town.heightAt(x, y) == 0 &&
            !(_details?.jetties.containsKey(t.index(x, y)) ?? false) &&
            !(_details?.paths.containsKey(t.index(x, y)) ?? false)) {
          a.cell = t.index(x, y);
        }
        a
          ..tx = _cx(a.cell) + rng.nextDouble() * 6 - 3
          ..ty = _cy(a.cell) + rng.nextDouble() * 4 - 2
          ..wait = 1 + rng.nextDouble() * 5;
    }
  }
}

// min-heap of (cell, priority).
class _Queue {
  final _cells = <int>[];
  final _keys = <double>[];
  bool get isNotEmpty => _cells.isNotEmpty;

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
      if (_keys[c] >= _keys[p]) break;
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
        if (l < _cells.length && _keys[l] < _keys[m]) m = l;
        if (r < _cells.length && _keys[r] < _keys[m]) m = r;
        if (m == p) break;
        _swap(m, p);
        p = m;
      }
    }
    return top;
  }
}
