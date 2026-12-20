import 'details.dart';
import 'landmarks.dart';
import 'rng.dart';
import 'seasons.dart';
import 'terrain.dart';
import 'weather.dart';

/// the season's gathering, picked by the season and the town.
enum Festival { blossomFair, musicNight, harbourNight, harvestFeast, bonfire }

typedef Celebration = ({
  Festival kind,
  int anchor, // the open cell at its heart
  double phase, // 0..1 across the evening
  double strength, // fades in and out
});

/// one evening each season, on the lantern night or the day after a wet one.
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
          return;
        }
      }
    }
  }

  static const minPeople = 12, start = .6, end = .87;
  final int seed;
  final Landscape land;
  int anchor = -1;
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
    if (owner < 0) return null;
    final kind = switch (owner % 4) {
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
