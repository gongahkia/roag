import 'details.dart';
import 'landmarks.dart';
import 'markets.dart';
import 'rng.dart';
import 'seasons.dart';
import 'terrain.dart';
import 'weather.dart';

/// the season's gathering, picked by the season and the town.
enum Festival {
  blossomFair,
  musicNight,
  harbourNight,
  harvestFeast,
  bonfire,
  // each landscape's own night (25a).
  maypole,
  frostLights,
  starNight,
  sporeNight,
  singingStones,
  pumpkinNight,
  pearlNight,
  fireflyNight,
  lanternFeast,
  emberDance,
}

const localFestivals = {
  Landscape.temperate: Festival.maypole,
  Landscape.tundra: Festival.frostLights,
  Landscape.desert: Festival.starNight,
  Landscape.mushroomForest: Festival.sporeNight,
  Landscape.crystalHighlands: Festival.singingStones,
  Landscape.autumnWoodland: Festival.pumpkinNight,
  Landscape.tropicalCoast: Festival.pearlNight,
  Landscape.mistyMarsh: Festival.fireflyNight,
  Landscape.terracedHills: Festival.lanternFeast,
  Landscape.volcanicIsland: Festival.emberDance,
};

typedef Celebration = ({
  Festival kind,
  int anchor, // the open cell at its heart
  double phase, // 0..1 across the evening
  double strength, // fades in and out
});

/// two evenings each season: the season's own, on the lantern night or the day
/// after a wet one, and the landscape's, at least two days away (25a).
/// Only the seed, the saved day and the layout decide it.
class Celebrations {
  Celebrations(Details details)
    : seed = details.town.terrain.seed,
      land = details.town.terrain.landscape {
    final town = details.town, t = town.terrain, w = t.width;
    final layout = details.layout;
    // the same count of people the homes would house, without arrival times.
    final housed = {for (final d in layout.doors) layout.anchor[d]};
    var people = 0;
    for (final e in town.storeys.entries) {
      if (housed.contains(layout.anchor[e.key])) {
        people += 1 + (e.value - 1) ~/ 2;
      }
    }
    harbour = layout.districts.values.contains(District.harbour);
    if (people < minPeople) return;
    places = people >= 90 ? 32 : (people >= 40 ? 24 : 16);
    final fountains = <int>[], parks = <int>[], halls = <int>[];
    final castles = <int>[], walks = <int>[];
    for (final d in details.items) {
      final i = t.index(d.x, d.y);
      if (d.kind == Kind.fountain) fountains.add(i);
      if (d.kind == Kind.park && d.mask == 0) parks.add(i);
      if (d.kind == Kind.promenade) walks.add(i);
    }
    for (final door in layout.doors) {
      if (layout.landmarks[door] == Landmark.market) halls.add(door + w);
      if (layout.landmarks[door] == Landmark.castle) castles.add(door + w);
    }
    bool open(int i) =>
        i >= 0 &&
        i < t.ground.length &&
        !t.ground[i].water &&
        t.ground[i] != Ground.rock &&
        !town.storeys.containsKey(i) &&
        !details.obstacles.contains(i);
    // a fountain takes the cell south of it; ties go north, then west.
    for (final venues in [fountains, parks, halls, castles, walks]) {
      for (final v in venues..sort()) {
        for (final c in [v, v + w, v + 1, v - 1]) {
          if (!open(c)) continue;
          anchor = c;
          _dress(details);
          return;
        }
      }
    }
    // most towns have none of those: they meet on their liveliest green.
    anchor = _green(details);
    if (anchor >= 0) _dress(details);
  }

  static const minPeople = 12, start = .6, end = .87;
  final int seed;
  final Landscape land;
  int anchor = -1;
  int places = 16; // how many can join in

  /// strings of lanterns over the streets nearby: a row and its two ends.
  final garlands = <({int y, int from, int to})>[];

  /// food stalls at the edge of the gathering.
  final stands = <Stand>[];

  /// water nearby for floating lanterns.
  final floats = <int>[];

  // open ground with room around it, close to the most doorsteps.
  static int _green(Details details) {
    final t = details.town.terrain, w = t.width;
    final near = <int, int>{};
    for (final door in details.layout.doors) {
      for (var dy = -5; dy <= 7; dy++) {
        for (var dx = -6; dx <= 6; dx++) {
          final x = door % w + dx, y = door ~/ w + dy;
          if (t.inside(x, y)) near[y * w + x] = (near[y * w + x] ?? 0) + 1;
        }
      }
    }
    final sites = near.keys.toList()
      ..sort((a, b) {
        final by = near[b]!.compareTo(near[a]!);
        return by != 0 ? by : a.compareTo(b);
      });
    final open = <int, bool>{};
    bool room(int i) => open[i] ??=
        !t.ground[i].water &&
        t.ground[i] != Ground.rock &&
        !details.town.storeys.containsKey(i) &&
        !details.obstacles.contains(i);
    var best = -1, most = 0;
    for (final i in sites.take(600)) {
      if (!room(i) || !standsClear(details, i)) continue;
      var count = 0;
      for (var dy = -2; dy <= 2; dy++) {
        for (var dx = -2; dx <= 2; dx++) {
          final x = i % w + dx, y = i ~/ w + dy;
          if (t.inside(x, y) && room(y * w + x)) count++;
        }
      }
      if (count < 14) continue;
      final score = count + 2 * near[i]!;
      if (score <= most) continue;
      most = score;
      best = i;
    }
    return best;
  }

