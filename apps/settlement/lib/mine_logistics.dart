part of 'region.dart';

class MineLoad {
  int created = 0, delivered = 0;
  double work = 0, distance = 0;
  bool returning = false;
  String depot = '';
  List<Cell> route = [];
  bool get loaded => created > delivered;
  bool get travelling => loaded || returning;
  Map<String, Object> toJson() => {
    'created': created,
    'delivered': delivered,
    'work': work,
    'distance': distance,
    'returning': returning,
    'depot': depot,
    'route': [
      for (final c in route) [c.x, c.y],
    ],
  };
}

// one durable load per mine; removing construction never deletes a reservation.
class MineLogistics {
  final Map<String, MineLoad> loads = {};
  bool enabled(RegionalTown town) =>
      loads.isNotEmpty || town.colony.places(Place.mineDepot).isNotEmpty;
  static bool track(Landscape w, Cell c) =>
      w.contains(c) && w.at(c).path && w.at(c).road == RoadKind.mineTrack;
  Landscape? _world;
  Set<Cell>? _closures;
  final Map<String, (String, List<Cell>)?> _connections = {};
  (String, List<Cell>)? connection(RegionalTown town, String source) {
    if (!identical(_world, town.colony.world) ||
        !identical(_closures, town.colony.world.closures)) {
      _closures = town.colony.world.closures;
      _world = town.colony.world;
      _connections.clear();
    }
    return _connections.putIfAbsent(source, () => _connection(town, source));
  }

  (String, List<Cell>)? _connection(RegionalTown town, String source) {
    final c = town.colony, start = c.placeAccess(source);
    if (start == null || !track(c.world, start)) return null;
    final destinations = <Cell, String>{
      for (final e in c.places(Place.mineDepot))
        if (c.placeAccess(e.key) case final Cell access) access: e.key,
    };
    final previous = <Cell, Cell?>{start: null}, queue = <Cell>[start];
    for (var i = 0; i < queue.length; i++) {
      final at = queue[i];
      if (destinations.containsKey(at)) {
        final path = <Cell>[];
        Cell? next = at;
        while (next != null) {
          path.add(next);
          next = previous[next];
        }
        return (destinations[at]!, path.reversed.toList());
      }
      for (final n in at.neighbours) {
        if (track(c.world, n) &&
            c.world.roadCell(n) &&
            !previous.containsKey(n)) {
          previous[n] = at;
          queue.add(n);
        }
      }
    }
    return null;
  }

  double budget(RegionalTown town, String id) {
    final b = loads[id];
    if (b?.travelling == true ||
        town.stock[TradeGood.materials]! +
                loads.values.where((b) => b.loaded).length >=
            24 ||
        connection(town, id) == null) {
      return 0;
    }
    return 12 - (b?.work ?? 0);
  }

  bool depotWork(RegionalTown town, String id) => loads.entries.any(
    (e) =>
        e.value.depot == id &&
        e.value.travelling &&
        town.colony.kind(e.key) == Place.mineralWorks &&
        town.colony.kind(id) == Place.mineDepot &&
        e.value.route.every(
          (p) => track(town.colony.world, p) && town.colony.world.roadCell(p),
        ),
  );
  void work(RegionalTown town, String id, double seconds) {
    if (seconds <= 0 ||
        seconds > budget(town, id) + 1e-6 ||
        town.colony.workers(id) == 0) {
      throw StateError('Invalid mining work.');
    }
    final b = loads.putIfAbsent(id, MineLoad.new);
    b.work += seconds;
    if (b.work >= 12 - 1e-9) {
      final link = connection(town, id)!;
      b.work = 0;
      b.created++;
      b.depot = link.$1;
      b.route = link.$2;
      b.distance = 0;
      town.produced[TradeGood.materials] =
          town.produced[TradeGood.materials]! + 1;
    }
  }

