import 'dart:typed_data';

import 'model.dart';
import 'rules.dart';

double roadCost(RoadKind road, bool rain) => road == RoadKind.stone
    ? 1 / Rules.stoneSpeed
    : rain
    ? Rules.rainCost
    : 1;
double terrainRoadCost(
  Lot lot,
  bool rain, {
  double? weatherCost,
  double marshCost = 1.5,
}) {
  if (lot.road == RoadKind.causeway || lot.road == RoadKind.retainedPass) {
    return 1;
  }
  if (lot.road == RoadKind.mountainCut) {
    return 1.15 * (weatherCost ?? (rain ? Rules.rainCost : 1));
  }
  if (lot.road == RoadKind.lantern) return 1 / 1.35;
  if (lot.road == RoadKind.stone) return roadCost(lot.road, rain);
  // wet ground subsumes the lesser rain penalty; bridges behave like dry paths.
  final ground = lot.terrain == Terrain.marsh ? marshCost : 1.0;
  final weather = weatherCost ?? (rain ? Rules.rainCost : 1.0);
  return ground > weather ? ground : weather;
}

double edgeTravelCost(
  Landscape world,
  Cell from,
  Cell to,
  bool rain, {
  double? weatherCost,
  double marshCost = 1.5,
}) =>
    world.ferryCost(from, to) ??
    (terrainRoadCost(
              world.at(from),
              rain,
              weatherCost: weatherCost,
              marshCost: marshCost,
            ) +
            terrainRoadCost(
              world.at(to),
              rain,
              weatherCost: weatherCost,
              marshCost: marshCost,
            )) /
        2;

class _Field {
  final int revision;
  final Float64List distance;
  final Int32List next;
  _Field(this.revision, int length)
    : distance = Float64List(length)..fillRange(0, length, double.infinity),
      next = Int32List(length)..fillRange(0, length, -1);
}

class _Heap {
  final List<(double, int)> data = [];
  void add((double, int) v) {
    var i = data.length;
    data.add(v);
    while (i > 0) {
      final parent = (i - 1) ~/ 2;
      if (data[parent].$1 <= v.$1) break;
      data[i] = data[parent];
      i = parent;
    }
    data[i] = v;
  }

  (double, int) pop() {
    final result = data.first, last = data.removeLast();
    if (data.isNotEmpty) {
      var i = 0;
      while (i * 2 + 1 < data.length) {
        var child = i * 2 + 1;
        if (child + 1 < data.length && data[child + 1].$1 < data[child].$1) {
          child++;
        }
        if (last.$1 <= data[child].$1) break;
        data[i] = data[child];
        i = child;
      }
      data[i] = last;
    }
    return result;
  }
}

// reverse weighted fields share venue searches across people; caches are derived.
class Navigation {
  // typed field arrays only; map entries and transient search storage are extra.
  static const cacheByteBudget = 16 * 1024 * 1024;
  Landscape world;
  bool rain;
  double? weatherCost;
  double marshCost = 1.5;
  int revision;
  int searches = 0, hits = 0, expansions = 0, fieldsBuilt = 0, stale = 0;
  int cacheEvictions = 0;
  final Map<Cell, _Field> _fields = {};
  Int32List? _nodeIndex;
  List<Cell>? _nodes;
  void _indexRoads() {
    if (_nodes != null) return;
    final indices = Int32List(world.lots.length)
      ..fillRange(0, world.lots.length, -1);
    final nodes = <Cell>[];
    for (final cell in world.cells) {
      // closed roads remain indexed so closure/ferry invalidation can reuse topology.
      if (!world.at(cell).path) continue;
      indices[world.indexOf(cell)] = nodes.length;
      nodes.add(cell);
    }
    _nodeIndex = indices;
    _nodes = nodes;
  }

  int _indexOf(Cell cell) => _nodeIndex![world.indexOf(cell)];
  int get cachedFields => _fields.length;
  int get _fieldBytes =>
      _nodes!.length *
      (Float64List.bytesPerElement + Int32List.bytesPerElement);
  int get cachedFieldBytes =>
      cachedFields == 0 ? 0 : cachedFields * _fieldBytes;
  Navigation(
    this.world, {
    this.rain = false,
    this.revision = 0,
    this.weatherCost,
  });
  void invalidate(
    Landscape next, {
    required bool raining,
    double? weatherCost,
    double marshCost = 1.5,
  }) {
    if (!identical(world, next)) {
      _nodeIndex = null;
      _nodes = null;
    }
    world = next;
    rain = raining;
    this.weatherCost = weatherCost;
    this.marshCost = marshCost;
    revision++;
    _fields.clear();
  }

  bool valid(Cell c) => world.roadCell(c);
  _Field _field(Cell goal) {
    final cached = _fields.remove(goal);
    if (cached != null && cached.revision == revision) {
      hits++;
      _fields[goal] = cached;
      return cached;
    }
    fieldsBuilt++;
    _indexRoads();
    final f = _Field(revision, _nodes!.length), heap = _Heap();
    final end = _indexOf(goal);
    f.distance[end] = 0;
    heap.add((0, end));
    while (heap.data.isNotEmpty) {
      final (distance, index) = heap.pop();
      if (distance > f.distance[index]) continue;
      expansions++;
      final cell = _nodes![index];
      for (final n in world.pathNeighbours(cell)) {
        final i = _indexOf(n),
            cost =
                distance +
                edgeTravelCost(
                  world,
                  n,
                  cell,
                  rain,
                  weatherCost: weatherCost,
                  marshCost: marshCost,
                );
        if (cost < f.distance[i] - 1e-9) {
          f.distance[i] = cost;
          f.next[i] = index;
          heap.add((cost, i));
        }
      }
    }
    if (_fieldBytes > cacheByteBudget) return f;
    while (_fields.isNotEmpty &&
        cachedFieldBytes + _fieldBytes > cacheByteBudget) {
      _fields.remove(_fields.keys.first);
      cacheEvictions++;
    }
    _fields[goal] = f;
    return f;
  }

  double distance(Cell start, Cell goal, {int? expectedRevision}) {
    if (expectedRevision != null && expectedRevision != revision) {
      stale++;
      return double.infinity;
    }
    if (!valid(start) || !valid(goal)) return double.infinity;
    if (start == goal) return 0;
    return _field(goal).distance[_indexOf(start)];
  }

  List<Cell>? route(Cell start, Cell goal, {int? expectedRevision}) {
    searches++;
    if (expectedRevision != null && expectedRevision != revision) {
      stale++;
      return null;
    }
    if (!valid(start) || !valid(goal)) return null;
    // an actor already at its destination needs no reverse field or LRU eviction.
    if (start == goal) return [start];
    final f = _field(goal);
    var i = _indexOf(start);
    if (!f.distance[i].isFinite) return null;
    final result = <Cell>[start], end = _indexOf(goal);
    while (i != end) {
      i = f.next[i];
      if (i < 0 || result.length > world.lots.length) return null;
      result.add(_nodes![i]);
    }
    return result;
  }
}
