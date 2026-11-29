part of 'region.dart';

// geometry is derived; only paid, unspent maintenance is durable.
class Waterworks {
  final Map<String, double> credits = {};
  Landscape? _world;
  Set<Cell>? _closures;
  final Map<String, List<String>> _sources = {};
  final Map<String, bool> _nearBed = {}, _washing = {};
  List<Cell> _beds = const [];
  int cacheBuilds = 0;
  void _refresh(RegionalTown town) {
    final w = town.colony.world;
    if (!identical(_world, w) || !identical(_closures, w.closures)) {
      _world = w;
      _closures = w.closures;
      _sources.clear();
      _nearBed.clear();
      _washing.clear();
      _beds = town.colony
          .places(Place.cultivatedBed)
          .map((b) => b.value)
          .toList();
      cacheBuilds++;
    }
  }

  List<String> sources(RegionalTown town, String id) {
    _refresh(town);
    final c = town.colony, w = c.world;
    return _sources.putIfAbsent(id, () {
      final target = w.places[id];
      if (target == null) return [];
      final result = <String>[];
      for (final source in c.places(Place.cistern)) {
        if (w.access(source.value) == null) continue;
        final seen = <Cell>{}, queue = <Cell>[];
        for (final n in source.value.neighbours) {
          if (w.contains(n) && w.at(n).place == Place.trough && seen.add(n)) {
            queue.add(n);
          }
        }
        for (var i = 0; i < queue.length; i++) {
          for (final n in queue[i].neighbours) {
            if (w.contains(n) && w.at(n).place == Place.trough && seen.add(n)) {
              queue.add(n);
            }
          }
        }
        if (seen.any(
          (p) => (p.x - target.x).abs() + (p.y - target.y).abs() <= 2,
        )) {
          result.add(source.key);
        }
      }
      return result;
    });
  }

  bool ready(RegionalTown t, String id) {
    final c = t.colony, p = c.world.places[id];
    return p != null &&
        c.kind(id) == Place.cistern &&
        c.usable(id) &&
        c.workers(id) > 0 &&
        c.placeAccess(id) != null &&
        p.neighbours.any(
          (n) =>
              c.world.contains(n) &&
              c.world.at(n).terrain == Terrain.water &&
              !c.world.at(n).path,
        );
  }

  double budget(RegionalTown t, String id) => sources(t, id)
      .where((s) => ready(t, s))
      .fold(0.0, (n, s) => n + (credits[s] ?? 0) + t.industry.portions(s) * 20);
  double spend(RegionalTown t, String id, double seconds) {
    var left = seconds;
    for (final s in sources(t, id)) {
      if (!ready(t, s)) continue;
      while (left > 1e-9) {
        var credit = credits[s] ?? 0;
        if (credit < 1e-9) {
          final b = t.industry.batches[s];
          if (b == null || b.portions == 0) break;
          b.portions--;
          b.served++;
          credit = 20;
        }
        final used = math.min(left, credit);
        left -= used;
        credits[s] = math.max(0, credit - used);
      }
    }
    return seconds - left;
  }

  double support(RegionalTown t, String id, Place kind, double seconds) {
    if (kind != Place.garden && kind != Place.pasture) return 0;
    _refresh(t);
    if (_beds.isEmpty) return 0;
    final c = t.colony, p = c.world.places[id]!;
    if (!_nearBed.putIfAbsent(
          id,
          () => _beds.any((b) => (b.x - p.x).abs() + (b.y - p.y).abs() <= 2),
        ) ||
        c.pollinated(id) ||
        c.habitatMultiplier(id) > 1) {
      return 0;
    }
    // leave one preparation allowance when a wash place shares this line.
    final washing = _washing.putIfAbsent(id, () {
      final sourceIds = sources(t, id);
      return c
          .places(Place.washPlace)
          .any((w) => sources(t, w.key).any(sourceIds.contains));
    });
    return spend(
          t,
          id,
          math.min(seconds, math.max(0, budget(t, id) - (washing ? 8 : 0))),
        ) *
        .15;
  }

  Map<String, Object> toJson() => {'version': 1, 'credits': credits};
  void restore(dynamic raw, RegionalTown t) {
    Never bad() =>
        throw const FormatException('Invalid waterworks checkpoint.');
    if (raw is! Map ||
        raw.length != 2 ||
        raw['version'] != 1 ||
        raw['credits'] is! Map ||
        raw['credits'].length > 20000) {
      bad();
    }
    for (final e in (raw['credits'] as Map).entries) {
      final b = t.industry.batches[e.key], v = e.value;
      if (e.key is! String ||
          b?.kind != Place.cistern ||
          (b?.served ?? 0) < 1 ||
          v is! num ||
          !v.isFinite ||
          v < 0 ||
          v > 20) {
        bad();
      }
      credits[e.key] = v.toDouble();
    }
  }
}