  void tick(RegionalTown town, double seconds) {
    if (loads.isEmpty) return;
    final c = town.colony;
    for (final e in loads.entries) {
      final b = e.value;
      if (!b.travelling ||
          c.kind(e.key) != Place.mineralWorks ||
          c.kind(b.depot) != Place.mineDepot ||
          c.placeAccess(e.key) != b.route.first ||
          c.placeAccess(b.depot) != b.route.last ||
          !b.route.every((p) => track(c.world, p) && c.world.roadCell(p)) ||
          c.workers(b.depot) == 0) {
        continue;
      }
      if (b.returning) {
        b.distance = math.max(0, b.distance - seconds * 1.5);
        if (b.distance == 0) b.returning = false;
      } else {
        b.distance = math.min(
          (b.route.length - 1).toDouble(),
          b.distance + seconds * 1.5,
        );
        if (b.distance == b.route.length - 1 &&
            town.stock[TradeGood.materials]! < 24) {
          town.stock[TradeGood.materials] =
              town.stock[TradeGood.materials]! + 1;
          b.delivered++;
          b.returning = true;
        }
      }
    }
  }

  Map<String, Object> toJson() => {
    'version': 1,
    'loads': {for (final e in loads.entries) e.key: e.value.toJson()},
  };
  void restore(dynamic raw, RegionalTown town) {
    Never bad() =>
        throw const FormatException('Invalid mine logistics checkpoint.');
    if (raw is! Map ||
        raw.length != 2 ||
        raw['version'] != 1 ||
        raw['loads'] is! Map ||
        raw['loads'].length > 20000) {
      bad();
    }
    var created = 0;
    for (final e in (raw['loads'] as Map).entries) {
      if (e.key is! String ||
          !RegExp(r'^mineralWorks-[1-9][0-9]*$').hasMatch(e.key) ||
          e.value is! Map) {
        bad();
      }
      final serial = int.parse((e.key as String).split('-').last);
      if (serial >= town.colony.world.nextCottageId) bad();
      if (town.colony.world.places.containsKey(e.key) &&
          town.colony.kind(e.key) != Place.mineralWorks) {
        bad();
      }
      final d = e.value as Map;
      if (d.length != 7 ||
          d['created'] is! int ||
          d['delivered'] is! int ||
          d['created'] < 0 ||
          d['created'] > 1000000000 ||
          d['delivered'] < 0 ||
          d['delivered'] > d['created'] ||
          d['created'] - d['delivered'] > 1 ||
          d['returning'] is! bool ||
          d['depot'] is! String ||
          d['route'] is! List ||
          d['route'].length > 20000) {
        bad();
      }
      double number(String key, double max) {
        final n = d[key];
        if (n is! num || !n.isFinite || n < 0 || n > max) bad();
        return n.toDouble();
      }

      final b = MineLoad()
        ..created = d['created']
        ..delivered = d['delivered']
        ..returning = d['returning']
        ..depot = d['depot']
        ..work = number('work', 12 - 1e-9);
      for (final point in d['route']) {
        if (point is! List ||
            point.length != 2 ||
            point.any((n) => n is! int || n.abs() > 10000)) {
          bad();
        }
        b.route.add(Cell(point[0], point[1]));
      }
      b.distance = number(
        'distance',
        math.max(0, b.route.length - 1).toDouble(),
      );
      if (b.created > 0 &&
          (!RegExp(r'^mineDepot-[1-9][0-9]*$').hasMatch(b.depot) ||
              b.route.isEmpty)) {
        bad();
      }
      if (b.created > 0 &&
          int.parse(b.depot.split('-').last) >=
              town.colony.world.nextCottageId) {
        bad();
      }
      if (b.route.toSet().length != b.route.length) bad();
      for (var i = 1; i < b.route.length; i++) {
        if (!b.route[i - 1].neighbours.contains(b.route[i])) bad();
      }
      if (b.returning && b.created == 0 ||
          b.loaded && b.returning ||
          b.travelling && b.work != 0 ||
          !b.travelling && b.distance != 0) {
        bad();
      }
      created += b.created;
      loads[e.key] = b;
    }
    if (created > town.produced[TradeGood.materials]!) bad();
  }
}
