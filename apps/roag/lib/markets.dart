import 'celebrations.dart';
import 'details.dart';
import 'growth.dart' show cropsOf;
import 'rng.dart';
import 'seasons.dart';
import 'terrain.dart';
import 'town.dart';
import 'weather.dart';

/// a pop-up stall: the open cell it stands on, and what it sells.
typedef Stand = ({int cell, int hue, List<String> goods});

/// whether a cell can hold a stall or a pole: open land, off the paths, and
/// not hidden behind a tall building to its south.
bool standsClear(Details details, int i) {
  final town = details.town, t = town.terrain, g = t.ground[i];
  return !g.water &&
      g != Ground.rock &&
      !town.storeys.containsKey(i) &&
      !details.clears(i) &&
      !details.spaces.containsKey(i) &&
      !details.obstacles.contains(i) &&
      t.propCells[i] == 0 &&
      inSight(details, i);
}

/// whether nothing tall to the south covers the cell.
bool inSight(Details details, int i) {
  final t = details.town.terrain, w = t.width;
  for (var k = 1; k < Town.maxStoreys; k++) {
    final j = i + k * w;
    if (j >= t.ground.length) break;
    if ((details.town.storeys[j] ?? 0) >= k) return false;
  }
  return true;
}

/// market mornings (25b): twice a season, on dry days, stalls stand along the
/// busiest street until midday. The seed, the saved day and the layout decide.
class Markets {
  Markets(Details details)
    : seed = details.town.terrain.seed,
      land = details.town.terrain.landscape {
    final town = details.town, t = town.terrain, w = t.width;
    if (town.storeys.length < 8) return;
    bool road(int i) =>
        i >= 0 &&
        i < t.ground.length &&
        details.paths.containsKey(i) &&
        !t.ground[i].water;
    // how many doorsteps are close to each road cell.
    final busy = <int, int>{};
    for (final door in details.layout.doors) {
      final x = door % w, y = door ~/ w + 1;
      for (var dy = -3; dy <= 3; dy++) {
        for (var dx = -3; dx <= 3; dx++) {
          if (!t.inside(x + dx, y + dy)) continue;
          final i = t.index(x + dx, y + dy);
          if (road(i)) busy[i] = (busy[i] ?? 0) + 1;
        }
      }
    }
    // the best stretch of ten cells, along a street or down one.
    var best = 0;
    var spots = <int>[], fronts = <int>[];
    for (final start in busy.keys.toList()..sort()) {
      for (final step in [1, w]) {
        if (road(start - step) && start % 3 != 0) continue;
        final side = step == 1 ? w : 1;
        final here = <int>[], front = <int>[];
        var score = 0;
        for (var k = 0; k < 10; k++) {
          final i = start + k * step;
          if (!road(i) || (step == 1 && i ~/ w != start ~/ w)) break;
          score += busy[i] ?? 0;
          for (final s in [-side, side]) {
            final j = i + s;
            if (j < 0 || j >= t.ground.length) continue;
            if (side == 1 && j ~/ w != i ~/ w) continue;
            // leave a gap between neighbours.
            if (here.any(
              (o) => (o % w - j % w).abs() < 2 && (o ~/ w - j ~/ w).abs() < 2,
            )) {
              continue;
            }
            if (here.length >= 8 || !standsClear(details, j)) continue;
            here.add(j);
            front.add(i);
          }
        }
        if (here.length < 3) continue;
        score += here.length * 6;
        if (score > best) {
          best = score;
          spots = here;
          fronts = front;
        }
      }
    }
    final crops = cropsOf(land);
    const extra = [
      'workshop-bread',
      'flower-pot',
      'season-flowers',
      'site-jar',
      'site-yarn',
      'market-basket',
    ];
    for (final (k, i) in spots.indexed) {
      final h = hash(seed, i, 991);
      stands.add((
        cell: i,
        hue: h % 5,
        goods: k.isEven
            ? [crops[h % crops.length], crops[(h >> 4) % crops.length]]
            : [extra[h % extra.length], extra[(h >> 4) % extra.length]],
      ));
      buyers.add(fronts[k]);
    }
  }

  static const start = .13, end = .43;
  final int seed;
  final Landscape land;
  final stands = <Stand>[];
  final buyers = <int>[]; // the road cell each stall faces

  /// the market days of a season: up to two, dry, not next to each other, and
  /// never on the day of a festival (26).
  static List<int> days(int seed, int season, Landscape land) {
    final first = season * Seasons.length.toInt(), out = <int>[];
    final h = hash(seed, season, 990);
    final festive = {
      if (season > 0) Moments.festivalDay(seed, season - 1, land),
      Moments.festivalDay(seed, season, land),
      Celebrations.localDay(seed, season, land),
    };
    for (var k = 0; k < 5 && out.length < 2; k++) {
      final day = first + (h + k * 2) % 5;
      if (day == 0) continue; // nobody lives here yet
      if (festive.contains(day)) continue;
      if (out.any((d) => (d - day).abs() < 2)) continue;
      final dry = [.15, .28, .41].every((f) {
        final sky = Weather(seed, day + f, land);
        return sky.rain + sky.snow + sky.dust < .3;
      });
      if (dry) out.add(day);
    }
    return out..sort();
  }

  int _season = -1;
  List<int> _days = const [];

  /// how far the market is set up, 0 to 1.
  double at(double day) {
    final whole = day.floor(), f = day - whole;
    if (stands.isEmpty || f < start || f >= end) return 0;
    final season = whole ~/ Seasons.length;
    if (season != _season) {
      _season = season;
      _days = days(seed, season, land);
    }
    if (!_days.contains(whole)) return 0;
    final out = f - start < end - f ? f - start : end - f;
    return (out * 40).clamp(0.0, 1.0);
  }
}