  void _dress(Details details) {
    final t = details.town.terrain, w = t.width;
    final ax = anchor % w, ay = anchor ~/ w;
    bool hangs(int x, int y) =>
        t.inside(x, y) &&
        details.paths.containsKey(y * w + x) &&
        !t.at(x, y).water &&
        inSight(details, y * w + x);
    for (var y = ay - 7; y <= ay + 7; y++) {
      for (var x = ax - 11; x <= ax + 11; x++) {
        if (!hangs(x, y)) continue;
        var to = x;
        while (to < x + 4 && to < ax + 11 && hangs(to + 1, y)) {
          to++;
        }
        if (to - x >= 2 && garlands.length < 14) {
          garlands.add((y: y, from: x, to: to));
        }
        x = to;
      }
    }
    final edge = <int>[], sea = <int>[];
    for (var dy = -14; dy <= 14; dy++) {
      for (var dx = -18; dx <= 18; dx++) {
        if (!t.inside(ax + dx, ay + dy)) continue;
        final i = t.index(ax + dx, ay + dy);
        final r = dx.abs() > dy.abs() ? dx.abs() : dy.abs();
        if (r >= 3 && r <= 5 && dy <= 2 && standsClear(details, i)) {
          edge.add(i);
        }
        final g = t.ground[i];
        if ((g == Ground.shallows || g == Ground.lake) &&
            !details.town.storeys.containsKey(i) &&
            !details.paths.containsKey(i) &&
            !details.jetties.containsKey(i) &&
            inSight(details, i)) {
          sea.add(i);
        }
      }
    }
    int by(int a, int b) => hash(seed, a, 992).compareTo(hash(seed, b, 992));
    const fare = [
      ['workshop-bread', 'works-grapes'],
      ['workshop-mug', 'site-teapot'],
      ['site-honey', 'workshop-bread'],
      ['works-grapes', 'vegetables'],
    ];
    for (final i in edge..sort(by)) {
      if (stands.length >= places ~/ 8) break;
      if (stands.any(
        (s) =>
            (s.cell % w - i % w).abs() < 3 && (s.cell ~/ w - i ~/ w).abs() < 2,
      )) {
        continue;
      }
      final h = hash(seed, i, 993);
      stands.add((cell: i, hue: h % 5, goods: fare[(h >> 4) % 4]));
    }
    floats.addAll((sea..sort(by)).take(16));
  }

  /// the landscape's own evening in a season: dry, and apart from the
  /// season's gathering. Null when no day suits.
  static int? localDay(int seed, int season, Landscape land) {
    final h = hash(seed, season, 994);
    final others = [
      if (season > 0) Moments.festivalDay(seed, season - 1, land),
      Moments.festivalDay(seed, season, land),
    ];
    for (var k = 0; k < 5; k++) {
      final day = season * 5 + (h + k * 2) % 5;
      if (day == 0 || others.any((o) => (o - day).abs() < 2)) continue;
      final sky = Weather(seed, day + .75, land);
      if (sky.rain + sky.fog + sky.snow + sky.dust < .5) return day;
    }
    return null;
  }

  int _season = -1;
  int? _local;
  bool harbour = false;

  Celebration? at(double day) {
    if (anchor < 0 || day < 0) return null;
    final whole = day.floor(), f = day - whole;
    if (f < start || f >= end) return null;
    final season = whole ~/ Seasons.length.toInt();
    var owner = -1;
    for (final s in [season, season - 1]) {
      if (s >= 0 && Moments.festivalDay(seed, s, land) == whole) owner = s;
    }
    if (season != _season) {
      _season = season;
      _local = localDay(seed, season, land);
    }
    if (owner < 0 && _local != whole) return null;
    final kind = switch (owner < 0 ? -1 : owner % 4) {
      -1 => localFestivals[land]!,
      0 => Festival.blossomFair,
      1 => harbour ? Festival.harbourNight : Festival.musicNight,
      2 => Festival.harvestFeast,
      _ => Festival.bonfire,
    };
    final phase = (f - start) / (end - start);
    return (
      kind: kind,
      anchor: anchor,
      phase: phase,
      strength: ((phase < .5 ? phase : 1 - phase) * 10).clamp(0.0, 1.0),
    );
  }

  /// the festival day of each of the first [seasons] seasons, for previews.
  List<int> days(int seasons) => [
    for (var s = 0; s < seasons; s++) Moments.festivalDay(seed, s, land),
  ];

  /// a stable choice per person and evening.
  bool invites(int home, int slot, int day) =>
      hash(seed, home, slot, day) % 3 != 0;
}
